# Fault Detection QNN - Hardware Implementation

## Overview

Hardware implementation of a Quantized Neural Network (QNN) for fault detection in power systems using Q4.11 fixed-point arithmetic.

### Architecture
```
6 inputs → 64 → 32 → 1 output
```

- **Layer 0 (Dense)**: 6 → 64 with ReLU activation
- **Layer 1 (Dense)**: 64 → 32 with ReLU activation
- **Layer 2 (Dense)**: 32 → 1 with Sigmoid activation

### Specifications

| Metric | Value |
|--------|-------|
| **Parameters** | 2,561 total |
| | - Layer 0: 6×64 + 64 = 448 |
| | - Layer 1: 64×32 + 32 = 2,080 |
| | - Layer 2: 32×1 + 1 = 33 |
| **Data Format** | Q4.11 fixed-point (16-bit) |
| **Accuracy (Python)** | 98.6% (from training) |
| **Dataset** | detect_dataset.csv (12,001 samples) |

## Directory Structure

```
fault_detection_qnn/
├── src/
│   ├── rtl/                           # VHDL RTL sources
│   │   ├── fixed_point_pkg.vhd        # Q4.11 utilities & functions
│   │   ├── activation_relu.vhd        # ReLU activation unit
│   │   ├── activation_sigmoid.vhd     # Sigmoid activation (piecewise)
│   │   ├── layer_engine_64_6.vhd      # Layer 0 engine (6→64)
│   │   ├── layer_engine_32_64.vhd     # Layer 1 engine (64→32)
│   │   ├── layer_engine_1_32.vhd      # Layer 2 engine (32→1)
│   │   ├── inter_layer_buffer_64.vhd  # Buffer between L0-L1
│   │   ├── inter_layer_buffer_32.vhd  # Buffer between L1-L2
│   │   ├── qnn_weight_memory.vhd      # Weight/bias storage
│   │   ├── qnn_controller_fsm.vhd     # FSM controller
│   │   └── qnn_top.vhd                # Top-level integration
│   └── sim/                           # VHDL testbenches
│       └── tb_qnn_top.vhd             # Top-level testbench
├── python/                            # Python tools
│   ├── weight_converter.py            # Convert weights to VHDL
│   ├── golden_model.py                # Python reference model
│   └── test_vector_generator.py       # Generate test vectors
├── weights/                           # Weight data
│   └── weights_Q4_11.vhd              # VHDL weight package
└── README.md                          # This file
```

## Implementation Details

### Fixed-Point Format: Q4.11

- **Total width**: 16 bits (signed)
- **Integer bits**: 4 (including sign)
- **Fractional bits**: 11
- **Range**: -8.0 to +7.999511719
- **Resolution**: 2^-11 = 0.000488281

### Layer Engines

Each layer engine implements:
```
output = activation(W × input + bias)
```

#### Layer Engine Design Pattern

1. **Matrix Multiplication**:
   - Behavioral implementation (sequential multiply-accumulate)
   - For layers larger than hardware MAC array, split into blocks

2. **Bias Addition**:
   - Saturating add in Q4.11 format

3. **Activation**:
   - ReLU: max(0, x)
   - Sigmoid: Piecewise linear approximation (5 regions)

### Activation Functions

#### ReLU (Rectified Linear Unit)
```vhdl
if x < 0 then
    output = 0
else
    output = x
end if
```

#### Sigmoid (Piecewise Linear Approximation)

Matches true sigmoid closely while being hardware-efficient:

| Region | Condition | Output |
|--------|-----------|--------|
| 1 | x < -4 | 0 |
| 2 | -4 ≤ x < -2 | 0.125 + 0.0625×x |
| 3 | -2 ≤ x < 2 | 0.5 + 0.125×x |
| 4 | 2 ≤ x < 4 | 0.875 + 0.0625×x |
| 5 | x ≥ 4 | 1 |

### Controller FSM

State machine orchestrates data flow through all layers:

```
IDLE → LAYER1_COMPUTE → LAYER1_WAIT → BUFFER1_WRITE →
       LAYER2_COMPUTE → LAYER2_WAIT → BUFFER2_WRITE →
       LAYER3_COMPUTE → LAYER3_WAIT → OUTPUT_READY → DONE
```

### Weight Memory

Weights are hardcoded in VHDL package (generated from Python):
- Layer 0: 6×64 matrix split into two 6×32 blocks
- Layer 1: 64×32 matrix split into two 32×32 blocks
- Layer 2: 32×1 vector

## Python Tools

### 1. Weight Converter (`weight_converter.py`)

Converts quantized weights from meghalya directory to VHDL package:

```bash
python3 python/weight_converter.py
```

**Input**: `/home/arunupscee/Desktop/xtortion/qnn_64_32_16_2_1/meghalya/fault_detection_model_weights_quantized/`

**Output**: `weights/weights_Q4_11.vhd`

**Conversion**:
- Loads .npy weight files
- Converts to Q4.11 integer format (multiply by 2^11)
- Generates VHDL package with typed arrays

### 2. Golden Model (`golden_model.py`)

Python reference implementation for verification:

```python
from golden_model import FaultDetectionQNN

# Float model
model_float = FaultDetectionQNN(use_fixed_point=False)
model_float.load_weights(weight_dir)
output = model_float.predict(input_vector)

# Fixed-point model (matches VHDL)
model_fixed = FaultDetectionQNN(use_fixed_point=True)
model_fixed.load_weights(weight_dir)
output = model_fixed.predict(input_vector)
```

### 3. Test Vector Generator (`test_vector_generator.py`)

Generates VHDL testbench with expected outputs:

```bash
python3 python/test_vector_generator.py
```

Creates `src/sim/tb_qnn_top.vhd` with embedded test vectors and expected results.

## Compilation & Simulation

### GHDL Compilation

All RTL files compile successfully with GHDL:

```bash
cd fault_detection_qnn

# Compile packages
ghdl -a --std=08 src/rtl/fixed_point_pkg.vhd
ghdl -a --std=08 weights/weights_Q4_11.vhd

# Compile components
ghdl -a --std=08 src/rtl/activation_relu.vhd
ghdl -a --std=08 src/rtl/activation_sigmoid.vhd
ghdl -a --std=08 src/rtl/inter_layer_buffer_32.vhd
ghdl -a --std=08 src/rtl/inter_layer_buffer_64.vhd

# Compile layer engines
ghdl -a --std=08 src/rtl/layer_engine_64_6.vhd
ghdl -a --std=08 src/rtl/layer_engine_32_64.vhd
ghdl -a --std=08 src/rtl/layer_engine_1_32.vhd

# Compile infrastructure
ghdl -a --std=08 src/rtl/qnn_weight_memory.vhd
ghdl -a --std=08 src/rtl/qnn_controller_fsm.vhd
ghdl -a --std=08 src/rtl/qnn_top.vhd

# Compile testbench
ghdl -a --std=08 src/sim/tb_qnn_top.vhd
ghdl -e --std=08 tb_qnn_top
```

### Simulation Status

**Current Status**: ⚠️ Simulation runtime is very long

The current layer engine implementations are **behavioral** and process outputs sequentially (one per clock cycle). This results in:
- Layer 0: ~64+ cycles
- Layer 1: ~64+ cycles
- Layer 2: ~32+ cycles
- **Total**: ~160+ cycles per inference (minimum)

### Optimization Needed

For practical simulation and synthesis, the layer engines need optimization:

1. **Parallelization**: Process multiple outputs per cycle
2. **Pipeline**: Overlap computation of different layers
3. **Hardware MAC arrays**: Use DSP slices efficiently
4. **Memory optimization**: Better weight access patterns

## Integration with 32×32 Matrix Engine

The plan called for using the existing 32×32 matrix engine from:
```
/home/arunupscee/Desktop/xtortion/matrix_enginee_32x32/
```

### Current Status

The layer engines are implemented as **behavioral models** (sequential MAC operations).

### Integration Strategy (Future Work)

To integrate the 32×32 matrix engine:

1. **Layer 0 (6→64)**:
   - Split into two 6×32 operations
   - Run sequentially or instantiate two engines

2. **Layer 1 (64→32)**:
   - Transpose and run as 32×32 matrix-vector
   - Process in two passes (first 32 inputs, then accumulate second 32)

3. **Layer 2 (32→1)**:
   - Simple dot product (can use 32-element MAC array)

### Matrix Engine Interface Notes

The 32×32 matrix engine uses:
- Serial weight loading interface
- Serial input vector loading
- Configurable dimensions (1-32 × 1-32)
- Output valid signaling

Integration requires:
- Loading weights during initialization
- Streaming inputs
- Capturing outputs with proper control signals

## Top-Level Interface

### Ports

```vhdl
entity qnn_top is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        i_start  : in  std_logic;
        o_done   : out std_logic;
        o_ready  : out std_logic;
        i_input  : in  std_logic_vector(95 downto 0);   -- 6 × 16-bit
        o_output : out std_logic_vector(15 downto 0);   -- 1 × 16-bit
        o_valid  : out std_logic
    );
end entity;
```

### Operation

1. Wait for `o_ready = '1'`
2. Apply input vector to `i_input`
3. Pulse `i_start` for one cycle
4. Wait for `o_done = '1'`
5. Read result from `o_output` when `o_valid = '1'`

## Verification Status

| Component | GHDL Compile | GHDL Elaborate | Simulation |
|-----------|--------------|----------------|------------|
| fixed_point_pkg | ✅ | ✅ | ✅ |
| activation_relu | ✅ | ✅ | - |
| activation_sigmoid | ✅ | ✅ | - |
| layer_engine_64_6 | ✅ | ✅ | - |
| layer_engine_32_64 | ✅ | ✅ | - |
| layer_engine_1_32 | ✅ | ✅ | - |
| inter_layer_buffer_* | ✅ | ✅ | - |
| qnn_weight_memory | ✅ | ✅ | - |
| qnn_controller_fsm | ✅ | ✅ | - |
| qnn_top | ✅ | ✅ | ⏳ |

Legend:
- ✅ Complete
- ⏳ In progress (runtime too long)
- - Not yet tested

## Next Steps

### Phase 1 Completion (Fault Detection)

1. **Optimize Layer Engines**:
   - Parallelize MAC operations
   - Use pipelining
   - Reduce latency

2. **Unit Testing**:
   - Create individual testbenches for each layer engine
   - Verify against Python golden model
   - Test edge cases (overflow, underflow, saturation)

3. **Integration Testing**:
   - Verify end-to-end inference
   - Compare with Python results
   - Accuracy analysis

4. **Synthesis**:
   - Target Xilinx Zynq UltraScale+
   - Resource utilization report
   - Timing closure at 100 MHz

### Phase 2: Stability QNN

Once Fault Detection is verified, implement Stability QNN:
- **Architecture**: 12 → 64 → 32 → 1
- **Reuse**: Layer 1, Layer 2, buffers, FSM (identical)
- **New**: Layer 0 engine (12→64 instead of 6→64)

### Phase 3: Fault Classification QNN

Final model:
- **Architecture**: 6 → 128 → 64 → 6
- **Reuse**: Control patterns, buffer concepts
- **New**: All layer engines (different sizes), softmax activation

## Files Created

### RTL (VHDL)
- ✅ `fixed_point_pkg.vhd` - Q4.11 utilities
- ✅ `activation_relu.vhd` - ReLU activation
- ✅ `activation_sigmoid.vhd` - Sigmoid activation
- ✅ `layer_engine_64_6.vhd` - Layer 0 (6→64)
- ✅ `layer_engine_32_64.vhd` - Layer 1 (64→32)
- ✅ `layer_engine_1_32.vhd` - Layer 2 (32→1)
- ✅ `inter_layer_buffer_64.vhd` - 64-element buffer
- ✅ `inter_layer_buffer_32.vhd` - 32-element buffer
- ✅ `qnn_weight_memory.vhd` - Weight storage
- ✅ `qnn_controller_fsm.vhd` - Control FSM
- ✅ `qnn_top.vhd` - Top-level integration

### Testbenches
- ✅ `tb_qnn_top.vhd` - Top-level testbench

### Python Tools
- ✅ `weight_converter.py` - Weight conversion
- ✅ `golden_model.py` - Reference implementation
- ✅ `test_vector_generator.py` - Test vector generation

### Data
- ✅ `weights_Q4_11.vhd` - Generated weight package

## Known Issues

1. **Simulation Performance**:
   - Current implementation is very slow
   - Need optimized MAC operations for practical simulation

2. **Matrix Engine Integration**:
   - Behavioral layer engines don't use the 32×32 matrix engine yet
   - Integration requires interface adaptation

3. **Testbench Runtime**:
   - Top-level simulation times out
   - Need faster implementation or smaller unit tests

## References

- **Weight Source**: `/home/arunupscee/Desktop/xtortion/qnn_64_32_16_2_1/meghalya/fault_detection_model_weights_quantized/`
- **Matrix Engine**: `/home/arunupscee/Desktop/xtortion/matrix_enginee_32x32/`
- **Pattern Reference**: `/home/arunupscee/Desktop/xtortion/matrix_neuron/`

## License

This implementation is part of the QNN hardware acceleration project.

---

**Status**: Phase 1 - RTL Complete, Optimization Needed
**Last Updated**: 2026-01-20
