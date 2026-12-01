#!/usr/bin/env bash

set -euo pipefail

SCRIPTNAME=$(basename "$0")
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PROJECTNAME=${1:-}
BOARDNAME=${2:-}
shift 2 2>/dev/null || true
COMMANDS=("$@")

BOARD_DIR="${SCRIPT_DIR}/${PROJECTNAME}/${BOARDNAME}"
BOARD_NAME="${BOARD_NAME:-${BOARDNAME}}"
MACHINE="${MACHINE:-${BOARD_NAME}-zynq7}"
BIT_FILE="${BIT_FILE:-${BOARD_DIR}/${BOARD_NAME}.bit}"
SDT_DIR="${SDT_DIR:-${BOARD_DIR}/sdt}"
FIRMWARE_DIR="${FIRMWARE_DIR:-${BOARD_DIR}/firmware}"
TFTP_DIR="${TFTP_DIR:-${BOARD_DIR}/tftpboot}"
SDCARD_DIR="${SDCARD_DIR:-${BOARD_DIR}/sdcard}"
SYNTH="${SYNTH:-$([ "$(id -u)" -eq 0 ] && echo /opt/synth || echo "${HOME}/synth")}"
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
NO_SERIAL="${NO_SERIAL:-1}"
NO_WAIT="${NO_WAIT:-0}"
detect_lan_ip()
{
    ip -4 route get 8.8.8.8 2>/dev/null |
        awk '{for (i = 1; i <= NF; i++) if ($i == "src") { print $(i + 1); exit }}'
}
DETECTED_LAN_IP="$(detect_lan_ip || true)"
SERVER_IP="${SERVER_IP:-${DETECTED_LAN_IP:-192.168.1.100}}"
BOARD_IP="${BOARD_IP:-${SERVER_IP%.*}.10}"
NETMASK="${NETMASK:-255.255.255.0}"
GATEWAYIP="${GATEWAYIP:-}"
TFTPDIR="${TFTPDIR:-/tftpboot}"
SERVER_TFTP_ROOT="${SERVER_TFTP_ROOT:-/srv/tftp}"
BOOTARGS="${BOOTARGS:-earlycon console=ttyPS0,115200 clk_ignore_unused root=/dev/ram0 rw}"
SDCARD_DEV="${SDCARD_DEV:-}"

KERNEL_ADDR="${KERNEL_ADDR:-0x02000000}"
DTB_ADDR="${DTB_ADDR:-0x01f00000}"
UBOOT_DTB_ADDR="${UBOOT_DTB_ADDR:-0x100000}"
RAMDISK_ADDR="${RAMDISK_ADDR:-0x10000000}"
SCR_ADDR="${SCR_ADDR:-0x03000000}"
BOOT_TIMEOUT="${BOOT_TIMEOUT:-180}"
MINICOM_LOG="${MINICOM_LOG:-${BOARD_DIR}/logs/minicom-$(date +%Y%m%d-%H%M%S).log}"

XSCT="${XSCT:-xsct}"
VIVADO="${VIVADO:-vivado}"

usage()
{
    cat << EOF
Usage:
    $SCRIPTNAME <project-name> <board-name> [<command> ...]

Commands:
    check      - verify bitstream, firmware, DTB and TFTP setup
    bitstream  - load the bitstream over JTAG
    pins       - configure the PS pins over JTAG
    firmware   - load FSBL, U-Boot and DTB over JTAG
    linux      - stage the TFTP boot commands
    script     - build the U-Boot boot script
    commands   - print the U-Boot TFTP commands
    minicom    - open the serial console
    tftp       - install staged files into the TFTP server root
    sdcard     - write the WIC image to SDCARD_DEV
EOF
}

error()
{
    echo "$*" >&2
    exit 2
}

need_file()
{
    [ -f "$1" ] || error "File not found: $1 (run build.sh <project> <board> build first)"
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
        error "WIC image not found; run build.sh <project> <board> sdcard first"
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
    local route

    echo "Bitstream: ${BIT_FILE}"
    echo "SDT:       ${SDT_DIR}"
    echo "FSBL:      ${FSBL_ELF}"
    echo "U-Boot:    ${UBOOT_ELF}"
    echo "DTB:       ${DTB_FILE} (U-Boot @ ${UBOOT_DTB_ADDR}, Linux @ ${DTB_ADDR})"
    echo "TFTP:      ${TFTP_DIR}"
    echo "Boot scr:  ${BOOT_SCR} (preload @ ${SCR_ADDR})"
    echo "SD card:   ${SDCARD_DIR}"
    if [ "${NO_SERIAL:-1}" = 1 ]; then
        echo "Mode:      JTAG only (serial console disabled)"
    else
        echo "Serial:    ${SERIAL_DEV} @ ${BAUDRATE}"
    fi
    if command -v ip >/dev/null 2>&1; then
        if ip -o -4 addr show | grep -Fq "inet ${SERVER_IP}/"; then
            echo "Server IP: ${SERVER_IP} (local)"
        else
            echo "Server IP: ${SERVER_IP} (WARNING: not assigned to this host)"
        fi
        route="$(ip route get "$BOARD_IP" 2>/dev/null | head -n1)"
        [ -n "$route" ] && echo "Route:     ${route}"
    fi
    echo
    echo "Set the board boot-mode switches/jumpers to JTAG before powering it on."
    if [ "${NO_SERIAL:-1}" = 1 ]; then
        echo "No USB UART needed: U-Boot auto-runs the preloaded TFTP boot script."
    else
        echo "Connect a USB UART cable and use 115200 8N1 with no flow control."
    fi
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
if {[catch {targets -set -nocase -filter {name =~ "APU*"}}]} {
    if {[catch {targets -set -nocase -filter {name =~ "arm*#0"}}]} {
        puts stderr "ERROR: no APU/ARM target found."
        puts stderr "Set the board boot mode to JTAG and power-cycle it, then retry."
        puts stderr "Available targets:"
        targets
        disconnect
        exit 1
    }
}
if {[file exists {$ps7_init}]} {
    source {$ps7_init}
    ps7_init
    if {[info procs ps7_post_config] ne ""} {
        ps7_post_config
    }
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
    local tmpdir tcl_script script_load

    need_file "$FSBL_ELF"
    need_file "$UBOOT_ELF"
    need_file "$DTB_FILE"
    need_tool "$XSCT"

    tmpdir="$(mktemp -d)"
    tcl_script="${tmpdir}/load_firmware.tcl"
    if [ "${NO_SERIAL:-1}" = 1 ]; then
        cmd_script
        need_file "$BOOT_SCR"
        script_load="dow -data {$BOOT_SCR} ${SCR_ADDR}"
    else
        dd if=/dev/zero of="${tmpdir}/zero.bin" bs=4 count=1 2>/dev/null
        script_load="dow -data {${tmpdir}/zero.bin} ${SCR_ADDR}"
    fi
    cat > "$tcl_script" << EOF
connect
targets -set -nocase -filter {name =~ "arm*#0"}
catch {stop}
dow {$FSBL_ELF}
con
after 3000
stop
dow {$UBOOT_ELF}
dow -data {$DTB_FILE} ${UBOOT_DTB_ADDR}
${script_load}
con
disconnect
exit
EOF
    "$XSCT" -eval "source {$tcl_script}"
    rm -rf "$tmpdir"
    wait_boot
}

wait_boot()
{
    if [ "${NO_WAIT:-0}" = 1 ] || [ "${NO_SERIAL:-1}" = 1 ]; then
        return 0
    fi
    if [ ! -e "$SERIAL_DEV" ]; then
        echo "Serial device ${SERIAL_DEV} not found; not waiting for U-Boot" >&2
        return 0
    fi
    if ! command -v expect >/dev/null 2>&1 || ! command -v socat >/dev/null 2>&1; then
        echo "expect/socat not found; not waiting for U-Boot" >&2
        return 0
    fi

    export SERIAL_DEV BOOT_TIMEOUT
    expect -c '
set timeout 5
spawn socat - $env(SERIAL_DEV),raw,echo=0
send -- "\r"
set deadline [expr {[clock seconds] + $env(BOOT_TIMEOUT)}]
while {1} {
    expect {
        -re {>\s*$} { puts "\nU-Boot prompt ready"; break }
        -re {login:|Welcome to} { puts "\nLinux boot detected"; break }
        timeout {
            if {[clock seconds] >= $deadline} {
                puts stderr "\nTimed out waiting for U-Boot prompt or Linux"
                exit 1
            }
            send -- "\003"
        }
        eof { exit 1 }
    }
}
'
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
        echo "setenv bootargs ${BOOTARGS}"
        echo "bootm ${KERNEL_ADDR} ${RAMDISK_ADDR} ${DTB_ADDR}"
    } > "$cmdfile"

    cat "$cmdfile"
}

cmd_script()
{
    local cmdfile="${TFTP_DIR}/uboot-tftp.cmd"

    need_tool mkimage
    mkdir -p "$TFTP_DIR"
    cmd_commands >/dev/null
    mkimage -A arm -O linux -T script -C none -n "AX7020B TFTP boot" \
        -d "$cmdfile" "$BOOT_SCR" >/dev/null
    echo "U-Boot script: ${BOOT_SCR}"
}

cmd_linux()
{
    local cmdfile="${TFTP_DIR}/uboot-tftp.cmd"

    cmd_commands >/dev/null

    if [ "${NO_SERIAL:-1}" = 1 ]; then
        cmd_firmware
        return 0
    fi

    if [ ! -e "$SERIAL_DEV" ]; then
        echo "Serial device ${SERIAL_DEV} not found; load Linux manually with: ${cmdfile}"
        return 0
    fi

    need_tool expect
    need_tool socat

    export SERIAL_DEV BAUDRATE BOOT_TIMEOUT UBOOT_CMD_FILE="$cmdfile"
    echo "U-Boot commands staged in ${cmdfile}; run them on ${SERIAL_DEV} @ ${BAUDRATE}"
}

cmd_minicom()
{
    need_tool minicom
    [ -e "$SERIAL_DEV" ] || error "Serial device ${SERIAL_DEV} not found"
    mkdir -p "$(dirname "$MINICOM_LOG")"
    echo "Opening ${SERIAL_DEV} @ ${BAUDRATE}, logging to ${MINICOM_LOG}"
    echo "Exit minicom with Ctrl-A then X."
    minicom -o -8 -D "$SERIAL_DEV" -b "$BAUDRATE" \
        -C "$MINICOM_LOG" --capturefile-buffer-mode=L
}

cmd_tftp()
{
    local dest sudo_cmd

    [ -d "$TFTP_DIR" ] || error "TFTP staging directory not found: ${TFTP_DIR} (run build.sh <project> <board> stage first)"
    [ -n "$(ls -A "$TFTP_DIR" 2>/dev/null)" ] || error "No staged TFTP files in ${TFTP_DIR} (run build.sh <project> <board> stage first)"

    dest="${SERVER_TFTP_ROOT%/}/${TFTPDIR#/}"

    sudo_cmd=""
    if [ "$(id -u)" -ne 0 ]; then
        if [ -d "$dest" ]; then
            [ -w "$dest" ] || sudo_cmd="sudo"
        else
            [ -w "$(dirname "$dest")" ] || sudo_cmd="sudo"
        fi
    fi

    echo "Installing TFTP files into ${dest}"
    $sudo_cmd mkdir -p "$dest"
    $sudo_cmd cp -a "${TFTP_DIR}/." "$dest/"
    $sudo_cmd chmod -R a+rX "$dest"
    echo "TFTP files:  ${dest}"
    echo "U-Boot path: ${TFTPDIR}"
}

if [ -z "$PROJECTNAME" ] || [ -z "$BOARDNAME" ] || [ "${#COMMANDS[@]}" -eq 0 ]; then
    usage
    exit 2
fi

for command in "${COMMANDS[@]}"; do
    case "$command" in
        check) cmd_check ;;
        bitstream) cmd_bitstream ;;
        pins) cmd_pins ;;
        firmware) cmd_firmware ;;
        linux) cmd_linux ;;
        script) cmd_script ;;
        commands) cmd_commands ;;
        minicom) cmd_minicom ;;
        tftp) cmd_tftp ;;
        sdcard) cmd_sdcard ;;
        -h|--help|help) usage ;;
        *)
            echo "Unknown command: $command" >&2
            usage
            exit 2
            ;;
    esac
done
