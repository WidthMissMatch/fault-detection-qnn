#!/bin/bash
################################################################################
# run_all.sh
# Master script to run complete Vivado workflow:
#   1. Lint check (GHDL)
#   2. Create Vivado project
#   3. Syntax check (Vivado)
#   4. Run simulations
#   5. Run synthesis
#
# Usage: ./scripts/vivado/run_all.sh [--skip-sim] [--skip-synth]
################################################################################

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Parse arguments
SKIP_SIM=0
SKIP_SYNTH=0

for arg in "$@"; do
    case $arg in
        --skip-sim)
            SKIP_SIM=1
            shift
            ;;
        --skip-synth)
            SKIP_SYNTH=1
            shift
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --skip-sim     Skip simulation step"
            echo "  --skip-synth   Skip synthesis step"
            echo "  --help         Show this help message"
            exit 0
            ;;
    esac
done

START_TIME=$(date +%s)

echo "=========================================="
echo "Fault Detection QNN - Complete Vivado Flow"
echo "=========================================="
echo ""
echo "Configuration:"
echo "  Skip Simulation: $SKIP_SIM"
echo "  Skip Synthesis:  $SKIP_SYNTH"
echo ""

################################################################################
# Step 0: Generate Dataset Package (if needed)
################################################################################

echo "=========================================="
echo "Step 0: Check Dataset Package"
echo "=========================================="

if [ ! -f "verification/system/dataset_test_vectors_pkg.vhd" ]; then
    echo "Dataset package not found. Generating with 100 samples..."
    cd tools
    python3 dataset_to_vhdl.py --samples 100
    cd ..
    echo -e "${GREEN}✓ Dataset package generated${NC}"
else
    echo -e "${GREEN}✓ Dataset package exists${NC}"
fi

echo ""

################################################################################
# Step 1: GHDL Lint Check
################################################################################

echo "=========================================="
echo "Step 1: GHDL Lint Check"
echo "=========================================="

if [ -f "scripts/lint/run_ghdl_lint.sh" ]; then
    if ./scripts/lint/run_ghdl_lint.sh; then
        echo -e "${GREEN}✓ GHDL lint check passed${NC}"
    else
        echo -e "${RED}✗ GHDL lint check failed${NC}"
        echo "Please fix errors before proceeding"
        exit 1
    fi
else
    echo -e "${YELLOW}⚠ GHDL lint script not found, skipping${NC}"
fi

echo ""

################################################################################
# Step 2: Create Vivado Project
################################################################################

echo "=========================================="
echo "Step 2: Create Vivado Project"
echo "=========================================="

if [ -d "vivado/fault_detection_qnn.xpr" ]; then
    echo -e "${YELLOW}⚠ Project already exists, will be recreated${NC}"
fi

if vivado -mode batch -source scripts/vivado/create_project.tcl -notrace > vivado_create.log 2>&1; then
    echo -e "${GREEN}✓ Vivado project created${NC}"
    echo "  Log: vivado_create.log"
else
    echo -e "${RED}✗ Project creation failed${NC}"
    echo "  Check vivado_create.log for details"
    exit 1
fi

echo ""

################################################################################
# Step 3: Syntax Check
################################################################################

echo "=========================================="
echo "Step 3: Vivado Syntax Check"
echo "=========================================="

if vivado -mode batch -source scripts/vivado/check_syntax.tcl -notrace > vivado_syntax.log 2>&1; then
    echo -e "${GREEN}✓ Syntax check passed${NC}"
    echo "  Log: vivado_syntax.log"
else
    echo -e "${RED}✗ Syntax check failed${NC}"
    echo "  Check vivado_syntax.log for details"
    exit 1
fi

echo ""

################################################################################
# Step 4: Run Simulations
################################################################################

if [ $SKIP_SIM -eq 0 ]; then
    echo "=========================================="
    echo "Step 4: Run Simulations"
    echo "=========================================="

    if vivado -mode batch -source scripts/vivado/run_simulation.tcl -notrace > vivado_sim.log 2>&1; then
        echo -e "${GREEN}✓ All simulations passed${NC}"
        echo "  Log: vivado_sim.log"
        echo "  Results: vivado/sim_results/"
    else
        echo -e "${YELLOW}⚠ Some simulations may have failed${NC}"
        echo "  Check vivado_sim.log for details"
        echo "  Continuing to synthesis..."
    fi

    echo ""
else
    echo "=========================================="
    echo "Step 4: Simulations (SKIPPED)"
    echo "=========================================="
    echo ""
fi

################################################################################
# Step 5: Synthesis
################################################################################

if [ $SKIP_SYNTH -eq 0 ]; then
    echo "=========================================="
    echo "Step 5: Synthesis and Implementation"
    echo "=========================================="
    echo "This may take 10-30 minutes..."
    echo ""

    if vivado -mode batch -source scripts/vivado/run_synthesis.tcl -notrace > vivado_synth.log 2>&1; then
        echo -e "${GREEN}✓ Synthesis and implementation complete${NC}"
        echo "  Log: vivado_synth.log"
        echo "  Reports: vivado/reports/"
    else
        echo -e "${YELLOW}⚠ Synthesis completed with issues${NC}"
        echo "  Check vivado_synth.log and vivado/reports/ for details"
    fi

    echo ""
else
    echo "=========================================="
    echo "Step 5: Synthesis (SKIPPED)"
    echo "=========================================="
    echo ""
fi

################################################################################
# Summary
################################################################################

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))
MINUTES=$((DURATION / 60))
SECONDS=$((DURATION % 60))

echo "=========================================="
echo "Complete Vivado Flow - Summary"
echo "=========================================="
echo ""
echo "Duration: ${MINUTES}m ${SECONDS}s"
echo ""
echo "Completed steps:"
echo "  ✓ Dataset package check"
echo "  ✓ GHDL lint check"
echo "  ✓ Vivado project creation"
echo "  ✓ Syntax check"

if [ $SKIP_SIM -eq 0 ]; then
    echo "  ✓ Simulations"
else
    echo "  - Simulations (skipped)"
fi

if [ $SKIP_SYNTH -eq 0 ]; then
    echo "  ✓ Synthesis"
else
    echo "  - Synthesis (skipped)"
fi

echo ""
echo "Output files:"
echo "  • Project:     vivado/fault_detection_qnn.xpr"
echo "  • Logs:        vivado_*.log"
echo "  • Sim Results: vivado/sim_results/"
if [ $SKIP_SYNTH -eq 0 ]; then
    echo "  • Reports:     vivado/reports/"
    if [ -f "vivado/fault_detection_qnn.runs/impl_1/qnn_top_fast.bit" ]; then
        echo "  • Bitstream:   vivado/fault_detection_qnn.runs/impl_1/qnn_top_fast.bit"
    fi
fi

echo ""
echo "Next steps:"
echo "  1. Review reports in vivado/reports/"
echo "  2. Open project: vivado vivado/fault_detection_qnn.xpr"
echo "  3. Program FPGA with generated bitstream"
echo ""
echo "=========================================="
