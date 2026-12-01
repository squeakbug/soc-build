set synth $::env(SYNTH)
set TOP_NAME ax7020b

source $synth/system-device-tree-xlnx/device_tree/data/device_tree.tcl
set_dt_param -xsa $TOP_NAME.xsa -dir sdt
generate_sdt