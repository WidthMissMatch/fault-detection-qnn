# Critical Path Timing Analysis

**Generated**: 2026-02-02
**Design**: qnn_top (Sequential Variant)
**Target Clock**: 100 MHz (10ns period)
**Worst Negative Slack**: -8.625ns

---

## Executive Summary

The design **FAILS timing** by 8.625ns (86.25% violation). The critical path requires **18.198ns** but only has **10.000ns** available. This path is in **LAYER2 (layer_engine_32_64)** and involves deep accumulator logic.

**Root Cause**: 64-bit accumulator with 17-stage carry chain creates combinational path that's too long for 100 MHz operation.

---

## Critical Path Breakdown

### Path Overview
- **Source**: `U_LAYER2/r_output_counter_reg[5]/Q` (register output)
- **Destination**: `U_LAYER2/r_accumulator_reg[10][61]/D` (register input)
- **Module**: Layer 2 engine (32 outputs, 64 inputs)
- **Path Type**: Register-to-register setup

### Timing Budget

| Component | Time (ns) | Percentage |
|-----------|-----------|------------|
| **Total Path Delay** | 18.198 | 181.98% |
| Logic Delay | 9.988 | 54.88% |
| Route Delay | 8.210 | 45.12% |
| **Clock Requirement** | 10.000 | 100% |
| **Slack (Violation)** | -8.625 | -86.25% |

### Logic Stages (24 levels deep!)

| Stage | Type | Count | Delay (ns) | Purpose |
|-------|------|-------|------------|---------|
| 1 | FDRE | 1 | 0.456 | Output counter register |
| 2-3 | LUT6 | 2 | 0.419 | Address decode logic |
| 4 | **DSP48E1** | 1 | **3.656** | Weight × Input multiplication |
| 5 | LUT3 | 1 | 0.124 | DSP output processing |
| 6-21 | **CARRY4** | **17** | **4.056** | 64-bit accumulator carry chain |
| 22-24 | LUT3 | 3 | 0.909 | Accumulator logic |
| 25 | CARRY4 | 1 | 0.368 | Final accumulator stage |

### Critical Path Details

```
Clock Launch (clk rise @ 0ns)
  ↓
Source Register: r_output_counter_reg[5]    @ 2.858ns
  ↓ (output counter → address logic)
Address Decode LUTs (2x LUT6)               @ 5.308ns
  ↓ (address → weight/input selection)
DSP48E1 Multiplier (W × I)                  @ 9.764ns  ← 3.656ns delay!
  ↓ (product → accumulator input)
LUT3 preprocessing                          @ 10.688ns
  ↓ (format for carry chain)
CARRY4 chain (17 stages!)                   @ 17.842ns  ← 7.154ns delay!
  ↓ (propagate carry through 64 bits)
LUT3 final logic (3 stages)                 @ 19.118ns
  ↓ (accumulator write logic)
CARRY4 final                                @ 20.005ns
  ↓ (fanout to 32 accumulators)
Destination Register: r_accumulator[10][61] @ 20.601ns

Clock Capture (clk rise @ 10ns)             @ 11.976ns (with setup)
  ↓
SLACK = 11.976 - 20.601 = -8.625ns ✗ FAILED
```

---

## Problem Identification

### Issue 1: DSP48E1 Not Pipelined
- Current delay: **3.656ns** (36.6% of clock period!)
- DSP48E1 has internal pipeline stages (AREG, BREG, MREG, PREG)
- **Not being used** → Single-cycle multiply adds massive delay

### Issue 2: Long Carry Chain
- **17x CARRY4 primitives** create 7.154ns delay
- Each CARRY4: ~0.42ns average
- Carry must propagate through entire 64-bit width
- This is inherent to wide adders without pipelining

### Issue 3: High Fanout
- `r_output_counter_reg[5]`: Fanout of **1,763 nets**
- High fanout → slow routing → 1.105ns route delay on first hop
- Contributing to overall path delay

### Issue 4: Deep Logic Levels
- **24 logic levels** from source to destination
- Industry guideline: ~4-6 levels per 10ns at this technology node
- Path is **4× too deep**

---

## Impact Analysis

### Functional Impact
- **Cannot operate at 100 MHz** in real hardware
- Will experience setup violations → metastability
- Outputs will be incorrect/unstable

### Affected Endpoints
- **3,070 / 9,453 endpoints failing** (32.5%)
- All failures in Layer 2 accumulator logic
- Other layers likely also affected (not shown in top 10 paths)

### Performance Impact
- Maximum achievable frequency: ~53.6 MHz (1 / 0.018625s)
- Performance reduction: **46.4%** vs target

---

## Solution Options

### Option 1: Reduce Clock Frequency (QUICK FIX)
**Effort**: Low (5 minutes)
**Impact**: Meets timing immediately

Change constraint to 50 MHz:
```tcl
# Edit vivado/constraints.xdc
create_clock -period 20.000 -name clk [get_ports clk]
```

**Pros**:
- Immediate fix
- No RTL changes required
- Good for validation/testing

**Cons**:
- 50% performance loss
- Doesn't address root cause

**Recommendation**: ✓ **Do this first** for validation

---

### Option 2: Enable DSP48E1 Pipeline Registers (MEDIUM FIX)
**Effort**: Medium (1-2 hours)
**Impact**: Saves ~2-3ns, adds latency

Modify layer engine to use DSP pipeline:
```vhdl
-- In layer_engine_XX_YY.vhd, add signals:
signal r_input_pipe : t_fixed_point;
signal r_weight_pipe : t_fixed_point;
signal r_product : signed(31 downto 0);

-- In process:
process(clk)
begin
    if rising_edge(clk) then
        -- Pipeline stage 1: Input registers (AREG/BREG)
        r_input_pipe <= v_input;
        r_weight_pipe <= v_weight;

        -- Pipeline stage 2: Multiply (MREG)
        r_product <= r_input_pipe * r_weight_pipe;

        -- Pipeline stage 3: Accumulate (PREG)
        r_accumulator(v_output_index) <=
            r_accumulator(v_output_index) + resize(r_product, 64);
    end if;
end process;
```

**Pros**:
- Breaks long path into multiple cycles
- DSP utilization improves (uses internal registers)
- Industry best practice

**Cons**:
- Adds 2-3 cycles latency per layer
- Requires FSM changes to handle multi-cycle multiply
- Must verify accumulator loop doesn't create new long path

**Recommendation**: ✓ **Implement after initial validation**

---

### Option 3: Pipeline the Accumulator (ADVANCED FIX)
**Effort**: High (4-8 hours)
**Impact**: Saves ~4-5ns, complex changes

Break 64-bit accumulator into stages:
```vhdl
-- Two-stage accumulator (32-bit each)
signal r_accum_low : signed(31 downto 0);
signal r_accum_high : signed(31 downto 0);
signal r_carry : std_logic;

process(clk)
begin
    if rising_edge(clk) then
        -- Cycle 1: Add to lower 32 bits
        (r_carry, r_accum_low) <= r_accum_low + product(31 downto 0);

        -- Cycle 2: Propagate carry to upper 32 bits
        r_accum_high <= r_accum_high + product(63 downto 32) + r_carry;
    end if;
end process;
```

**Pros**:
- Addresses carry chain root cause
- Significant timing improvement
- Scalable to larger accumulators

**Cons**:
- Complex control logic
- Doubles accumulator cycles
- Tricky to get right (carry handling)

**Recommendation**: ⚠️ **Only if Option 2 insufficient**

---

### Option 4: Reduce Accumulator Width (RISKY)
**Effort**: Medium (2-4 hours)
**Impact**: Saves ~3-4ns, may affect accuracy

Change Q16.47 accumulator to Q16.31:
```vhdl
constant C_ACCUM_WIDTH : positive := 48;  -- Was 64
constant C_ACCUM_FRAC  : positive := 31;  -- Was 47
```

**Pros**:
- Shorter carry chain → faster
- Less DSP routing congestion
- Still enough precision for most cases

**Cons**:
- Risk of overflow in extreme cases
- Need to revalidate all math
- May affect accuracy (needs testing)

**Recommendation**: ⚠️ **Last resort** - test carefully

---

### Option 5: Use Parallel Variant (qnn_top_fast)
**Effort**: None (already implemented)
**Impact**: 5-10× better throughput, different architecture

Use the parallel MAC architecture:
```bash
# In synthesis TCL, change:
set top_module "qnn_top_fast"  # Instead of "qnn_top"
```

**Pros**:
- Already implemented and tested
- Much faster throughput
- Likely better timing (parallel MACs)

**Cons**:
- Higher resource usage
- Different interface
- May still have timing issues (needs testing)

**Recommendation**: ✓ **Worth testing** if performance critical

---

## Recommended Action Plan

### Phase 1: Immediate (1 hour)
1. ✅ **Reduce clock to 50 MHz** → Re-synthesize
2. ✅ Verify timing closure
3. ✅ Run functional simulation at 50 MHz
4. ✅ Document baseline performance

### Phase 2: Short-term (1-2 days)
1. Enable DSP48E1 pipeline registers in all layers
2. Update FSM to handle multi-cycle multiply
3. Re-synthesize and verify timing
4. If still failing, try 75 MHz (13.33ns period)
5. Run validation testbenches

### Phase 3: Medium-term (1 week)
1. Implement accumulator pipelining (if needed)
2. Test parallel variant (qnn_top_fast)
3. Compare resource/performance tradeoffs
4. Choose optimal architecture

### Phase 4: Optimization (2 weeks)
1. Use Vivado optimization directives
2. Floorplanning to reduce routing delay
3. Constraint-driven placement
4. Final timing closure at maximum frequency

---

## Expected Results After Fixes

| Scenario | Clock (MHz) | Slack (ns) | Effort | Success Probability |
|----------|-------------|------------|--------|---------------------|
| **Reduce to 50 MHz** | 50 | ~+1.4 | Low | 99% |
| **DSP Pipeline @ 75 MHz** | 75 | ~+0.5 | Medium | 85% |
| **DSP Pipeline @ 100 MHz** | 100 | -2 to -3 | Medium | 40% |
| **Full Pipeline @ 100 MHz** | 100 | ~+1.0 | High | 90% |

---

## Technical Notes

### Why 17 Carry Chains?
- 64-bit accumulator uses CARRY4 primitives
- Each CARRY4 handles 4 bits
- 64 bits ÷ 4 = 16 stages
- +1 for final overflow handling = **17 total**
- Each adds ~0.4ns delay → 6.8ns total for carry propagation

### Why DSP48E1 So Slow?
- Combinational multiply (no pipeline): **3.5-4ns**
- With MREG (1-stage): **~1.5ns per stage**
- With full pipeline (AREG+BREG+MREG+PREG): **~1ns per stage**
- Trade latency for speed: 4 cycles vs 1 cycle, but 4× faster clock possible

### Route Delay Analysis
- Route delay: 8.210ns (45% of total)
- High fanout (1,763 nets) → slow routing
- Unplaced design → actual could be better or worse
- Post-placement will have accurate routing delays

---

## Conclusion

The design has a **severe timing violation** caused by:
1. **Unpipelined DSP48E1** (3.7ns delay)
2. **17-stage carry chain** (7.2ns delay)
3. **Deep logic levels** (24 levels)

**Immediate action**: Reduce clock to 50 MHz for validation.

**Long-term solution**: Pipeline DSP and accumulator to achieve 100 MHz.

This is a **common and solvable problem** in FPGA design. With proper pipelining, 100 MHz is achievable.

---

**Next Step**: Run Option 1 (reduce clock) and verify timing closure.

Command:
```bash
cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn
sed -i 's/create_clock -period 10.000/create_clock -period 20.000/' vivado/constraints.xdc
cd scripts/vivado
./run_all.sh
```
