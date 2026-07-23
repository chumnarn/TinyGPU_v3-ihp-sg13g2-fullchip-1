current_design tinygpu_chip_top
set_units -time ns

create_clock -name sys_clk -period 39.722 [get_pins clk_pad/p2c]
set_clock_uncertainty 0.50 [get_clocks sys_clk]
set_clock_transition 0.20 [get_clocks sys_clk]
set_propagated_clock [get_clocks sys_clk]

set_input_delay -clock sys_clk -min 0.0 [get_ports {cfg_latency_PAD[*]}]
set_input_delay -clock sys_clk -max 5.0 [get_ports {cfg_latency_PAD[*]}]
set_output_delay -clock sys_clk -min 0.0 [get_ports {vga_PAD[*]}]
set_output_delay -clock sys_clk -max 5.0 [get_ports {vga_PAD[*]}]
set_load 0.010 [get_ports {vga_PAD[*] qspi_PAD[*]}]

set_false_path -from [get_ports rst_n_PAD]
set_false_path -from [get_ports {gamepad_latch_PAD gamepad_clk_PAD gamepad_data_PAD}]
set_false_path -from [get_ports {qspi_PAD[*]}]
set_false_path -to [get_ports {qspi_PAD[*]}]
