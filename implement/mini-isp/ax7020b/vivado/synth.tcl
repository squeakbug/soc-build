set scripts_vivado_version 2024.1
set current_vivado_version [version -short]
if {[string first $scripts_vivado_version $current_vivado_version] == -1} {
  error "This script requires Vivado $scripts_vivado_version, found $current_vivado_version"
}

set BOARD_DIR [file dirname [file dirname [file normalize [info script]]]]
set BOARD [file tail $BOARD_DIR]
set VIVADO_DIR ${BOARD_DIR}/vivado
cd $BOARD_DIR

set PROJ_NAME mini_isp
set BD_NAME design_1
set TOP_NAME design_1_wrapper
set PART_NAME xc7z020clg400-2
set PROJ_FILE ${PROJ_NAME}.xpr
set BD_DIR ./${PROJ_NAME}.srcs/sources_1/bd/${BD_NAME}
set XDC ${VIVADO_DIR}/constraints/${BOARD}.xdc

if {![file exists $PROJ_FILE]} {
  error "Vivado project not found: $PROJ_FILE"
}

open_project $PROJ_FILE
set bd_file [file normalize ${BD_DIR}/${BD_NAME}.bd]
set_property synth_checkpoint_mode None [get_files $bd_file]
generate_target -force all [get_files $bd_file]

read_xdc $XDC

synth_design -top $TOP_NAME -part $PART_NAME
report_timing_summary -file ${PROJ_NAME}_timing_synth.rpt
report_utilization -file ${PROJ_NAME}_utilization_synth.rpt
write_checkpoint -force -noxdef ${PROJ_NAME}.dcp
