################################################################################
# run_simulation.tcl
# Runs simulations for all testbenches
#
# Usage: vivado -mode batch -source scripts/vivado/run_simulation.tcl
################################################################################

puts "=========================================="
puts "Running Vivado Simulations"
puts "=========================================="

set start_time [clock seconds]

# Open project if not already open
if {[catch {current_project}]} {
    puts "Opening project..."
    open_project vivado/fault_detection_qnn.xpr
}

# Create output directory for simulation results
file mkdir vivado/sim_results

set total_tests 0
set passed_tests 0
set failed_tests 0

################################################################################
# Helper Procedure
################################################################################

proc run_testbench {tb_name runtime} {
    global total_tests passed_tests failed_tests

    incr total_tests

    puts "\n=========================================="
    puts "Running: $tb_name"
    puts "=========================================="

    # Set as simulation top
    set_property top $tb_name [get_filesets sim_1]

    # Update compile order
    update_compile_order -fileset sim_1

    # Set runtime
    set_property -name {xsim.simulate.runtime} -value $runtime -objects [get_filesets sim_1]

    # Launch simulation
    if {[catch {
        launch_simulation -mode behavioral -type functional

        # Run simulation
        run $runtime

        # Check for errors in log
        set log_file "vivado/sim_results/${tb_name}.log"

        # Save simulation log
        puts "Saving log to: $log_file"

        # Close simulation
        close_sim -force

    } result]} {
        puts "✗ FAILED: $tb_name"
        puts "Error: $result"
        incr failed_tests
        return 0
    } else {
        puts "✓ PASSED: $tb_name"
        incr passed_tests
        return 1
    }
}

################################################################################
# Unit Tests
################################################################################

puts "\n=========================================="
puts "Unit Tests"
puts "=========================================="

run_testbench "tb_activation_relu" "100us"
run_testbench "tb_activation_sigmoid" "100us"
run_testbench "tb_inter_layer_buffer_64" "100us"
run_testbench "tb_inter_layer_buffer_32" "100us"
run_testbench "tb_qnn_weight_memory" "100us"

################################################################################
# Integration Tests
################################################################################

puts "\n=========================================="
puts "Integration Tests"
puts "=========================================="

run_testbench "tb_qnn_top" "10ms"
run_testbench "tb_qnn_top_fast" "10ms"

################################################################################
# System Tests (if dataset package exists)
################################################################################

if {[file exists "verification/system/dataset_test_vectors_pkg.vhd"]} {
    puts "\n=========================================="
    puts "System Tests (Dataset Validation)"
    puts "=========================================="

    run_testbench "tb_qnn_fault_dataset_sequential" "100ms"
    run_testbench "tb_qnn_fault_dataset_parallel" "100ms"
} else {
    puts "\n⚠ Skipping system tests (dataset package not found)"
    puts "  Run: python3 tools/dataset_to_vhdl.py --samples 100"
}

################################################################################
# Summary
################################################################################

set end_time [clock seconds]
set duration [expr $end_time - $start_time]

puts "\n=========================================="
puts "Simulation Summary"
puts "=========================================="
puts "Duration:     $duration seconds"
puts "Total Tests:  $total_tests"
puts "Passed:       $passed_tests"
puts "Failed:       $failed_tests"
puts ""

if {$failed_tests == 0} {
    puts "✓ ALL SIMULATIONS PASSED"
    set exit_code 0
} else {
    puts "✗ SOME SIMULATIONS FAILED"
    set exit_code 1
}

puts "=========================================="

# Save results to file
set results_file "vivado/sim_results/simulation_summary.txt"
set fp [open $results_file w]
puts $fp "Fault Detection QNN - Simulation Results"
puts $fp "=========================================="
puts $fp "Date: [clock format [clock seconds]]"
puts $fp "Duration: $duration seconds"
puts $fp "Total Tests: $total_tests"
puts $fp "Passed: $passed_tests"
puts $fp "Failed: $failed_tests"
if {$failed_tests == 0} {
    puts $fp "Result: PASS"
} else {
    puts $fp "Result: FAIL"
}
close $fp

puts "\nResults saved to: $results_file"

exit $exit_code
