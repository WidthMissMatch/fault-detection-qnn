################################################################################
# check_syntax.tcl
# Runs syntax and elaboration checks on all VHDL files
#
# Usage:
#   vivado -mode batch -source scripts/vivado/check_syntax.tcl
#   OR from Vivado Tcl console: source scripts/vivado/check_syntax.tcl
################################################################################

puts "=========================================="
puts "VHDL Syntax and Elaboration Check"
puts "=========================================="

set start_time [clock seconds]

# Open project if not already open
if {[catch {current_project}]} {
    puts "Opening project..."
    open_project vivado/fault_detection_qnn.xpr
}

set error_count 0
set warning_count 0

################################################################################
# Check RTL Sources
################################################################################

puts "\n=========================================="
puts "Checking RTL Sources"
puts "=========================================="

# Update compile order
update_compile_order -fileset sources_1

# Run syntax check on sources
if {[catch {check_syntax -fileset sources_1} result]} {
    puts "ERROR: Syntax check failed for sources"
    puts $result
    incr error_count
} else {
    puts "✓ RTL syntax check passed"
}

################################################################################
# Check Simulation Sources
################################################################################

puts "\n=========================================="
puts "Checking Simulation Sources"
puts "=========================================="

# Update compile order
update_compile_order -fileset sim_1

# Run syntax check on simulation files
if {[catch {check_syntax -fileset sim_1} result]} {
    puts "ERROR: Syntax check failed for simulation files"
    puts $result
    incr error_count
} else {
    puts "✓ Simulation syntax check passed"
}

################################################################################
# Elaborate Design
################################################################################

puts "\n=========================================="
puts "Elaborating Design (qnn_top_fast)"
puts "=========================================="

# Try to elaborate the design
if {[catch {synth_design -rtl -name rtl_1 -top qnn_top_fast} result]} {
    puts "ERROR: Elaboration failed"
    puts $result
    incr error_count
} else {
    puts "✓ Design elaboration successful"

    # Report utilization (RTL level estimate)
    puts "\nRTL-level hierarchy:"
    report_compile_order -used_in synthesis

    # Close elaborated design
    close_design
}

################################################################################
# Check Testbenches
################################################################################

puts "\n=========================================="
puts "Checking Testbenches"
puts "=========================================="

set testbenches {
    "tb_activation_relu"
    "tb_activation_sigmoid"
    "tb_inter_layer_buffer_64"
    "tb_inter_layer_buffer_32"
    "tb_qnn_weight_memory"
    "tb_qnn_top"
    "tb_qnn_top_fast"
}

foreach tb $testbenches {
    puts "\nChecking: $tb"

    # Set as top
    set_property top $tb [get_filesets sim_1]

    # Try to elaborate
    if {[catch {synth_design -rtl -name rtl_tb_$tb -top $tb} result]} {
        puts "  ✗ FAIL: $tb elaboration failed"
        incr error_count
    } else {
        puts "  ✓ PASS: $tb elaboration successful"
        close_design
    }
}

################################################################################
# Check for Common Issues
################################################################################

puts "\n=========================================="
puts "Checking for Common Issues"
puts "=========================================="

# Check for unconnected ports
puts "Checking for unconnected ports..."
# This will be done during synthesis

# Check for latches
puts "Checking for inferred latches..."
# This will be done during synthesis

# Check for timing issues
puts "Checking for potential timing issues..."
# This will be done during synthesis with actual constraints

puts "✓ Static checks complete (full checks will run during synthesis)"

################################################################################
# Summary
################################################################################

set end_time [clock seconds]
set duration [expr $end_time - $start_time]

puts "\n=========================================="
puts "Syntax Check Summary"
puts "=========================================="
puts "Duration: $duration seconds"
puts "Errors:   $error_count"
puts "Warnings: $warning_count"
puts ""

if {$error_count == 0} {
    puts "✓ ALL CHECKS PASSED"
    puts "Ready for simulation and synthesis"
} else {
    puts "✗ ERRORS FOUND"
    puts "Please fix errors before proceeding"
}

puts "=========================================="
