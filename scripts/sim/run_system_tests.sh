#!/bin/bash
################################################################################
# run_system_tests.sh
# Runs system testbenches on both sequential and parallel variants
#
# Usage: ./run_system_tests.sh [num_samples]
#   num_samples: Number of dataset samples to test (default: 100)
################################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get number of samples from argument (default 100)
NUM_SAMPLES=${1:-100}

echo "========================================"
echo "Running System Testbenches"
echo "Dataset samples: $NUM_SAMPLES"
echo "========================================"
echo ""

# Step 1: Generate dataset test vectors
echo "========================================="
echo "Step 1: Generate Test Vectors"
echo "========================================="

cd ../../tools
python3 dataset_to_vhdl.py --samples $NUM_SAMPLES

if [ $? -ne 0 ]; then
    echo -e "${RED}✗ Failed to generate test vectors${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Test vectors generated${NC}"
echo ""

cd ../scripts/sim

# Create work directory
mkdir -p ../../work

# Step 2: Compile design
echo "========================================="
echo "Step 2: Compile VHDL Design"
echo "========================================="

echo "Compiling packages..."
ghdl -a --std=08 --workdir=../../work ../../rtl/packages/fixed_point_pkg.vhd
ghdl -a --std=08 --workdir=../../work ../../data/weights/weights_Q4_11.vhd
ghdl -a --std=08 --workdir=../../work ../../verification/system/dataset_test_vectors_pkg.vhd

echo "Compiling primitives..."
ghdl -a --std=08 --workdir=../../work ../../rtl/primitives/*.vhd

echo "Compiling memory..."
ghdl -a --std=08 --workdir=../../work ../../rtl/memory/*.vhd

echo "Compiling layers..."
ghdl -a --std=08 --workdir=../../work ../../rtl/layers/sequential/*.vhd
ghdl -a --std=08 --workdir=../../work ../../rtl/layers/parallel/*.vhd

echo "Compiling control..."
ghdl -a --std=08 --workdir=../../work ../../rtl/control/*.vhd

echo "Compiling top level..."
ghdl -a --std=08 --workdir=../../work ../../rtl/top/*.vhd

echo -e "${GREEN}✓ Design compiled${NC}"
echo ""

# Test sequential variant
echo "========================================="
echo "Step 3a: Test Sequential Variant"
echo "========================================="

TB_SEQ="tb_qnn_fault_dataset_sequential"
LOG_SEQ="sim_sequential_${NUM_SAMPLES}.log"

echo "Compiling testbench..."
ghdl -a --std=08 --workdir=../../work ../../verification/system/${TB_SEQ}.vhd

echo "Elaborating..."
ghdl -e --std=08 --workdir=../../work ${TB_SEQ}

echo "Running simulation (this may take a while)..."
ghdl -r --std=08 --workdir=../../work ${TB_SEQ} --stop-time=1000ms 2>&1 | tee $LOG_SEQ

if grep -q "ALL TESTS PASSED\|PASS: Accuracy" $LOG_SEQ; then
    echo -e "${GREEN}✓ Sequential variant PASSED${NC}"
    SEQ_PASS=1
else
    echo -e "${RED}✗ Sequential variant FAILED${NC}"
    SEQ_PASS=0
fi

echo ""

# Test parallel variant
echo "========================================="
echo "Step 3b: Test Parallel Variant"
echo "========================================="

TB_PAR="tb_qnn_fault_dataset_parallel"
LOG_PAR="sim_parallel_${NUM_SAMPLES}.log"

echo "Compiling testbench..."
ghdl -a --std=08 --workdir=../../work ../../verification/system/${TB_PAR}.vhd

echo "Elaborating..."
ghdl -e --std=08 --workdir=../../work ${TB_PAR}

echo "Running simulation (this may take a while)..."
ghdl -r --std=08 --workdir=../../work ${TB_PAR} --stop-time=1000ms 2>&1 | tee $LOG_PAR

if grep -q "ALL TESTS PASSED\|PASS: Accuracy" $LOG_PAR; then
    echo -e "${GREEN}✓ Parallel variant PASSED${NC}"
    PAR_PASS=1
else
    echo -e "${RED}✗ Parallel variant FAILED${NC}"
    PAR_PASS=0
fi

echo ""

# Summary
echo "========================================="
echo "System Test Summary"
echo "========================================="
echo "Samples tested: $NUM_SAMPLES"
echo ""

if [ $SEQ_PASS -eq 1 ]; then
    echo -e "Sequential: ${GREEN}PASS${NC}"
else
    echo -e "Sequential: ${RED}FAIL${NC}"
fi

if [ $PAR_PASS -eq 1 ]; then
    echo -e "Parallel:   ${GREEN}PASS${NC}"
else
    echo -e "Parallel:   ${RED}FAIL${NC}"
fi

echo ""
echo "Logs:"
echo "  Sequential: $LOG_SEQ"
echo "  Parallel:   $LOG_PAR"
echo ""

if [ $SEQ_PASS -eq 1 ] && [ $PAR_PASS -eq 1 ]; then
    echo -e "${GREEN}✓ ALL SYSTEM TESTS PASSED!${NC}"
    exit 0
else
    echo -e "${RED}✗ SOME TESTS FAILED${NC}"
    exit 1
fi
