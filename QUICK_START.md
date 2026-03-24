# Quick Start Guide

Get Fault Detection QNN running in 5 minutes.

---

## Installation

### 1. Install GHDL

```bash
sudo apt-get update
sudo apt-get install ghdl gtkwave
```

Verify installation:
```bash
ghdl --version
```

### 2. Install Python Tools (Optional)

```bash
pip install torch numpy pandas
```

---

## First Simulation

### Step 1: Navigate to Project

```bash
cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn
```

### Step 2: Compile RTL (Parallel Variant)

```bash
./scripts/build/compile_all.sh parallel
```

Expected output:
```
Compiling RTL files (syntax check) - parallel variant...
  [1/14] fixed_point_pkg.vhd
  ...
  [12/14] qnn_top_fast.vhd
✓ All RTL files compiled successfully
Elaborating qnn_top_fast...
✓ Elaboration successful
```

### Step 3: Run Testbench

```bash
./scripts/build/compile_and_run.sh integration tb_qnn_top_fast
```

This will:
1. Compile all RTL files
2. Compile testbench
3. Run simulation
4. Generate waveform

### Step 4: View Waveforms

```bash
gtkwave build/waveforms/tb_qnn_top_fast.vcd
```

**Recommended signals to view**:
- `clk` - System clock
- `rst` - Reset signal
- `start` - Start computation
- `done` - Computation complete
- `input_data` - 6 input features
- `output_data` - Final prediction

---

## Variant Selection

### Parallel Variant (Default - Faster)

```bash
# Compile only
./scripts/build/compile_all.sh parallel

# Compile and run testbench
./scripts/build/compile_and_run.sh integration tb_qnn_top_fast vcd parallel
```

**Characteristics**:
- ✅ Low latency (~100-150 cycles)
- ⚠️ Higher resource usage
- 🎯 Best for: Performance-critical applications

### Sequential Variant (Resource-Efficient)

```bash
# Compile only
./scripts/build/compile_all.sh sequential

# Compile and run testbench
./scripts/build/compile_and_run.sh integration tb_qnn_top vcd sequential
```

**Characteristics**:
- ✅ Low resource usage
- ⚠️ Higher latency (~500-1000 cycles)
- 🎯 Best for: Resource-constrained FPGAs

---

## Common Tasks

### Clean Build Artifacts

```bash
./scripts/utils/clean_build.sh
```

Removes:
- `build/work/*` - Compiled objects
- `build/waveforms/*` - Generated waveforms
- `build/reports/*` - Synthesis reports
- Root directory `*.cf`, `*.o` files

### Validate with Python Golden Model

```bash
cd tools
python golden_model.py
```

### Test with Full Dataset

```bash
cd tools
python test_on_dataset.py
```

Expected: >99% accuracy agreement with PyTorch model

---

## Troubleshooting

### Error: "command not found: ghdl"

**Solution**: Install GHDL
```bash
sudo apt-get install ghdl
```

### Error: "cannot find entity"

**Solution**: Clean and recompile
```bash
./scripts/utils/clean_build.sh
./scripts/build/compile_all.sh parallel
```

### Simulation Timeout

Check FSM is progressing through states:
1. Open waveform in GTKWave
2. View `state` signal from controller
3. Verify: IDLE → LAYER1 → LAYER2 → LAYER3 → DONE

### Output Mismatch

Validate against golden model:
```bash
cd tools
python test_on_dataset.py
```

---

## Next Steps

1. **Explore Architecture**
   - Read [docs/architecture/system_overview.md](docs/architecture/system_overview.md)
   - Understand dual-variant design

2. **Compare Variants**
   - Run both testbenches
   - Compare waveforms
   - Measure latency difference

3. **Create Unit Tests**
   - See [verification/unit/README.md](verification/unit/README.md)
   - Test individual components

4. **Dataset Validation**
   - Run full dataset test
   - Verify accuracy >99%

5. **Prepare for Synthesis**
   - Select target FPGA
   - Resource estimation
   - Timing constraints

---

## Directory Overview

```
fault_detection_qnn/
├── rtl/                    # All VHDL source files
│   ├── layers/sequential/  # Low-resource variant
│   └── layers/parallel/    # High-performance variant
├── verification/           # Testbenches
│   └── integration/        # tb_qnn_top.vhd, tb_qnn_top_fast.vhd
├── tools/                  # Python utilities
├── scripts/build/          # Compilation scripts
├── build/waveforms/        # Generated waveforms (gitignored)
└── docs/                   # Documentation
```

---

## Quick Command Reference

| Task | Command |
|------|---------|
| Compile parallel | `./scripts/build/compile_all.sh parallel` |
| Compile sequential | `./scripts/build/compile_all.sh sequential` |
| Run parallel TB | `./scripts/build/compile_and_run.sh integration tb_qnn_top_fast` |
| Run sequential TB | `./scripts/build/compile_and_run.sh integration tb_qnn_top vcd sequential` |
| View waveform | `gtkwave build/waveforms/tb_qnn_top_fast.vcd` |
| Clean build | `./scripts/utils/clean_build.sh` |
| Test dataset | `cd tools && python test_on_dataset.py` |

---

**Ready to start!** 🚀

For detailed information, see:
- [README.md](README.md) - Project overview
- [docs/architecture/system_overview.md](docs/architecture/system_overview.md) - Design details
- [docs/guides/simulation_guide.md](docs/guides/simulation_guide.md) - Advanced simulation
- [PROJECT_STATUS.md](PROJECT_STATUS.md) - Roadmap and status
