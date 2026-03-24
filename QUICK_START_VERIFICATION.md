# Quick Start: Verification

Fast guide to run verification tests on the Fault Detection QNN.

## Prerequisites

```bash
# Install GHDL (VHDL simulator)
sudo apt-get install ghdl

# Install Python dependencies
pip install numpy pandas

# Verify dataset exists
ls "/home/arunupscee/Desktop/xtortion/qnn_64_32_16_2_1/Electrical Fault detection and classification/detect_dataset.csv"
```

## Quick Tests (5 minutes)

### 1. Unit Tests
Test individual components:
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

### 2. System Tests (100 samples)
Quick validation with small dataset:
```bash
cd scripts/sim
./run_system_tests.sh 100
```

Expected output:
```
Accuracy: ≥99.00%
✓ ALL SYSTEM TESTS PASSED!
```

## Full Verification (30-60 minutes)

### Option A: Medium Dataset (1000 samples)
```bash
cd tools
python3 run_full_verification.py --samples 1000 --variant parallel
```

### Option B: Full Dataset (12,001 samples)
```bash
cd tools
python3 run_full_verification.py --samples 12001 --variant both
```

## What Gets Tested

### Unit Tests (5 testbenches)
1. ✓ ReLU activation (7 test cases)
2. ✓ Sigmoid activation (20+ test cases)
3. ✓ 64-element buffer
4. ✓ 32-element buffer
5. ✓ Weight memory

### System Tests (2 testbenches)
1. ✓ Sequential variant (qnn_top)
2. ✓ Parallel variant (qnn_top_fast)

### Validation
- ✓ VHDL vs Dataset labels
- ✓ VHDL vs Python golden model
- ✓ Accuracy metrics (precision, recall, F1)
- ✓ Performance metrics (cycles/inference)

## Success Criteria

- ✅ All unit tests pass
- ✅ Accuracy ≥ 99%
- ✅ VHDL vs Golden agreement ≥ 99%
- ✅ No simulation errors

## Troubleshooting

### Unit test fails
```bash
# Check logs in /tmp/
cat /tmp/tb_activation_relu_sim.log
```

### System test fails
```bash
# Check simulation log
cat sim_sequential_100.log

# Run with fewer samples
./run_system_tests.sh 10
```

### Python error
```bash
# Check dependencies
pip install --upgrade numpy pandas

# Verify dataset path
ls -la "/home/arunupscee/Desktop/xtortion/qnn_64_32_16_2_1/Electrical Fault detection and classification/detect_dataset.csv"
```

## Output Files

After running tests:
```
fault_detection_qnn/
├── sim_sequential_1000.log       # Sequential simulation log
├── sim_parallel_1000.log         # Parallel simulation log
├── verification_report_*.md      # Validation reports
└── /tmp/tb_*.log                 # Unit test logs
```

## Expected Performance

| Test Type | Samples | Duration | Notes |
|-----------|---------|----------|-------|
| Unit Tests | N/A | ~30 sec | All 5 testbenches |
| System (Quick) | 100 | ~1 min | Smoke test |
| System (Medium) | 1000 | ~10 min | Good validation |
| System (Full) | 12,001 | ~2 hours | Production test |

## Next Steps

After verification passes:
1. Review `verification_report_*.md`
2. Update `PROJECT_STATUS.md`
3. Proceed to synthesis

## More Information

- Full documentation: `verification/VERIFICATION_GUIDE.md`
- Implementation details: `IMPLEMENTATION_SUMMARY.md`
- Project status: `PROJECT_STATUS.md`

---

**Quick Links:**
- [Main README](README.md)
- [Verification Guide](verification/VERIFICATION_GUIDE.md)
- [Implementation Summary](IMPLEMENTATION_SUMMARY.md)
