# Fault Detection QNN - Implementation Guide & PRD

**Project**: Power System Fault Detection QNN Reorganization
**Version**: 1.0
**Date**: 2026-02-02
**Status**: Ready for Execution

---

# Table of Contents

1. [Product Requirements Document (PRD)](#product-requirements-document-prd)
2. [Implementation Guide](#implementation-guide)
3. [Step-by-Step Execution](#step-by-step-execution)
4. [Integration Testing](#integration-testing)
5. [Troubleshooting](#troubleshooting)

---

# Product Requirements Document (PRD)

## Executive Summary

### Project Overview

**Objective**: Transform the Fault Detection QNN project from a flat, partially organized structure into a professionally organized, publication-ready FPGA implementation with dual-variant architecture (sequential and parallel).

**Current State**: Functional 6→64→32→1 QNN with 14 RTL files (both sequential and parallel variants), 2 existing testbenches, flat structure, build artifact in root.

**Target State**: Industry-standard hierarchical organization with proper variant separation, comprehensive build automation supporting both variants, professional documentation, and existing testbenches properly categorized.

### Business Goals

1. **Dual-Variant Showcase**: Demonstrate resource vs. performance tradeoffs
2. **Professional Presentation**: Ready for IEEE publication
3. **Open Source Ready**: GitHub release with clear structure
4. **Testbench Integration**: Leverage existing testbenches in new structure
5. **Industrial Standards**: Match FPGA industry best practices
6. **Educational Value**: Clear example of design space exploration

---

## Stakeholders

| Role | Responsibility | Success Criteria |
|------|---------------|------------------|
| **Project Owner** | Overall project success | Both variants work, clean organization |
| **RTL Engineer** | VHDL design integrity | All RTL compiles, both variants functional |
| **Verification Engineer** | Testbench integration | Existing tests run successfully |
| **Performance Analyst** | Variant comparison | Clear documentation of tradeoffs |
| **DevOps Engineer** | Build automation | Scripts support both variants |
| **Documentation Writer** | Dual-variant documentation | Clear explanation of both approaches |
| **Future Contributors** | Project maintainability | Easy to add new variants/features |

---

## Functional Requirements

### FR-1: Directory Organization

**Priority**: CRITICAL

**Description**: Reorganize all source files with special attention to sequential/parallel variant separation.

**Acceptance Criteria**:
- ✅ RTL files organized into: packages, primitives, memory, layers/{sequential,parallel}, control, top
- ✅ Existing testbenches moved to verification/integration/
- ✅ Python tools (4 files) in tools/
- ✅ Weights in data/weights/
- ✅ Build artifacts isolated in build/
- ✅ work-obj08.cf removed from root
- ✅ Clean root directory

**Dependencies**: None

**Testing**: File count verification (14 RTL + 2 testbenches + 4 Python), directory structure validation

---

### FR-2: Dual-Variant Build Automation

**Priority**: CRITICAL

**Description**: Create build scripts that support BOTH sequential and parallel variants.

**Acceptance Criteria**:
- ✅ compile_and_run.sh: Supports variant selection (sequential/parallel)
- ✅ compile_all.sh: Syntax check for both variants
- ✅ Scripts correctly handle variant-specific layer engines
- ✅ Scripts correctly select appropriate top-level (qnn_top vs qnn_top_fast)
- ✅ Testbench selection matches variant
- ✅ Clear error messages and variant identification

**Dependencies**: FR-1

**Testing**: Compile both variants successfully, run both testbenches

---

### FR-3: Testbench Integration

**Priority**: CRITICAL

**Description**: Integrate existing testbenches into new verification framework.

**Acceptance Criteria**:
- ✅ tb_qnn_top.vhd moved to verification/integration/
- ✅ tb_qnn_top_fast.vhd moved to verification/integration/
- ✅ Both testbenches compile and run successfully
- ✅ Testbenches accessible via build scripts
- ✅ Waveform generation works for both

**Dependencies**: FR-1, FR-2

**Testing**: Run both testbenches, verify waveform generation

---

### FR-4: Documentation

**Priority**: HIGH

**Description**: Create comprehensive documentation emphasizing dual-variant architecture.

**Acceptance Criteria**:
- ✅ README.md: Highlights both variants with comparison
- ✅ QUICK_START.md: Shows how to use each variant
- ✅ PROJECT_STATUS.md: Tracks both variants separately
- ✅ docs/architecture/system_overview.md: Detailed variant comparison
- ✅ docs/guides/simulation_guide.md: How to simulate both variants

**Dependencies**: FR-1, FR-2, FR-3

**Testing**: Documentation review, accuracy verification

---

### FR-5: Root Directory Cleanup

**Priority**: HIGH

**Description**: Remove stray build artifacts from root directory.

**Acceptance Criteria**:
- ✅ work-obj08.cf deleted
- ✅ Any *.o files deleted
- ✅ Root contains only: markdown files + organized directories
- ✅ Build artifacts only in build/ (gitignored)

**Dependencies**: FR-1

**Testing**: Root directory listing verification

---

### FR-6: Version Control Configuration

**Priority**: HIGH

**Description**: Configure .gitignore to handle dual-variant builds.

**Acceptance Criteria**:
- ✅ Build artifacts excluded
- ✅ Waveforms excluded
- ✅ Python cache excluded
- ✅ IDE files excluded
- ✅ Handles both sequential and parallel build outputs

**Dependencies**: FR-1

**Testing**: Git status verification

---

### FR-7: Verification Framework

**Priority**: MEDIUM

**Description**: Establish verification framework with existing tests + future placeholders.

**Acceptance Criteria**:
- ✅ verification/unit/ with README (future tests)
- ✅ verification/integration/ with 2 existing testbenches
- ✅ verification/system/ with README (future tests)
- ✅ Clear documentation of test hierarchy

**Dependencies**: FR-1, FR-3

**Testing**: Directory structure, testbench compilation

---

## Non-Functional Requirements

### NFR-1: Variant Clarity

**Requirement**: Users must clearly understand the difference between sequential and parallel variants.

**Metrics**:
- Documentation explicitly states tradeoffs
- Build scripts show which variant is being compiled
- Directory structure makes variant separation obvious

---

### NFR-2: Build Performance

**Requirement**: Build scripts must execute efficiently for both variants.

**Metrics**:
- Parallel variant compilation: < 15 seconds
- Sequential variant compilation: < 15 seconds
- Variant switching: < 5 seconds

---

### NFR-3: Testbench Preservation

**Requirement**: Existing testbenches must work exactly as before.

**Metrics**:
- No modifications to testbench functionality
- Same test coverage maintained
- Waveforms generated successfully

---

### NFR-4: Documentation Quality

**Requirement**: Dual-variant architecture must be clearly explained.

**Metrics**:
- Comparison tables for resource/performance
- Clear diagrams showing variant differences
- Usage examples for both variants

---

## Success Criteria

### Must Have (Critical)

1. ✅ All 14 RTL files successfully migrated and organized
2. ✅ Sequential/parallel layers properly separated
3. ✅ Both testbenches migrated to verification/integration/
4. ✅ All 4 Python tools migrated
5. ✅ Weight package migrated
6. ✅ Both variants compile successfully
7. ✅ Both testbenches run successfully
8. ✅ work-obj08.cf removed from root
9. ✅ Root directory clean

### Should Have (High Priority)

1. ✅ Variant-aware build scripts created
2. ✅ All 5 documentation files created with variant info
3. ✅ .gitignore configured
4. ✅ Verification framework structure established
5. ✅ Old directories removed

### Nice to Have (Medium Priority)

1. ✅ Performance comparison documented
2. ✅ Resource utilization estimates
3. ✅ Variant selection flowchart
4. ✅ Migration from sequential to parallel guide

---

## Timeline & Milestones

| Milestone | Duration | Completion Criteria |
|-----------|----------|---------------------|
| **M1: Planning** | Complete | REORGANIZATION_PLAN.md created ✅ |
| **M2: Backup** | 2 min | Backup verified |
| **M3: Directory Structure** | 5 min | All directories including layers/sequential & layers/parallel |
| **M4: File Migration** | 10 min | 14 RTL files organized, variants separated |
| **M5: Testbench Migration** | 3 min | 2 testbenches in verification/integration/ |
| **M6: Build Scripts** | 15 min | Variant-aware scripts created and tested |
| **M7: Documentation** | 20 min | All docs with variant information |
| **M8: Configuration** | 5 min | .gitignore created |
| **M9: Cleanup** | 5 min | Old structure + work-obj08.cf removed |
| **M10: Validation** | 15 min | Both variants tested |
| **M11: Sign-off** | 5 min | Final checklist |
| **TOTAL** | ~85 min | |

---

## Risk Assessment

### High Risk Items

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Variant confusion during migration | HIGH | MEDIUM | Clear labeling, double-check each file |
| Testbench path errors | MEDIUM | MEDIUM | Test immediately after migration |
| work-obj08.cf dependencies | LOW | LOW | Delete after migration complete |
| Wrong variant compiled | MEDIUM | MEDIUM | Scripts show variant clearly |

### Medium Risk Items

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Missing variant in documentation | MEDIUM | MEDIUM | Review all docs for both variants |
| Path errors in build scripts | MEDIUM | LOW | Use absolute paths, test both variants |
| Testbench incompatibility | LOW | LOW | No modifications to testbenches |

---

## Dependencies

### External Dependencies

1. **GHDL** (v1.0+): Required for both variants
2. **Bash** (v4.0+): Required for build scripts
3. **Git** (optional): For version control

### Internal Dependencies

1. All 14 RTL files must exist
2. Both testbenches must exist
3. All 4 Python tools must exist
4. Weight package must exist
5. User must have write permissions

---

## Acceptance Testing Plan

### Test Suite 1: File Migration Validation

```bash
# Test 1.1: All RTL files present and correctly categorized
echo "Packages: $(find rtl/packages -name "*.vhd" | wc -l)"  # Expected: 1
echo "Primitives: $(find rtl/primitives -name "*.vhd" | wc -l)"  # Expected: 2
echo "Memory: $(find rtl/memory -name "*.vhd" | wc -l)"  # Expected: 3
echo "Layers (Sequential): $(find rtl/layers/sequential -name "*.vhd" | wc -l)"  # Expected: 3
echo "Layers (Parallel): $(find rtl/layers/parallel -name "*.vhd" | wc -l)"  # Expected: 3
echo "Control: $(find rtl/control -name "*.vhd" | wc -l)"  # Expected: 1
echo "Top: $(find rtl/top -name "*.vhd" | wc -l)"  # Expected: 2

# Total should be 14 + 1 (weight)
TOTAL_VHDL=$(find rtl/ data/weights/ -name "*.vhd" | wc -l)
test "$TOTAL_VHDL" -eq 15 && echo "✓ All VHDL files present"

# Test 1.2: Testbenches migrated
TESTBENCH_COUNT=$(find verification/integration/ -name "*.vhd" | wc -l)
test "$TESTBENCH_COUNT" -eq 2 && echo "✓ Both testbenches migrated"

# Test 1.3: Python tools
PY_COUNT=$(find tools/ -name "*.py" | wc -l)
test "$PY_COUNT" -eq 4 && echo "✓ All Python tools migrated"
```

### Test Suite 2: Dual-Variant Build Validation

```bash
# Test 2.1: Compile parallel variant
cd scripts/build
./compile_all.sh parallel
test $? -eq 0 && echo "✓ Parallel variant compiles"

# Test 2.2: Compile sequential variant
./compile_all.sh sequential
test $? -eq 0 && echo "✓ Sequential variant compiles"

# Test 2.3: Run parallel testbench
./compile_and_run.sh integration tb_qnn_top_fast vcd parallel
test $? -eq 0 && echo "✓ Parallel testbench runs"

# Test 2.4: Run sequential testbench
./compile_and_run.sh integration tb_qnn_top vcd sequential
test $? -eq 0 && echo "✓ Sequential testbench runs"
```

### Test Suite 3: Cleanup Validation

```bash
# Test 3.1: Old directories removed
test ! -d src && echo "✓ src/ removed"
test ! -d python && echo "✓ python/ removed"
test ! -d weights && echo "✓ weights/ removed"

# Test 3.2: Root cleanup
test ! -f work-obj08.cf && echo "✓ work-obj08.cf removed"
test ! -f *.o && echo "✓ No .o files in root"

# Test 3.3: Root directory clean
ROOT_FILE_COUNT=$(ls -A | wc -l)
echo "Root directory items: $ROOT_FILE_COUNT"
# Should be: README.md, QUICK_START.md, PROJECT_STATUS.md, REORGANIZATION_PLAN.md,
#            IMPLEMENTATION_GUIDE.md, .gitignore + directories
```

---

## Rollback Plan

Same as stability_qnn, adapted for fault_detection_qnn:

```bash
#!/bin/bash
# emergency_rollback.sh

echo "EMERGENCY ROLLBACK INITIATED"

BACKUP=$(ls -td /home/arunupscee/Desktop/xtortion/fault_detection_qnn_backup_* | head -1)

if [ -z "$BACKUP" ]; then
    echo "ERROR: No backup found!"
    exit 1
fi

echo "Restoring from: $BACKUP"

read -p "This will DELETE current fault_detection_qnn and restore backup. Continue? (yes/no): " CONFIRM

if [ "$CONFIRM" = "yes" ]; then
    cd /home/arunupscee/Desktop/xtortion
    rm -rf fault_detection_qnn
    cp -r "$BACKUP" fault_detection_qnn
    echo "✓ Rollback complete"
else
    echo "Rollback cancelled"
fi
```

---

## Future Enhancements

1. **Complete Verification Suite** (2-3 weeks)
   - Unit tests for all primitives
   - Integration tests for each layer variant
   - System-level dataset validation

2. **Variant Performance Analysis** (1 week)
   - Detailed latency measurements
   - Resource utilization synthesis
   - Power consumption comparison

3. **FPGA Implementation** (3-4 weeks)
   - Synthesize both variants
   - Timing closure
   - Hardware validation

4. **Hybrid Variant** (Future)
   - Mix sequential and parallel layers
   - Optimize for specific resource/performance targets

---

# Implementation Guide

## Overview

This guide provides **step-by-step instructions** with logging, integration testing, and validation for reorganizing the Fault Detection QNN with special attention to dual-variant architecture.

---

## Pre-Execution Checklist

```bash
# ============================================================================
# PRE-EXECUTION CHECKLIST - Fault Detection QNN
# ============================================================================

echo "=== Pre-Execution Checklist for Fault Detection QNN Reorganization ==="
echo ""

# 1. Check current directory
echo "[1/9] Verifying current directory..."
cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn
pwd
echo "✓ In correct directory"
echo ""

# 2. Verify all source files exist
echo "[2/9] Verifying source files..."
RTL_COUNT=$(find src/rtl -name "*.vhd" 2>/dev/null | wc -l)
TB_COUNT=$(find src/sim -name "*.vhd" 2>/dev/null | wc -l)
PY_COUNT=$(find python -name "*.py" 2>/dev/null | wc -l)
WEIGHT_COUNT=$(find weights -name "*.vhd" 2>/dev/null | wc -l)

echo "  RTL files: $RTL_COUNT (expected: 14)"
echo "  Testbenches: $TB_COUNT (expected: 2)"
echo "  Python files: $PY_COUNT (expected: 4)"
echo "  Weight files: $WEIGHT_COUNT (expected: 1)"

if [ "$RTL_COUNT" -eq 14 ] && [ "$TB_COUNT" -eq 2 ] && [ "$PY_COUNT" -eq 4 ] && [ "$WEIGHT_COUNT" -eq 1 ]; then
    echo "✓ All source files present"
else
    echo "✗ FAIL: Missing files!"
    exit 1
fi
echo ""

# 3. Verify variant files exist
echo "[3/9] Verifying dual-variant files..."
SEQ_LAYERS=$(find src/rtl -name "*64_6.vhd" -o -name "*32_64.vhd" -o -name "*1_32.vhd" | grep -v parallel | wc -l)
PAR_LAYERS=$(find src/rtl -name "*parallel.vhd" | wc -l)
echo "  Sequential layers: $SEQ_LAYERS (expected: 3)"
echo "  Parallel layers: $PAR_LAYERS (expected: 3)"
test "$SEQ_LAYERS" -eq 3 && test "$PAR_LAYERS" -eq 3 && echo "✓ Both variants present"
echo ""

# 4. Check for work-obj08.cf
echo "[4/9] Checking for build artifacts in root..."
if [ -f work-obj08.cf ]; then
    echo "  ⚠ work-obj08.cf found (will be cleaned)"
else
    echo "  ✓ No work-obj08.cf"
fi
echo ""

# 5. Check GHDL installation
echo "[5/9] Checking GHDL installation..."
if command -v ghdl &> /dev/null; then
    GHDL_VERSION=$(ghdl --version | head -n1)
    echo "  $GHDL_VERSION"
    echo "✓ GHDL installed"
else
    echo "⚠ WARNING: GHDL not found (optional for reorganization)"
fi
echo ""

# 6. Check write permissions
echo "[6/9] Checking write permissions..."
test -w . && echo "✓ Write permissions OK"
echo ""

# 7. Check disk space
echo "[7/9] Checking disk space..."
AVAILABLE=$(df -h . | awk 'NR==2 {print $4}')
echo "  Available: $AVAILABLE"
echo "✓ Disk space check complete"
echo ""

# 8. Verify REORGANIZATION_PLAN.md exists
echo "[8/9] Verifying reorganization plan..."
test -f REORGANIZATION_PLAN.md && echo "✓ REORGANIZATION_PLAN.md found"
echo ""

# 9. Check for existing reorganization
echo "[9/9] Checking for existing reorganization..."
if [ -d rtl ] || [ -d verification ] || [ -d tools ]; then
    echo "⚠ WARNING: New directories already exist!"
else
    echo "✓ No existing reorganization detected"
fi
echo ""

echo "╔════════════════════════════════════════════════════════════╗"
echo "║              READY TO BEGIN REORGANIZATION                 ║"
echo "║           Dual-Variant Architecture (Seq + Par)            ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "Next step: Create backup"
```

---

# Step-by-Step Execution

## Execution Log Setup

```bash
# Create execution log
LOG_FILE="/home/arunupscee/Desktop/xtortion/fault_detection_qnn_reorganization_$(date +%Y%m%d_%H%M%S).log"

# Function to log messages
log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Function to log commands
log_command() {
    log_message "COMMAND: $1"
    eval "$1" 2>&1 | tee -a "$LOG_FILE"
    if [ ${PIPESTATUS[0]} -eq 0 ]; then
        log_message "SUCCESS: Command completed"
        return 0
    else
        log_message "ERROR: Command failed!"
        return 1
    fi
}

log_message "╔════════════════════════════════════════════════════════════╗"
log_message "║  Fault Detection QNN Reorganization - Execution Started   ║"
log_message "║             Dual-Variant Architecture                      ║"
log_message "╚════════════════════════════════════════════════════════════╝"
log_message "Log file: $LOG_FILE"
```

---

## Phase 0: Backup Creation

```bash
# ============================================================================
# PHASE 0: BACKUP CREATION
# ============================================================================

log_message ""
log_message "========================================="
log_message "PHASE 0: Backup Creation"
log_message "========================================="

BACKUP_DIR="/home/arunupscee/Desktop/xtortion/fault_detection_qnn_backup_$(date +%Y%m%d_%H%M%S)"

log_message "Creating backup: $BACKUP_DIR"
log_command "cp -r /home/arunupscee/Desktop/xtortion/fault_detection_qnn $BACKUP_DIR"

# Verify backup
log_message "Verifying backup..."
BACKUP_RTL_COUNT=$(find $BACKUP_DIR/src/rtl -name "*.vhd" | wc -l)
BACKUP_TB_COUNT=$(find $BACKUP_DIR/src/sim -name "*.vhd" | wc -l)
BACKUP_PY_COUNT=$(find $BACKUP_DIR/python -name "*.py" | wc -l)

if [ "$BACKUP_RTL_COUNT" -eq 14 ] && [ "$BACKUP_TB_COUNT" -eq 2 ] && [ "$BACKUP_PY_COUNT" -eq 4 ]; then
    log_message "✓ Backup verified successfully"
    log_message "  RTL files: $BACKUP_RTL_COUNT"
    log_message "  Testbenches: $BACKUP_TB_COUNT"
    log_message "  Python files: $BACKUP_PY_COUNT"
else
    log_message "✗ Backup verification FAILED!"
    exit 1
fi

log_message ""
log_message "PHASE 0 COMPLETE: Backup created at $BACKUP_DIR"
log_message ""
```

**Integration Test P0**:
```bash
cd "$BACKUP_DIR"
test -f work-obj08.cf && echo "✓ work-obj08.cf backed up (will be cleaned later)"
test -d src/rtl && echo "✓ src/rtl backed up"
test -d src/sim && echo "✓ src/sim backed up"
```

---

## Phase 1: Create Directory Structure

```bash
# ============================================================================
# PHASE 1: CREATE DIRECTORY STRUCTURE (with dual-variant support)
# ============================================================================

log_message ""
log_message "========================================="
log_message "PHASE 1: Create Directory Structure"
log_message "========================================="

cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn

log_message "Creating directory hierarchy with sequential/parallel separation..."

log_command "mkdir -p rtl/{packages,primitives,memory,layers/sequential,layers/parallel,control,top}"
log_command "mkdir -p verification/{unit,integration,system}"
log_command "mkdir -p tools"
log_command "mkdir -p scripts/{build,sim,utils}"
log_command "mkdir -p docs/{architecture,guides}"
log_command "mkdir -p data/weights"
log_command "mkdir -p build/{work,waveforms,reports}"

# Verify directory creation (including dual-variant layers)
log_message "Verifying directory structure..."
EXPECTED_DIRS=(
    "rtl/packages" "rtl/primitives" "rtl/memory"
    "rtl/layers/sequential" "rtl/layers/parallel"
    "rtl/control" "rtl/top"
    "verification/unit" "verification/integration" "verification/system"
    "tools"
    "scripts/build" "scripts/sim" "scripts/utils"
    "docs/architecture" "docs/guides"
    "data/weights"
    "build/work" "build/waveforms" "build/reports"
)

ALL_DIRS_OK=true
for dir in "${EXPECTED_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        log_message "  ✓ $dir"
    else
        log_message "  ✗ $dir MISSING"
        ALL_DIRS_OK=false
    fi
done

if [ "$ALL_DIRS_OK" = true ]; then
    log_message "✓ All directories created successfully (including variant separation)"
else
    log_message "✗ Some directories missing!"
    exit 1
fi

log_message ""
log_message "PHASE 1 COMPLETE: Directory structure created"
log_message ""
```

**Integration Test P1**:
```bash
# Verify dual-variant structure
test -d rtl/layers/sequential && echo "✓ Sequential layer directory created"
test -d rtl/layers/parallel && echo "✓ Parallel layer directory created"

# Count total directories
TOTAL_DIRS=$(find rtl verification scripts docs data build -type d | wc -l)
echo "Total directories: $TOTAL_DIRS (expected: ~25)"
```

---

## Phase 2: Migrate RTL Files (Dual-Variant)

```bash
# ============================================================================
# PHASE 2: MIGRATE RTL FILES (with variant separation)
# ============================================================================

log_message ""
log_message "========================================="
log_message "PHASE 2: Migrate RTL Files"
log_message "========================================="

cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn

# Packages (1 file)
log_message "Migrating packages..."
log_command "mv src/rtl/fixed_point_pkg.vhd rtl/packages/"

# Primitives (2 files)
log_message "Migrating primitives..."
log_command "mv src/rtl/activation_relu.vhd rtl/primitives/"
log_command "mv src/rtl/activation_sigmoid.vhd rtl/primitives/"

# Memory (3 files)
log_message "Migrating memory components..."
log_command "mv src/rtl/qnn_weight_memory.vhd rtl/memory/"
log_command "mv src/rtl/inter_layer_buffer_64.vhd rtl/memory/"
log_command "mv src/rtl/inter_layer_buffer_32.vhd rtl/memory/"

# Layers - SEQUENTIAL (3 files)
log_message "Migrating SEQUENTIAL layer engines..."
log_command "mv src/rtl/layer_engine_64_6.vhd rtl/layers/sequential/"
log_command "mv src/rtl/layer_engine_32_64.vhd rtl/layers/sequential/"
log_command "mv src/rtl/layer_engine_1_32.vhd rtl/layers/sequential/"

# Layers - PARALLEL (3 files)
log_message "Migrating PARALLEL layer engines..."
log_command "mv src/rtl/layer_engine_64_6_parallel.vhd rtl/layers/parallel/"
log_command "mv src/rtl/layer_engine_32_64_parallel.vhd rtl/layers/parallel/"
log_command "mv src/rtl/layer_engine_1_32_parallel.vhd rtl/layers/parallel/"

# Control (1 file)
log_message "Migrating control logic..."
log_command "mv src/rtl/qnn_controller_fsm.vhd rtl/control/"

# Top-level (2 files - both variants)
log_message "Migrating top-level entities (both variants)..."
log_command "mv src/rtl/qnn_top.vhd rtl/top/"
log_command "mv src/rtl/qnn_top_fast.vhd rtl/top/"

# Verify migration
log_message "Verifying RTL file migration..."

OLD_RTL_COUNT=$(ls src/rtl/ 2>/dev/null | wc -l)
if [ "$OLD_RTL_COUNT" -eq 0 ]; then
    log_message "✓ Old src/rtl/ is empty"
else
    log_message "⚠ WARNING: src/rtl/ still has $OLD_RTL_COUNT files"
fi

NEW_RTL_COUNT=$(find rtl/ -name "*.vhd" | wc -l)
log_message "RTL files in new structure: $NEW_RTL_COUNT (expected: 14)"

# Verify variant separation
SEQ_COUNT=$(find rtl/layers/sequential/ -name "*.vhd" | wc -l)
PAR_COUNT=$(find rtl/layers/parallel/ -name "*.vhd" | wc -l)
log_message "Sequential layers: $SEQ_COUNT (expected: 3)"
log_message "Parallel layers: $PAR_COUNT (expected: 3)"

if [ "$NEW_RTL_COUNT" -eq 14 ] && [ "$SEQ_COUNT" -eq 3 ] && [ "$PAR_COUNT" -eq 3 ]; then
    log_message "✓ All RTL files migrated with correct variant separation"
else
    log_message "✗ RTL file count or variant separation mismatch!"
    exit 1
fi

log_message ""
log_message "PHASE 2 COMPLETE: All RTL files migrated"
log_message ""
```

**Integration Test P2**:
```bash
# Verify file counts by category
echo "=== RTL File Count by Category ==="
echo "Packages: $(find rtl/packages -name "*.vhd" | wc -l) (expected: 1)"
echo "Primitives: $(find rtl/primitives -name "*.vhd" | wc -l) (expected: 2)"
echo "Memory: $(find rtl/memory -name "*.vhd" | wc -l) (expected: 3)"
echo "Sequential Layers: $(find rtl/layers/sequential -name "*.vhd" | wc -l) (expected: 3)"
echo "Parallel Layers: $(find rtl/layers/parallel -name "*.vhd" | wc -l) (expected: 3)"
echo "Control: $(find rtl/control -name "*.vhd" | wc -l) (expected: 1)"
echo "Top: $(find rtl/top -name "*.vhd" | wc -l) (expected: 2)"

# Verify specific variant files
test -f rtl/layers/sequential/layer_engine_64_6.vhd && echo "✓ Sequential variant present"
test -f rtl/layers/parallel/layer_engine_64_6_parallel.vhd && echo "✓ Parallel variant present"
test -f rtl/top/qnn_top.vhd && echo "✓ Sequential top-level present"
test -f rtl/top/qnn_top_fast.vhd && echo "✓ Parallel top-level present"
```

---

## Phase 3: Migrate Verification Files (Including Existing Testbenches)

```bash
# ============================================================================
# PHASE 3: MIGRATE VERIFICATION FILES (with existing testbenches)
# ============================================================================

log_message ""
log_message "========================================="
log_message "PHASE 3: Migrate Verification Files"
log_message "========================================="

cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn

log_message "Migrating existing testbenches from src/sim/ to verification/integration/..."

log_command "mv src/sim/tb_qnn_top.vhd verification/integration/"
log_command "mv src/sim/tb_qnn_top_fast.vhd verification/integration/"

# Verify testbench migration
TB_COUNT=$(find verification/integration/ -name "*.vhd" | wc -l)
log_message "Testbenches migrated: $TB_COUNT (expected: 2)"

if [ "$TB_COUNT" -eq 2 ]; then
    log_message "✓ Both testbenches migrated successfully"
else
    log_message "✗ Testbench migration incomplete!"
    exit 1
fi

# Check if src/sim is empty
OLD_SIM_COUNT=$(ls src/sim/ 2>/dev/null | wc -l)
if [ "$OLD_SIM_COUNT" -eq 0 ]; then
    log_message "✓ Old src/sim/ is empty"
else
    log_message "⚠ WARNING: src/sim/ still has $OLD_SIM_COUNT files"
fi

# Create placeholder READMEs for future tests
log_message "Creating verification/unit/README.md..."
cat > verification/unit/README.md << 'UNIT_EOF'
# Unit Tests

Component-level testbenches for individual modules.

## Planned Tests

- [ ] `tb_activation_relu.vhd` - Test ReLU activation
- [ ] `tb_activation_sigmoid.vhd` - Test Sigmoid activation
- [ ] `tb_inter_layer_buffer_64.vhd` - Test 64-neuron buffer
- [ ] `tb_inter_layer_buffer_32.vhd` - Test 32-neuron buffer
- [ ] `tb_qnn_weight_memory.vhd` - Test weight memory

## Running Unit Tests

```bash
cd scripts/build
./compile_and_run.sh unit tb_<component_name>
```
UNIT_EOF

log_message "✓ Created verification/unit/README.md"

log_message "Creating verification/system/README.md..."
cat > verification/system/README.md << 'SYS_EOF'
# System Tests

Full system testbenches for end-to-end validation.

## Planned Tests

- [ ] `tb_qnn_fault_dataset.vhd` - Full dataset validation
- [ ] `tb_qnn_performance.vhd` - Performance benchmarking
- [ ] `tb_qnn_variant_comparison.vhd` - Compare sequential vs parallel

## Running System Tests

```bash
cd scripts/build
./compile_and_run.sh system tb_qnn_fault_dataset
```
SYS_EOF

log_message "✓ Created verification/system/README.md"

log_message ""
log_message "PHASE 3 COMPLETE: Verification files migrated"
log_message ""
```

**Integration Test P3**:
```bash
# Verify testbenches migrated
test -f verification/integration/tb_qnn_top.vhd && echo "✓ tb_qnn_top.vhd migrated"
test -f verification/integration/tb_qnn_top_fast.vhd && echo "✓ tb_qnn_top_fast.vhd migrated"

# Verify old sim directory empty
OLD_SIM=$(ls src/sim/ 2>/dev/null | wc -l)
test "$OLD_SIM" -eq 0 && echo "✓ src/sim/ is empty"

# Verify README placeholders
test -f verification/unit/README.md && echo "✓ Unit README created"
test -f verification/system/README.md && echo "✓ System README created"
```

---

## Phase 4: Migrate Python Tools

```bash
# ============================================================================
# PHASE 4: MIGRATE PYTHON TOOLS (4 files)
# ============================================================================

log_message ""
log_message "========================================="
log_message "PHASE 4: Migrate Python Tools"
log_message "========================================="

cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn

log_message "Migrating Python tools from python/ to tools/..."

log_command "mv python/golden_model.py tools/"
log_command "mv python/weight_converter.py tools/"
log_command "mv python/test_on_dataset.py tools/"
log_command "mv python/test_vector_generator.py tools/"

# Verify migration
OLD_PY_COUNT=$(ls python/ 2>/dev/null | wc -l)
if [ "$OLD_PY_COUNT" -eq 0 ]; then
    log_message "✓ Old python/ directory is empty"
    log_command "rmdir python/"
    log_message "✓ Removed empty python/ directory"
else
    log_message "⚠ WARNING: python/ still has $OLD_PY_COUNT files"
fi

NEW_PY_COUNT=$(find tools/ -name "*.py" | wc -l)
log_message "Python files in tools/: $NEW_PY_COUNT (expected: 4)"

if [ "$NEW_PY_COUNT" -eq 4 ]; then
    log_message "✓ All Python tools migrated successfully"
else
    log_message "✗ Python file count mismatch!"
    exit 1
fi

log_message ""
log_message "PHASE 4 COMPLETE: Python tools migrated"
log_message ""
```

**Integration Test P4**:
```bash
test -f tools/golden_model.py && echo "✓ golden_model.py"
test -f tools/weight_converter.py && echo "✓ weight_converter.py"
test -f tools/test_on_dataset.py && echo "✓ test_on_dataset.py"
test -f tools/test_vector_generator.py && echo "✓ test_vector_generator.py"
test ! -d python && echo "✓ python/ removed"
```

---

## Phase 5: Migrate Weights

```bash
# ============================================================================
# PHASE 5: MIGRATE WEIGHTS
# ============================================================================

log_message ""
log_message "========================================="
log_message "PHASE 5: Migrate Weights"
log_message "========================================="

cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn

log_message "Migrating weights from weights/ to data/weights/..."

log_command "mv weights/weights_Q4_11.vhd data/weights/"

OLD_WEIGHT_COUNT=$(ls weights/ 2>/dev/null | wc -l)
if [ "$OLD_WEIGHT_COUNT" -eq 0 ]; then
    log_message "✓ Old weights/ directory is empty"
    log_command "rmdir weights/"
    log_message "✓ Removed empty weights/ directory"
fi

test -f data/weights/weights_Q4_11.vhd && log_message "✓ Weight package migrated successfully"

log_message ""
log_message "PHASE 5 COMPLETE: Weights migrated"
log_message ""
```

---

## Phase 6: Create Dual-Variant Build Scripts

**Note**: Build scripts support BOTH sequential and parallel variants. See REORGANIZATION_PLAN.md for complete script content.

```bash
# ============================================================================
# PHASE 6: CREATE BUILD SCRIPTS (Dual-Variant Support)
# ============================================================================

log_message ""
log_message "========================================="
log_message "PHASE 6: Create Build Scripts"
log_message "========================================="

cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn

log_message "Creating variant-aware build scripts..."
# [Scripts from REORGANIZATION_PLAN.md Phase 6]

log_command "chmod +x scripts/build/compile_and_run.sh"
log_command "chmod +x scripts/build/compile_all.sh"
log_command "chmod +x scripts/utils/clean_build.sh"

log_message "✓ Build scripts created with dual-variant support"
log_message ""
log_message "PHASE 6 COMPLETE: Build scripts created"
log_message ""
```

**Integration Test P6 (CRITICAL)**:
```bash
# Test both variants compile
echo "Testing PARALLEL variant..."
cd scripts/build
./compile_all.sh parallel
if [ $? -eq 0 ]; then
    echo "✓ Parallel variant compiles"
else
    echo "✗ Parallel variant FAILED!"
    exit 1
fi

echo "Testing SEQUENTIAL variant..."
./compile_all.sh sequential
if [ $? -eq 0 ]; then
    echo "✓ Sequential variant compiles"
else
    echo "✗ Sequential variant FAILED!"
    exit 1
fi

cd ../..
echo "✓ BOTH VARIANTS COMPILE SUCCESSFULLY"
```

**CRITICAL CHECKPOINT**: Both variants MUST compile before proceeding.

---

## Phase 7: Root Directory Cleanup (Including work-obj08.cf)

```bash
# ============================================================================
# PHASE 7: ROOT DIRECTORY CLEANUP
# ============================================================================

log_message ""
log_message "========================================="
log_message "PHASE 7: Root Directory Cleanup"
log_message "========================================="

cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn

log_message "Removing build artifacts from root directory..."

# Remove work-obj08.cf
if [ -f work-obj08.cf ]; then
    log_command "rm work-obj08.cf"
    log_message "✓ Removed work-obj08.cf"
else
    log_message "  work-obj08.cf not found (already clean)"
fi

# Remove any .o files
if ls *.o 1> /dev/null 2>&1; then
    log_command "rm *.o"
    log_message "✓ Removed .o files"
else
    log_message "  No .o files found"
fi

# Verify root is clean
ROOT_ARTIFACTS=$(ls *.cf *.o 2>/dev/null | wc -l)
if [ "$ROOT_ARTIFACTS" -eq 0 ]; then
    log_message "✓ Root directory cleaned of build artifacts"
else
    log_message "⚠ WARNING: Some artifacts remain in root"
fi

log_message ""
log_message "PHASE 7 COMPLETE: Root directory cleanup"
log_message ""
```

**Integration Test P7**:
```bash
test ! -f work-obj08.cf && echo "✓ work-obj08.cf removed"
test ! -f *.o 2>/dev/null && echo "✓ No .o files in root"

# List root directory contents
echo "Root directory contents:"
ls -la | grep -v "^d" | tail -n +4
```

---

## Phases 8-10: Documentation, .gitignore, Final Cleanup

Follow same pattern as previous phases with logging and integration tests. See REORGANIZATION_PLAN.md for complete content.

---

# Integration Testing

## Final Integration Test Suite (Dual-Variant)

```bash
#!/bin/bash
# final_integration_test_dual_variant.sh

echo "╔════════════════════════════════════════════════════════════╗"
echo "║     FINAL INTEGRATION TEST - DUAL-VARIANT ARCHITECTURE     ║"
echo "╚════════════════════════════════════════════════════════════╝"

cd /home/arunupscee/Desktop/xtortion/fault_detection_qnn

PASS=0
FAIL=0

# Test Suite 1: File Organization
echo ""
echo "=== Test Suite 1: File Organization ==="

[ $(find rtl/ -name "*.vhd" | wc -l) -eq 14 ] && echo "✓ 1.1: 14 RTL files" && ((PASS++)) || { echo "✗ 1.1: RTL count"; ((FAIL++)); }
[ $(find rtl/layers/sequential -name "*.vhd" | wc -l) -eq 3 ] && echo "✓ 1.2: 3 sequential layers" && ((PASS++)) || { echo "✗ 1.2: Sequential"; ((FAIL++)); }
[ $(find rtl/layers/parallel -name "*.vhd" | wc -l) -eq 3 ] && echo "✓ 1.3: 3 parallel layers" && ((PASS++)) || { echo "✗ 1.3: Parallel"; ((FAIL++)); }
[ $(find rtl/top -name "*.vhd" | wc -l) -eq 2 ] && echo "✓ 1.4: 2 top-levels" && ((PASS++)) || { echo "✗ 1.4: Top-levels"; ((FAIL++)); }
[ $(find tools/ -name "*.py" | wc -l) -eq 4 ] && echo "✓ 1.5: 4 Python tools" && ((PASS++)) || { echo "✗ 1.5: Python"; ((FAIL++)); }
[ $(find verification/integration/ -name "*.vhd" | wc -l) -eq 2 ] && echo "✓ 1.6: 2 testbenches" && ((PASS++)) || { echo "✗ 1.6: Testbenches"; ((FAIL++)); }

# Test Suite 2: Build System (Dual-Variant)
echo ""
echo "=== Test Suite 2: Build System (Dual-Variant) ==="

cd scripts/build

echo "Compiling parallel variant..."
./compile_all.sh parallel > /tmp/par_compile.log 2>&1
[ $? -eq 0 ] && echo "✓ 2.1: Parallel compiles" && ((PASS++)) || { echo "✗ 2.1: Parallel failed"; ((FAIL++)); }

echo "Compiling sequential variant..."
./compile_all.sh sequential > /tmp/seq_compile.log 2>&1
[ $? -eq 0 ] && echo "✓ 2.2: Sequential compiles" && ((PASS++)) || { echo "✗ 2.2: Sequential failed"; ((FAIL++)); }

echo "Running parallel testbench..."
./compile_and_run.sh integration tb_qnn_top_fast vcd parallel > /tmp/par_tb.log 2>&1
[ $? -eq 0 ] && echo "✓ 2.3: Parallel TB runs" && ((PASS++)) || { echo "✗ 2.3: Parallel TB failed"; ((FAIL++)); }

echo "Running sequential testbench..."
./compile_and_run.sh integration tb_qnn_top vcd sequential > /tmp/seq_tb.log 2>&1
[ $? -eq 0 ] && echo "✓ 2.4: Sequential TB runs" && ((PASS++)) || { echo "✗ 2.4: Sequential TB failed"; ((FAIL++)); }

cd ../..

# Test Suite 3: Cleanup
echo ""
echo "=== Test Suite 3: Cleanup ==="

[ ! -d src ] && echo "✓ 3.1: src/ removed" && ((PASS++)) || { echo "✗ 3.1: src/ exists"; ((FAIL++)); }
[ ! -d python ] && echo "✓ 3.2: python/ removed" && ((PASS++)) || { echo "✗ 3.2: python/ exists"; ((FAIL++)); }
[ ! -d weights ] && echo "✓ 3.3: weights/ removed" && ((PASS++)) || { echo "✗ 3.3: weights/ exists"; ((FAIL++)); }
[ ! -f work-obj08.cf ] && echo "✓ 3.4: work-obj08.cf removed" && ((PASS++)) || { echo "✗ 3.4: work-obj08.cf exists"; ((FAIL++)); }

# Test Suite 4: Documentation
echo ""
echo "=== Test Suite 4: Documentation ==="

DOCS=("README.md" "QUICK_START.md" "PROJECT_STATUS.md" "docs/architecture/system_overview.md" "docs/guides/simulation_guide.md")
for doc in "${DOCS[@]}"; do
    [ -f "$doc" ] && ((PASS++)) || ((FAIL++))
done
echo "Documentation files: $PASS passed"

# Final Report
echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║                    TEST RESULTS                            ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "PASSED: $PASS"
echo "FAILED: $FAIL"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "✓✓✓ ALL TESTS PASSED - DUAL-VARIANT REORGANIZATION SUCCESSFUL! ✓✓✓"
    echo ""
    echo "Both sequential and parallel variants are functional."
    echo "Testbenches run successfully for both variants."
    exit 0
else
    echo "✗ SOME TESTS FAILED - REVIEW REQUIRED"
    exit 1
fi
```

---

# Troubleshooting

## Dual-Variant Specific Issues

### Issue: Wrong variant compiled

**Symptom**: "entity qnn_top not found" when expecting qnn_top_fast

**Solution**:
```bash
# Check which variant script is using
grep "TOP_ENTITY" scripts/build/compile_all.sh

# Verify correct variant parameter
./compile_all.sh parallel  # For qnn_top_fast
./compile_all.sh sequential  # For qnn_top
```

### Issue: Testbench doesn't match variant

**Symptom**: tb_qnn_top_fast fails with sequential layers

**Solution**:
```bash
# Ensure testbench and variant match
# tb_qnn_top → sequential
# tb_qnn_top_fast → parallel

./compile_and_run.sh integration tb_qnn_top vcd sequential
./compile_and_run.sh integration tb_qnn_top_fast vcd parallel
```

### Issue: work-obj08.cf reappears

**Symptom**: work-obj08.cf created during testing

**Solution**:
```bash
# Normal - created during compilation
# Clean it with:
./scripts/utils/clean_build.sh

# Or manually:
rm work-obj08.cf build/work/*
```

---

**END OF IMPLEMENTATION GUIDE**

This comprehensive guide provides complete dual-variant reorganization with logging, integration testing, and detailed PRD. Follow sequentially for successful transformation of the Fault Detection QNN project.
