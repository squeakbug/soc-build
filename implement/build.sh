#!/usr/bin/env bash

set -euo pipefail

# https://github.com/Xilinx/meta-xilinx/blob/master/README.building.md
# https://docs.amd.com/r/2024.1-English/ug1647-porting-embeddedsw-components/Introduction

SCRIPTNAME=$(basename "$0")
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PROJECTNAME=${1:-}
BOARDNAME=${2:-}
shift 2 2>/dev/null || true
COMMANDS=("$@")

BOARD_DIR="${SCRIPT_DIR}/${PROJECTNAME}/${BOARDNAME}"
BOARD_NAME="${BOARD_NAME:-${BOARDNAME}}"
MACHINE="${MACHINE:-${BOARD_NAME}-zynq7}"
IMAGE="${IMAGE:-core-image-minimal}"
SYNTH="${SYNTH:-$([ "$(id -u)" -eq 0 ] && echo /opt/synth || echo "${HOME}/synth")}"
export SYNTH
YOCTO_DIR="${YOCTO_DIR:-${SYNTH}/yocto-xilinx}"
BUILD_DIR="${BUILD_DIR:-${YOCTO_DIR}/build}"
SDT_OUT_DIR="${SDT_OUT_DIR:-${BOARD_DIR}/sdt}"
GEN_OUT_DIR="${GEN_OUT_DIR:-${BOARD_DIR}/build/gen-machine-conf}"
LAYER_DIR="${LAYER_DIR:-${BOARD_DIR}/meta-${PROJECTNAME}}"
XSA_FILE="${XSA_FILE:-${BOARD_DIR}/${BOARD_NAME}.xsa}"
BIT_FILE="${BIT_FILE:-${BOARD_DIR}/${BOARD_NAME}.bit}"
XSCT="${XSCT:-xsct}"
VIVADO="${VIVADO:-vivado}"
EDF_INIT="${EDF_INIT:-${YOCTO_DIR}/edf-init-build-env}"
GEN_MACHINE_CONF="${GEN_MACHINE_CONF:-${YOCTO_DIR}/sources/meta-xilinx/meta-xilinx-core/gen-machine-conf/gen-machine-conf}"

usage()
{
    cat << EOF
Usage:
    $SCRIPTNAME <project-name> <board-name> [<command> ...]

Commands:
    ip           - generate IP integrator block design
    synth        - synthesize the design
    implement    - implement the design
    bitgen       - generate bitstream

    sdt          - generate System Device Tree from ${BOARDNAME}.xsa
    conf         - generate ${MACHINE} config into meta-\${PROJECTNAME} and configure Yocto
    build        - bitbake fsbl, u-boot, device-tree and ${IMAGE}
    stage        - copy deploy images into tftpboot and firmware
    clean        - remove generated files
EOF
}

error()
{
    echo "$*" >&2
    exit 2
}

need_file()
{
    [ -f "$1" ] || error "File not found: $1"
}

need_dir()
{
    [ -d "$1" ] || error "Directory not found: $1"
}

yocto_run()
{
    (
        set +u
        . "$EDF_INIT" "$BUILD_DIR"
        "$@"
    )
}

run_vivado()
{
    cd "$BOARD_DIR"
    "$VIVADO" -mode batch -source "vivado/${COMMAND}.tcl"
}

cmd_check()
{
    need_file "$XSA_FILE"
    need_file "$EDF_INIT"
    need_file "$GEN_MACHINE_CONF"
    need_dir "$YOCTO_DIR/sources"
    echo "XSA:   $XSA_FILE"
    echo "Yocto: $YOCTO_DIR"
    echo "Layer: $LAYER_DIR"
}

cmd_sdt()
{
    need_file "$XSA_FILE"
    rm -rf "$SDT_OUT_DIR"
    cd "$BOARD_DIR"
    "$XSCT" vivado/sdtgen.tcl
}

cmd_conf()
{
    mkdir -p "$LAYER_DIR/conf" "$GEN_OUT_DIR"
    yocto_run env KCONFIG_OVERWRITECONFIG=1 "$GEN_MACHINE_CONF" parse-sdt \
        --hw-description "$SDT_OUT_DIR" \
        --output "$GEN_OUT_DIR" \
        -c "$LAYER_DIR/conf" \
        -l "$BUILD_DIR/conf/local.conf" \
        --machine-name "$MACHINE" \
        -g full --force
    if ! grep -q "$LAYER_DIR" "$BUILD_DIR/conf/bblayers.conf"; then
        yocto_run bitbake-layers add-layer "$LAYER_DIR"
    fi
}

cmd_build()
{
    yocto_run bitbake xilinx-bootbin fsbl u-boot-xlnx device-tree "$IMAGE"
}

cmd_stage()
{
    local deploy="${BUILD_DIR}/tmp/deploy/images/${MACHINE}"
    need_dir "$deploy"
    need_file "$BIT_FILE"

    mkdir -p "${BOARD_DIR}/image"
    cp -aL $deploy/. "$BIT_FILE" "${BOARD_DIR}/image/"
}

cmd_clean()
{
    rm -rf "$SDT_OUT_DIR" "$GEN_OUT_DIR" "$TFTP_DIR" "$FIRMWARE_DIR" "$SDCARD_DIR" .Xil
}

if [ -z "$PROJECTNAME" ] || [ -z "$BOARDNAME" ] || [ "${#COMMANDS[@]}" -eq 0 ]; then
    usage
    exit 2
fi

COMMAND=""
for COMMAND in "${COMMANDS[@]}"; do
    case "$COMMAND" in
        ip|synth|implement|bitgen) run_vivado ;;
        sdt|sdtgen) cmd_sdt ;;
        conf|config) cmd_conf ;;
        build) cmd_build ;;
        stage) cmd_stage ;;
        check) cmd_check ;;
        clean) cmd_clean ;;
        -h|--help|help) usage ;;
        *)
            echo "Unknown command: $COMMAND" >&2
            usage
            exit 2
            ;;
    esac
done
