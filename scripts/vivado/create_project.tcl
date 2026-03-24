################################################################################
# create_project.tcl
# Creates Vivado project for Fault Detection QNN
#
# Usage: vivado -mode batch -source scripts/vivado/create_project.tcl
################################################################################

# Project settings
set project_name "fault_detection_qnn"
set project_dir "vivado"
# Artix-7 35T (change as needed)
set part "xc7a35tcpg236-1"

# Create project directory
file mkdir $project_dir

# Create project
create_project $project_name $project_dir -part $part -force

# Set project properties
set_property target_language VHDL [current_project]
set_property simulator_language VHDL [current_project]
set_property default_lib work [current_project]

puts "=========================================="
puts "Creating Vivado Project: $project_name"
puts "Part: $part"
puts "=========================================="

################################################################################
# Add Source Files
################################################################################

puts "\nAdding RTL source files..."

# Packages
add_files -norecurse {
    rtl/packages/fixed_point_pkg.vhd
}

# Weights (data)
add_files -norecurse {
    data/weights/weights_Q4_11.vhd
}

# Primitives
add_files -norecurse {
    rtl/primitives/activation_relu.vhd
    rtl/primitives/activation_sigmoid.vhd
}

# Memory
add_files -norecurse {
    rtl/memory/inter_layer_buffer_64.vhd
    rtl/memory/inter_layer_buffer_32.vhd
    rtl/memory/qnn_weight_memory.vhd
}

# Layers - Sequential
add_files -norecurse {
    rtl/layers/sequential/layer_engine_64_6.vhd
    rtl/layers/sequential/layer_engine_32_64.vhd
    rtl/layers/sequential/layer_engine_1_32.vhd
}

# Layers - Parallel
add_files -norecurse {
    rtl/layers/parallel/layer_engine_64_6_parallel.vhd
    rtl/layers/parallel/layer_engine_32_64_parallel.vhd
    rtl/layers/parallel/layer_engine_1_32_parallel.vhd
}

# Control
add_files -norecurse {
    rtl/control/qnn_controller_fsm.vhd
}

# Top level
add_files -norecurse {
    rtl/top/qnn_top.vhd
    rtl/top/qnn_top_fast.vhd
}

puts "✓ RTL source files added"

################################################################################
# Add Simulation Files
################################################################################

puts "\nAdding simulation files..."

# Unit testbenches
add_files -fileset sim_1 -norecurse {
    verification/unit/tb_activation_relu.vhd
    verification/unit/tb_activation_sigmoid.vhd
    verification/unit/tb_inter_layer_buffer_64.vhd
    verification/unit/tb_inter_layer_buffer_32.vhd
    verification/unit/tb_qnn_weight_memory.vhd
}

# Integration testbenches
add_files -fileset sim_1 -norecurse {
    verification/integration/tb_qnn_top.vhd
    verification/integration/tb_qnn_top_fast.vhd
}

# System testbenches (if dataset package exists)
if {[file exists "verification/system/dataset_test_vectors_pkg.vhd"]} {
    add_files -fileset sim_1 -norecurse {
        verification/system/dataset_test_vectors_pkg.vhd
    }
    add_files -fileset sim_1 -norecurse {
        verification/system/tb_qnn_fault_dataset_sequential.vhd
        verification/system/tb_qnn_fault_dataset_parallel.vhd
    }
    puts "✓ System testbenches added (dataset package found)"
} else {
    puts "⚠ Warning: Dataset package not found. Run dataset_to_vhdl.py first."
}

puts "✓ Simulation files added"

################################################################################
# Set Top Module
################################################################################

# Set qnn_top_fast as synthesis top
set_property top qnn_top_fast [current_fileset]
puts "✓ Synthesis top set to: qnn_top_fast"

# Set tb_qnn_top_fast as simulation top (will change later for unit tests)
set_property top tb_qnn_top_fast [get_filesets sim_1]
puts "✓ Simulation top set to: tb_qnn_top_fast"

################################################################################
# Set Constraints
################################################################################

# Create basic constraints file
file mkdir $project_dir
set constraints_file "$project_dir/constraints.xdc"
set fp [open $constraints_file w]
puts $fp "# Fault Detection QNN Constraints"
puts $fp ""
puts $fp "# Clock constraint (100 MHz)"
puts $fp "create_clock -period 10.000 -name clk -waveform {0.000 5.000} \[get_ports clk\]"
puts $fp ""
puts $fp "# Input/Output delays (adjust based on your interface)"
puts $fp "set_input_delay -clock clk 2.000 \[get_ports {i_*}\]"
puts $fp "set_output_delay -clock clk 2.000 \[get_ports {o_*}\]"
puts $fp ""
puts $fp "# Reset is asynchronous"
puts $fp "set_false_path -from \[get_ports rst\]"
close $fp

# Add constraints file to project
read_xdc $constraints_file
puts "✓ Constraints file created: $constraints_file"

################################################################################
# Set Simulation Properties
################################################################################

set_property -name {xsim.simulate.runtime} -value {1000us} -objects [get_filesets sim_1]
set_property -name {xsim.simulate.log_all_signals} -value {true} -objects [get_filesets sim_1]

puts "✓ Simulation properties configured"

################################################################################
# Summary
################################################################################

puts ""
puts "=========================================="
puts "Project Creation Complete"
puts "=========================================="
puts "Project: $project_name"
puts "Location: [file normalize $project_dir]"
puts ""
puts "Next steps:"
puts "  1. Open project: vivado $project_dir/$project_name.xpr"
puts "  2. Run syntax check: source scripts/vivado/check_syntax.tcl"
puts "  3. Run simulation: source scripts/vivado/run_simulation.tcl"
puts "  4. Run synthesis: source scripts/vivado/run_synthesis.tcl"
puts "=========================================="

# Save and close
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "✓ Project saved"
