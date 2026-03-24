################################################################################
# run_sim_waveform.tcl
# Runs tb_qnn_top_fast simulation and saves waveform (.wdb + .wcfg)
#
# Usage: cd fault_detection_qnn && vivado -mode batch -source scripts/vivado/run_sim_waveform.tcl
################################################################################

puts "=========================================="
puts "QNN Waveform Simulation"
puts "=========================================="

set tb_name "tb_qnn_top_fast"
set runtime "50us"
set project_dir "vivado"
set results_dir "${project_dir}/sim_results"

# Create output directory
file mkdir $results_dir

# Open project
puts "Opening project..."
open_project ${project_dir}/fault_detection_qnn.xpr

# Set testbench as simulation top
puts "Setting top: $tb_name"
set_property top $tb_name [get_filesets sim_1]
update_compile_order -fileset sim_1

# Set runtime — testbench completes in ~200ns, 50us is plenty of headroom
set_property -name {xsim.simulate.runtime} -value $runtime -objects [get_filesets sim_1]

# Customize the auto-generated xsim TCL to include log_wave and save_wave_config
# This runs INSIDE xsim before the run command
set_property -name {xsim.simulate.log_all_signals} -value {true} -objects [get_filesets sim_1]

# Launch behavioral simulation (compiles, elaborates, and runs for $runtime)
puts "Launching simulation..."
launch_simulation -mode behavioral

# Save waveform configuration (.wcfg)
set wcfg_path "${results_dir}/${tb_name}.wcfg"
puts "Saving waveform configuration to: $wcfg_path"
save_wave_config $wcfg_path

# Find and copy the .wdb file
set wdb_pattern "${project_dir}/fault_detection_qnn.sim/sim_1/behav/xsim/*.wdb"
set wdb_files [glob -nocomplain $wdb_pattern]

if {[llength $wdb_files] > 0} {
    set src_wdb [lindex $wdb_files 0]
    set dst_wdb "${results_dir}/${tb_name}.wdb"
    file copy -force $src_wdb $dst_wdb
    puts ""
    puts "=========================================="
    puts "WAVEFORM FILES SAVED"
    puts "=========================================="
    puts "WDB: [file normalize $dst_wdb]"
    puts "WCFG: [file normalize $wcfg_path]"
    puts "=========================================="
} else {
    puts "WARNING: No .wdb file found at $wdb_pattern"
    set alt_wdb [glob -nocomplain "*.wdb"]
    if {[llength $alt_wdb] > 0} {
        set src_wdb [lindex $alt_wdb 0]
        set dst_wdb "${results_dir}/${tb_name}.wdb"
        file copy -force $src_wdb $dst_wdb
        puts "WDB found at: $src_wdb → copied to [file normalize $dst_wdb]"
        puts "WCFG: [file normalize $wcfg_path]"
    } else {
        puts "No .wdb files found. Simulation may not have completed."
    }
}

# Close simulation
close_sim -force

puts ""
puts "Simulation complete."
puts ""
puts "To view waveforms in Vivado GUI:"
puts "  vivado -source <path>/open_waveform.tcl"
puts "  Or: File -> Simulation Waveform -> Open Configuration -> select .wcfg"

exit 0
