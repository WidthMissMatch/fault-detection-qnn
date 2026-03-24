# Verification Guide

Complete guide for verifying the Fault Detection QNN hardware implementation.

## Overview

This verification suite provides comprehensive testing at multiple levels:

1. **Unit Tests** - Test individual components (5 testbenches)
2. **System Tests** - Test full QNN on dataset samples (2 testbenches)
3. **Validation** - Compare VHDL outputs with Python golden model

## Quick Start

### 1. Run Unit Tests

Tests individual components (activation functions, buffers, weight memory):

```bash
cd scripts/sim
./run_unit_tests.sh
```

Expected output:
```
Total:  5
Passed: 5
Failed: 0
✓ ALL UNIT TESTS PASSED!
```

### 2. Run System Tests (Small Dataset)

Tests full QNN with 100 samples:

```bash
cd scripts/sim
./run_system_tests.sh 100
```

### 3. Run Full Verification (1000 samples)

Comprehensive verification with golden model validation:

```bash
cd tools
python3 run_full_verification.py --samples 1000 --variant both
```

## Test Hierarchy

### Unit Testbenches (`verification/unit/`)

#### 1. tb_activation_relu.vhd
Tests ReLU activation function.

**Test Coverage:**
- Positive values (should pass through)
- Negative values (should become 0)
- Boundary values (±8.0 in Q4.11)
- Zero input

**Test Vectors:** 7 cases

#### 2. tb_activation_sigmoid.vhd
Tests piecewise linear sigmoid approximation.

**Test Coverage:**
- All 5 sigmoid regions
- Region boundaries
- Saturation limits
- Tolerance: ±1 LSB

**Test Vectors:** 20+ cases

#### 3. tb_inter_layer_buffer_64.vhd
Tests 64-element inter-layer buffer.

**Test Coverage:**
- Reset behavior
- Write/read sequential pattern
- Write/read random pattern
- Valid signal behavior

#### 4. tb_inter_layer_buffer_32.vhd
Tests 32-element inter-layer buffer (similar to 64-element).

#### 5. tb_qnn_weight_memory.vhd
Tests weight memory initialization.

**Test Coverage:**
- weights_loaded signal
- Sample 10 weights from each layer
- Verify all biases (64 + 32 + 1 = 97 biases)
- Compare against `weights_Q4_11.vhd` constants

### System Testbenches (`verification/system/`)

#### 1. tb_qnn_fault_dataset_sequential.vhd
Tests `qnn_top` (sequential variant) on dataset samples.

**Features:**
- Loads test vectors from `dataset_test_vectors_pkg`
- Runs inference on each sample
- Applies threshold (0.5) to get binary prediction
- Compares with dataset labels
- Calculates accuracy metrics

**Metrics Reported:**
- Accuracy (%)
- Confusion matrix (TP, TN, FP, FN)
- Precision, Recall, F1-score
- Average latency (cycles per inference)

#### 2. tb_qnn_fault_dataset_parallel.vhd
Tests `qnn_top_fast` (parallel variant) - same as sequential.

## Tools

### dataset_to_vhdl.py

Converts CSV dataset to VHDL test vector package.

**Usage:**
```bash
python3 dataset_to_vhdl.py --samples 1000 --csv <path_to_csv>
```

**Output:** `verification/system/dataset_test_vectors_pkg.vhd`

**Features:**
- Normalizes inputs to [-4, +4] range
- Converts to Q4.11 format
- Generates VHDL package with test inputs and labels

### vhdl_validator.py

Validates VHDL simulation output against Python golden model.

**Usage:**
```bash
python3 vhdl_validator.py --log <sim_log> --csv <dataset_csv> --samples 1000
```

**Output:** `verification_report.md`

**Features:**
- Parses simulation log
- Runs golden model on same inputs
- Compares predictions
- Generates detailed report with mismatches

### run_full_verification.py

End-to-end automation script.

**Usage:**
```bash
# Quick test (1000 samples, parallel)
python3 run_full_verification.py --samples 1000 --variant parallel

# Full test (12001 samples, both variants)
python3 run_full_verification.py --samples 12001 --variant both
```

**Steps:**
1. Generate dataset test vectors
2. Compile VHDL design
3. Run simulation
4. Validate against golden model
5. Generate report

## Dataset

**Source:** `/path/to/detect_dataset.csv`

**Format:**
```
Output (S), Ia, Ib, Ic, Va, Vb, Vc
0, -170.47, 9.22, 161.25, 0.054, -0.66, 0.605
1, -122.24, 6.17, 116.07, 0.102, -0.63, 0.526
...
```

**Size:** 12,001 samples (12,002 rows including header)

**Classes:**
- Class 0: Normal operation
- Class 1: Fault detected

## Success Criteria

### Unit Tests
- ✓ All 5 testbenches pass
- ✓ No assertion failures
- ✓ All outputs match expected values

### System Tests
- ✓ Accuracy ≥ 99% vs dataset labels
- ✓ No simulation errors
- ✓ Throughput matches specification

### Validation
- ✓ VHDL vs Golden Model agreement ≥ 99%
- ✓ VHDL accuracy ≥ 99%
- ✓ Sequential and parallel variants produce identical outputs

## Performance Targets

### Sequential Variant (qnn_top)
- **Latency:** ~500-1000 cycles per inference
- **Throughput:** ~100K-200K inferences/sec @ 100MHz

### Parallel Variant (qnn_top_fast)
- **Latency:** ~100-150 cycles per inference
- **Throughput:** ~670K-1M inferences/sec @ 100MHz

## Troubleshooting

### Unit Test Failures

**Problem:** Activation function test fails

**Solution:**
- Check Q4.11 conversion in testbench
- Verify expected values match RTL implementation
- Check for saturation/overflow issues

**Problem:** Buffer test fails

**Solution:**
- Verify buffer size matches generic
- Check write/read enable timing
- Ensure data packing/unpacking is correct

### System Test Failures

**Problem:** Accuracy < 99%

**Debugging steps:**
1. Compare intermediate layer outputs (VHDL vs Python)
2. Verify weight loading (check sample weights)
3. Check fixed-point arithmetic (overflow/saturation)
4. Validate sigmoid approximation accuracy
5. Ensure normalization matches training

**Problem:** Simulation timeout

**Solution:**
- Reduce number of samples
- Check for FSM deadlock
- Verify done signal is asserted

### Validation Failures

**Problem:** VHDL vs Golden disagreement

**Solution:**
- Check dataset normalization consistency
- Verify Q4.11 conversion in both tools
- Compare intermediate layer activations
- Check for rounding differences

## File Structure

```
verification/
├── unit/
│   ├── tb_activation_relu.vhd
│   ├── tb_activation_sigmoid.vhd
│   ├── tb_inter_layer_buffer_64.vhd
│   ├── tb_inter_layer_buffer_32.vhd
│   └── tb_qnn_weight_memory.vhd
├── system/
│   ├── tb_qnn_fault_dataset_sequential.vhd
│   ├── tb_qnn_fault_dataset_parallel.vhd
│   └── dataset_test_vectors_pkg.vhd (generated)
└── VERIFICATION_GUIDE.md (this file)

tools/
├── dataset_to_vhdl.py
├── vhdl_validator.py
├── run_full_verification.py
├── golden_model.py
└── test_vector_generator.py

scripts/sim/
├── run_unit_tests.sh
└── run_system_tests.sh
```

## Testing Strategy

### Bottom-Up Approach

1. **Unit Tests First**
   - Verify each primitive component works correctly
   - If unit tests fail, debug before proceeding
   - Ensures building blocks are solid

2. **Integration Tests**
   - Use existing integration testbenches
   - Verify component interaction

3. **System Tests Last**
   - Test full network on dataset
   - Highest confidence in overall correctness

### Incremental Validation

1. Start with **small dataset** (100 samples)
   - Fast feedback
   - Easy to debug

2. Scale to **medium dataset** (1000 samples)
   - Better statistical confidence
   - Still manageable simulation time

3. Finally, **full dataset** (12001 samples)
   - Production validation
   - May take significant simulation time

## Continuous Integration

### Recommended CI Workflow

```yaml
# .github/workflows/verification.yml
name: Verification

on: [push, pull_request]

jobs:
  unit-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Install GHDL
        run: sudo apt-get install ghdl
      - name: Run unit tests
        run: cd scripts/sim && ./run_unit_tests.sh

  system-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Install dependencies
        run: |
          sudo apt-get install ghdl
          pip install numpy pandas
      - name: Run system tests
        run: cd scripts/sim && ./run_system_tests.sh 100
```

## Next Steps

After successful verification:

1. **Synthesis** - Synthesize design for target FPGA/ASIC
2. **Timing Analysis** - Verify timing closure at target frequency
3. **Resource Utilization** - Check LUT/FF usage
4. **Power Analysis** - Estimate power consumption
5. **Formal Verification** - Optional: formal property checking

## References

- [PROJECT_STATUS.md](../PROJECT_STATUS.md) - Overall project status
- [README.md](../README.md) - Project overview
- [RTL Documentation](../rtl/README.md) - RTL module descriptions

---

*Last Updated: 2026-02-02*
