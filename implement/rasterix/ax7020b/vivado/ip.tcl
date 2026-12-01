set scripts_vivado_version 2024.1
set current_vivado_version [version -short]
if {[string first $scripts_vivado_version $current_vivado_version] == -1} {
  error "This script requires Vivado $scripts_vivado_version, found $current_vivado_version"
}

set BOARD_DIR [file dirname [file dirname [file normalize [info script]]]]
set BOARD [file tail $BOARD_DIR]
set VIVADO_DIR ${BOARD_DIR}/vivado
set RASTERIX_RTL [file normalize ${BOARD_DIR}/../../../cores/rasterix/rtl]
cd $BOARD_DIR

set PROJ_NAME rasterix
set BD_NAME design_1
set TOP_NAME design_1_wrapper
set PART_NAME xc7z020clg400-2
set BD_DIR ./${PROJ_NAME}.srcs/sources_1/bd/${BD_NAME}
set PS_CONFIG ${VIVADO_DIR}/ps_config.tcl

create_project -force -verbose -part $PART_NAME ${PROJ_NAME}
set_property target_language Verilog [current_project]
set_property default_lib xil_defaultlib [current_project]
set_property XPM_LIBRARIES {XPM_CDC XPM_MEMORY} [current_project]
set_property source_mgmt_mode All [current_project]
set_property ip_cache_permissions disable [current_project]

create_bd_design $BD_NAME
set processing_system7_0 [create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:processing_system7:5.5 \
  processing_system7_0
]
source $PS_CONFIG
set_ps_config processing_system7_0 50000000

set PL_CONFIG ${VIVADO_DIR}/pl_config.tcl
source $PL_CONFIG

validate_bd_design
save_bd_design
set bd_file [file normalize ${BD_DIR}/${BD_NAME}.bd]
make_wrapper -import -files [get_files $bd_file] -top
set_property synth_checkpoint_mode None [get_files $bd_file]
generate_target -force all [get_files $bd_file]
puts "AX7020B block design generated"
