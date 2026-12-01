#!/usr/bin/env bash

set -euo pipefail

SCRIPTNAME=$0
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOARD_DIR="$(dirname "$SCRIPT_DIR")"

BOARD_NAME="${BOARD_NAME:-ax7020b}"
MACHINE="${MACHINE:-ax7020b-zynq7}"
SYNTH="${SYNTH:-$([ "$(id -u)" -eq 0 ] && echo /opt/synth || echo "${HOME}/synth")}"
BIT_FILE="${BIT_FILE:-${BOARD_DIR}/${BOARD_NAME}.bit}"
SDT_DIR="${SDT_DIR:-${SCRIPT_DIR}/sdt}"
FIRMWARE_DIR="${FIRMWARE_DIR:-${SCRIPT_DIR}/firmware}"
TFTP_DIR="${TFTP_DIR:-${SCRIPT_DIR}/tftpboot}"
SDCARD_DIR="${SDCARD_DIR:-${SCRIPT_DIR}/sdcard}"
YOCTO_DIR="${YOCTO_DIR:-${SYNTH}/yocto-xilinx}"
BUILD_DIR="${BUILD_DIR:-${YOCTO_DIR}/build}"
FSBL_ELF="${FSBL_ELF:-${FIRMWARE_DIR}/zynq_fsbl.elf}"
UBOOT_ELF="${UBOOT_ELF:-${FIRMWARE_DIR}/u-boot.elf}"
DTB_FILE="${DTB_FILE:-${FIRMWARE_DIR}/system.dtb}"
KERNEL_IMAGE="${KERNEL_IMAGE:-uImage}"
ROOTFS_IMAGE="${ROOTFS_IMAGE:-rootfs.cpio.gz.u-boot}"
BOOT_SCR="${BOOT_SCR:-${TFTP_DIR}/boot.scr}"

SERIAL_DEV="${SERIAL_DEV:-/dev/ttyUSB0}"
BAUDRATE="${BAUDRATE:-115200}"
BOARD_IP="${BOARD_IP:-192.168.1.10}"
SERVER_IP="${SERVER_IP:-192.168.1.100}"
NETMASK="${NETMASK:-255.255.255.0}"
GATEWAYIP="${GATEWAYIP:-}"
TFTPDIR="${TFTPDIR:-/tftpboot}"
BOOTARGS="${BOOTARGS:-earlycon console=ttyPS0,115200 clk_ignore_unused root=/dev/ram0 rw}"
SDCARD_DEV="${SDCARD_DEV:-}"

KERNEL_ADDR="${KERNEL_ADDR:-0x200000}"
DTB_ADDR="${DTB_ADDR:-0x100000}"
RAMDISK_ADDR="${RAMDISK_ADDR:-0x4000000}"
SCR_ADDR="${SCR_ADDR:-0x3000000}"
BOOT_TIMEOUT="${BOOT_TIMEOUT:-180}"

XSCT="${XSCT:-xsct}"
VIVADO="${VIVADO:-vivado}"

usage()
{
    cat << EOF
Usage:
    $SCRIPTNAME check
    $SCRIPTNAME bitstream
    $SCRIPTNAME pins
    $SCRIPTNAME firmware
    $SCRIPTNAME linux
    $SCRIPTNAME commands
    $SCRIPTNAME sdcard
    $SCRIPTNAME all

Commands:
    check      Show paths and required board setup
    bitstream  Program ${BOARD_NAME}.bit over JTAG with Vivado
    pins       Run ps7_init.tcl from the generated SDT to set PS pins/clocks
    firmware   Load FSBL, U-Boot and system.dtb over JTAG with XSCT
    linux      Send U-Boot TFTP commands over the serial console
    commands   Print U-Boot TFTP commands without using the serial console
    sdcard     Write the bootable WIC image to SDCARD_DEV, or show dd instructions
    all        Run bitstream, pins, firmware and linux

Environment:
    SERIAL_DEV   Serial console device (default: ${SERIAL_DEV})
    BOARD_IP     Board IP address (default: ${BOARD_IP})
    SERVER_IP    TFTP server IP address (default: ${SERVER_IP})
    TFTPDIR      TFTP directory path on the server (default: ${TFTPDIR})
    SDCARD_DIR   SD card staging directory (default: ${SDCARD_DIR})
    SDCARD_DEV   SD card device to write, e.g. /dev/sdX
    WIC_IMAGE    Explicit WIC image path
    NO_SERIAL=1  Only print U-Boot commands, do not use the serial console
EOF
}

error()
{
    echo "$*" >&2
    exit 2
}

need_file()
{
    [ -f "$1" ] || error "File not found: $1 (run software/build.sh all first)"
}

need_tool()
{
    command -v "$1" >/dev/null 2>&1 || error "$1 not found in PATH"
}

find_wic_image()
{
    local dir candidate

    if [ -n "${WIC_IMAGE:-}" ]; then
        need_file "$WIC_IMAGE"
        echo "$WIC_IMAGE"
        return 0
    fi

    for dir in "$SDCARD_DIR" "${BUILD_DIR}/tmp/deploy/images/${MACHINE}"; do
        for candidate in "${dir}/${IMAGE:-petalinux-image-minimal}-${MACHINE}.rootfs.wic" \
                         "${dir}"/*.rootfs.wic "${dir}"/*.wic; do
            if [ -f "$candidate" ]; then
                echo "$candidate"
                return 0
            fi
        done
    done

    return 1
}

cmd_sdcard()
{
    local wic_image sudo_cmd answer

    if ! wic_image="$(find_wic_image)"; then
        error "WIC image not found; run software/build.sh sdcard first"
    fi

    echo "SD card image: ${wic_image}"
    echo "Contents:      BOOT.BIN (FSBL + ${BOARD_NAME}.bit + U-Boot + DTB), Linux kernel and rootfs"

    if [ -z "$SDCARD_DEV" ]; then
        echo
        echo "Set SDCARD_DEV=/dev/sdX to write the image, or use:"
        echo "  sudo dd if=${wic_image} of=/dev/sdX bs=4M conv=fsync status=progress"
        echo "Then set the board boot-mode switches to SD and power on."
        return 0
    fi

    [[ "$SDCARD_DEV" == /dev/* ]] || error "SDCARD_DEV must be a /dev/ block device, got: ${SDCARD_DEV}"
    [ -b "$SDCARD_DEV" ] || error "Not a block device: ${SDCARD_DEV}"

    if command -v lsblk >/dev/null 2>&1; then
        lsblk "$SDCARD_DEV"
    fi

    read -r -p "This will erase ${SDCARD_DEV}. Type 'yes' to continue: " answer
    [ "$answer" = "yes" ] || error "SD card write aborted"

    sudo_cmd=""
    if [ "$(id -u)" -ne 0 ]; then
        sudo_cmd="sudo"
    fi

    $sudo_cmd dd if="$wic_image" of="$SDCARD_DEV" bs=4M conv=fsync status=progress
    sync
    if [ "$(id -u)" -eq 0 ]; then
        sync "$SDCARD_DEV"
    else
        sudo sync "$SDCARD_DEV"
    fi

    echo "SD card written: ${SDCARD_DEV}"
    echo "Set the board boot-mode switches to SD, insert the card and power on."
}

cmd_check()
{
    echo "Bitstream: ${BIT_FILE}"
    echo "SDT:       ${SDT_DIR}"
    echo "FSBL:      ${FSBL_ELF}"
    echo "U-Boot:    ${UBOOT_ELF}"
    echo "DTB:       ${DTB_FILE}"
    echo "TFTP:      ${TFTP_DIR}"
    echo "SD card:   ${SDCARD_DIR}"
    echo "Serial:    ${SERIAL_DEV} @ ${BAUDRATE}"
    echo
    echo "Set the board boot-mode switches/jumpers to JTAG before powering it on."
    echo "Connect a USB UART cable and use 115200 8N1 with no flow control."
}

cmd_bitstream()
{
    need_file "$BIT_FILE"
    need_tool "$VIVADO"
    (
        cd "$BOARD_DIR"
        "$VIVADO" -mode batch -source "${BOARD_DIR}/vivado/load_fpga.tcl"
    )
}

cmd_pins()
{
    local ps7_init="${SDT_DIR}/ps7_init.tcl"
    local tmpdir tcl_script

    need_tool "$XSCT"
    tmpdir="$(mktemp -d)"
    tcl_script="${tmpdir}/set_pins.tcl"
    cat > "$tcl_script" << EOF
connect
targets -set -nocase -filter {name =~ "arm*#0"}
if {[file exists {$ps7_init}]} {
    source {$ps7_init}
    ps7_init
} else {
    puts "WARNING: ${ps7_init} not found; FSBL will configure the PS pins"
}
disconnect
exit
EOF
    "$XSCT" -eval "source {$tcl_script}"
    rm -rf "$tmpdir"
}

cmd_firmware()
{
    local tmpdir tcl_script

    need_file "$FSBL_ELF"
    need_file "$UBOOT_ELF"
    need_file "$DTB_FILE"
    need_tool "$XSCT"

    tmpdir="$(mktemp -d)"
    tcl_script="${tmpdir}/load_firmware.tcl"
    cat > "$tcl_script" << EOF
connect
targets -set -nocase -filter {name =~ "arm*#0"}
catch {stop}
dow {$FSBL_ELF}
con
after 3000
stop
dow {$UBOOT_ELF}
dow -data {$DTB_FILE} ${DTB_ADDR}
con
disconnect
exit
EOF
    "$XSCT" -eval "source {$tcl_script}"
    rm -rf "$tmpdir"
}

cmd_commands()
{
    local cmdfile="${TFTP_DIR}/uboot-tftp.cmd"

    mkdir -p "$TFTP_DIR"
    {
        echo "setenv ipaddr ${BOARD_IP}"
        echo "setenv serverip ${SERVER_IP}"
        echo "setenv netmask ${NETMASK}"
        if [ -n "$GATEWAYIP" ]; then
            echo "setenv gatewayip ${GATEWAYIP}"
        fi
        echo "setenv TFTPDIR ${TFTPDIR}"
        echo "tftpboot ${KERNEL_ADDR} \${TFTPDIR}/${KERNEL_IMAGE}"
        echo "tftpboot ${DTB_ADDR} \${TFTPDIR}/system.dtb"
        echo "tftpboot ${RAMDISK_ADDR} \${TFTPDIR}/${ROOTFS_IMAGE}"
        if [ -f "$BOOT_SCR" ]; then
            echo "tftpboot ${SCR_ADDR} \${TFTPDIR}/boot.scr"
        fi
        echo "setenv bootargs ${BOOTARGS}"
        echo "bootm ${KERNEL_ADDR} ${RAMDISK_ADDR} ${DTB_ADDR}"
    } > "$cmdfile"

    cat "$cmdfile"
}

cmd_linux()
{
    local cmdfile="${TFTP_DIR}/uboot-tftp.cmd"

    cmd_commands >/dev/null

    if [ "${NO_SERIAL:-0}" = 1 ]; then
        echo "NO_SERIAL=1: load Linux manually with the commands in ${cmdfile}"
        return 0
    fi

    if [ ! -e "$SERIAL_DEV" ]; then
        echo "Serial device ${SERIAL_DEV} not found; load Linux manually with: ${cmdfile}"
        return 0
    fi

    need_tool expect
    need_tool socat

    export SERIAL_DEV BAUDRATE BOOT_TIMEOUT UBOOT_CMD_FILE="$cmdfile"
    expect -c '
set timeout 30
spawn socat - $env(SERIAL_DEV),raw,echo=0
expect {
    -re {(U-Boot|Zynq|=>)[>\#] ?} { }
    timeout { puts stderr "\nU-Boot prompt not seen; sending commands anyway" }
}
send -- "\r"
sleep 1
set fh [open $env(UBOOT_CMD_FILE) r]
while {[gets $fh line] >= 0} {
    if {$line eq ""} { continue }
    send -- "$line\r"
    sleep 1
}
close $fh
set timeout $env(BOOT_TIMEOUT)
expect {
    -re {login:|Welcome to} { puts "\nLinux boot detected" }
    timeout { puts stderr "\nTimeout waiting for Linux boot" }
    eof {}
}
'
}

cmd_all()
{
    cmd_check
    cmd_bitstream
    cmd_pins
    cmd_firmware
    cmd_linux
}

if [ "$#" -eq 0 ]; then
    usage
    exit 2
fi

for command in "$@"; do
    case "$command" in
        check) cmd_check ;;
        bitstream) cmd_bitstream ;;
        pins) cmd_pins ;;
        firmware) cmd_firmware ;;
        linux) cmd_linux ;;
        commands) cmd_commands ;;
        sdcard) cmd_sdcard ;;
        all) cmd_all ;;
        -h|--help|help) usage ;;
        *)
            echo "Unknown command: $command" >&2
            usage
            exit 2
            ;;
    esac
done
