#!/usr/bin/env bash

set -e

SCRIPTNAME=$0
PROJECTNAME=$1
BOARDNAME=$2
COMMAND=$3

usage()
{
    cat << EOF
Usage:
    $SCRIPTNAME <project-name> [<command> ...]

Commands:
    ip           - generate IP integrator block design
    synth        - synthesize the design
    implement    - implement the design
    bitgen       - generate bitstream

    build        - build software for the board

    clean        - remove generated files
EOF
}

clean_project()
{
    local board_dir="${PROJECTNAME}/${BOARDNAME}"
    local patterns="\
        .Xil \
        NA \
        logs \
        polyphony.cache \
        polyphony.gen \
        polyphony.hw \
        polyphony.ip_user_files \
        polyphony.srcs \
        polyphony.sim \
        "${BOARD}_timing_summary_routed.rpx" \
        Packages \
        *.xpr *.dcp *.pb *.rpt *.rpx *.rptx *.xml *.html *.txt *.bit *.hwdef *.mmi *.xsa *.log *.jou
    "
    cd "$board_dir"
    for pattern in $patterns; do
        rm -rf $pattern
    done
}

run_software()
{
    local work_dir="${PROJECTNAME}/${BOARDNAME}"
    local script="software/build.sh"

    cd "$work_dir"
    BOARD="$BOARD" "./${script}" "$@"
}

run_vivado()
{
    local work_dir="${PROJECTNAME}/${BOARDNAME}"
    local script="vivado/${COMMAND}.tcl"

    cd "$work_dir"
    vivado -mode batch -source "$script"
}

case $COMMAND in
    clean)
        clean_project "$BOARD_DIR"
        ;;
    ip|synth|implement|bitgen)
        run_vivado
        ;;
    build)
        [ "$#" -ne 0 ] || set -- all
        run_software "build.sh" "$@"
        ;;
    load)
        [ "$#" -ne 0 ] || set -- all
        run_software boot.sh "$@"
        ;;
    sdcard)
        run_software build.sh sdcard
        ;;
    flash)
        run_software boot.sh sdcard
        ;;
    clean-software)
        clean_project
        ;;
    *)
        usage
        ;;
esac
