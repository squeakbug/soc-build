set scripts_vivado_version 2024.1
set current_vivado_version [version -short]
if {[string first $scripts_vivado_version $current_vivado_version] == -1} {
  error "This script requires Vivado $scripts_vivado_version, found $current_vivado_version"
}

set BOARD_DIR [file dirname [file dirname [file normalize [info script]]]]
set BOARD [file tail $BOARD_DIR]
set VIVADO_DIR ${BOARD_DIR}/vivado
cd $BOARD_DIR

set PROJ_NAME rasterix
set TOP_NAME design_1_wrapper
set PART_NAME xc7z020clg400-2
set XDC ${VIVADO_DIR}/constraints/${BOARD}.xdc

create_project -in_memory -part $PART_NAME
set_property design_mode GateLvl [current_fileset]
set_property parent.project_path ./${PROJ_NAME}.xpr [current_project]
set_property XPM_LIBRARIES {XPM_CDC XPM_MEMORY} [current_project]
add_files -quiet ${PROJ_NAME}.dcp
read_xdc $XDC
write_hwdef -force -file ${PROJ_NAME}.hwdef
link_design -top $TOP_NAME -part $PART_NAME

opt_design
write_checkpoint -force ${PROJ_NAME}_opt.dcp
report_drc -file ${PROJ_NAME}_drc_opted.rpt

place_design
write_checkpoint -force ${PROJ_NAME}_placed.dcp
report_io -file ${PROJ_NAME}_io_placed.rpt
report_utilization \
  -file ${PROJ_NAME}_utilization_placed.rpt \
  -pb ${PROJ_NAME}_utilization_placed.pb
report_control_sets -verbose -file ${PROJ_NAME}_control_sets_placed.rpt

phys_opt_design
write_checkpoint -force ${PROJ_NAME}_physopt.dcp

route_design
phys_opt_design
write_checkpoint -force ${PROJ_NAME}_routed.dcp
report_drc \
  -file ${PROJ_NAME}_drc_routed.rpt \
  -pb ${PROJ_NAME}_drc_routed.pb
report_timing_summary \
  -warn_on_violation \
  -max_paths 10 \
  -file ${PROJ_NAME}_timing_summary_routed.rpt \
  -rpx ${PROJ_NAME}_timing_summary_routed.rpx
report_power \
  -file ${PROJ_NAME}_power_routed.rpt \
  -pb ${PROJ_NAME}_power_summary_routed.pb
report_route_status \
  -file ${PROJ_NAME}_route_status.rpt \
  -pb ${PROJ_NAME}_route_status.pb
report_clock_utilization \
  -file ${PROJ_NAME}_clock_utilization_routed.rpt
