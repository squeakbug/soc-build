set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

set_property PACKAGE_PIN U18 [get_ports CLK_50]
set_property IOSTANDARD LVCMOS33 [get_ports CLK_50]
create_clock -period 20.000 -name CLK_50 -waveform {0.000 10.000} [get_ports CLK_50]