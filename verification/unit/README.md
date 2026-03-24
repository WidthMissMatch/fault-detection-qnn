# Unit Tests

Component-level testbenches for individual modules.

## Planned Tests

- [ ] `tb_activation_relu.vhd` - Test ReLU activation function
- [ ] `tb_activation_sigmoid.vhd` - Test Sigmoid activation function
- [ ] `tb_inter_layer_buffer_64.vhd` - Test 64-neuron buffer
- [ ] `tb_inter_layer_buffer_32.vhd` - Test 32-neuron buffer
- [ ] `tb_qnn_weight_memory.vhd` - Test weight memory access

## Test Approach

Each unit test should:
1. Instantiate the component under test
2. Apply stimulus patterns
3. Verify outputs against expected values
4. Generate waveforms for debugging

## Running Unit Tests

```bash
cd scripts/build
./compile_and_run.sh unit tb_<component_name>
```
