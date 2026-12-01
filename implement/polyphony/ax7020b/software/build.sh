#!/usr/bin/env bash

set -euo pipefail

# https://github.com/Xilinx/meta-xilinx/blob/master/README.building.md
# https://docs.amd.com/r/2024.1-English/ug1647-porting-embeddedsw-components/Introduction

SCRIPTNAME=$0
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOARD_DIR="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$(dirname "$(dirname "$BOARD_DIR")")")"

BOARD_NAME="${BOARD_NAME:-ax7020b}"
MACHINE="${MACHINE:-ax7020b-zynq7}"
IMAGE="${IMAGE:-core-image-minimal}"
SYNTH="${SYNTH:-$([ "$(id -u)" -eq 0 ] && echo /opt/synth || echo "${HOME}/synth")}"
YOCTO_DIR="${YOCTO_DIR:-${SYNTH}/yocto-xilinx}"
BUILD_DIR="${BUILD_DIR:-${YOCTO_DIR}/build}"
TFTP_DIR="${TFTP_DIR:-${SCRIPT_DIR}/tftpboot}"
FIRMWARE_DIR="${FIRMWARE_DIR:-${SCRIPT_DIR}/firmware}"
SDCARD_DIR="${SDCARD_DIR:-${SCRIPT_DIR}/sdcard}"
SDT_OUT_DIR="${SDT_OUT_DIR:-${SCRIPT_DIR}/sdt}"
LAYER_NAME="meta-polyphony-${BOARD_NAME}"
LAYER_DIR="${YOCTO_DIR}/sources/${LAYER_NAME}"
XSA_FILE="${XSA_FILE:-${BOARD_DIR}/${BOARD_NAME}.xsa}"
BIT_FILE="${BIT_FILE:-${BOARD_DIR}/${BOARD_NAME}.bit}"
XSCT="${XSCT:-xsct}"
GEN_MACHINE_CONF="${GEN_MACHINE_CONF:-${YOCTO_DIR}/sources/meta-xilinx/meta-xilinx-core/gen-machine-conf/gen-machine-conf}"

usage()
{
    cat << EOF
Usage:
    $SCRIPTNAME check
    $SCRIPTNAME sdt
    $SCRIPTNAME config
    $SCRIPTNAME build
    $SCRIPTNAME sdcard
    $SCRIPTNAME stage
    $SCRIPTNAME all
    $SCRIPTNAME clean

Commands:
    check    Verify XSA, Yocto checkout and SDTGen sources
    sdt      Generate System Device Tree from ${BOARD_NAME}.xsa
    config   Create the ${MACHINE} machine config and configure the Yocto build
    build    Bitbake fsbl, u-boot, device-tree and ${IMAGE}
    sdcard   Build a bootable SD card WIC image (includes boot.bin + rootfs)
    stage    Copy deploy images into ./tftpboot and ./firmware
    all      Run check, sdt, config, build and stage

Environment, that can be overridden:
    YOCTO_DIR     Yocto checkout (default: ${YOCTO_DIR}; install with ./build.sh install-tool yocto-xilinx)
    BUILD_DIR     Yocto build directory (default: ${BUILD_DIR})
    MACHINE       Yocto machine (default: ${MACHINE})
    IMAGE         Bitbake image (default: ${IMAGE})
    XSA_FILE      Hardware platform (default: ${XSA_FILE})
    BIT_FILE      Bitstream (default: ${BIT_FILE})
    CUSTOM_SDT_REPO  system-device-tree-xlnx checkout
    BOARD_DTS     Optional board dtsi name, e.g. zc702.dtsi
    GEN_MACHINE_CONF  gen-machine-conf executable
EOF
}

error()
{
    echo "$*" >&2
    exit 2
}

abspath()
{
    python3 -c 'import os,sys; print(os.path.abspath(sys.argv[1]))' "$1"
}

need_file()
{
    [ -f "$1" ] || error "File not found: $1"
}

need_dir()
{
    [ -d "$1" ] || error "Directory not found: $1"
}

find_sdt_repo()
{
    local candidate

    for candidate in "${CUSTOM_SDT_REPO:-}" \
                     "${SYNTH}/system-device-tree-xlnx" \
                     "${PROJECT_ROOT}/../system-device-tree-xlnx"; do
        if [ -n "$candidate" ] && [ -f "${candidate}/device_tree/data/device_tree.tcl" ]; then
            abspath "$candidate"
            return 0
        fi
    done

    error "system-device-tree-xlnx not found; run './build.sh install-tool sdtgen' from ${PROJECT_ROOT} or set CUSTOM_SDT_REPO"
}

yocto_init()
{
    local candidate

    for candidate in setupsdk edf-init-build-env; do
        if [ -f "${YOCTO_DIR}/${candidate}" ]; then
            echo "$candidate"
            return 0
        fi
    done

    error "Yocto setup script not found in ${YOCTO_DIR} (expected setupsdk or edf-init-build-env)"
}

yocto_run()
{
    local init_script

    need_dir "$YOCTO_DIR"
    init_script="$(yocto_init)"
    (
        cd "$YOCTO_DIR"
        set +u
        source "./${init_script}" "$BUILD_DIR" >/dev/null
        set -u
        "$@"
    )
}

cmd_check()
{
    need_file "$XSA_FILE"
    need_dir "$YOCTO_DIR"
    yocto_init >/dev/null
    find_sdt_repo >/dev/null
    command -v python3 >/dev/null || error "python3 not found in PATH"
    echo "XSA:     ${XSA_FILE}"
    echo "Yocto:   ${YOCTO_DIR} ($(yocto_init))"
    echo "SDTGen:  $(find_sdt_repo)"
}

cmd_sdt()
{
    local repo sdt_tmp tcl_script

    need_file "$XSA_FILE"
    repo="$(find_sdt_repo)"
    mkdir -p "$SDT_OUT_DIR"

    if command -v sdtgen >/dev/null 2>&1; then
        if [ -n "${BOARD_DTS:-}" ]; then
            CUSTOM_SDT_REPO="$repo" sdtgen -xsa "$XSA_FILE" -dir "$SDT_OUT_DIR" \
                -user_dts "$BOARD_DTS"
        else
            CUSTOM_SDT_REPO="$repo" sdtgen -xsa "$XSA_FILE" -dir "$SDT_OUT_DIR"
        fi
    else
        command -v "$XSCT" >/dev/null 2>&1 || error "sdtgen and ${XSCT} not found in PATH"
        sdt_tmp="$(mktemp -d)"
        tcl_script="${sdt_tmp}/generate_sdt.tcl"
        {
            echo "set ::env(CUSTOM_SDT_REPO) {$repo}"
            echo "source {$repo/device_tree/data/device_tree.tcl}"
            printf 'set_dt_param -xsa {%s} -dir {%s}' "$XSA_FILE" "$SDT_OUT_DIR"
            if [ -n "${BOARD_DTS:-}" ]; then
                printf ' -user_dts {%s}' "$BOARD_DTS"
            fi
            printf '\n'
            echo "generate_sdt"
            echo "exit"
        } > "$tcl_script"
        "$XSCT" -eval "source {$tcl_script}"
        rm -rf "$sdt_tmp"
    fi

    echo "SDT written to ${SDT_OUT_DIR}"
}

cmd_machine()
{
    local gen_tmp

    if [ ! -f "${SDT_OUT_DIR}/system-top.dts" ]; then
        cmd_sdt
    fi

    need_file "$GEN_MACHINE_CONF"
    mkdir -p "${LAYER_DIR}/conf"
    cp "${SCRIPT_DIR}/files/layer.conf" "${LAYER_DIR}/conf/layer.conf"

    gen_tmp="$(mktemp -d)"
    if ! yocto_run "$GEN_MACHINE_CONF" parse-sdt \
            --hw-description "$SDT_OUT_DIR" \
            -c "${gen_tmp}/conf" \
            -l "${gen_tmp}/local.conf" \
            --machine-name "$MACHINE" \
            -g full; then
        rm -rf "$gen_tmp"
        return 1
    fi

    rm -rf "${LAYER_DIR}/conf/machine" \
           "${LAYER_DIR}/conf/multiconfig" \
           "${LAYER_DIR}/conf/dts"
    cp -a "${gen_tmp}/conf/machine" "${gen_tmp}/conf/multiconfig" \
        "${gen_tmp}/conf/dts" "${LAYER_DIR}/conf/"
    rm -rf "$gen_tmp"

    if ! yocto_run bitbake-layers show-layers 2>/dev/null | grep -qF "$LAYER_DIR"; then
        yocto_run bitbake-layers add-layer "$LAYER_DIR"
    fi
    echo "Machine config: ${LAYER_DIR}/conf/machine/${MACHINE}.conf"
}

cmd_config()
{
    local local_conf="${BUILD_DIR}/conf/local.conf"

    cmd_machine
    [ -f "$local_conf" ] || error "local.conf not found: ${local_conf}"

    python3 "${SCRIPT_DIR}/configure_local_conf.py" \
        "$local_conf" "$MACHINE" "$IMAGE" "$XSA_FILE" "$BIT_FILE" "$YOCTO_DIR"
    echo "Configured ${local_conf}"
}

cmd_build()
{
    yocto_run bitbake bitstream xilinx-bootbin fsbl u-boot-xlnx device-tree "$IMAGE"
}

cmd_sdcard()
{
    need_file "$XSA_FILE"
    need_file "$BIT_FILE"
    cmd_config
    yocto_run bitbake "$IMAGE"
    cmd_stage
}

copy_first()
{
    local dest="$1"
    local src

    shift
    for src in "$@"; do
        if [ -e "$src" ]; then
            cp -L "$src" "$dest"
            echo "$(basename "$dest") <- ${src}"
            return 0
        fi
    done

    error "None of these files exist: $*"
}

cmd_stage()
{
    local deploy="${BUILD_DIR}/tmp/deploy/images/${MACHINE}"
    local bit_name
    bit_name="$(basename "$BIT_FILE")"

    need_dir "$deploy"
    need_file "$BIT_FILE"
    mkdir -p "$TFTP_DIR" "$FIRMWARE_DIR" "$SDCARD_DIR"

    copy_first "${TFTP_DIR}/uImage" \
        "${deploy}/uImage" "${deploy}/uImage-${MACHINE}" "${deploy}/uImage.bin"
    copy_first "${TFTP_DIR}/system.dtb" "${deploy}/system.dtb"
    copy_first "${TFTP_DIR}/rootfs.cpio.gz.u-boot" \
        "${deploy}/rootfs.cpio.gz.u-boot" \
        "${deploy}/${IMAGE}-${MACHINE}.cpio.gz.u-boot" \
        "${deploy}/${IMAGE}-${MACHINE}-"*.cpio.gz.u-boot

    if [ -f "${deploy}/boot.scr" ]; then
        cp -L "${deploy}/boot.scr" "${TFTP_DIR}/boot.scr"
    fi

    copy_first "${FIRMWARE_DIR}/zynq_fsbl.elf" \
        "${deploy}/zynq_fsbl.elf" "${deploy}/fsbl-${MACHINE}.elf" "${deploy}/fsbl.elf"
    copy_first "${FIRMWARE_DIR}/u-boot.elf" \
        "${deploy}/u-boot.elf" "${deploy}/u-boot-${MACHINE}.elf"
    cp -L "${FIRMWARE_DIR}/system.dtb" "${TFTP_DIR}/system.dtb"
    cp -L "$BIT_FILE" "${FIRMWARE_DIR}/${BOARD_NAME}.bit"

    copy_first "${SDCARD_DIR}/BOOT.BIN" \
        "${deploy}/boot.bin" "${deploy}/BOOT.BIN"
    if [ -f "${deploy}/boot.scr" ]; then
        cp -L "${deploy}/boot.scr" "${SDCARD_DIR}/boot.scr"
    fi
    cp -L "$BIT_FILE" "${SDCARD_DIR}/${bit_name}"
    copy_first "${SDCARD_DIR}/${IMAGE}-${MACHINE}.rootfs.wic" \
        "${deploy}/${IMAGE}-${MACHINE}.rootfs.wic" \
        "${deploy}/${IMAGE}-${MACHINE}.wic" \
        "${deploy}"/*.rootfs.wic

    local bmap
    for bmap in "${deploy}"/*.wic.bmap; do
        if [ -f "$bmap" ]; then
            cp -L "$bmap" "${SDCARD_DIR}/"
            break
        fi
    done

    echo "TFTP files:     ${TFTP_DIR}"
    echo "Firmware files: ${FIRMWARE_DIR}"
    echo "SD card files:  ${SDCARD_DIR}"
}

cmd_clean()
{
    rm -rf "$SDT_OUT_DIR" "$TFTP_DIR" "$FIRMWARE_DIR" "$SDCARD_DIR" .Xil
}

if [ "$#" -eq 0 ]; then
    usage
    exit 2
fi

for command in "$@"; do
    case "$command" in
        check) cmd_check ;;
        sdt) cmd_sdt ;;
        config) cmd_config ;;
        build) cmd_build ;;
        sdcard) cmd_sdcard ;;
        stage) cmd_stage ;;
        all)
            cmd_check
            cmd_sdt
            cmd_config
            cmd_build
            cmd_stage
            ;;
        clean) cmd_clean ;;
        -h|--help|help) usage ;;
        *)
            echo "Unknown command: $command" >&2
            usage
            exit 2
            ;;
    esac
done
