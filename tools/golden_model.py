#!/usr/bin/env python3
"""
Golden Model for Fault Detection QNN
Implements the neural network in both floating-point and fixed-point (Q4.11)

Architecture: 6 → 64 → 32 → 1
- Layer 0: Dense (6→64) + ReLU
- Layer 1: Dense (64→32) + ReLU
- Layer 2: Dense (32→1) + Sigmoid

Used for:
1. Generating test vectors for VHDL testbenches
2. Verifying VHDL outputs against Python results
3. Accuracy analysis (float vs fixed-point)
"""

import numpy as np
import json
import os


# Fixed-point format constants
FRAC_BITS = 11
DATA_WIDTH = 16
SCALE_FACTOR = 2**FRAC_BITS  # 2048


def real_to_q4_11(value):
    """Convert floating-point value to Q4.11 integer representation."""
    scaled = int(round(value * SCALE_FACTOR))
    # Saturate to 16-bit signed range
    if scaled > 32767:
        scaled = 32767
    elif scaled < -32768:
        scaled = -32768
    return scaled


def q4_11_to_real(value):
    """Convert Q4.11 integer back to floating-point."""
    return float(value) / SCALE_FACTOR


def relu_float(x):
    """ReLU activation (floating-point)."""
    return np.maximum(0, x)


def relu_fixed(x):
    """ReLU activation (fixed-point)."""
    return np.maximum(0, x)


def sigmoid_float(x):
    """Sigmoid activation (floating-point)."""
    return 1.0 / (1.0 + np.exp(-x))


def sigmoid_fixed(x):
    """
    Sigmoid activation (fixed-point, piecewise linear approximation).
    Matches VHDL implementation.
    """
    result = np.zeros_like(x)

    # Region 1: x < -4, output = 0
    mask = x < -4.0
    result[mask] = 0.0

    # Region 2: -4 <= x < -2, output = 0.125 + 0.0625*x
    mask = (x >= -4.0) & (x < -2.0)
    result[mask] = 0.125 + 0.0625 * x[mask]

    # Region 3: -2 <= x < 2, output = 0.5 + 0.125*x
    mask = (x >= -2.0) & (x < 2.0)
    result[mask] = 0.5 + 0.125 * x[mask]

    # Region 4: 2 <= x < 4, output = 0.875 + 0.0625*x
    mask = (x >= 2.0) & (x < 4.0)
    result[mask] = 0.875 + 0.0625 * x[mask]

    # Region 5: x >= 4, output = 1
    mask = x >= 4.0
    result[mask] = 1.0

    # Saturate to [0, 1]
    result = np.clip(result, 0.0, 1.0)

    return result


class FaultDetectionQNN:
    """Fault Detection QNN model."""

    def __init__(self, use_fixed_point=False):
        """
        Initialize the model.

        Args:
            use_fixed_point: If True, use Q4.11 fixed-point arithmetic
        """
        self.use_fixed_point = use_fixed_point
        self.weights = {}
        self.biases = {}

    def load_weights(self, weight_dir):
        """Load weights from meghalya directory."""
        # Load weights info
        with open(os.path.join(weight_dir, 'weights_info.json'), 'r') as f:
            weights_info = json.load(f)

        # Process each layer
        for layer_info in weights_info['layers']:
            layer_idx = layer_info['layer_index']

            # Load kernel (weights)
            for weight_info in layer_info['weights']:
                if weight_info['type'] == 'kernel':
                    filename = weight_info['filename_npy']
                    filepath = os.path.join(weight_dir, filename)
                    self.weights[f'layer_{layer_idx}'] = np.load(filepath)

                elif weight_info['type'] == 'bias':
                    filename = weight_info['filename_npy']
                    filepath = os.path.join(weight_dir, filename)
                    self.biases[f'layer_{layer_idx}'] = np.load(filepath)

        print(f"Loaded weights for {len(self.weights)} layers")
        print(f"  Layer 0: {self.weights['layer_0'].shape}")
        print(f"  Layer 2: {self.weights['layer_2'].shape}")
        print(f"  Layer 4: {self.weights['layer_4'].shape}")

    def dense_layer_float(self, x, weights, bias, activation='relu'):
        """Dense layer with floating-point arithmetic."""
        # Matrix multiplication
        y = np.dot(x, weights) + bias

        # Activation
        if activation == 'relu':
            y = relu_float(y)
        elif activation == 'sigmoid':
            y = sigmoid_float(y)
        elif activation == 'linear':
            pass
        else:
            raise ValueError(f"Unknown activation: {activation}")

        return y

    def dense_layer_fixed(self, x, weights, bias, activation='relu'):
        """Dense layer with Q4.11 fixed-point arithmetic."""
        # Convert inputs to Q4.11
        x_int = np.array([real_to_q4_11(v) for v in x])
        w_int = np.array([[real_to_q4_11(v) for v in row] for row in weights])
        b_int = np.array([real_to_q4_11(v) for v in bias])

        # Matrix multiplication (integer arithmetic)
        # Result is Q8.22 (need to shift right by 11 bits)
        y_int = np.dot(x_int, w_int) + (b_int << 11)  # Align bias to Q8.22

        # Shift right by 11 bits to get Q4.11
        y_int = y_int >> 11

        # Saturate to 16-bit range
        y_int = np.clip(y_int, -32768, 32767)

        # Convert back to float for activation
        y_float = np.array([q4_11_to_real(v) for v in y_int])

        # Activation
        if activation == 'relu':
            y_float = relu_fixed(y_float)
        elif activation == 'sigmoid':
            y_float = sigmoid_fixed(y_float)
        elif activation == 'linear':
            pass
        else:
            raise ValueError(f"Unknown activation: {activation}")

        return y_float

    def forward_float(self, x):
        """Forward pass with floating-point arithmetic."""
        # Layer 0: 6 → 64, ReLU
        h1 = self.dense_layer_float(x, self.weights['layer_0'],
                                     self.biases['layer_0'], activation='relu')

        # Layer 2: 64 → 32, ReLU
        h2 = self.dense_layer_float(h1, self.weights['layer_2'],
                                     self.biases['layer_2'], activation='relu')

        # Layer 4: 32 → 1, Sigmoid
        y = self.dense_layer_float(h2, self.weights['layer_4'],
                                    self.biases['layer_4'], activation='sigmoid')

        return y[0]

    def forward_fixed(self, x):
        """Forward pass with Q4.11 fixed-point arithmetic."""
        # Layer 0: 6 → 64, ReLU
        h1 = self.dense_layer_fixed(x, self.weights['layer_0'],
                                     self.biases['layer_0'], activation='relu')

        # Layer 2: 64 → 32, ReLU
        h2 = self.dense_layer_fixed(h1, self.weights['layer_2'],
                                     self.biases['layer_2'], activation='relu')

        # Layer 4: 32 → 1, Sigmoid
        y = self.dense_layer_fixed(h2, self.weights['layer_4'],
                                    self.biases['layer_4'], activation='sigmoid')

        return y[0]

    def predict(self, x):
        """Make a prediction."""
        if self.use_fixed_point:
            return self.forward_fixed(x)
        else:
            return self.forward_float(x)


def test_model():
    """Test the golden model."""
    # Path to weights
    weight_dir = "/home/arunupscee/Desktop/xtortion/qnn_64_32_16_2_1/meghalya/fault_detection_model_weights_quantized"

    # Create models
    model_float = FaultDetectionQNN(use_fixed_point=False)
    model_fixed = FaultDetectionQNN(use_fixed_point=True)

    # Load weights
    print("Loading weights...")
    model_float.load_weights(weight_dir)
    model_fixed.load_weights(weight_dir)

    # Test with random input
    print("\nTesting with random input...")
    x = np.random.randn(6) * 0.5

    print(f"Input: {x}")

    # Float prediction
    y_float = model_float.predict(x)
    print(f"Float output: {y_float:.6f}")

    # Fixed prediction
    y_fixed = model_fixed.predict(x)
    print(f"Fixed output: {y_fixed:.6f}")

    # Difference
    diff = abs(y_float - y_fixed)
    print(f"Difference: {diff:.6f}")

    # Test with zeros
    print("\nTesting with zero input...")
    x_zero = np.zeros(6)
    y_float_zero = model_float.predict(x_zero)
    y_fixed_zero = model_fixed.predict(x_zero)
    print(f"Float output: {y_float_zero:.6f}")
    print(f"Fixed output: {y_fixed_zero:.6f}")
    print(f"Difference: {abs(y_float_zero - y_fixed_zero):.6f}")


if __name__ == "__main__":
    test_model()
