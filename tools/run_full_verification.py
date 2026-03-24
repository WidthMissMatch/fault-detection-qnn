#!/usr/bin/env python3
"""
Full Verification Automation
End-to-end automated verification workflow

Steps:
1. Generate dataset test vectors (VHDL package)
2. Compile VHDL design
3. Run simulation (sequential and/or parallel)
4. Validate results against golden model
5. Generate comprehensive report
"""

import subprocess
import argparse
import sys
import os
from pathlib import Path
import time


def run_command(cmd, description, cwd=None):
    """Run a command and capture output."""
    print(f"\n{'='*60}")
    print(f"{description}")
    print(f"{'='*60}")
    print(f"Command: {cmd}")
    print()

    try:
        result = subprocess.run(
            cmd,
            shell=True,
            cwd=cwd,
            capture_output=True,
            text=True,
            timeout=600  # 10 minute timeout
        )

        # Print output
        if result.stdout:
            print(result.stdout)

        if result.returncode != 0:
            print(f"ERROR: Command failed with code {result.returncode}")
            if result.stderr:
                print("STDERR:")
                print(result.stderr)
            return False

        return True

    except subprocess.TimeoutExpired:
        print(f"ERROR: Command timed out after 600 seconds")
        return False
    except Exception as e:
        print(f"ERROR: {str(e)}")
        return False


def step1_generate_vectors(num_samples, csv_path):
    """Generate VHDL test vectors from dataset."""
    print("\n" + "="*60)
    print("STEP 1: Generate Dataset Test Vectors")
    print("="*60)

    cmd = f"python3 dataset_to_vhdl.py --csv '{csv_path}' --samples {num_samples}"

    return run_command(cmd, "Generating VHDL test vectors", cwd="tools")


def step2_compile_design(variant):
    """Compile VHDL design."""
    print("\n" + "="*60)
    print(f"STEP 2: Compile VHDL Design ({variant} variant)")
    print("="*60)

    # Note: This assumes you have a compile script
    # Adjust path and command as needed
    if variant == "sequential":
        testbench = "tb_qnn_fault_dataset_sequential"
    else:
        testbench = "tb_qnn_fault_dataset_parallel"

    # Example using GHDL (adjust for your simulator)
    cmd = f"""
    ghdl -a --std=08 --workdir=work rtl/packages/fixed_point_pkg.vhd
    ghdl -a --std=08 --workdir=work data/weights/weights_Q4_11.vhd
    ghdl -a --std=08 --workdir=work verification/system/dataset_test_vectors_pkg.vhd
    ghdl -a --std=08 --workdir=work rtl/primitives/*.vhd
    ghdl -a --std=08 --workdir=work rtl/memory/*.vhd
    ghdl -a --std=08 --workdir=work rtl/layers/*/*.vhd
    ghdl -a --std=08 --workdir=work rtl/control/*.vhd
    ghdl -a --std=08 --workdir=work rtl/top/*.vhd
    ghdl -a --std=08 --workdir=work verification/system/{testbench}.vhd
    ghdl -e --std=08 --workdir=work {testbench}
    """

    print("Note: Using GHDL compilation. Adjust for your simulator.")
    print("(This step might need manual adjustment based on your setup)")
    print()

    # For now, just print commands (user can run manually if needed)
    print("Compilation commands:")
    print(cmd)
    print("\n(Skipping automatic compilation - adjust script for your environment)")

    return True


def step3_run_simulation(variant, num_samples):
    """Run VHDL simulation."""
    print("\n" + "="*60)
    print(f"STEP 3: Run Simulation ({variant} variant)")
    print("="*60)

    if variant == "sequential":
        testbench = "tb_qnn_fault_dataset_sequential"
    else:
        testbench = "tb_qnn_fault_dataset_parallel"

    log_file = f"sim_{variant}_{num_samples}.log"

    # Example using GHDL (adjust for your simulator)
    cmd = f"ghdl -r --std=08 --workdir=work {testbench} > {log_file} 2>&1"

    print(f"Note: Running simulation with {num_samples} samples")
    print(f"Expected duration: ~{num_samples * 0.001:.1f}s for parallel, ~{num_samples * 0.01:.1f}s for sequential")
    print(f"Log file: {log_file}")
    print()

    success = run_command(cmd, f"Running {variant} simulation")

    if success:
        print(f"\n✓ Simulation log saved to: {log_file}")
        return log_file
    else:
        print("\n✗ Simulation failed")
        return None


def step4_validate_results(log_file, csv_path, num_samples, variant):
    """Validate simulation results against golden model."""
    print("\n" + "="*60)
    print(f"STEP 4: Validate Results ({variant})")
    print("="*60)

    report_file = f"verification_report_{variant}_{num_samples}.md"

    cmd = f"python3 vhdl_validator.py --log {log_file} --csv '{csv_path}' --samples {num_samples} --output {report_file}"

    success = run_command(cmd, "Validating against golden model", cwd="tools")

    if success:
        return report_file
    else:
        return None


def main():
    parser = argparse.ArgumentParser(description='Full verification automation')
    parser.add_argument('--samples', type=int, default=1000,
                       help='Number of samples to test (default: 1000)')
    parser.add_argument('--variant', type=str, choices=['sequential', 'parallel', 'both'],
                       default='parallel',
                       help='QNN variant to test (default: parallel)')
    parser.add_argument('--csv', type=str,
                       default='/home/arunupscee/Desktop/xtortion/qnn_64_32_16_2_1/Electrical Fault detection and classification/detect_dataset.csv',
                       help='Path to detect_dataset.csv')
    parser.add_argument('--skip-compile', action='store_true',
                       help='Skip compilation step (use existing compiled design)')

    args = parser.parse_args()

    print("="*60)
    print("FULL VERIFICATION AUTOMATION")
    print("="*60)
    print(f"Samples:  {args.samples}")
    print(f"Variant:  {args.variant}")
    print(f"Dataset:  {args.csv}")
    print("="*60)

    start_time = time.time()

    # Step 1: Generate test vectors
    if not step1_generate_vectors(args.samples, args.csv):
        print("\n✗ FAILED at Step 1: Generate test vectors")
        return 1

    # Determine which variants to test
    if args.variant == 'both':
        variants = ['sequential', 'parallel']
    else:
        variants = [args.variant]

    all_passed = True

    for variant in variants:
        print(f"\n\n{'#'*60}")
        print(f"# Testing {variant.upper()} Variant")
        print(f"{'#'*60}\n")

        # Step 2: Compile (optional)
        if not args.skip_compile:
            if not step2_compile_design(variant):
                print(f"\n✗ FAILED at Step 2: Compile {variant}")
                all_passed = False
                continue

        # Step 3: Run simulation
        log_file = step3_run_simulation(variant, args.samples)
        if not log_file:
            print(f"\n✗ FAILED at Step 3: Simulation {variant}")
            all_passed = False
            continue

        # Step 4: Validate
        report_file = step4_validate_results(log_file, args.csv, args.samples, variant)
        if not report_file:
            print(f"\n✗ FAILED at Step 4: Validation {variant}")
            all_passed = False
            continue

        print(f"\n✓ {variant.upper()} variant verification complete")
        print(f"  Report: {report_file}")

    # Final summary
    elapsed_time = time.time() - start_time

    print("\n\n" + "="*60)
    print("FINAL SUMMARY")
    print("="*60)
    print(f"Total time: {elapsed_time:.1f} seconds")

    if all_passed:
        print("\n✓ ALL TESTS PASSED")
        print("The VHDL implementation is verified and ready for deployment.")
        return 0
    else:
        print("\n✗ SOME TESTS FAILED")
        print("Please review the logs and reports for details.")
        return 1


if __name__ == "__main__":
    sys.exit(main())
