#!/usr/bin/env python3
"""
VHDL Validator
Post-simulation validation against golden model

Compares VHDL simulation outputs with Python golden model predictions
to verify correctness of the hardware implementation.
"""

import re
import numpy as np
import pandas as pd
import argparse
from pathlib import Path
import sys
import os

# Add current directory to path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from golden_model import FaultDetectionQNN, real_to_q4_11, q4_11_to_real


def parse_simulation_output(log_file):
    """
    Extract VHDL output predictions from simulation log.

    Expected format in log:
        Sample X/Y: Output=Z Pred=P Label=L

    Returns:
        List of tuples: (sample_idx, output_value, prediction, label)
    """
    results = []

    with open(log_file, 'r') as f:
        for line in f:
            # Match sample output lines
            match = re.search(r'Sample\s+(\d+)/\d+:\s+Output=(-?\d+)\s+Pred=(\d+)\s+Label=(\d+)', line)
            if match:
                sample_idx = int(match.group(1)) - 1  # Convert to 0-indexed
                output_val = int(match.group(2))
                prediction = int(match.group(3))
                label = int(match.group(4))
                results.append((sample_idx, output_val, prediction, label))

    return results


def load_dataset_normalized(csv_path, num_samples):
    """Load and normalize dataset (matching dataset_to_vhdl.py)."""
    df = pd.read_csv(csv_path)
    df.columns = df.columns.str.strip().str.rstrip(',')

    df = df.head(num_samples)

    input_cols = ['Ia', 'Ib', 'Ic', 'Va', 'Vb', 'Vc']

    # Normalize (same as dataset_to_vhdl.py)
    for col in input_cols:
        data = df[col].values
        mean = np.mean(data)
        std = np.std(data)
        normalized_data = (data - mean) / std

        norm_min = np.min(normalized_data)
        norm_max = np.max(normalized_data)
        norm_range = norm_max - norm_min

        if norm_range > 0:
            scaled_data = ((normalized_data - norm_min) / norm_range) * 7.0 - 3.5
        else:
            scaled_data = normalized_data

        scaled_data = np.clip(scaled_data, -4.0, 4.0)
        df[col] = scaled_data

    return df


def compare_with_golden_model(vhdl_results, dataset_path, num_samples):
    """
    Compare VHDL outputs with Python golden model.

    Args:
        vhdl_results: List of (sample_idx, output_val, prediction, label)
        dataset_path: Path to detect_dataset.csv
        num_samples: Number of samples

    Returns:
        Dictionary with comparison results
    """
    print(f"Loading dataset and running golden model...")

    # Load and normalize dataset
    df = load_dataset_normalized(dataset_path, num_samples)

    # Initialize golden model
    weight_dir = "/home/arunupscee/Desktop/xtortion/qnn_64_32_16_2_1/meghalya/fault_detection_model_weights_quantized"
    model = FaultDetectionQNN(use_fixed_point=True)
    model.load_weights(weight_dir)

    # Run golden model on all samples
    golden_outputs = []
    golden_predictions = []

    input_cols = ['Ia', 'Ib', 'Ic', 'Va', 'Vb', 'Vc']

    print(f"Running golden model on {num_samples} samples...")
    for idx, row in df.iterrows():
        # Get input features
        x = row[input_cols].values

        # Run golden model
        y_golden = model.predict(x)

        # Convert to Q4.11
        y_q4_11 = real_to_q4_11(y_golden)

        # Apply threshold
        pred_golden = 1 if y_q4_11 >= 1024 else 0

        golden_outputs.append(y_q4_11)
        golden_predictions.append(pred_golden)

    # Compare VHDL vs Golden
    print(f"\nComparing VHDL vs Golden Model...")

    vhdl_dict = {r[0]: r for r in vhdl_results}

    matches = 0
    mismatches = []
    total_vhdl_correct = 0
    total_golden_correct = 0

    for idx in range(min(num_samples, len(golden_outputs))):
        if idx in vhdl_dict:
            _, vhdl_out, vhdl_pred, label = vhdl_dict[idx]
            golden_out = golden_outputs[idx]
            golden_pred = golden_predictions[idx]

            # Check if predictions match
            if vhdl_pred == golden_pred:
                matches += 1
            else:
                mismatches.append({
                    'sample': idx,
                    'vhdl_out': vhdl_out,
                    'vhdl_pred': vhdl_pred,
                    'golden_out': golden_out,
                    'golden_pred': golden_pred,
                    'label': label,
                    'diff': abs(vhdl_out - golden_out)
                })

            # Track accuracy
            if vhdl_pred == label:
                total_vhdl_correct += 1
            if golden_pred == label:
                total_golden_correct += 1

    # Calculate metrics
    vhdl_accuracy = (total_vhdl_correct / num_samples) * 100
    golden_accuracy = (total_golden_correct / num_samples) * 100
    agreement = (matches / num_samples) * 100

    results = {
        'num_samples': num_samples,
        'vhdl_accuracy': vhdl_accuracy,
        'golden_accuracy': golden_accuracy,
        'agreement': agreement,
        'matches': matches,
        'mismatches': mismatches,
        'vhdl_correct': total_vhdl_correct,
        'golden_correct': total_golden_correct
    }

    return results


def generate_report(results, output_path):
    """Generate Markdown report with validation results."""

    report = f"""# VHDL Verification Report

## Summary

- **Total Samples**: {results['num_samples']}
- **VHDL Accuracy**: {results['vhdl_accuracy']:.2f}%
- **Golden Model Accuracy**: {results['golden_accuracy']:.2f}%
- **VHDL vs Golden Agreement**: {results['agreement']:.2f}%

## Verdict

"""

    if results['vhdl_accuracy'] >= 99.0 and results['agreement'] >= 99.0:
        report += "✓ **PASS** - VHDL implementation matches golden model (≥99% accuracy)\n\n"
    elif results['vhdl_accuracy'] >= 99.0:
        report += "⚠ **WARNING** - VHDL accuracy is good but disagreement with golden model detected\n\n"
    else:
        report += "✗ **FAIL** - VHDL accuracy below 99% threshold\n\n"

    ## Detailed Results

    report += f"""## Detailed Results

### Accuracy Comparison

| Metric | VHDL | Golden Model |
|--------|------|--------------|
| Correct Predictions | {results['vhdl_correct']} | {results['golden_correct']} |
| Accuracy | {results['vhdl_accuracy']:.2f}% | {results['golden_accuracy']:.2f}% |

### Agreement Analysis

- **Matching Predictions**: {results['matches']} / {results['num_samples']}
- **Agreement Rate**: {results['agreement']:.2f}%
- **Mismatches**: {len(results['mismatches'])}

"""

    if len(results['mismatches']) > 0:
        report += f"""## Mismatched Samples

Found {len(results['mismatches'])} samples where VHDL and Golden Model disagree:

| Sample | VHDL Out | VHDL Pred | Golden Out | Golden Pred | Label | Diff |
|--------|----------|-----------|------------|-------------|-------|------|
"""
        for mm in results['mismatches'][:20]:  # Show first 20
            report += f"| {mm['sample']} | {mm['vhdl_out']} | {mm['vhdl_pred']} | {mm['golden_out']} | {mm['golden_pred']} | {mm['label']} | {mm['diff']} |\n"

        if len(results['mismatches']) > 20:
            report += f"\n... and {len(results['mismatches']) - 20} more mismatches\n"

    report += f"""
## Conclusion

"""

    if results['vhdl_accuracy'] >= 99.0 and results['agreement'] >= 99.0:
        report += "The VHDL implementation is **verified** and ready for deployment.\n"
    else:
        report += "The VHDL implementation requires **debugging** before deployment.\n"

    report += """
---
*Generated by vhdl_validator.py*
"""

    # Write report
    with open(output_path, 'w') as f:
        f.write(report)

    print(f"\n✓ Report written to: {output_path}")


def main():
    parser = argparse.ArgumentParser(description='Validate VHDL simulation against golden model')
    parser.add_argument('--log', type=str, required=True,
                       help='Path to simulation log file')
    parser.add_argument('--csv', type=str,
                       default='/home/arunupscee/Desktop/xtortion/qnn_64_32_16_2_1/Electrical Fault detection and classification/detect_dataset.csv',
                       help='Path to detect_dataset.csv')
    parser.add_argument('--samples', type=int, default=1000,
                       help='Number of samples (must match simulation)')
    parser.add_argument('--output', type=str, default='verification_report.md',
                       help='Output report file')

    args = parser.parse_args()

    print("=" * 60)
    print("VHDL Validation Against Golden Model")
    print("=" * 60)

    # Parse simulation output
    print(f"\nParsing simulation log: {args.log}")
    vhdl_results = parse_simulation_output(args.log)
    print(f"  Found {len(vhdl_results)} sample results")

    if len(vhdl_results) == 0:
        print("ERROR: No results found in simulation log")
        return 1

    # Compare with golden model
    results = compare_with_golden_model(vhdl_results, args.csv, args.samples)

    # Generate report
    generate_report(results, args.output)

    # Print summary
    print("\n" + "=" * 60)
    print("Validation Summary")
    print("=" * 60)
    print(f"VHDL Accuracy:     {results['vhdl_accuracy']:.2f}%")
    print(f"Golden Accuracy:   {results['golden_accuracy']:.2f}%")
    print(f"Agreement:         {results['agreement']:.2f}%")
    print(f"Mismatches:        {len(results['mismatches'])}")

    if results['vhdl_accuracy'] >= 99.0 and results['agreement'] >= 99.0:
        print("\n✓ PASS - Verification successful!")
        return 0
    else:
        print("\n✗ FAIL - Verification failed")
        return 1


if __name__ == "__main__":
    sys.exit(main())
