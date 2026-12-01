# === cells & ports ===

## interfaces
set M_AXI [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 M_AXI ]
set_property -dict [ list \
  CONFIG.ADDR_WIDTH {32} \
  CONFIG.DATA_WIDTH {32} \
  CONFIG.HAS_REGION {0} \
  CONFIG.NUM_READ_OUTSTANDING {8} \
  CONFIG.NUM_WRITE_OUTSTANDING {8} \
  CONFIG.PROTOCOL {AXI3} \
] $M_AXI
set S_AXI [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S_AXI ]
set_property -dict [ list \
  CONFIG.ADDR_WIDTH {32} \
  CONFIG.ARUSER_WIDTH {5} \
  CONFIG.AWUSER_WIDTH {5} \
  CONFIG.BUSER_WIDTH {0} \
  CONFIG.DATA_WIDTH {64} \
  CONFIG.HAS_BRESP {1} \
  CONFIG.HAS_BURST {1} \
  CONFIG.HAS_CACHE {1} \
  CONFIG.HAS_LOCK {1} \
  CONFIG.HAS_PROT {1} \
  CONFIG.HAS_QOS {1} \
  CONFIG.HAS_REGION {1} \
  CONFIG.HAS_RRESP {1} \
  CONFIG.HAS_WSTRB {1} \
  CONFIG.ID_WIDTH {0} \
  CONFIG.MAX_BURST_LENGTH {256} \
  CONFIG.NUM_READ_OUTSTANDING {2} \
  CONFIG.NUM_READ_THREADS {1} \
  CONFIG.NUM_WRITE_OUTSTANDING {2} \
  CONFIG.NUM_WRITE_THREADS {1} \
  CONFIG.PROTOCOL {AXI4} \
  CONFIG.READ_WRITE_MODE {READ_WRITE} \
  CONFIG.RUSER_BITS_PER_BYTE {0} \
  CONFIG.RUSER_WIDTH {0} \
  CONFIG.SUPPORTS_NARROW_BURST {1} \
  CONFIG.WUSER_BITS_PER_BYTE {0} \
  CONFIG.WUSER_WIDTH {0} \
] $S_AXI

## processing system
set FCLK_CLK0 [ create_bd_port -dir O -type clk FCLK_CLK0 ]
set_property -dict [ list \
  CONFIG.ASSOCIATED_BUSIF {S_AXI:M_AXI} \
] $FCLK_CLK0

set rst_ps7_50M [ create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:proc_sys_reset:5.0 \
  rst_ps7_50M \
]

set DDR [ create_bd_intf_port \
  -mode Master \
  -vlnv xilinx.com:interface:ddrx_rtl:1.0 \
  DDR
]
set FIXED_IO [ create_bd_intf_port \
  -mode Master \
  -vlnv xilinx.com:display_processing_system7:fixedio_rtl:1.0 \
  FIXED_IO
]

## HDMI ouput
set hdmi_ddc [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:iic_rtl:1.0 hdmi_ddc ]

## polyphony
set FCLK_RESET0_N [ create_bd_port -dir O -type rst FCLK_RESET0_N ]

set IRQ_F2P [ create_bd_port -dir I -from 0 -to 0 -type intr IRQ_F2P ]
set_property -dict [ list \
  CONFIG.PortWidth {1} \
] $IRQ_F2P

set axi_protocol_convert_0 [ create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:axi_protocol_converter:2.1 \
  axi_protocol_convert_0 \
]
set_property -dict [ list \
  CONFIG.DATA_WIDTH {64} \
  CONFIG.ID_WIDTH {3} \
] $axi_protocol_convert_0

## sound
set wm8731_i2c [ create_bd_intf_port \
  -mode Master \
  -vlnv xilinx.com:interface:iic_rtl:1.0 \
  wm8731_i2c
]

set wm8731_dacdat [ create_bd_port -dir O -from 0 -to 0 wm8731_dacdat ]
set wm8731_adcdat [ create_bd_port -dir I -from 0 -to 0 wm8731_adcdat ]
set wm8731_adclrc [ create_bd_port -dir O -from 0 -to 0 wm8731_adclrc ]
set wm8731_daclrc [ create_bd_port -dir O -from 0 -to 0 wm8731_daclrc ]
set wm8731_bclk [ create_bd_port -dir O -from 0 -to 0 wm8731_bclk ]

set axi_i2s_adi_0 [ create_bd_cell \
  -type ip \
  -vlnv analog.com:adi:axi_i2s_adi:1.0 \
  axi_i2s_adi_0
]
# s_axi is AXI-Lite; no AXI4 properties needed

set axi_dma_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0 ]
set_property -dict [list \
  CONFIG.c_include_mm2s {1} \
  CONFIG.c_include_sg {0} \
  CONFIG.c_sg_include_stscntrl_strm {0} \
  CONFIG.c_sg_length_width {23} \
  CONFIG.c_m_axi_mm2s_data_width {64} \
  CONFIG.c_m_axi_s2mm_data_width {64} \
  CONFIG.c_mm2s_burst_size {128} \
  CONFIG.c_s2mm_burst_size {128} \
] $axi_dma_0

## gpio
set btns_4bits [ create_bd_intf_port \
  -mode Master \
  -vlnv xilinx.com:interface:gpio_rtl:1.0 \
  btns_4bits \
]
set leds_4bits [ create_bd_intf_port \
  -mode Master \
  -vlnv xilinx.com:interface:gpio_rtl:1.0 \
  leds_4bits \
]

set axi_gpio_btn [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_btn ]
set_property -dict [ list \
  CONFIG.C_GPIO_WIDTH {4} \
  CONFIG.C_ALL_INPUTS {1} \
] $axi_gpio_btn

set axi_gpio_led [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_led ]
set_property -dict [ list \
  CONFIG.C_GPIO_WIDTH {4} \
  CONFIG.C_ALL_OUTPUTS {1} \
] $axi_gpio_led

set ps7_0_axi_periph [ create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:axi_interconnect:2.1 \
  ps7_0_axi_periph \
]
set_property -dict [list \
  CONFIG.NUM_MI {4} \
] $ps7_0_axi_periph


## interconnect for dma->hp
set axi_mem_intercon [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_mem_intercon ]
set_property -dict [list CONFIG.NUM_MI {1} CONFIG.NUM_SI {2}] $axi_mem_intercon

# === nets ===
## interfaces
connect_bd_intf_net -intf_net processing_system7_0_DDR \
  [get_bd_intf_pins processing_system7_0/DDR] \
  [get_bd_intf_ports DDR]
connect_bd_intf_net -intf_net processing_system7_0_FIXED_IO \
  [get_bd_intf_pins processing_system7_0/FIXED_IO] \
  [get_bd_intf_ports FIXED_IO]
### polyphony
connect_bd_intf_net -intf_net S_AXI_0_1 \
  [get_bd_intf_ports S_AXI] \
  [get_bd_intf_pins axi_protocol_convert_0/S_AXI]
connect_bd_intf_net -intf_net axi_protocol_convert_0_M_AXI \
  [get_bd_intf_pins axi_protocol_convert_0/M_AXI] \
  [get_bd_intf_pins processing_system7_0/S_AXI_ACP]
connect_bd_intf_net -intf_net processing_system7_0_M_AXI_GP0 \
  [get_bd_intf_ports M_AXI] \
  [get_bd_intf_pins processing_system7_0/M_AXI_GP0]
### peripheral (GPIO on GP1)
connect_bd_intf_net -intf_net processing_system7_0_M_AXI_GP1 \
  [get_bd_intf_pins processing_system7_0/M_AXI_GP1] \
  [get_bd_intf_pins ps7_0_axi_periph/S00_AXI]
connect_bd_intf_net -intf_net ps7_0_axi_periph_M00_AXI \
  [get_bd_intf_pins ps7_0_axi_periph/M00_AXI] \
  [get_bd_intf_pins axi_gpio_btn/S_AXI]
connect_bd_intf_net -intf_net ps7_0_axi_periph_M01_AXI \
  [get_bd_intf_pins ps7_0_axi_periph/M01_AXI] \
  [get_bd_intf_pins axi_gpio_led/S_AXI]
connect_bd_intf_net -intf_net axi_gpio_btn_GPIO \
  [get_bd_intf_pins axi_gpio_btn/GPIO] \
  [get_bd_intf_ports btns_4bits]
connect_bd_intf_net -intf_net axi_gpio_led_GPIO \
  [get_bd_intf_pins axi_gpio_led/GPIO] \
  [get_bd_intf_ports leds_4bits]

### sound
connect_bd_intf_net -intf_net processing_system7_0_IIC_1 [get_bd_intf_pins processing_system7_0/IIC_1] [get_bd_intf_ports wm8731_i2c]
connect_bd_intf_net -intf_net ps7_0_axi_periph_M02_AXI [get_bd_intf_pins ps7_0_axi_periph/M02_AXI] [get_bd_intf_pins axi_dma_0/S_AXI_LITE]
connect_bd_intf_net -intf_net ps7_0_axi_periph_M03_AXI [get_bd_intf_pins ps7_0_axi_periph/M03_AXI] [get_bd_intf_pins axi_i2s_adi_0/s_axi]
connect_bd_intf_net -intf_net axi_dma_0_M_AXIS_MM2S [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins axi_i2s_adi_0/s_axis]
connect_bd_intf_net -intf_net axi_i2s_adi_0_m_axis [get_bd_intf_pins axi_i2s_adi_0/m_axis] [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]
connect_bd_intf_net -intf_net axi_dma_0_M_AXI_MM2S [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins axi_mem_intercon/S00_AXI]
connect_bd_intf_net -intf_net axi_dma_0_M_AXI_S2MM [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins axi_mem_intercon/S01_AXI]
connect_bd_intf_net -intf_net axi_mem_intercon_M00_AXI [get_bd_intf_pins axi_mem_intercon/M00_AXI] [get_bd_intf_pins processing_system7_0/S_AXI_HP0]

## resets
connect_bd_net -net ps7_0_FCLK_RESET0_N \
  [get_bd_pins processing_system7_0/FCLK_RESET0_N] \
  [get_bd_ports FCLK_RESET0_N] \
  [get_bd_pins rst_ps7_50M/ext_reset_in]
connect_bd_net -net rst_ps7_50M_peripheral_aresetn \
  [get_bd_pins rst_ps7_50M/peripheral_aresetn] \
  [get_bd_pins axi_gpio_btn/s_axi_aresetn] \
  [get_bd_pins axi_gpio_led/s_axi_aresetn] \
  [get_bd_pins axi_protocol_convert_0/aresetn] \
  [get_bd_pins ps7_0_axi_periph/ARESETN] \
  [get_bd_pins ps7_0_axi_periph/S00_ARESETN] \
  [get_bd_pins ps7_0_axi_periph/M00_ARESETN] \
  [get_bd_pins ps7_0_axi_periph/M01_ARESETN] \
  [get_bd_pins ps7_0_axi_periph/M02_ARESETN] \
  [get_bd_pins ps7_0_axi_periph/M03_ARESETN] \
  [get_bd_pins axi_dma_0/axi_resetn] \
  [get_bd_pins axi_i2s_adi_0/s_axi_aresetn] \
  [get_bd_pins axi_i2s_adi_0/s_axis_aresetn] \
  [get_bd_pins axi_mem_intercon/ARESETN] \
  [get_bd_pins axi_mem_intercon/S00_ARESETN] \
  [get_bd_pins axi_mem_intercon/S01_ARESETN] \
  [get_bd_pins axi_mem_intercon/M00_ARESETN]

## interconnects
connect_bd_net -net ps7_0_FCLK_CLK0 \
  [get_bd_pins processing_system7_0/FCLK_CLK0] \
  [get_bd_ports FCLK_CLK0] \
  [get_bd_pins axi_gpio_btn/s_axi_aclk] \
  [get_bd_pins axi_gpio_led/s_axi_aclk] \
  [get_bd_pins axi_protocol_convert_0/aclk] \
  [get_bd_pins processing_system7_0/M_AXI_GP0_ACLK] \
  [get_bd_pins processing_system7_0/M_AXI_GP1_ACLK] \
  [get_bd_pins rst_ps7_50M/slowest_sync_clk] \
  [get_bd_pins ps7_0_axi_periph/S00_ACLK] \
  [get_bd_pins ps7_0_axi_periph/M00_ACLK] \
  [get_bd_pins ps7_0_axi_periph/M01_ACLK] \
  [get_bd_pins ps7_0_axi_periph/M02_ACLK] \
  [get_bd_pins ps7_0_axi_periph/M03_ACLK] \
  [get_bd_pins processing_system7_0/S_AXI_ACP_ACLK] \
  [get_bd_pins ps7_0_axi_periph/ACLK] \
  [get_bd_pins axi_dma_0/s_axi_lite_aclk] \
  [get_bd_pins axi_i2s_adi_0/s_axi_aclk] \
  [get_bd_pins axi_i2s_adi_0/s_axis_aclk] \
  [get_bd_pins axi_i2s_adi_0/m_axis_aclk]
connect_bd_net -net processing_system7_0_FCLK_CLK1 \
  [get_bd_pins processing_system7_0/FCLK_CLK1] \
  [get_bd_pins processing_system7_0/S_AXI_HP0_ACLK] \
  [get_bd_pins processing_system7_0/S_AXI_HP1_ACLK] \
  [get_bd_pins axi_dma_0/m_axi_mm2s_aclk] \
  [get_bd_pins axi_dma_0/m_axi_s2mm_aclk] \
  [get_bd_pins axi_mem_intercon/ACLK] \
  [get_bd_pins axi_mem_intercon/S00_ACLK] \
  [get_bd_pins axi_mem_intercon/S01_ACLK] \
  [get_bd_pins axi_mem_intercon/M00_ACLK]
connect_bd_net -net processing_system7_0_FCLK_CLK2 \
  [get_bd_pins processing_system7_0/FCLK_CLK2] \
  [get_bd_pins axi_i2s_adi_0/DATA_CLK_I]

### sound ports
connect_bd_net -net axi_i2s_adi_0_BCLK_O [get_bd_pins axi_i2s_adi_0/BCLK_O] [get_bd_ports wm8731_bclk]
connect_bd_net -net axi_i2s_adi_0_LRCLK_O [get_bd_pins axi_i2s_adi_0/LRCLK_O] [get_bd_ports wm8731_adclrc] [get_bd_ports wm8731_daclrc]
connect_bd_net -net axi_i2s_adi_0_SDATA_O [get_bd_pins axi_i2s_adi_0/SDATA_O] [get_bd_ports wm8731_dacdat]
connect_bd_net -net wm8731_adcdat_0_1 [get_bd_ports wm8731_adcdat] [get_bd_pins axi_i2s_adi_0/SDATA_I]

### polyphony
connect_bd_net -net IRQ_F2P_0_1 \
  [get_bd_pins processing_system7_0/IRQ_F2P] \
  [get_bd_ports IRQ_F2P] \

### display
connect_bd_intf_net -intf_net processing_system7_0_IIC_0 \
  [get_bd_intf_pins processing_system7_0/IIC_0] \
  [get_bd_intf_ports hdmi_ddc]


# === address spaces ===
## Network for polyphony AXI-master
assign_bd_address -offset 0x00000000 -range 0x40000000 -target_address_space \
  [get_bd_addr_spaces S_AXI] \
  [get_bd_addr_segs processing_system7_0/S_AXI_ACP/ACP_DDR_LOWOCM] \
  -force
assign_bd_address -offset 0x40000000 -range 0x40000000 -target_address_space \
  [get_bd_addr_spaces S_AXI] \
  [get_bd_addr_segs processing_system7_0/S_AXI_ACP/ACP_M_AXI_GP0] \
  -force
assign_bd_address -offset 0x80000000 -range 0x40000000 -target_address_space \
  [get_bd_addr_spaces S_AXI] \
  [get_bd_addr_segs processing_system7_0/S_AXI_ACP/ACP_M_AXI_GP1] \
  -force
assign_bd_address -offset 0xE0000000 -range 0x00400000 -target_address_space \
  [get_bd_addr_spaces S_AXI] \
  [get_bd_addr_segs processing_system7_0/S_AXI_ACP/ACP_IOP] \
  -force
assign_bd_address -offset 0xFC000000 -range 0x01000000 -target_address_space \
  [get_bd_addr_spaces S_AXI] \
  [get_bd_addr_segs processing_system7_0/S_AXI_ACP/ACP_QSPI_LINEAR] \
  -force

## Network for PS7 AXI-master
assign_bd_address -offset 0x40000000 -range 0x00010000 -target_address_space \
  [get_bd_addr_spaces processing_system7_0/Data] \
  [get_bd_addr_segs M_AXI/Reg] \
  -force
assign_bd_address -offset 0x81200000 -range 0x00010000 -target_address_space \
  [get_bd_addr_spaces processing_system7_0/Data] \
  [get_bd_addr_segs axi_gpio_btn/S_AXI/Reg] \
  -force
assign_bd_address -offset 0x81210000 -range 0x00010000 -target_address_space \
  [get_bd_addr_spaces processing_system7_0/Data] \
  [get_bd_addr_segs axi_gpio_led/S_AXI/Reg] \
  -force
assign_bd_address -offset 0x80400000 -range 0x00010000 -target_address_space \
  [get_bd_addr_spaces processing_system7_0/Data] \
  [get_bd_addr_segs axi_dma_0/S_AXI_LITE/Reg] \
  -force
assign_bd_address -offset 0x43C00000 -range 0x00010000 -target_address_space \
  [get_bd_addr_spaces processing_system7_0/Data] \
  [get_bd_addr_segs axi_i2s_adi_0/s_axi/reg0] \
  -force
assign_bd_address -offset 0x00000000 -range 0x40000000 -target_address_space \
  [get_bd_addr_spaces axi_dma_0/Data_MM2S] \
  [get_bd_addr_segs processing_system7_0/S_AXI_HP0/HP0_DDR_LOWOCM] \
  -force
assign_bd_address -offset 0x00000000 -range 0x40000000 -target_address_space \
  [get_bd_addr_spaces axi_dma_0/Data_S2MM] \
  [get_bd_addr_segs processing_system7_0/S_AXI_HP0/HP0_DDR_LOWOCM] \
  -force