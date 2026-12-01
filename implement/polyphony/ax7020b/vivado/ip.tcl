set scripts_vivado_version 2024.1
set current_vivado_version [version -short]
if {[string first $scripts_vivado_version $current_vivado_version] == -1} {
  error "This script requires Vivado $scripts_vivado_version, found $current_vivado_version"
}

set BOARD_DIR [file dirname [file dirname [file normalize [info script]]]]
set VIVADO_DIR ${BOARD_DIR}/vivado
cd $BOARD_DIR

set PROJ_NAME polyphony
set BD_NAME ax_base
set PART_NAME xc7z020clg400-2
set BD_DIR ./${PROJ_NAME}.srcs/sources_1/bd/${BD_NAME}
set PS_CONFIG ${VIVADO_DIR}/ps_config.tcl

create_project -force -verbose -part $PART_NAME ${PROJ_NAME}
set_property target_language Verilog [current_project]
set_property XPM_LIBRARIES {XPM_CDC XPM_MEMORY} [current_project]
set_property ip_cache_permissions disable [current_project]
set_property XPM_LIBRARIES {XPM_CDC XPM_MEMORY} [current_project]
set_property default_lib xil_defaultlib [current_project]
set_property ip_cache_permissions disable [current_project]
set_property vhdl_version vhdl_2k [current_fileset]

create_bd_design $BD_NAME

set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0]
source $PS_CONFIG
set_ps_config processing_system7_0 50000000

set ALINX_IP_REPOS [list \
  [file normalize ${BOARD_DIR}/rtl/ip/ov5640_ip] \
  [file normalize ${BOARD_DIR}/rtl/ip/i2c_extender] \
  [file normalize ${BOARD_DIR}/rtl/ip/axi_i2s_adi] \
  [file normalize ${BOARD_DIR}/../../../cores/vivado-library/ip/axi_dynclk] \
  [file normalize ${BOARD_DIR}/../../../cores/vivado-library/ip/rgb2dvi] \
]
set VIVADO_IF_REPOS [list \
  [file normalize ${BOARD_DIR}/../../../cores/vivado-library/if/tmds_v1_0] \
]
set ip_repo_paths [get_property ip_repo_paths [current_project]]
set ip_repo_paths_updated 0
foreach repo $ALINX_IP_REPOS {
  if {[lsearch -exact $ip_repo_paths $repo] < 0} {
    lappend ip_repo_paths $repo
    set ip_repo_paths_updated 1
  }
}
foreach repo $VIVADO_IF_REPOS {
  if {[lsearch -exact $ip_repo_paths $repo] < 0} {
    lappend ip_repo_paths $repo
    set ip_repo_paths_updated 1
  }
}
if {$ip_repo_paths_updated} {
  set_property ip_repo_paths $ip_repo_paths [current_project]
  update_ip_catalog -rebuild
}

set PL_CONFIG ${VIVADO_DIR}/pl_config.tcl
source $PL_CONFIG

validate_bd_design
save_bd_design
set bd_file [file normalize ${BD_DIR}/${BD_NAME}.bd]
make_wrapper -import -files [get_files $bd_file] -top
set_property synth_checkpoint_mode None [get_files $bd_file]
generate_target -force all [get_files $bd_file]
puts "AX7020B block design generated"