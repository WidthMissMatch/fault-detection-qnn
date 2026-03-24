# System Tests

Full system testbenches for end-to-end validation with datasets.

## Planned Tests

- [ ] `tb_qnn_fault_dataset.vhd` - Test with full fault detection dataset
- [ ] `tb_qnn_performance.vhd` - Performance benchmarking
- [ ] `tb_qnn_corner_cases.vhd` - Edge case validation
- [ ] `tb_qnn_variant_comparison.vhd` - Compare sequential vs parallel variants

## Test Approach

System tests verify:
1. Complete inference pipeline (6 inputs → 1 output)
2. Accuracy against golden model
3. Performance metrics (latency, throughput)
4. Dataset validation (all samples from detect_dataset.csv)

## Expected Behavior

**Architecture**: 6 → 64 (ReLU) → 32 (ReLU) → 1 (Sigmoid)

**Input**: 6 normalized power system fault features
**Output**: Binary fault detection (0 = no fault, 1 = fault detected)

## Running System Tests

```bash
cd scripts/build
./compile_and_run.sh system tb_qnn_fault_dataset
```

## Dataset Testing

Use Python tool to validate against full dataset:

```bash
cd tools
python test_on_dataset.py
```
