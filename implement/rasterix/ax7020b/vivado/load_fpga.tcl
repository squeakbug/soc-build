set BOARD_DIR [file dirname [file dirname [file normalize [info script]]]]
cd $BOARD_DIR

set BIT_NAME rasterix
open_hw_manager
connect_hw_server
open_hw_target

set devices [get_hw_devices]
if {[llength $devices] == 0} {
  error "No FPGA device found"
}
set target [lindex $devices 0]
foreach device $devices {
  if {[string first "xc7z020" [get_property NAME $device]] >= 0} {
    set target $device
    break
  }
}

set_property PROGRAM.FILE ${BIT_NAME}.bit $target
current_hw_device $target
refresh_hw_device $target
program_hw_devices -verbose $target

close_hw_target
disconnect_hw_server
close_hw_manager
