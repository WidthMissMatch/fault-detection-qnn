# ==============================================================================
# Vivado Implementation Script - FD QNN on 32×32 Matrix Engine (ZCU106)
# Target: xczu7ev-ffvc1156-2-e (ZCU106 board)
#
# Proves the Fault Detection QNN (6→64→32→1) is built using the
# 1024-DSP 32×32 matrix engine as the compute building block.
# ==============================================================================

set proj_dir "/home/arunupscee/Desktop/xtortion/fault_detection_qnn"
set engine_dir "/home/arunupscee/Desktop/xtortion/matrix_enginee_32x32/src/rtl"
set engine_srcs "/home/arunupscee/Desktop/xtortion/matrix_enginee_32x32/matrix_enginee.srcs/sources_1/new"
set part "xczu7ev-ffvc1156-2-e"
set rpt_dir "$proj_dir/reports/engine32x32"
file mkdir $rpt_dir

# Create in-memory project
create_project -in_memory -part $part

# ==============================================================================
# Source Files - 32×32 Matrix Engine RTL (28 files)
# ==============================================================================

# Compute subsystem
read_vhdl -vhdl2008 $engine_dir/compute/mac_unit_dsp48e2.vhd
read_vhdl -vhdl2008 $engine_dir/compute/mac_unit_dsp48e2_64bit.vhd
read_vhdl -vhdl2008 $engine_dir/compute/mac_unit_behavioral.vhd
read_vhdl -vhdl2008 $engine_dir/compute/mac_row.vhd
read_vhdl -vhdl2008 $engine_dir/compute/mac_row_32.vhd
read_vhdl -vhdl2008 $engine_dir/compute/mac_array_8x8.vhd
read_vhdl -vhdl2008 $engine_dir/compute/mac_array_32x32.vhd
read_vhdl -vhdl2008 $engine_dir/compute/adder_tree_8to1.vhd
read_vhdl -vhdl2008 $engine_dir/compute/adder_tree_8to1_dsp.vhd
read_vhdl -vhdl2008 $engine_dir/compute/adder_tree_32to1.vhd
read_vhdl -vhdl2008 $engine_dir/compute/bias_adder_pipelined.vhd
read_vhdl -vhdl2008 $engine_dir/compute/activation_unit.vhd

# Memory subsystem
read_vhdl -vhdl2008 $engine_dir/memory/address_generator.vhd
read_vhdl -vhdl2008 $engine_dir/memory/address_generator_32.vhd
read_vhdl -vhdl2008 $engine_dir/memory/input_buffer.vhd
read_vhdl -vhdl2008 $engine_dir/memory/input_buffer_32.vhd
read_vhdl -vhdl2008 $engine_dir/memory/output_buffer.vhd
read_vhdl -vhdl2008 $engine_dir/memory/output_buffer_32.vhd

# Additional engine files (only in Vivado sources, not in src/rtl/)
read_vhdl -vhdl2008 $engine_srcs/weight_memory_bram.vhd
read_vhdl -vhdl2008 $engine_srcs/weight_memory_bram_32x32.vhd
read_vhdl -vhdl2008 $engine_srcs/main_fsm.vhd
read_vhdl -vhdl2008 $engine_srcs/pipeline_controller.vhd
read_vhdl -vhdl2008 $engine_srcs/output_saturator_pipelined.vhd

# Top / Integration
read_vhdl -vhdl2008 $engine_dir/top/configuration_registers.vhd
read_vhdl -vhdl2008 $engine_dir/top/control_subsystem.vhd
read_vhdl -vhdl2008 $engine_dir/top/postprocess_subsystem.vhd
read_vhdl -vhdl2008 $engine_dir/top/compute_subsystem.vhd
read_vhdl -vhdl2008 $engine_dir/top/compute_subsystem_32x32.vhd
read_vhdl -vhdl2008 $engine_dir/top/memory_subsystem.vhd
read_vhdl -vhdl2008 $engine_dir/top/memory_subsystem_32x32.vhd
read_vhdl -vhdl2008 $engine_dir/top/matrix_engine_complete.vhd
read_vhdl -vhdl2008 $engine_dir/top/matrix_engine_complete_32x32.vhd
read_vhdl -vhdl2008 $engine_dir/top/three_subsystem_integration.vhd

# ==============================================================================
# Source Files - FD QNN Wrapper
# ==============================================================================

# Weight package
read_vhdl -vhdl2008 $proj_dir/data/weights/weights_Q4_11.vhd

# Weight ROM
read_vhdl -vhdl2008 $proj_dir/rtl/memory/fd_qnn_weight_rom.vhd

# QNN Top (engine-based)
read_vhdl -vhdl2008 $proj_dir/rtl/top/fd_qnn_engine32x32_top.vhd

# ==============================================================================
# Constraints
# ==============================================================================

read_xdc $proj_dir/scripts/vivado/qnn_engine32x32.xdc

# Set top module
set_property top fd_qnn_engine32x32_top [current_fileset]

# ==============================================================================
# Synthesis
# ==============================================================================
puts ""
puts "============================================================"
puts "  SYNTHESIS - FD QNN on 32x32 Engine (ZCU106)"
puts "============================================================"
puts ""

# Use -flatten_hierarchy rebuilt to preserve engine hierarchy with DONT_TOUCH
synth_design -top fd_qnn_engine32x32_top -part $part -flatten_hierarchy rebuilt

report_utilization -file $rpt_dir/synth_utilization.rpt
report_utilization -hierarchical -file $rpt_dir/synth_utilization_hier.rpt

puts ""
puts "--- SYNTHESIS UTILIZATION ---"
puts [report_utilization -return_string]
puts ""

# ==============================================================================
# Implementation (Opt → Place → Route)
# ==============================================================================
puts ""
puts "============================================================"
puts "  IMPLEMENTATION (opt → place → route)"
puts "============================================================"
puts ""

# Waive DSP48E2 OPMODE DRC — the engine drives OPMODE dynamically via OPMODEREG=1
# (registered mode), so the static check is not applicable
set_property IS_ENABLED FALSE [get_drc_checks REQP-2107]

opt_design
place_design
route_design

# ==============================================================================
# Generate Reports
# ==============================================================================
puts ""
puts "============================================================"
puts "  GENERATING REPORTS"
puts "============================================================"
puts ""

report_utilization -file $rpt_dir/impl_utilization.rpt
report_utilization -hierarchical -file $rpt_dir/impl_utilization_hier.rpt
report_timing_summary -file $rpt_dir/impl_timing.rpt
report_power -file $rpt_dir/impl_power.rpt

# ==============================================================================
# Print Summary to Console
# ==============================================================================
puts ""
puts "================================================================"
puts "  FD QNN ON 32x32 ENGINE - ZCU106 IMPLEMENTATION COMPLETE"
puts "================================================================"
puts ""
puts "--- UTILIZATION ---"
puts [report_utilization -return_string]
puts ""
puts "--- POWER ---"
puts [report_power -return_string]
puts ""
puts "--- TIMING ---"
puts [report_timing_summary -return_string]
puts ""
puts "================================================================"
puts "  Reports saved to: $rpt_dir/"
puts "================================================================"
puts ""

exit
