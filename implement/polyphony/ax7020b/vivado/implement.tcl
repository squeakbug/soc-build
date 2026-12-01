set scripts_vivado_version 2024.1
set current_vivado_version [version -short]
if {[string first $scripts_vivado_version $current_vivado_version] == -1} {
  error "This script requires Vivado $scripts_vivado_version, found $current_vivado_version"
}

set BOARD_DIR [file dirname [file dirname [file normalize [info script]]]]
set VIVADO_DIR ${BOARD_DIR}/vivado
cd $BOARD_DIR

set PROJ_NAME polyphony
set PROJ_DIR .
set TOP_NAME ax7020b
set BD_NAME ax_base
set PART_NAME xc7z020clg400-2

create_project -in_memory -part $PART_NAME
set_property design_mode GateLvl [current_fileset]
set_property parent.project_path ${PROJ_DIR}/${PROJ_NAME}.xpr [current_project]
set_property ip_output_repo ${PROJ_DIR}/${PROJ_NAME}.cache/ip [current_project]
set_property ip_cache_permissions {read write} [current_project]
set_property XPM_LIBRARIES {XPM_CDC XPM_MEMORY} [current_project]
add_files -quiet ${TOP_NAME}.dcp

foreach i [list system.xdc gpio.xdc hdmi.xdc] {
  read_xdc ${VIVADO_DIR}/constraints/$i
}
write_hwdef -force -file ${TOP_NAME}.hwdef
link_design -top ${TOP_NAME} -part $PART_NAME

opt_design
write_checkpoint -force ${TOP_NAME}_opt.dcp
report_drc -file ${TOP_NAME}_drc_opted.rpt

place_design
write_checkpoint -force ${TOP_NAME}_placed.dcp
report_io -file ${TOP_NAME}_io_placed.rpt
report_utilization \
  -file ${TOP_NAME}_utilization_placed.rpt \
  -pb ${TOP_NAME}_utilization_placed.pb
report_control_sets -verbose -file ${TOP_NAME}_control_sets_placed.rpt

phys_opt_design
write_checkpoint -force ${TOP_NAME}_physopt.dcp
report_timing_summary \
  -file ${TOP_NAME}_timing_summary_physopt.rpt

route_design
write_checkpoint -force ${TOP_NAME}_routed.dcp
write_verilog -force ${TOP_NAME}_netlist_routed.v
report_drc \
  -file ${TOP_NAME}_drc_routed.rpt \
  -pb ${TOP_NAME}_drc_routed.pb
report_timing \
  -warn_on_violation \
  -max_paths 100 \
  -path_type summary \
  -file ${TOP_NAME}_timing_routed.rpt
report_timing_summary \
  -warn_on_violation \
  -max_paths 100 \
  -file ${TOP_NAME}_timing_summary_routed.rpt \
  -rpx ${TOP_NAME}_timing_summary_routed.rpx
report_power \
  -file ${TOP_NAME}_power_routed.rpt \
  -pb ${TOP_NAME}_power_summary_routed.pb
report_route_status \
  -file ${TOP_NAME}_route_status.rpt \
  -pb ${TOP_NAME}_route_status.pb
report_clock_utilization \
  -file ${TOP_NAME}_clock_utilization_routed.rpt
