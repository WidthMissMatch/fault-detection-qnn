#!/usr/bin/env python3
"""
Dataset to VHDL Converter
Converts CSV dataset to VHDL test vector package for verification

Input: detect_dataset.csv
Output: dataset_test_vectors_pkg.vhd

The CSV has columns: Output (S), Ia, Ib, Ic, Va, Vb, Vc
Inputs are: Ia, Ib, Ic, Va, Vb, Vc (6 features)
Output is: Output (S) (binary classification: 0 or 1)
"""

import pandas as pd
import numpy as np
import argparse
import os
from pathlib import Path


def normalize_dataset(df):
    """
    Normalize dataset inputs to [-4, +4] range for Q4.11 format.
    This must match the normalization used during training.

    Args:
        df: DataFrame with columns Ia, Ib, Ic, Va, Vb, Vc, Output (S)

    Returns:
        Normalized DataFrame
    """
    # Get input columns
    input_cols = ['Ia', 'Ib', 'Ic', 'Va', 'Vb', 'Vc']

    # Calculate statistics for normalization
    # Use robust normalization (subtract median, scale by IQR)
    normalized_df = df.copy()

    for col in input_cols:
        # Get column data
        data = df[col].values

        # Calculate statistics
        mean = np.mean(data)
        std = np.std(data)

        # Prevent division by zero for single-sample case
        if std < 1e-8:
            std = 1.0

        # Normalize: (x - mean) / std
        normalized_data = (data - mean) / std

        # Scale to [-4, +4] range (with some margin)
        # Find min/max of normalized data
        norm_min = np.min(normalized_data)
        norm_max = np.max(normalized_data)
        norm_range = norm_max - norm_min

        # Map to [-3.5, +3.5] to leave margin for Q4.11
        if norm_range > 0:
            scaled_data = ((normalized_data - norm_min) / norm_range) * 7.0 - 3.5
        else:
            scaled_data = normalized_data

        # Clip to [-4, +4] for safety
        scaled_data = np.clip(scaled_data, -4.0, 4.0)

        normalized_df[col] = scaled_data

    return normalized_df


def real_to_q4_11(value):
    """Convert floating-point value to Q4.11 integer representation."""
    scaled = int(round(value * 2048))
    # Saturate to 16-bit signed range
    if scaled > 32767:
        scaled = 32767
    elif scaled < -32768:
        scaled = -32768
    return scaled


def export_dataset_to_vhdl(csv_path, output_path, num_samples=1000):
    """
    Convert CSV dataset to VHDL test vector package.

    Args:
        csv_path: Path to detect_dataset.csv
        output_path: Path to output VHDL package file
        num_samples: Number of samples to export (default 1000)
    """

    print(f"Loading dataset from: {csv_path}")

    # Read CSV
    df = pd.read_csv(csv_path)

    # Clean column names (remove trailing spaces/commas)
    df.columns = df.columns.str.strip().str.rstrip(',')

    # Check for required columns
    required_cols = ['Ia', 'Ib', 'Ic', 'Va', 'Vb', 'Vc', 'Output (S)']
    for col in required_cols:
        if col not in df.columns:
            raise ValueError(f"Missing column: {col}")

    print(f"Total samples in dataset: {len(df)}")

    # Store full dataset for computing normalization statistics
    df_full = df.copy()

    # Limit number of samples
    if num_samples > len(df):
        num_samples = len(df)
        print(f"Warning: Requested {num_samples} samples but only {len(df)} available")

    df = df.head(num_samples)
    print(f"Using {num_samples} samples for VHDL package")

    # Normalize inputs using full dataset statistics
    # This prevents NaN issues with small sample counts
    print("Normalizing inputs (using full dataset statistics)...")

    # Calculate normalization parameters from full dataset
    input_cols = ['Ia', 'Ib', 'Ic', 'Va', 'Vb', 'Vc']
    norm_params = {}
    for col in input_cols:
        norm_params[col] = {
            'mean': np.mean(df_full[col].values),
            'std': max(np.std(df_full[col].values), 1e-8)  # Prevent division by zero
        }

    # Apply normalization to subset
    df_normalized = df.copy()
    for col in input_cols:
        data = df[col].values
        mean = norm_params[col]['mean']
        std = norm_params[col]['std']

        # Normalize: (x - mean) / std
        normalized_data = (data - mean) / std

        # Scale to [-4, +4] range
        norm_min = np.min(df_full[col].values - mean) / std
        norm_max = np.max(df_full[col].values - mean) / std
        norm_range = norm_max - norm_min

        if norm_range > 0:
            scaled_data = ((normalized_data - norm_min) / norm_range) * 7.0 - 3.5
        else:
            scaled_data = normalized_data

        # Clip to [-4, +4] for safety
        scaled_data = np.clip(scaled_data, -4.0, 4.0)

        df_normalized[col] = scaled_data

    # Convert to Q4.11
    print("Converting to Q4.11 format...")
    input_cols = ['Ia', 'Ib', 'Ic', 'Va', 'Vb', 'Vc']

    # Generate VHDL package
    print(f"Generating VHDL package: {output_path}")

    vhdl_content = f"""--------------------------------------------------------------------------------
-- Package: dataset_test_vectors_pkg
-- Description: Test vectors from detect_dataset.csv for verification
--              {num_samples} samples converted to Q4.11 format
--
-- Auto-generated by dataset_to_vhdl.py
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package dataset_test_vectors_pkg is

    -- Number of test samples
    constant C_NUM_SAMPLES : positive := {num_samples};

    -- Input vector type (6 features: Ia, Ib, Ic, Va, Vb, Vc)
    type t_input_vector is array(0 to 5) of signed(15 downto 0);
    type t_input_array is array(0 to C_NUM_SAMPLES-1) of t_input_vector;

    -- Output label type (binary: 0 or 1)
    type t_label_array is array(0 to C_NUM_SAMPLES-1) of integer range 0 to 1;

    -- Test inputs (Q4.11 format)
    constant C_TEST_INPUTS : t_input_array := (
"""

    # Add test vectors
    sample_idx = 0
    for idx, row in df_normalized.iterrows():
        # Convert inputs to Q4.11
        ia_q = real_to_q4_11(row['Ia'])
        ib_q = real_to_q4_11(row['Ib'])
        ic_q = real_to_q4_11(row['Ic'])
        va_q = real_to_q4_11(row['Va'])
        vb_q = real_to_q4_11(row['Vb'])
        vc_q = real_to_q4_11(row['Vc'])

        # Format: (Ia, Ib, Ic, Va, Vb, Vc)
        # For single-element arrays, use explicit index notation
        if num_samples == 1:
            vhdl_content += f"        0 => (to_signed({ia_q:6d}, 16), to_signed({ib_q:6d}, 16), to_signed({ic_q:6d}, 16), to_signed({va_q:6d}, 16), to_signed({vb_q:6d}, 16), to_signed({vc_q:6d}, 16))   -- {sample_idx}\n"
        elif sample_idx < num_samples - 1:
            vhdl_content += f"        (to_signed({ia_q:6d}, 16), to_signed({ib_q:6d}, 16), to_signed({ic_q:6d}, 16), to_signed({va_q:6d}, 16), to_signed({vb_q:6d}, 16), to_signed({vc_q:6d}, 16)),  -- {sample_idx}\n"
        else:
            vhdl_content += f"        (to_signed({ia_q:6d}, 16), to_signed({ib_q:6d}, 16), to_signed({ic_q:6d}, 16), to_signed({va_q:6d}, 16), to_signed({vb_q:6d}, 16), to_signed({vc_q:6d}, 16))   -- {sample_idx}\n"
        sample_idx += 1

    vhdl_content += """    );

    -- Expected labels (0 = normal, 1 = fault)
    constant C_TEST_LABELS : t_label_array := (
"""

    # Add labels
    label_idx = 0
    for idx, row in df.iterrows():
        label = int(row['Output (S)'])
        # For single-element arrays, use explicit index notation
        if num_samples == 1:
            vhdl_content += f"        0 => {label}   -- {label_idx}\n"
        elif label_idx < num_samples - 1:
            vhdl_content += f"        {label},  -- {label_idx}\n"
        else:
            vhdl_content += f"        {label}   -- {label_idx}\n"
        label_idx += 1

    vhdl_content += """    );

end package dataset_test_vectors_pkg;
"""

    # Write to file
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, 'w') as f:
        f.write(vhdl_content)

    print(f"✓ VHDL package written to: {output_path}")

    # Print statistics
    print("\nDataset Statistics:")
    print(f"  Total samples: {num_samples}")
    labels = df['Output (S)'].values
    print(f"  Class 0 (normal): {np.sum(labels == 0)} samples ({100*np.sum(labels == 0)/num_samples:.1f}%)")
    print(f"  Class 1 (fault):  {np.sum(labels == 1)} samples ({100*np.sum(labels == 1)/num_samples:.1f}%)")

    # Print normalization ranges
    print("\nNormalized Input Ranges (Q4.11):")
    for col in input_cols:
        col_data = df_normalized[col].values
        col_q4_11 = [real_to_q4_11(x) for x in col_data]
        print(f"  {col:3s}: [{np.min(col_data):7.3f}, {np.max(col_data):7.3f}]  ->  [{np.min(col_q4_11):6d}, {np.max(col_q4_11):6d}]")


def main():
    parser = argparse.ArgumentParser(description='Convert dataset CSV to VHDL test vectors')
    parser.add_argument('--csv', type=str,
                       default='/home/arunupscee/Desktop/xtortion/qnn_64_32_16_2_1/Electrical Fault detection and classification/detect_dataset.csv',
                       help='Path to detect_dataset.csv')
    parser.add_argument('--output', type=str,
                       default='../verification/system/dataset_test_vectors_pkg.vhd',
                       help='Output VHDL package file')
    parser.add_argument('--samples', type=int, default=1000,
                       help='Number of samples to export (default: 1000)')

    args = parser.parse_args()

    # Resolve paths
    script_dir = Path(__file__).parent
    csv_path = args.csv
    output_path = script_dir / args.output

    # Export
    export_dataset_to_vhdl(csv_path, output_path, args.samples)
    print("\n✓ Done!")


if __name__ == "__main__":
    main()
