# Vivado Synthesis and Verification Guide

Complete guide for testing, linting, simulating, and synthesizing the Fault Detection QNN in Vivado.

## Quick Start

### Prerequisites
```bash
# Required: Vivado Design Suite (tested with 2023.1+)
# Required: GHDL (for pre-check linting)
sudo apt-get install ghdl

# Optional: Python for dataset generation
pip install numpy pandas
```

### One-Command Full Flow
```bash
cd /path/to/fault_detection_qnn
./scripts/vivado/run_all.sh
```

This runs:
1. GHDL lint check
2. Vivado project creation
3. Syntax verification
4. Simulations
5. Synthesis and implementation

Duration: ~30-45 minutes (with synthesis)

---

## Step-by-Step Workflow

### Step 1: GHDL Lint Check (Pre-Vivado)
Fast syntax checking before Vivado:

```bash
./scripts/lint/run_ghdl_lint.sh
```

**Output:**
```
==========================================
GHDL Lint Summary
==========================================
Total files:  23
Passed:       27
Failed:       0
Warnings:     0

✓ ALL CHECKS PASSED
Code is ready for Vivado synthesis
```

**What it checks:**
- ✓ VHDL-2008 syntax compliance
- ✓ Package dependencies
- ✓ Entity/architecture matching
- ✓ Port declarations
- ✓ Design elaboration

**Duration:** ~10 seconds

---

### Step 2: Create Vivado Project

```bash
vivado -mode batch -source scripts/vivado/create_project.tcl
```

**What it does:**
- Creates project in `vivado/` directory
- Adds all RTL sources in correct order
- Adds testbenches
- Generates basic constraints file
- Sets qnn_top_fast as synthesis top

**Output:**
- Project file: `vivado/fault_detection_qnn.xpr`
- Constraints: `vivado/constraints.xdc`

**Duration:** ~30 seconds

---

### Step 3: Syntax Check (Vivado)

```bash
vivado -mode batch -source scripts/vivado/check_syntax.tcl
```

**What it checks:**
- Vivado-specific syntax rules
- Design elaboration
- All testbench elaboration
- Hierarchical structure

**Duration:** ~2 minutes

---

### Step 4: Run Simulations

```bash
vivado -mode batch -source scripts/vivado/run_simulation.tcl
```

**Simulations run:**
1. **Unit Tests** (5 testbenches)
   - tb_activation_relu
   - tb_activation_sigmoid
   - tb_inter_layer_buffer_64
   - tb_inter_layer_buffer_32
   - tb_qnn_weight_memory

2. **Integration Tests** (2 testbenches)
   - tb_qnn_top
   - tb_qnn_top_fast

3. **System Tests** (2 testbenches, if dataset package exists)
   - tb_qnn_fault_dataset_sequential
   - tb_qnn_fault_dataset_parallel

**Output:**
- Simulation logs: `vivado/sim_results/`
- Summary: `vivado/sim_results/simulation_summary.txt`

**Duration:** ~5-10 minutes (depends on dataset size)

---

### Step 5: Synthesis and Implementation

```bash
vivado -mode batch -source scripts/vivado/run_synthesis.tcl
```

**What it does:**
1. **Synthesis**
   - Logic synthesis
   - Technology mapping
   - Resource estimation

2. **Implementation**
   - Placement
   - Routing
   - Timing analysis

3. **Bitstream Generation** (if timing met)
   - Generate .bit file for FPGA programming

**Output:**
- Reports: `vivado/reports/`
  - `utilization_synth.txt` - Resource usage
  - `timing_synth.txt` - Timing analysis
  - `power_synth.txt` - Power estimation
  - `utilization_impl.txt` - Final resources
  - `timing_impl.txt` - Final timing
  - `route_status.txt` - Routing status
  - `synthesis_summary.txt` - Overall summary
- Bitstream: `vivado/fault_detection_qnn.runs/impl_1/qnn_top_fast.bit`

**Duration:** ~20-30 minutes

---

## Target Device

**Default:** Artix-7 35T (`xc7a35tcpg236-1`)

To change target device, edit `scripts/vivado/create_project.tcl`:
```tcl
set part "xc7a100tcsg324-1"  # Example: Artix-7 100T
```

**Supported families:**
- Artix-7 (default)
- Kintex-7
- Virtex-7
- Zynq-7000
- UltraScale/UltraScale+

---

## Expected Results

### Resource Utilization (Artix-7 35T)

#### qnn_top_fast (Parallel Variant)
| Resource | Used | Available | Utilization |
|----------|------|-----------|-------------|
| LUTs | ~8,000-12,000 | 20,800 | 40-60% |
| Registers | ~4,000-6,000 | 41,600 | 10-15% |
| DSPs | 32-64 | 90 | 35-70% |
| BRAMs | 8-12 | 50 | 16-24% |

#### qnn_top (Sequential Variant)
| Resource | Used | Available | Utilization |
|----------|------|-----------|-------------|
| LUTs | ~4,000-6,000 | 20,800 | 20-30% |
| Registers | ~2,000-3,000 | 41,600 | 5-8% |
| DSPs | 8-16 | 90 | 10-18% |
| BRAMs | 8-12 | 50 | 16-24% |

### Performance

| Variant | Target Freq | WNS | Latency (cycles) | Throughput |
|---------|-------------|-----|------------------|------------|
| Parallel | 100 MHz | >0 ns | ~100-150 | ~670K-1M inf/s |
| Sequential | 100 MHz | >0 ns | ~500-1000 | ~100K-200K inf/s |

### Power Consumption (Estimated)
- **Static Power:** ~0.1 W
- **Dynamic Power:** ~0.3-0.5 W
- **Total Power:** ~0.4-0.6 W

---

## Timing Constraints

Default constraints in `vivado/constraints.xdc`:

```tcl
# Clock constraint (100 MHz)
create_clock -period 10.000 -name clk -waveform {0.000 5.000} [get_ports clk]

# Input/Output delays
set_input_delay -clock clk 2.000 [get_ports {i_*}]
set_output_delay -clock clk 2.000 [get_ports {o_*}]

# Reset is asynchronous
set_false_path -from [get_ports rst]
```

**Adjusting clock frequency:**
```tcl
# For 150 MHz
create_clock -period 6.667 -name clk -waveform {0.000 3.333} [get_ports clk]
```

---

## Troubleshooting

### Lint Errors

**Problem:** GHDL reports syntax errors

**Solution:**
```bash
# Check specific file
ghdl -a --std=08 rtl/path/to/file.vhd

# Common issues:
# - Missing libraries
# - Type mismatches
# - Package import errors
```

### Simulation Failures

**Problem:** Testbench fails or hangs

**Solution:**
1. Check simulation log: `vivado/sim_results/<testbench>.log`
2. Run interactively in Vivado GUI:
   ```bash
   vivado vivado/fault_detection_qnn.xpr
   # In Vivado: Flow > Run Simulation > Run Behavioral Simulation
   ```
3. Reduce runtime in testbench
4. Check for FSM deadlocks

### Synthesis Errors

**Problem:** Synthesis fails

**Common errors:**
- **Unconnected ports** - Check port maps
- **Inferred latches** - Ensure all signals assigned in all branches
- **Multiple drivers** - Check signal assignments

**Solution:**
```bash
# Check synthesis log
cat vivado_synth.log

# Run only synthesis (no implementation)
vivado -mode batch -source scripts/vivado/run_synthesis.tcl

# Open in GUI for detailed messages
vivado vivado/fault_detection_qnn.xpr
```

### Timing Violations

**Problem:** WNS < 0 (negative slack)

**Solution:**
1. **Lower clock frequency:**
   ```tcl
   # From 100 MHz to 80 MHz
   create_clock -period 12.500 -name clk [get_ports clk]
   ```

2. **Add pipelining:**
   - Add registers in critical paths
   - Balance pipeline stages

3. **Optimize DSP usage:**
   ```tcl
   # Force DSP inference
   set_property USE_DSP48 yes [get_cells -hierarchical *mult*]
   ```

4. **Check fanout:**
   ```tcl
   # Report high-fanout nets
   report_high_fanout_nets
   ```

### Resource Overflow

**Problem:** Not enough LUTs/DSPs/BRAMs

**Solution:**
1. **Use smaller device** (for synthesis test):
   ```tcl
   set part "xc7a35tcpg236-1"  # Artix-7 35T
   ```

2. **Use larger device:**
   ```tcl
   set part "xc7a100tcsg324-1"  # Artix-7 100T
   ```

3. **Optimize design:**
   - Share resources
   - Reduce parallelism
   - Use sequential variant

---

## Interactive Vivado Usage

### Open GUI

```bash
vivado vivado/fault_detection_qnn.xpr
```

### Run Simulation Interactively

1. Open project in Vivado GUI
2. Select testbench: `Flow > Set Top`
3. Run simulation: `Flow > Run Simulation > Run Behavioral Simulation`
4. View waveforms
5. Add signals to waveform viewer
6. Rerun as needed

### Analyze Synthesis Results

1. Open implemented design: `Open Implemented Design`
2. View reports:
   - `Reports > Timing > Report Timing Summary`
   - `Reports > Utilization > Report Utilization`
   - `Reports > Power > Report Power`
3. View schematic: `Schematic` tab
4. View device view: `Device` tab

### Debug Timing Issues

1. `Reports > Timing > Report Timing`
2. Select worst path
3. View path details
4. Highlight path in schematic
5. Add pipeline registers as needed

---

## Continuous Integration

### GitHub Actions Example

```yaml
name: Vivado Verification

on: [push, pull_request]

jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Install GHDL
        run: sudo apt-get install ghdl
      - name: Run GHDL Lint
        run: ./scripts/lint/run_ghdl_lint.sh

  # Synthesis requires Vivado license
  # Run on self-hosted runner with Vivado installed
  synthesis:
    runs-on: self-hosted
    steps:
      - uses: actions/checkout@v2
      - name: Run Full Flow
        run: ./scripts/vivado/run_all.sh
      - name: Upload Reports
        uses: actions/upload-artifact@v2
        with:
          name: vivado-reports
          path: vivado/reports/
```

---

## File Organization

```
fault_detection_qnn/
├── vivado/                          # Vivado project directory
│   ├── fault_detection_qnn.xpr      # Project file
│   ├── constraints.xdc              # Timing constraints
│   ├── reports/                     # Synthesis/implementation reports
│   ├── sim_results/                 # Simulation outputs
│   └── fault_detection_qnn.runs/    # Build outputs
│       └── impl_1/
│           └── qnn_top_fast.bit     # FPGA bitstream
├── scripts/
│   ├── vivado/
│   │   ├── create_project.tcl       # Project creation
│   │   ├── check_syntax.tcl         # Syntax checking
│   │   ├── run_simulation.tcl       # Simulation automation
│   │   ├── run_synthesis.tcl        # Synthesis automation
│   │   └── run_all.sh               # Master automation script
│   └── lint/
│       └── run_ghdl_lint.sh         # GHDL linting
├── rtl/                             # RTL source files
├── verification/                    # Testbenches
├── data/                            # Weights and constants
└── vivado_*.log                     # Vivado log files
```

---

## Next Steps

After successful synthesis:

1. **Review Reports**
   ```bash
   cat vivado/reports/synthesis_summary.txt
   ```

2. **Program FPGA** (if hardware available)
   - Open Vivado Hardware Manager
   - Connect to FPGA board
   - Program with generated bitstream

3. **Verify on Hardware**
   - Connect inputs (from sensor/ADC)
   - Read outputs (to LED/display)
   - Validate against test cases

4. **Optimize** (if needed)
   - Adjust clock frequency
   - Add/remove pipeline stages
   - Balance resource usage vs performance

---

## References

- [Vivado Design Suite User Guide](https://www.xilinx.com/support/documentation/sw_manuals/xilinx2023_1/ug893-vivado-ide.pdf)
- [UG901 - Vivado Synthesis](https://www.xilinx.com/support/documentation/sw_manuals/xilinx2023_1/ug901-vivado-synthesis.pdf)
- [UG906 - Vivado Implementation](https://www.xilinx.com/support/documentation/sw_manuals/xilinx2023_1/ug906-vivado-design-analysis.pdf)
- [GHDL Documentation](https://ghdl.github.io/ghdl/)
- [PROJECT_STATUS.md](PROJECT_STATUS.md) - Project status
- [VERIFICATION_GUIDE.md](verification/VERIFICATION_GUIDE.md) - Simulation guide

---

*Last Updated: 2026-02-02*
*Tested with: Vivado 2023.1, GHDL 2.0.0*
