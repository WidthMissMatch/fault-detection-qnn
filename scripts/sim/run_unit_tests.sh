#!/bin/bash
################################################################################
# run_unit_tests.sh
# Runs all 5 unit testbenches sequentially
#
# Usage: ./run_unit_tests.sh
################################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test list
TESTS=(
    "tb_activation_relu"
    "tb_activation_sigmoid"
    "tb_inter_layer_buffer_64"
    "tb_inter_layer_buffer_32"
    "tb_qnn_weight_memory"
)

# Counters
TOTAL=0
PASSED=0
FAILED=0

echo "========================================"
echo "Running Unit Testbenches"
echo "========================================"
echo ""

# Create work directory if it doesn't exist
mkdir -p ../../work

# Compile shared packages first
echo "Compiling shared packages..."
ghdl -a --std=08 --workdir=../../work ../../rtl/packages/fixed_point_pkg.vhd
ghdl -a --std=08 --workdir=../../work ../../data/weights/weights_Q4_11.vhd

# Compile primitives and memory modules
echo "Compiling RTL modules..."
ghdl -a --std=08 --workdir=../../work ../../rtl/primitives/*.vhd
ghdl -a --std=08 --workdir=../../work ../../rtl/memory/*.vhd

echo ""

# Run each testbench
for tb in "${TESTS[@]}"; do
    TOTAL=$((TOTAL + 1))
    echo "========================================="
    echo "Test $TOTAL/${#TESTS[@]}: $tb"
    echo "========================================="

    # Compile testbench
    echo "Compiling $tb..."
    if ghdl -a --std=08 --workdir=../../work ../../verification/unit/${tb}.vhd 2>&1 | tee /tmp/${tb}_compile.log; then
        echo -e "${GREEN}✓ Compilation successful${NC}"
    else
        echo -e "${RED}✗ Compilation failed${NC}"
        echo "See /tmp/${tb}_compile.log for details"
        FAILED=$((FAILED + 1))
        continue
    fi

    # Elaborate
    echo "Elaborating $tb..."
    if ghdl -e --std=08 --workdir=../../work ${tb} 2>&1 | tee /tmp/${tb}_elab.log; then
        echo -e "${GREEN}✓ Elaboration successful${NC}"
    else
        echo -e "${RED}✗ Elaboration failed${NC}"
        echo "See /tmp/${tb}_elab.log for details"
        FAILED=$((FAILED + 1))
        continue
    fi

    # Run simulation
    echo "Running $tb..."
    if ghdl -r --std=08 --workdir=../../work ${tb} --stop-time=100us 2>&1 | tee /tmp/${tb}_sim.log; then
        # Check if test passed (look for "ALL TESTS PASSED" in output)
        if grep -q "ALL TESTS PASSED" /tmp/${tb}_sim.log; then
            echo -e "${GREEN}✓ PASS: $tb${NC}"
            PASSED=$((PASSED + 1))
        else
            echo -e "${RED}✗ FAIL: $tb${NC}"
            FAILED=$((FAILED + 1))
        fi
    else
        echo -e "${RED}✗ Simulation error in $tb${NC}"
        echo "See /tmp/${tb}_sim.log for details"
        FAILED=$((FAILED + 1))
    fi

    echo ""
done

# Summary
echo "========================================="
echo "Unit Test Summary"
echo "========================================="
echo "Total:  $TOTAL"
echo -e "Passed: ${GREEN}$PASSED${NC}"
echo -e "Failed: ${RED}$FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ ALL UNIT TESTS PASSED!${NC}"
    exit 0
else
    echo -e "${RED}✗ SOME TESTS FAILED${NC}"
    echo "Check logs in /tmp/ for details"
    exit 1
fi
