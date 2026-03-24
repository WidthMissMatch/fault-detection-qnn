#!/bin/bash
################################################################################
# Clean Build Artifacts
# Removes all generated files (work library, waveforms, reports)
################################################################################

PROJECT_ROOT="/home/arunupscee/Desktop/xtortion/fault_detection_qnn"
BUILD_DIR="${PROJECT_ROOT}/build"

echo "Cleaning build artifacts..."

# Remove build outputs
rm -rf "${BUILD_DIR}/work"/*
rm -rf "${BUILD_DIR}/waveforms"/*
rm -rf "${BUILD_DIR}/reports"/*

# Remove stray build artifacts from root (if any)
rm -f "${PROJECT_ROOT}/work-obj*.cf"
rm -f "${PROJECT_ROOT}/*.o"

# Recreate empty directories
mkdir -p "${BUILD_DIR}/work"
mkdir -p "${BUILD_DIR}/waveforms"
mkdir -p "${BUILD_DIR}/reports"

echo "✓ Build artifacts cleaned"
echo ""
echo "Cleaned directories:"
echo "  - build/work/"
echo "  - build/waveforms/"
echo "  - build/reports/"
echo "  - Root directory (*.cf, *.o)"
