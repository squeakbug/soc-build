set scripts_vivado_version 2024.1
set current_vivado_version [version -short]
if {[string first $scripts_vivado_version $current_vivado_version] == -1} {
  error "This script requires Vivado $scripts_vivado_version, found $current_vivado_version"
}

set_msg_config -id {HDL 9-1061} -limit 100000
set_msg_config -id {HDL 9-1654} -limit 100000

set BOARD_DIR [file dirname [file dirname [file normalize [info script]]]]
cd $BOARD_DIR

set TOP_NAME ax7020b

open_checkpoint ${TOP_NAME}_routed.dcp
write_bitstream -verbose -force ${TOP_NAME}.bit
write_hw_platform -fixed -force -include_bit -file ${TOP_NAME}.xsa
