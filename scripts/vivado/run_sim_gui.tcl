################################################################################
# run_sim_gui.tcl
# Opens project, runs tb_qnn_top_fast simulation in GUI, zooms to 0-500ns
#
# Usage: cd fault_detection_qnn && vivado -mode gui -source scripts/vivado/run_sim_gui.tcl
################################################################################

# Open project
open_project vivado/fault_detection_qnn.xpr

# Set testbench
set_property top tb_qnn_top_fast [get_filesets sim_1]
update_compile_order -fileset sim_1

# Set runtime to 50us (QNN needs many clocks to process through 3 layers)
set_property -name {xsim.simulate.runtime} -value {50us} -objects [get_filesets sim_1]

# Enable logging all signals
set_property -name {xsim.simulate.log_all_signals} -value {true} -objects [get_filesets sim_1]

# Clear any previous tcl.post that failed
set_property -name {xsim.simulate.tcl.post} -value {} -objects [get_filesets sim_1]

# Launch simulation in GUI
launch_simulation -mode behavioral

# After simulation completes, add internal DUT signals for better visibility
add_wave /tb_qnn_top_fast/DUT/*

# Zoom to fit entire simulation
set_property LEFT_EDGE 0ns [current_wave_config]
