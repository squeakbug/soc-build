# === cells & ports ===

set DDR [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:ddrx_rtl:1.0 DDR ]
set FIXED_IO [ create_bd_intf_port \
  -mode Master \
  -vlnv xilinx.com:display_processing_system7:fixedio_rtl:1.0 \
  FIXED_IO \
]
set TMDS_clk_n [ create_bd_port -dir O -from 0 -to 0 TMDS_clk_n ]
set TMDS_clk_p [ create_bd_port -dir O -from 0 -to 0 TMDS_clk_p ]
set TMDS_data_n_0 [ create_bd_port -dir O TMDS_data_n_0 ]
set TMDS_data_p_0 [ create_bd_port -dir O TMDS_data_p_0 ]
set TMDS_data_n_1 [ create_bd_port -dir O TMDS_data_n_1 ]
set TMDS_data_p_1 [ create_bd_port -dir O TMDS_data_p_1 ]
set TMDS_data_n_2 [ create_bd_port -dir O TMDS_data_n_2 ]
set TMDS_data_p_2 [ create_bd_port -dir O TMDS_data_p_2 ]
set led0 [ create_bd_port -dir O led0 ]
set led1 [ create_bd_port -dir O led1 ]
set led2 [ create_bd_port -dir O led2 ]
set led3 [ create_bd_port -dir O led3 ]
set Dvi_0 [ create_bd_cell -type module -reference Dvi Dvi_0 ]
set_property CONFIG.FB_ADDR_DEFAULT {0x0FE00000} $Dvi_0
set RasterIX_0 [ create_bd_cell -type module -reference RasterIX RasterIX_0 ]
set_property -dict [ list \
  CONFIG.DATA_WIDTH {64} \
  CONFIG.ENABLE_TEXTURE_CACHE {0} \
  CONFIG.IF_FRAMEBUFFER_SUB_PIXEL_WIDTH {5} \
  CONFIG.ID_WIDTH {6} \
  CONFIG.ENABLE_RASTERIZER_FLOAT_INTERPOLATION {0} \
  CONFIG.RASTERIZER_FIXPOINT_PRECISION {18} \
  CONFIG.RASTERIZER_FLOAT_PRECISION {24} \
  CONFIG.STRB_WIDTH {8} \
  CONFIG.SUB_PIXEL_CALC_PRECISION {8} \
  CONFIG.TEXTURE_PAGE_SIZE {2048} \
  CONFIG.TMU_COUNT {1} \
  CONFIG.VARIANT {ef} \
] $RasterIX_0
set axi_dma_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0 ]
set_property -dict [ list \
  CONFIG.c_include_mm2s {1} \
  CONFIG.c_include_s2mm {1} \
  CONFIG.c_include_sg {0} \
  CONFIG.c_m_axi_mm2s_data_width {32} \
  CONFIG.c_m_axi_s2mm_data_width {32} \
  CONFIG.c_m_axis_mm2s_tdata_width {32} \
  CONFIG.c_micro_dma {0} \
  CONFIG.c_mm2s_burst_size {16} \
  CONFIG.c_s2mm_burst_size {16} \
  CONFIG.c_s_axis_s2mm_tdata_width {32} \
  CONFIG.c_sg_length_width {26} \
  CONFIG.c_single_interface {1} \
] $axi_dma_0
set axi_protocol_convert_0 [ create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:axi_protocol_converter:2.1 \
  axi_protocol_convert_0 \
]
set_property -dict [ list \
  CONFIG.DATA_WIDTH {32} \
  CONFIG.TRANSLATION_MODE {0} \
] $axi_protocol_convert_0
set axi_protocol_convert_1 [ create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:axi_protocol_converter:2.1 \
  axi_protocol_convert_1 \
]
set_property -dict [ list \
  CONFIG.DATA_WIDTH {64} \
  CONFIG.TRANSLATION_MODE {0} \
] $axi_protocol_convert_1
set axi_protocol_convert_2 [ create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:axi_protocol_converter:2.1 \
  axi_protocol_convert_2 \
]
set_property -dict [ list \
  CONFIG.DATA_WIDTH {32} \
  CONFIG.TRANSLATION_MODE {0} \
] $axi_protocol_convert_2
set clk_wiz_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_0 ]
set_property -dict [ list \
  CONFIG.CLKIN1_JITTER_PS {100.0} \
  CONFIG.CLKOUT1_JITTER {151.636} \
  CONFIG.CLKOUT1_PHASE_ERROR {98.575} \
  CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {50.000} \
  CONFIG.CLKOUT2_JITTER {110.209} \
  CONFIG.CLKOUT2_PHASE_ERROR {98.575} \
  CONFIG.CLKOUT2_REQUESTED_OUT_FREQ {250.000} \
  CONFIG.CLKOUT2_USED {true} \
  CONFIG.CLK_IN1_BOARD_INTERFACE {Custom} \
  CONFIG.MMCM_CLKFBOUT_MULT_F {10.000} \
  CONFIG.MMCM_CLKIN1_PERIOD {10.000} \
  CONFIG.MMCM_CLKOUT0_DIVIDE_F {20.000} \
  CONFIG.MMCM_CLKOUT1_DIVIDE {4} \
  CONFIG.NUM_OUT_CLKS {2} \
  CONFIG.PRIM_SOURCE {No_buffer} \
  CONFIG.USE_RESET {false} \
] $clk_wiz_0
set proc_sys_reset_0 [ create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:proc_sys_reset:5.0 \
  proc_sys_reset_0 \
]
set_property -dict [ list \
  CONFIG.PCW_USE_M_AXI_GP1 {0} \
  CONFIG.PCW_USE_S_AXI_ACP {0} \
  CONFIG.PCW_USE_S_AXI_HP0 {0} \
  CONFIG.PCW_USE_S_AXI_HP1 {1} \
  CONFIG.PCW_USE_S_AXI_HP2 {1} \
  CONFIG.PCW_USE_S_AXI_HP3 {1} \
  CONFIG.PCW_S_AXI_HP0_DATA_WIDTH {32} \
  CONFIG.PCW_S_AXI_HP1_DATA_WIDTH {32} \
  CONFIG.PCW_S_AXI_HP2_DATA_WIDTH {64} \
  CONFIG.PCW_S_AXI_HP3_DATA_WIDTH {32} \
  CONFIG.PCW_S_AXI_HP0_ID_WIDTH {6} \
  CONFIG.PCW_S_AXI_HP1_ID_WIDTH {6} \
  CONFIG.PCW_S_AXI_HP2_ID_WIDTH {6} \
  CONFIG.PCW_S_AXI_HP3_ID_WIDTH {6} \
] $processing_system7_0
set ps7_0_axi_periph [ create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:axi_interconnect:2.1 \
  ps7_0_axi_periph \
]
set_property CONFIG.NUM_MI {1} $ps7_0_axi_periph
set rst_ps7_0_100M [ create_bd_cell \
  -type ip \
  -vlnv xilinx.com:ip:proc_sys_reset:5.0 \
  rst_ps7_0_100M \
]
set util_ds_buf_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:util_ds_buf:2.2 util_ds_buf_0 ]
set_property CONFIG.C_BUF_TYPE {OBUFDS} $util_ds_buf_0
set util_ds_buf_1 [ create_bd_cell -type ip -vlnv xilinx.com:ip:util_ds_buf:2.2 util_ds_buf_1 ]
set_property CONFIG.C_BUF_TYPE {OBUFDS} $util_ds_buf_1
set util_ds_buf_2 [ create_bd_cell -type ip -vlnv xilinx.com:ip:util_ds_buf:2.2 util_ds_buf_2 ]
set_property CONFIG.C_BUF_TYPE {OBUFDS} $util_ds_buf_2
set util_ds_buf_3 [ create_bd_cell -type ip -vlnv xilinx.com:ip:util_ds_buf:2.2 util_ds_buf_3 ]
set_property CONFIG.C_BUF_TYPE {OBUFDS} $util_ds_buf_3
set xlconcat_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0 ]

# === nets ===
connect_bd_intf_net -intf_net Dvi_0_m_mem_axi \
  [get_bd_intf_pins Dvi_0/m_mem_axi] \
  [get_bd_intf_pins axi_protocol_convert_0/S_AXI]
connect_bd_intf_net -intf_net RasterIX_0_m_axi \
  [get_bd_intf_pins RasterIX_0/m_axi] \
  [get_bd_intf_pins axi_protocol_convert_1/S_AXI]
connect_bd_intf_net -intf_net RasterIX_0_m_cmd_resp_axis \
  [get_bd_intf_pins RasterIX_0/m_cmd_resp_axis] \
  [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]
connect_bd_intf_net -intf_net axi_dma_0_M_AXI \
  [get_bd_intf_pins axi_dma_0/M_AXI] \
  [get_bd_intf_pins axi_protocol_convert_2/S_AXI]
connect_bd_intf_net -intf_net axi_dma_0_M_AXIS_MM2S \
  [get_bd_intf_pins RasterIX_0/s_cmd_axis] \
  [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S]
connect_bd_intf_net -intf_net axi_protocol_convert_0_M_AXI \
  [get_bd_intf_pins axi_protocol_convert_0/M_AXI] \
  [get_bd_intf_pins processing_system7_0/S_AXI_HP1]
connect_bd_intf_net -intf_net axi_protocol_convert_1_M_AXI \
  [get_bd_intf_pins axi_protocol_convert_1/M_AXI] \
  [get_bd_intf_pins processing_system7_0/S_AXI_HP2]
connect_bd_intf_net -intf_net axi_protocol_convert_2_M_AXI \
  [get_bd_intf_pins axi_protocol_convert_2/M_AXI] \
  [get_bd_intf_pins processing_system7_0/S_AXI_HP3]
connect_bd_intf_net -intf_net processing_system7_0_DDR \
  [get_bd_intf_ports DDR] \
  [get_bd_intf_pins processing_system7_0/DDR]
connect_bd_intf_net -intf_net processing_system7_0_FIXED_IO \
  [get_bd_intf_ports FIXED_IO] \
  [get_bd_intf_pins processing_system7_0/FIXED_IO]
connect_bd_intf_net -intf_net processing_system7_0_M_AXI_GP0 \
  [get_bd_intf_pins processing_system7_0/M_AXI_GP0] \
  [get_bd_intf_pins ps7_0_axi_periph/S00_AXI]
connect_bd_intf_net -intf_net ps7_0_axi_periph_M00_AXI \
  [get_bd_intf_pins axi_dma_0/S_AXI_LITE] \
  [get_bd_intf_pins ps7_0_axi_periph/M00_AXI]
connect_bd_net -net Dvi_0_dvi_blue \
  [get_bd_pins Dvi_0/dvi_blue] \
  [get_bd_pins util_ds_buf_2/OBUF_IN]
connect_bd_net -net Dvi_0_dvi_clock \
  [get_bd_pins Dvi_0/dvi_clock] \
  [get_bd_pins util_ds_buf_3/OBUF_IN]
connect_bd_net -net Dvi_0_dvi_green \
  [get_bd_pins Dvi_0/dvi_green] \
  [get_bd_pins util_ds_buf_1/OBUF_IN]
connect_bd_net -net Dvi_0_dvi_red \
  [get_bd_pins Dvi_0/dvi_red] \
  [get_bd_pins util_ds_buf_0/OBUF_IN]
connect_bd_net -net Dvi_0_swapped \
  [get_bd_pins Dvi_0/swapped] \
  [get_bd_pins RasterIX_0/fb_swapped]
connect_bd_net -net RasterIX_0_fb_addr \
  [get_bd_pins Dvi_0/fbAddr] \
  [get_bd_pins RasterIX_0/fb_addr]
connect_bd_net -net RasterIX_0_perfBusy \
  [get_bd_ports led2] \
  [get_bd_pins RasterIX_0/perfBusy]
connect_bd_net -net RasterIX_0_idle \
  [get_bd_ports led3] \
  [get_bd_pins RasterIX_0/idle]
connect_bd_net -net RasterIX_0_perfRasterizerStall \
  [get_bd_ports led0] \
  [get_bd_pins RasterIX_0/perfRasterizerStall]
connect_bd_net -net RasterIX_0_perfTriangleRendering \
  [get_bd_ports led1] \
  [get_bd_pins RasterIX_0/perfTriangleRendering]
connect_bd_net -net RasterIX_0_swap_fb \
  [get_bd_pins Dvi_0/swap] \
  [get_bd_pins RasterIX_0/swap_fb]
connect_bd_net -net RasterIX_0_swap_fb_enable_vsync \
  [get_bd_pins Dvi_0/enable_vsync] \
  [get_bd_pins RasterIX_0/swap_fb_enable_vsync]
connect_bd_net -net axi_dma_0_mm2s_introut \
  [get_bd_pins axi_dma_0/mm2s_introut] \
  [get_bd_pins xlconcat_0/In0]
connect_bd_net -net axi_dma_0_s2mm_introut \
  [get_bd_pins axi_dma_0/s2mm_introut] \
  [get_bd_pins xlconcat_0/In1]
connect_bd_net -net clk_wiz_0_clk_out1 \
  [get_bd_pins Dvi_0/aclk] \
  [get_bd_pins axi_protocol_convert_0/aclk] \
  [get_bd_pins clk_wiz_0/clk_out1] \
  [get_bd_pins proc_sys_reset_0/slowest_sync_clk] \
  [get_bd_pins processing_system7_0/S_AXI_HP1_ACLK]
connect_bd_net -net clk_wiz_0_clk_out2 \
  [get_bd_pins Dvi_0/aclk5x] \
  [get_bd_pins clk_wiz_0/clk_out2]
connect_bd_net -net clk_wiz_0_locked \
  [get_bd_pins clk_wiz_0/locked] \
  [get_bd_pins proc_sys_reset_0/dcm_locked]
connect_bd_net -net proc_sys_reset_0_peripheral_aresetn \
  [get_bd_pins Dvi_0/resetn] \
  [get_bd_pins axi_protocol_convert_0/aresetn] \
  [get_bd_pins proc_sys_reset_0/peripheral_aresetn]
connect_bd_net -net processing_system7_0_FCLK_CLK0 \
  [get_bd_pins Dvi_0/aclkLogic] \
  [get_bd_pins RasterIX_0/aclk] \
  [get_bd_pins axi_dma_0/m_axi_mm2s_aclk] \
  [get_bd_pins axi_dma_0/m_axi_s2mm_aclk] \
  [get_bd_pins axi_dma_0/s_axi_lite_aclk] \
  [get_bd_pins axi_protocol_convert_1/aclk] \
  [get_bd_pins axi_protocol_convert_2/aclk] \
  [get_bd_pins clk_wiz_0/clk_in1] \
  [get_bd_pins processing_system7_0/FCLK_CLK0] \
  [get_bd_pins processing_system7_0/M_AXI_GP0_ACLK] \
  [get_bd_pins processing_system7_0/S_AXI_HP2_ACLK] \
  [get_bd_pins processing_system7_0/S_AXI_HP3_ACLK] \
  [get_bd_pins ps7_0_axi_periph/ACLK] \
  [get_bd_pins ps7_0_axi_periph/M00_ACLK] \
  [get_bd_pins ps7_0_axi_periph/S00_ACLK] \
  [get_bd_pins rst_ps7_0_100M/slowest_sync_clk]
connect_bd_net -net processing_system7_0_FCLK_RESET0_N \
  [get_bd_pins processing_system7_0/FCLK_RESET0_N] \
  [get_bd_pins rst_ps7_0_100M/ext_reset_in]
connect_bd_net -net rst_ps7_0_100M_peripheral_aresetn \
  [get_bd_pins RasterIX_0/resetn] \
  [get_bd_pins axi_dma_0/axi_resetn] \
  [get_bd_pins axi_protocol_convert_1/aresetn] \
  [get_bd_pins axi_protocol_convert_2/aresetn] \
  [get_bd_pins proc_sys_reset_0/ext_reset_in] \
  [get_bd_pins ps7_0_axi_periph/ARESETN] \
  [get_bd_pins ps7_0_axi_periph/M00_ARESETN] \
  [get_bd_pins ps7_0_axi_periph/S00_ARESETN] \
  [get_bd_pins rst_ps7_0_100M/peripheral_aresetn]
connect_bd_net -net util_ds_buf_0_OBUF_DS_N \
  [get_bd_ports TMDS_data_n_0] \
  [get_bd_pins util_ds_buf_0/OBUF_DS_N]
connect_bd_net -net util_ds_buf_0_OBUF_DS_P \
  [get_bd_ports TMDS_data_p_0] \
  [get_bd_pins util_ds_buf_0/OBUF_DS_P]
connect_bd_net -net util_ds_buf_1_OBUF_DS_N \
  [get_bd_ports TMDS_data_n_1] \
  [get_bd_pins util_ds_buf_1/OBUF_DS_N]
connect_bd_net -net util_ds_buf_1_OBUF_DS_P \
  [get_bd_ports TMDS_data_p_1] \
  [get_bd_pins util_ds_buf_1/OBUF_DS_P]
connect_bd_net -net util_ds_buf_2_OBUF_DS_N \
  [get_bd_ports TMDS_data_n_2] \
  [get_bd_pins util_ds_buf_2/OBUF_DS_N]
connect_bd_net -net util_ds_buf_2_OBUF_DS_P \
  [get_bd_ports TMDS_data_p_2] \
  [get_bd_pins util_ds_buf_2/OBUF_DS_P]
connect_bd_net -net util_ds_buf_3_OBUF_DS_N \
  [get_bd_ports TMDS_clk_n] \
  [get_bd_pins util_ds_buf_3/OBUF_DS_N]
connect_bd_net -net util_ds_buf_3_OBUF_DS_P \
  [get_bd_ports TMDS_clk_p] \
  [get_bd_pins util_ds_buf_3/OBUF_DS_P]
connect_bd_net -net xlconcat_0_dout \
  [get_bd_pins processing_system7_0/IRQ_F2P] \
  [get_bd_pins xlconcat_0/dout]


# === addresses ===
assign_bd_address -offset 0x00000000 -range 0x20000000 -target_address_space \
  [get_bd_addr_spaces Dvi_0/m_mem_axi] \
  [get_bd_addr_segs processing_system7_0/S_AXI_HP1/HP1_DDR_LOWOCM] \
  -force
assign_bd_address -offset 0x00000000 -range 0x20000000 -target_address_space \
  [get_bd_addr_spaces RasterIX_0/m_axi] \
  [get_bd_addr_segs processing_system7_0/S_AXI_HP2/HP2_DDR_LOWOCM] \
  -force
assign_bd_address -offset 0x00000000 -range 0x20000000 -target_address_space \
  [get_bd_addr_spaces axi_dma_0/Data] \
  [get_bd_addr_segs processing_system7_0/S_AXI_HP3/HP3_DDR_LOWOCM] \
  -force
assign_bd_address -offset 0x40400000 -range 0x00010000 -target_address_space \
  [get_bd_addr_spaces processing_system7_0/Data] \
  [get_bd_addr_segs axi_dma_0/S_AXI_LITE/Reg] \
  -force
