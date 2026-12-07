# 200 MHz Differential System Clock
set_property PACKAGE_PIN R4 [get_ports sys_clk_200mhz_in_clk_p]
set_property IOSTANDARD LVDS_25 [get_ports sys_clk_200mhz_in_clk_p]
set_property PACKAGE_PIN T4 [get_ports sys_clk_200mhz_in_clk_n]
set_property IOSTANDARD LVDS_25 [get_ports sys_clk_200mhz_in_clk_n]

create_clock -period 5.000 -name sys_clk_200mhz -waveform {0.000 2.500} [get_ports sys_clk_200mhz_in_clk_p]

# System Reset (Active-Low)
set_property PACKAGE_PIN T6 [get_ports sys_rstn_in]
set_property IOSTANDARD LVCMOS25 [get_ports sys_rstn_in]
set_false_path -from [get_ports sys_rstn_in]

# Status LEDs (North, South, East, West)
set_property PACKAGE_PIN F4 [get_ports {sma_led[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sma_led[0]}]
set_property PACKAGE_PIN B1 [get_ports {sma_led[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sma_led[1]}]
set_property PACKAGE_PIN A1 [get_ports {sma_led[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sma_led[2]}]
set_property PACKAGE_PIN C2 [get_ports {sma_led[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sma_led[3]}]

# Bitstream Compression
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]