--------------------------------------------------------------------------------
-- Testbench: tb_activation_relu
-- Description: Unit testbench for ReLU activation function
--              Tests positive values, negative values, boundaries, and zero
--
-- Test Coverage:
--   - Positive values (should pass through)
--   - Negative values (should become 0)
--   - Boundary values (Q4.11 min/max)
--   - Zero input
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

library work;
use work.fixed_point_pkg.all;

entity tb_activation_relu is
end entity tb_activation_relu;

architecture behavioral of tb_activation_relu is

    -- Constants
    constant C_CLK_PERIOD : time := 10 ns;
    constant C_DATA_WIDTH : positive := 16;

    -- DUT signals
    signal clk      : std_logic := '0';
    signal rst      : std_logic := '1';
    signal i_enable : std_logic := '0';
    signal i_data   : std_logic_vector(C_DATA_WIDTH-1 downto 0);
    signal o_data   : std_logic_vector(C_DATA_WIDTH-1 downto 0);
    signal o_valid  : std_logic;

    -- Test control
    signal test_running : boolean := true;
    signal test_count   : integer := 0;
    signal test_passed  : integer := 0;
    signal test_failed  : integer := 0;

begin

    -- Clock generation
    clk <= not clk after C_CLK_PERIOD/2 when test_running else '0';

    -- DUT instantiation
    DUT : entity work.activation_relu
        generic map (
            G_DATA_WIDTH => C_DATA_WIDTH
        )
        port map (
            clk      => clk,
            rst      => rst,
            i_enable => i_enable,
            i_data   => i_data,
            o_data   => o_data,
            o_valid  => o_valid
        );

    -- Stimulus process
    process
        variable v_input     : integer;
        variable v_output    : integer;
        variable v_expected  : integer;
        variable v_line      : line;

        -- Test procedure
        procedure test_relu(
            input_val    : integer;
            expected_val : integer;
            test_name    : string
        ) is
        begin
            test_count <= test_count + 1;

            -- Apply input
            i_data <= std_logic_vector(to_signed(input_val, 16));
            i_enable <= '1';
            wait until rising_edge(clk);
            i_enable <= '0';

            -- Wait for output
            wait until o_valid = '1';
            wait for 5 ns;

            -- Check output
            v_output := to_integer(signed(o_data));

            write(v_line, string'("Test "));
            write(v_line, test_count);
            write(v_line, string'(": "));
            write(v_line, test_name);
            writeline(output, v_line);

            write(v_line, string'("  Input:    "));
            write(v_line, input_val);
            writeline(output, v_line);

            write(v_line, string'("  Expected: "));
            write(v_line, expected_val);
            writeline(output, v_line);

            write(v_line, string'("  Got:      "));
            write(v_line, v_output);
            writeline(output, v_line);

            if v_output = expected_val then
                write(v_line, string'("  [PASS] PASS"));
                writeline(output, v_line);
                test_passed <= test_passed + 1;
            else
                write(v_line, string'("  [FAIL] FAIL"));
                writeline(output, v_line);
                test_failed <= test_failed + 1;
            end if;

            write(v_line, string'(""));
            writeline(output, v_line);

            wait for 20 ns;
        end procedure;

    begin
        -- Reset
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait for 50 ns;

        report "========================================" severity note;
        report "Starting ReLU Activation Tests" severity note;
        report "========================================" severity note;

        -- Test 1: Positive value (2.5)
        test_relu(5120, 5120, "Positive value (2.5)");

        -- Test 2: Negative value (-3.0)
        test_relu(-6144, 0, "Negative value (-3.0)");

        -- Test 3: Zero
        test_relu(0, 0, "Zero input");

        -- Test 4: Maximum positive (7.999)
        test_relu(16383, 16383, "Maximum positive (7.999)");

        -- Test 5: Maximum negative (-8.0)
        test_relu(-16384, 0, "Maximum negative (-8.0)");

        -- Test 6: Small positive (0.001)
        test_relu(2, 2, "Small positive (0.001)");

        -- Test 7: Small negative (-0.001)
        test_relu(-2, 0, "Small negative (-0.001)");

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
