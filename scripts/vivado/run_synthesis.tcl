################################################################################
# run_synthesis.tcl
# Runs synthesis and implementation for Fault Detection QNN
#
# Usage: vivado -mode batch -source scripts/vivado/run_synthesis.tcl
################################################################################

puts "=========================================="
puts "Synthesis and Implementation"
puts "=========================================="

set start_time [clock seconds]

# Open project if not already open
if {[catch {current_project}]} {
    puts "Opening project..."
    open_project vivado/fault_detection_qnn.xpr
}

# Create reports directory
file mkdir vivado/reports

################################################################################
# Synthesis
################################################################################

puts "\n=========================================="
puts "Running Synthesis"
puts "=========================================="

set synth_start [clock seconds]

# Run synthesis
if {[catch {
    reset_run synth_1
    launch_runs synth_1 -jobs 4
    wait_on_run synth_1

    if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
        error "Synthesis did not complete"
    }

    if {[get_property STATUS [get_runs synth_1]] != "synth_design Complete!"} {
        error "Synthesis failed"
    }

} result]} {
    puts "✗ SYNTHESIS FAILED"
    puts $result
    exit 1
}

set synth_end [clock seconds]
set synth_duration [expr $synth_end - $synth_start]

puts "✓ Synthesis completed in $synth_duration seconds"

# Open synthesized design
open_run synth_1

################################################################################
# Synthesis Reports
################################################################################

puts "\n=========================================="
puts "Generating Synthesis Reports"
puts "=========================================="

# Utilization report
report_utilization -file vivado/reports/utilization_synth.txt
report_utilization -hierarchical -file vivado/reports/utilization_hierarchical.txt
puts "✓ Utilization reports generated"

# Timing report
report_timing_summary -file vivado/reports/timing_synth.txt
puts "✓ Timing summary generated"

# Power report
report_power -file vivado/reports/power_synth.txt
puts "✓ Power report generated"

# DRC (Design Rule Check)
report_drc -file vivado/reports/drc_synth.txt
puts "✓ DRC report generated"

# Clock report
report_clocks -file vivado/reports/clocks.txt
puts "✓ Clock report generated"

# Check for critical warnings
set critical_warnings [get_msg_config -count -severity {CRITICAL WARNING}]
set errors [get_msg_config -count -severity ERROR]

puts "\nSynthesis Messages:"
puts "  Errors: $errors"
puts "  Critical Warnings: $critical_warnings"

################################################################################
# Extract Key Metrics
################################################################################

puts "\n=========================================="
puts "Synthesis Results Summary"
puts "=========================================="

# Get utilization
set slice_luts [get_property USED [get_cells -hierarchical -filter {PRIMITIVE_TYPE == LUT.*}]]
set slice_regs [get_property USED [get_cells -hierarchical -filter {PRIMITIVE_TYPE == REGISTER.*}]]
set dsps [get_property USED [get_cells -hierarchical -filter {PRIMITIVE_TYPE == DSP.*}]]
set brams [get_property USED [get_cells -hierarchical -filter {PRIMITIVE_TYPE == BLOCKRAM.*}]]

puts "Resource Utilization:"
puts "  LUTs:      $slice_luts"
puts "  Registers: $slice_regs"
puts "  DSPs:      $dsps"
puts "  BRAMs:     $brams"

# Get worst negative slack
set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
puts "\nTiming:"
puts "  WNS (Worst Negative Slack): $wns ns"

if {$wns < 0} {
    puts "  ⚠ WARNING: Negative slack detected - timing not met"
} else {
    puts "  ✓ Timing constraints met"
}

# Get power estimate
set total_power [get_property TOTAL [get_power]]
puts "\nPower:"
puts "  Total Power: $total_power W"

close_design

################################################################################
# Implementation
################################################################################

puts "\n=========================================="
puts "Running Implementation"
puts "=========================================="

set impl_start [clock seconds]

# Run implementation
if {[catch {
    reset_run impl_1
    launch_runs impl_1 -jobs 4
    wait_on_run impl_1

    if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
        error "Implementation did not complete"
    }

    if {[get_property STATUS [get_runs impl_1]] != "route_design Complete!"} {
        error "Implementation failed"
    }

} result]} {
    puts "✗ IMPLEMENTATION FAILED"
    puts $result
    exit 1
}

set impl_end [clock seconds]
set impl_duration [expr $impl_end - $impl_start]

puts "✓ Implementation completed in $impl_duration seconds"

# Open implemented design
open_run impl_1

################################################################################
# Implementation Reports
################################################################################

puts "\n=========================================="
puts "Generating Implementation Reports"
puts "=========================================="

# Utilization report
report_utilization -file vivado/reports/utilization_impl.txt
puts "✓ Utilization report generated"

# Timing report
report_timing_summary -file vivado/reports/timing_impl.txt
report_timing -sort_by slack -max_paths 10 -file vivado/reports/timing_worst_paths.txt
puts "✓ Timing reports generated"

# Route status
report_route_status -file vivado/reports/route_status.txt
puts "✓ Route status generated"

# Power report
report_power -file vivado/reports/power_impl.txt
puts "✓ Power report generated"

# DRC
report_drc -file vivado/reports/drc_impl.txt
puts "✓ DRC report generated"

# Methodology checks
report_methodology -file vivado/reports/methodology.txt
puts "✓ Methodology report generated"

################################################################################
# Final Metrics
################################################################################

puts "\n=========================================="
puts "Implementation Results Summary"
puts "=========================================="

# Get final timing
set wns_impl [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
set whs [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -hold]]
set tns [get_property TOTAL_NEGATIVE_SLACK [get_timing_paths]]

puts "Timing:"
puts "  WNS (Setup):  $wns_impl ns"
puts "  WHS (Hold):   $whs ns"
puts "  TNS:          $tns ns"

set timing_met 1
if {$wns_impl < 0 || $whs < 0} {
    puts "  ✗ Timing NOT met"
    set timing_met 0
} else {
    puts "  ✓ Timing constraints met"
}

# Get final utilization
puts "\nFinal Resource Utilization:"
set util_report [report_utilization -return_string]
puts $util_report

# Get power
set total_power_impl [get_property TOTAL [get_power]]
puts "\nPower:"
puts "  Total Power: $total_power_impl W"

close_design

################################################################################
# Generate Bitstream (Optional)
################################################################################

puts "\n=========================================="
puts "Bitstream Generation"
puts "=========================================="

if {$timing_met == 1} {
    puts "Generating bitstream..."

    if {[catch {
        launch_runs impl_1 -to_step write_bitstream -jobs 4
        wait_on_run impl_1
    } result]} {
        puts "⚠ Bitstream generation failed"
        puts $result
    } else {
        puts "✓ Bitstream generated: vivado/fault_detection_qnn.runs/impl_1/qnn_top_fast.bit"
    }
} else {
    puts "⚠ Skipping bitstream generation (timing not met)"
}

################################################################################
# Summary Report
################################################################################

set end_time [clock seconds]
set total_duration [expr $end_time - $start_time]

set summary_file "vivado/reports/synthesis_summary.txt"
set fp [open $summary_file w]

puts $fp "=========================================="
puts $fp "Fault Detection QNN - Synthesis Summary"
puts $fp "=========================================="
puts $fp ""
puts $fp "Date: [clock format [clock seconds]]"
puts $fp "Part: [get_property PART [current_project]]"
puts $fp ""
puts $fp "Duration:"
puts $fp "  Synthesis:      $synth_duration seconds"
puts $fp "  Implementation: $impl_duration seconds"
puts $fp "  Total:          $total_duration seconds"
puts $fp ""
puts $fp "Timing:"
puts $fp "  WNS (Setup): $wns_impl ns"
puts $fp "  WHS (Hold):  $whs ns"
puts $fp "  TNS:         $tns ns"
if {$timing_met} {
    puts $fp "  Status: ✓ PASS"
} else {
    puts $fp "  Status: ✗ FAIL"
}
puts $fp ""
puts $fp "Resources:"
puts $fp "  LUTs:      $slice_luts"
puts $fp "  Registers: $slice_regs"
puts $fp "  DSPs:      $dsps"
puts $fp "  BRAMs:     $brams"
puts $fp ""
puts $fp "Power:"
puts $fp "  Total: $total_power_impl W"
puts $fp ""
puts $fp "Messages:"
puts $fp "  Errors:            $errors"
puts $fp "  Critical Warnings: $critical_warnings"
puts $fp ""
puts $fp "=========================================="

close $fp

puts "\n=========================================="
puts "Synthesis Complete"
puts "=========================================="
puts "Total duration: $total_duration seconds"
puts "Summary saved to: $summary_file"
puts ""
puts "All reports available in: vivado/reports/"
puts ""

if {$timing_met && $errors == 0} {
    puts "✓ SYNTHESIS SUCCESSFUL"
    puts "Design ready for bitstream programming"
    exit 0
} else {
    puts "⚠ SYNTHESIS COMPLETED WITH ISSUES"
    puts "Review reports for details"
    exit 1
}
