--------------------------------------------------------------------------------
-- Testbench: tb_qnn_weight_memory
-- Description: Unit testbench for QNN weight memory
--              Tests weight initialization and access
--
-- Test Coverage:
--   - weights_loaded signal assertion after reset
--   - Sample 10 random weights from each layer
--   - Verify all bias values
--   - Compare against constants in weights_Q4_11.vhd
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

library work;
use work.fixed_point_pkg.all;
use work.fault_detection_weights_pkg.all;

entity tb_qnn_weight_memory is
end entity tb_qnn_weight_memory;

architecture behavioral of tb_qnn_weight_memory is

    -- Constants
    constant C_CLK_PERIOD : time := 10 ns;
    constant C_DATA_WIDTH : positive := 16;

    -- DUT signals
    signal clk         : std_logic := '0';
    signal rst         : std_logic := '1';
    signal o_layer0_weights_a : std_logic_vector(6*32*C_DATA_WIDTH-1 downto 0);
    signal o_layer0_weights_b : std_logic_vector(6*32*C_DATA_WIDTH-1 downto 0);
    signal o_layer0_bias      : std_logic_vector(64*C_DATA_WIDTH-1 downto 0);
    signal o_layer2_weights_a : std_logic_vector(32*32*C_DATA_WIDTH-1 downto 0);
    signal o_layer2_weights_b : std_logic_vector(32*32*C_DATA_WIDTH-1 downto 0);
    signal o_layer2_bias      : std_logic_vector(32*C_DATA_WIDTH-1 downto 0);
    signal o_layer4_weights   : std_logic_vector(32*C_DATA_WIDTH-1 downto 0);
    signal o_layer4_bias      : std_logic_vector(C_DATA_WIDTH-1 downto 0);
    signal o_weights_loaded   : std_logic;

    -- Test control
    signal test_running : boolean := true;
    signal test_count   : integer := 0;
    signal test_passed  : integer := 0;
    signal test_failed  : integer := 0;

begin

    -- Clock generation
    clk <= not clk after C_CLK_PERIOD/2 when test_running else '0';

    -- DUT instantiation
    DUT : entity work.qnn_weight_memory
        generic map (
            G_DATA_WIDTH => C_DATA_WIDTH
        )
        port map (
            clk                => clk,
            rst                => rst,
            o_layer0_weights_a => o_layer0_weights_a,
            o_layer0_weights_b => o_layer0_weights_b,
            o_layer0_bias      => o_layer0_bias,
            o_layer2_weights_a => o_layer2_weights_a,
            o_layer2_weights_b => o_layer2_weights_b,
            o_layer2_bias      => o_layer2_bias,
            o_layer4_weights   => o_layer4_weights,
            o_layer4_bias      => o_layer4_bias,
            o_weights_loaded   => o_weights_loaded
        );

    -- Stimulus process
    process
        variable v_line     : line;
        variable v_weight   : integer;
        variable v_expected : integer;
        variable v_errors   : integer;

    begin
        -- Reset
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait for 50 ns;

        report "========================================" severity note;
        report "Starting Weight Memory Tests" severity note;
        report "========================================" severity note;

        -- Test 1: Check weights_loaded signal
        test_count <= test_count + 1;
        write(v_line, string'("Test 1: weights_loaded signal"));
        writeline(output, v_line);

        wait for 20 ns;  -- Wait for one more clock cycle
        if o_weights_loaded = '1' then
            write(v_line, string'("  [PASS] PASS: weights_loaded asserted"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: weights_loaded not asserted"));
            writeline(output, v_line);
            test_failed <= test_failed + 1;
        end if;
        write(v_line, string'(""));
        writeline(output, v_line);
        wait for 50 ns;

        -- Test 2: Sample Layer 0 weights (6×64)
        test_count <= test_count + 1;
        write(v_line, string'("Test 2: Sample Layer 0 weights"));
        writeline(output, v_line);

        v_errors := 0;
        -- Sample from first 32 columns (weights_a)
        for i in 0 to 4 loop
            v_weight := to_integer(signed(o_layer0_weights_a((0*32 + i + 1)*16-1 downto (0*32 + i)*16)));
            v_expected := C_LAYER0_WEIGHTS(0, i);
            if v_weight /= v_expected then
                write(v_line, string'("    Error at [0,"));
                write(v_line, i);
                write(v_line, string'("]: expected "));
                write(v_line, v_expected);
                write(v_line, string'(", got "));
                write(v_line, v_weight);
                writeline(output, v_line);
                v_errors := v_errors + 1;
            end if;
        end loop;

        -- Sample from second 32 columns (weights_b)
        for i in 0 to 4 loop
            v_weight := to_integer(signed(o_layer0_weights_b((0*32 + i + 1)*16-1 downto (0*32 + i)*16)));
            v_expected := C_LAYER0_WEIGHTS(0, i + 32);
            if v_weight /= v_expected then
                write(v_line, string'("    Error at [0,"));
                write(v_line, i + 32);
                write(v_line, string'("]: expected "));
                write(v_line, v_expected);
                write(v_line, string'(", got "));
                write(v_line, v_weight);
                writeline(output, v_line);
                v_errors := v_errors + 1;
            end if;
        end loop;

        if v_errors = 0 then
            write(v_line, string'("  [PASS] PASS: Sampled Layer 0 weights correct"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: "));
            write(v_line, v_errors);
            write(v_line, string'(" weight(s) mismatch"));
            writeline(output, v_line);
            test_failed <= test_failed + 1;
        end if;
        write(v_line, string'(""));
        writeline(output, v_line);
        wait for 50 ns;

        -- Test 3: Verify all Layer 0 biases (64 biases)
        test_count <= test_count + 1;
        write(v_line, string'("Test 3: Verify Layer 0 biases"));
        writeline(output, v_line);

        v_errors := 0;
        for i in 0 to 63 loop
            v_weight := to_integer(signed(o_layer0_bias((i+1)*16-1 downto i*16)));
            v_expected := C_LAYER0_BIASES(i);
            if v_weight /= v_expected then
                if v_errors < 5 then  -- Only report first 5 errors
                    write(v_line, string'("    Error at bias "));
                    write(v_line, i);
                    write(v_line, string'(": expected "));
                    write(v_line, v_expected);
                    write(v_line, string'(", got "));
                    write(v_line, v_weight);
                    writeline(output, v_line);
                end if;
                v_errors := v_errors + 1;
            end if;
        end loop;

        if v_errors = 0 then
            write(v_line, string'("  [PASS] PASS: All 64 Layer 0 biases correct"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: "));
            write(v_line, v_errors);
            write(v_line, string'(" bias(es) mismatch"));
            writeline(output, v_line);
            test_failed <= test_failed + 1;
        end if;
        write(v_line, string'(""));
        writeline(output, v_line);
        wait for 50 ns;

        -- Test 4: Sample Layer 2 weights (64×32)
        test_count <= test_count + 1;
        write(v_line, string'("Test 4: Sample Layer 2 weights"));
        writeline(output, v_line);

        v_errors := 0;
        -- Sample from first 32 rows (weights_a)
        for i in 0 to 4 loop
            v_weight := to_integer(signed(o_layer2_weights_a((0*32 + i + 1)*16-1 downto (0*32 + i)*16)));
            v_expected := C_LAYER2_WEIGHTS(0, i);
            if v_weight /= v_expected then
                write(v_line, string'("    Error at [0,"));
                write(v_line, i);
                write(v_line, string'("]: expected "));
                write(v_line, v_expected);
                write(v_line, string'(", got "));
                write(v_line, v_weight);
                writeline(output, v_line);
                v_errors := v_errors + 1;
            end if;
        end loop;

        -- Sample from second 32 rows (weights_b)
        for i in 0 to 4 loop
            v_weight := to_integer(signed(o_layer2_weights_b((0*32 + i + 1)*16-1 downto (0*32 + i)*16)));
            v_expected := C_LAYER2_WEIGHTS(32, i);
            if v_weight /= v_expected then
                write(v_line, string'("    Error at [32,"));
                write(v_line, i);
                write(v_line, string'("]: expected "));
                write(v_line, v_expected);
                write(v_line, string'(", got "));
                write(v_line, v_weight);
                writeline(output, v_line);
                v_errors := v_errors + 1;
            end if;
        end loop;

        if v_errors = 0 then
            write(v_line, string'("  [PASS] PASS: Sampled Layer 2 weights correct"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: "));
            write(v_line, v_errors);
            write(v_line, string'(" weight(s) mismatch"));
            writeline(output, v_line);
            test_failed <= test_failed + 1;
        end if;
        write(v_line, string'(""));
        writeline(output, v_line);
        wait for 50 ns;

        -- Test 5: Verify all Layer 2 biases (32 biases)
        test_count <= test_count + 1;
        write(v_line, string'("Test 5: Verify Layer 2 biases"));
        writeline(output, v_line);

        v_errors := 0;
        for i in 0 to 31 loop
            v_weight := to_integer(signed(o_layer2_bias((i+1)*16-1 downto i*16)));
            v_expected := C_LAYER2_BIASES(i);
            if v_weight /= v_expected then
                if v_errors < 5 then
                    write(v_line, string'("    Error at bias "));
                    write(v_line, i);
                    write(v_line, string'(": expected "));
                    write(v_line, v_expected);
                    write(v_line, string'(", got "));
                    write(v_line, v_weight);
                    writeline(output, v_line);
                end if;
                v_errors := v_errors + 1;
            end if;
        end loop;

        if v_errors = 0 then
            write(v_line, string'("  [PASS] PASS: All 32 Layer 2 biases correct"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: "));
            write(v_line, v_errors);
            write(v_line, string'(" bias(es) mismatch"));
            writeline(output, v_line);
            test_failed <= test_failed + 1;
        end if;
        write(v_line, string'(""));
        writeline(output, v_line);
        wait for 50 ns;

        -- Test 6: Verify Layer 4 weights and bias (32×1 + 1)
        test_count <= test_count + 1;
        write(v_line, string'("Test 6: Verify Layer 4 weights and bias"));
        writeline(output, v_line);

        v_errors := 0;
        -- Check all 32 weights
        for i in 0 to 31 loop
            v_weight := to_integer(signed(o_layer4_weights((i+1)*16-1 downto i*16)));
            v_expected := C_LAYER4_WEIGHTS(i);
            if v_weight /= v_expected then
                if v_errors < 5 then
                    write(v_line, string'("    Error at weight "));
                    write(v_line, i);
                    write(v_line, string'(": expected "));
                    write(v_line, v_expected);
                    write(v_line, string'(", got "));
                    write(v_line, v_weight);
                    writeline(output, v_line);
                end if;
                v_errors := v_errors + 1;
            end if;
        end loop;

        -- Check bias
        v_weight := to_integer(signed(o_layer4_bias));
        v_expected := C_LAYER4_BIAS;
        if v_weight /= v_expected then
            write(v_line, string'("    Error at bias: expected "));
            write(v_line, v_expected);
            write(v_line, string'(", got "));
            write(v_line, v_weight);
            writeline(output, v_line);
            v_errors := v_errors + 1;
        end if;

        if v_errors = 0 then
            write(v_line, string'("  [PASS] PASS: Layer 4 weights and bias correct"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: "));
            write(v_line, v_errors);
            write(v_line, string'(" value(s) mismatch"));
            writeline(output, v_line);
            test_failed <= test_failed + 1;
        end if;
        write(v_line, string'(""));
        writeline(output, v_line);

        -- Summary
        wait for 100 ns;
        report "========================================" severity note;
        report "Test Summary" severity note;
        report "========================================" severity note;
        report "Total:  " & integer'image(test_count) severity note;
        report "Passed: " & integer'image(test_passed) severity note;
        report "Failed: " & integer'image(test_failed) severity note;

        if test_failed = 0 then
            report "ALL TESTS PASSED!" severity note;
        else
            report "SOME TESTS FAILED!" severity error;
        end if;

        test_running <= false;
        wait;
    end process;

end architecture behavioral;
