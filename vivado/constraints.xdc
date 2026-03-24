# Fault Detection QNN Constraints

# Clock constraint (100 MHz)
create_clock -period 10.000 -name clk -waveform {0.000 5.000} [get_ports clk]

# Input/Output delays (adjust based on your interface)
set_input_delay -clock clk 2.000 [get_ports {i_*}]
set_output_delay -clock clk 2.000 [get_ports {o_*}]

# Reset is asynchronous
set_false_path -from [get_ports rst]
