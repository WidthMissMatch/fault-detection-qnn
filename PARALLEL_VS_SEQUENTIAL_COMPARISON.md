# QNN Architecture Comparison: Parallel vs Sequential

**Target FPGA:** Xilinx ZCU106 (xczu7ev-ffvc1156-2-e)
**Neural Network:** 6 -> 64 -> 32 -> 1 (Q4.11 fixed-point, fault detection QNN)
**Tool:** Vivado 2025.1
**Clock:** 100 MHz (10 ns period)

---

## Resource Utilization Summary

| Resource        | Sequential (`qnn_top`) | Parallel (`qnn_top_fast`) | ZCU106 Available | Seq. Util% | Par. Util%    |
|-----------------|----------------------:|-------------------------:|-----------------:|----------:|-------------:|
| CLB LUTs        |                 7,718 |                    2,440 |          230,400 |     3.35% |        1.06% |
| Flip-Flops      |                 9,380 |                    3,109 |          460,800 |     2.04% |        0.67% |
| DSP48E2         |                     3 |                    2,464 |            1,728 |     0.17% |      142.59% |
| Block RAM       |                     0 |                        0 |              312 |     0.00% |        0.00% |
| URAM            |                     0 |                        0 |               96 |     0.00% |        0.00% |
| Bonded I/O      |                   118 |                      118 |              360 |    32.78% |       32.78% |

> **Sequential** numbers are from post-implementation (routed). **Parallel** numbers are **user-provided actual data**. The parallel design requires 2,464 DSPs (142.6% of ZCU106's 1,728), so it **cannot be implemented** on this device. Note: parallel LUT/FF counts are lower than sequential because weights are embedded as constants, eliminating weight ROM and FSM overhead.

---

## DSP Breakdown by Layer

### Sequential (1 DSP per layer = time-shared MAC)

| Layer | Operation | Neurons | Inputs | MACs | DSPs Used | Strategy |
|-------|-----------|---------|--------|------|-----------|----------|
| Layer 1 | 6 -> 64 (ReLU) | 64 | 6 | 384 | **1** | Sequential MAC over 384 cycles |
| Layer 2 | 64 -> 32 (ReLU) | 32 | 64 | 2,048 | **1** | Sequential MAC over 2,048 cycles |
| Layer 3 | 32 -> 1 (Sigmoid) | 1 | 32 | 32 | **1** | Sequential MAC over 32 cycles |
| **Total** | | **97** | | **2,464** | **3** | |

### Parallel (1 DSP per MAC operation = all MACs in parallel)

| Layer | Operation | Neurons | Inputs | MACs | DSPs Needed | Strategy |
|-------|-----------|---------|--------|------|-------------|----------|
| Layer 1 | 6 -> 64 (ReLU) | 64 | 6 | 384 | **384** | All 64 neurons x 6 inputs simultaneously |
| Layer 2 | 64 -> 32 (ReLU) | 32 | 64 | 2,048 | **2,048** | All 32 neurons x 64 inputs simultaneously |
| Layer 3 | 32 -> 1 (Sigmoid) | 1 | 32 | 32 | **32** | Single neuron x 32 inputs simultaneously |
| **Total** | | **97** | | **2,464** | **2,464** | |

---

## Performance Comparison

| Metric | Sequential | Parallel | Ratio |
|--------|-----------|----------|-------|
| Inference Latency | **2,686 cycles** (26.86 us) | **10 cycles** (100 ns) | 269x faster |
| Throughput | ~37,200 inferences/sec | ~100,000,000 inferences/sec | 2,688x higher |
| Fmax (achieved) | 100 MHz (WNS = +1.036 ns) | N/A (cannot implement) | - |
| Max Fmax (estimated) | ~111 MHz | ~100 MHz (longer critical paths) | - |

### Latency Breakdown (Sequential)

| Phase | Cycles | Notes |
|-------|--------|-------|
| Layer 1 MAC | 384 + pipeline flush | 6 inputs x 64 neurons, 3-stage pipe |
| Buffer 1 Write | 64 | Transfer 64 values |
| Layer 2 MAC | 2,048 + pipeline flush | 64 inputs x 32 neurons |
| Buffer 2 Write | 32 | Transfer 32 values |
| Layer 3 MAC | 32 + pipeline flush | 32 inputs x 1 neuron |
| Sigmoid + Output | ~10 | Activation + valid |
| **Total** | **~2,686** | Measured from testbench |

---

## Power Consumption

| Metric | Sequential (post-impl) | Parallel (user-provided) |
|--------|----------------------:|--------------------:|
| Total On-Chip Power | **0.683 W** | **307.01 W** |
| Dynamic Power | 0.091 W | ~306.42 W |
| Device Static Power | 0.592 W | ~0.592 W |
| Junction Temperature | 25.7 C | 125 C |

### Sequential Power by Hierarchy (Post-Implementation)

| Module | Power (W) | % of Dynamic |
|--------|-----------|-------------|
| U_LAYER1 (6->64) | 0.047 | 51.6% |
| U_LAYER2 (64->32) | 0.036 | 39.6% |
| U_BUFFER1 | 0.003 | 3.3% |
| U_LAYER3 (32->1) | 0.001 | 1.1% |
| U_BUFFER2 | 0.001 | 1.1% |
| Other | 0.003 | 3.3% |
| **Total Dynamic** | **0.091** | **100%** |

---

## Design Architecture Choices

### Sequential Design (`qnn_top`)

**Strategy:** Time-multiplexed MAC with 3-stage pipeline

```
For each output neuron:
  Stage 1: Register weight[i] and input[i]     (cycle N)
  Stage 2: Multiply weight * input              (cycle N+1)
  Stage 3: Accumulate product into 32-bit sum   (cycle N+2)
  Then: Add bias, apply activation, store result
```

**Key Design Decisions:**
1. **Single DSP per layer** - One multiplier reused across all MAC operations
2. **3-stage pipelined MAC** - Overlaps register/multiply/accumulate for throughput
3. **32-bit accumulator (truncated from 64-bit)** - Matches parallel behavior by truncating to 32 bits before extracting Q4.11 result, allowing natural overflow rather than saturation
4. **Inter-layer buffers** - Register arrays (not BRAM) store intermediate activations
5. **FSM controller** - Central `qnn_controller_fsm` sequences layers: IDLE -> L1 -> BUF1 -> L2 -> BUF2 -> L3 -> DONE
6. **Weight ROM** - Shared `qnn_weight_memory` addressed by layer/neuron/input indices

**Pros:**
- Minimal resource usage (3 DSPs, 3.35% LUT)
- Low power (0.091 W dynamic)
- Easily fits on any Zynq UltraScale+ device
- Room for multiple QNN instances or other logic

**Cons:**
- 2,686 cycle latency per inference
- ~37K inferences/sec throughput
- Not suitable for real-time applications requiring sub-microsecond response

### Parallel Design (`qnn_top_fast`)

**Strategy:** Fully unrolled combinational MAC with registered output

```
All neurons computed simultaneously:
  For each layer, all output neurons:
    accum[n] = SUM(weight[n][i] * input[i]) for all i  (single cycle)
    result[n] = activate(accum[n] + bias[n])
```

**Key Design Decisions:**
1. **One DSP per multiplication** - Every weight*input product gets its own DSP48E2
2. **Combinational accumulation** - All products summed in a single combinational tree
3. **Single-cycle layer computation** - Each layer completes in ~1-2 clock cycles
4. **Direct weight embedding** - Weights hardcoded as constants (no memory lookup)
5. **Same controller FSM** - Shared `qnn_controller_fsm` but layers complete instantly

**Pros:**
- 10 cycle inference latency (100 ns at 100 MHz)
- ~100M inferences/sec throughput
- Near-zero latency for real-time control loops

**Cons:**
- Requires 2,464 DSPs (142.6% of ZCU106 capacity)
- 307.01 W total power at 125 C junction temperature
- Cannot be implemented on ZCU106
- Would need a larger FPGA (e.g., VU9P with 6,840 DSPs) for clean implementation

---

## Functional Equivalence

Both architectures produce **bit-identical outputs** for the same inputs:

| Test Case | Input Description | Sequential Output | Parallel Output | Match |
|-----------|------------------|-------------------|-----------------|-------|
| Test 1 | Balanced currents | 0.5498 | 0.5498 | Yes |
| Test 2 | High current fault | 1.1187 | 1.1187 | Yes |
| Test 3 | All zeros | 0.7192 | 0.7192 | Yes |
| Test 4 | Max values | 1.0000 | 1.0000 | Yes |
| Test 5 | Mixed signs | 1.0791 | 1.0791 | Yes |

Verified via GHDL simulation with identical test vectors. The sequential design required fixes to achieve this:
- Dual-driver resolution on accumulator, pipe2_valid, pipe3_valid signals
- Accumulator clear timing (r_accum_clear deasserted during MAC_COMPUTE)
- 32-bit truncation before shift (matching parallel's natural 32-bit accumulator behavior)

---

## Recommendation

| Use Case | Recommended Architecture |
|----------|------------------------|
| Fault detection (ms-level response OK) | **Sequential** - fits easily, low power |
| Real-time protection relay (<1 us) | **Parallel** - but needs larger FPGA |
| Multi-channel monitoring (N instances) | **Sequential** - can fit ~50 instances on ZCU106 |
| Edge deployment (power-constrained) | **Sequential** - 0.091 W dynamic |
| Research/prototyping | **Sequential** - implementable on ZCU106 |

For the ZCU106 board, the **sequential architecture is the only viable option**. The parallel design requires 2,464 DSPs (142.6% of the 1,728 available) and consumes 307 W at 125 C junction temperature. A hybrid K-way parallel approach (see `QNN_THREE_PROJECT_COMPARISON.md`) could provide a middle ground with ~16x speedup at <3% DSP utilization.
