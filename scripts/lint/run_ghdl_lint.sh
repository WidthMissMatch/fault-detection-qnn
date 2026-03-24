#!/bin/bash
################################################################################
# run_ghdl_lint.sh
# Runs GHDL syntax checking and linting on all VHDL files
#
# Usage: ./scripts/lint/run_ghdl_lint.sh
################################################################################

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "=========================================="
echo "GHDL Syntax and Lint Check"
echo "=========================================="
echo ""

# Create work directory
mkdir -p work_lint
cd work_lint

TOTAL=0
PASSED=0
FAILED=0
WARNINGS=0

# List of all VHDL files in compilation order
VHDL_FILES=(
    # Packages
    "../rtl/packages/fixed_point_pkg.vhd"
    "../data/weights/weights_Q4_11.vhd"

    # Primitives
    "../rtl/primitives/activation_relu.vhd"
    "../rtl/primitives/activation_sigmoid.vhd"

    # Memory
    "../rtl/memory/inter_layer_buffer_64.vhd"
    "../rtl/memory/inter_layer_buffer_32.vhd"
    "../rtl/memory/qnn_weight_memory.vhd"

    # Layers - Sequential
    "../rtl/layers/sequential/layer_engine_64_6.vhd"
    "../rtl/layers/sequential/layer_engine_32_64.vhd"
    "../rtl/layers/sequential/layer_engine_1_32.vhd"

    # Layers - Parallel
    "../rtl/layers/parallel/layer_engine_64_6_parallel.vhd"
    "../rtl/layers/parallel/layer_engine_32_64_parallel.vhd"
    "../rtl/layers/parallel/layer_engine_1_32_parallel.vhd"

    # Control
    "../rtl/control/qnn_controller_fsm.vhd"

    # Top level
    "../rtl/top/qnn_top.vhd"
    "../rtl/top/qnn_top_fast.vhd"

    # Unit testbenches
    "../verification/unit/tb_activation_relu.vhd"
    "../verification/unit/tb_activation_sigmoid.vhd"
    "../verification/unit/tb_inter_layer_buffer_64.vhd"
    "../verification/unit/tb_inter_layer_buffer_32.vhd"
    "../verification/unit/tb_qnn_weight_memory.vhd"

    # Integration testbenches
    "../verification/integration/tb_qnn_top.vhd"
    "../verification/integration/tb_qnn_top_fast.vhd"
)

echo "Analyzing VHDL files with GHDL..."
echo ""

# Analyze each file
for file in "${VHDL_FILES[@]}"; do
    TOTAL=$((TOTAL + 1))

    if [ ! -f "$file" ]; then
        echo -e "${YELLOW}⚠ SKIP: $file (not found)${NC}"
        continue
    fi

    filename=$(basename "$file")
    echo -n "[$TOTAL/${#VHDL_FILES[@]}] Analyzing $filename ... "

    # Run GHDL analyze
    if ghdl -a --std=08 --ieee=synopsys -fexplicit "$file" 2>&1 | tee /tmp/ghdl_${filename}.log | grep -q "error"; then
        echo -e "${RED}✗ FAIL${NC}"
        cat /tmp/ghdl_${filename}.log
        FAILED=$((FAILED + 1))
    else
        if grep -q "warning" /tmp/ghdl_${filename}.log; then
            echo -e "${YELLOW}⚠ PASS (with warnings)${NC}"
            grep "warning" /tmp/ghdl_${filename}.log
            WARNINGS=$((WARNINGS + 1))
            PASSED=$((PASSED + 1))
        else
            echo -e "${GREEN}✓ PASS${NC}"
            PASSED=$((PASSED + 1))
        fi
    fi
done

echo ""
echo "=========================================="
echo "Elaboration Check"
echo "=========================================="
echo ""

# Try to elaborate top modules
TOP_MODULES=(
    "qnn_top"
    "qnn_top_fast"
    "tb_qnn_top"
    "tb_qnn_top_fast"
)

for top in "${TOP_MODULES[@]}"; do
    echo -n "Elaborating $top ... "

    if ghdl -e --std=08 --ieee=synopsys "$top" 2>&1 | tee /tmp/ghdl_elab_${top}.log | grep -q "error"; then
        echo -e "${RED}✗ FAIL${NC}"
        cat /tmp/ghdl_elab_${top}.log
        FAILED=$((FAILED + 1))
    else
        echo -e "${GREEN}✓ PASS${NC}"
        PASSED=$((PASSED + 1))
    fi
done

cd ..

echo ""
echo "=========================================="
echo "GHDL Lint Summary"
echo "=========================================="
echo "Total files:  $TOTAL"
echo -e "Passed:       ${GREEN}$PASSED${NC}"
echo -e "Failed:       ${RED}$FAILED${NC}"
echo -e "Warnings:     ${YELLOW}$WARNINGS${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ ALL CHECKS PASSED${NC}"
    echo "Code is ready for Vivado synthesis"
    exit 0
else
    echo -e "${RED}✗ ERRORS FOUND${NC}"
    echo "Please fix errors before proceeding"
    exit 1
fi
