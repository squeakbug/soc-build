set scripts_vivado_version 2024.1
set current_vivado_version [version -short]
if {[string first $scripts_vivado_version $current_vivado_version] == -1} {
  error "This script requires Vivado $scripts_vivado_version, found $current_vivado_version"
}

set_msg_config -id {HDL 9-1061} -limit 100000
set_msg_config -id {HDL 9-1654} -limit 100000

set BOARD_DIR [file dirname [file dirname [file normalize [info script]]]]
cd $BOARD_DIR

set PROJ_NAME rasterix

open_checkpoint ${PROJ_NAME}_routed.dcp
write_bitstream -verbose -force -bin_file ${PROJ_NAME}.bit
write_cfgmem -force -format bin -interface smapx32 -disablebitswap -loadbit "up 0 ${PROJ_NAME}.bit" ${PROJ_NAME}.bin
write_hw_platform -fixed -force -include_bit -file ${PROJ_NAME}.xsa
