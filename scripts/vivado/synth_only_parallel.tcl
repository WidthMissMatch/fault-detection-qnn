# Vivado SYNTHESIS ONLY - Parallel QNN on ZCU106

set proj_dir "/home/arunupscee/Desktop/xtortion/fault_detection_qnn"
set part "xczu7ev-ffvc1156-2-e"
set rpt_dir "$proj_dir/reports"
file mkdir $rpt_dir

create_project -in_memory -part $part

read_vhdl -vhdl2008 $proj_dir/rtl/packages/fixed_point_pkg.vhd
read_vhdl -vhdl2008 $proj_dir/data/weights/weights_Q4_11.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/primitives/activation_relu.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/primitives/activation_sigmoid.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/memory/qnn_weight_memory.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/memory/inter_layer_buffer_64.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/memory/inter_layer_buffer_32.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/layers/parallel/layer_engine_64_6_parallel.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/layers/parallel/layer_engine_32_64_parallel.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/layers/parallel/layer_engine_1_32_parallel.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/control/qnn_controller_fsm.vhd
read_vhdl -vhdl2008 $proj_dir/rtl/top/qnn_top_fast.vhd

set_property top qnn_top_fast [current_fileset]

set xdc_file "$proj_dir/scripts/vivado/qnn_parallel.xdc"
set fp [open $xdc_file w]
puts $fp "create_clock -period 10.000 -name clk \[get_ports clk\]"
puts $fp "set_input_delay -clock clk 2.0 \[get_ports -filter {NAME != clk}\]"
puts $fp "set_output_delay -clock clk 2.0 \[get_ports *\]"
close $fp
read_xdc $xdc_file

synth_design -top qnn_top_fast -part $part

# Save reports immediately after synthesis
report_utilization -file $rpt_dir/synth_utilization_parallel.rpt
puts [report_utilization -return_string]

# Try opt_design only (no place/route to avoid OOM)
opt_design
report_utilization -file $rpt_dir/opt_utilization_parallel.rpt
puts [report_utilization -return_string]

# Estimate power from synthesis
report_power -file $rpt_dir/synth_power_parallel.rpt
puts "--- POWER ---"
puts [report_power -return_string]

exit
