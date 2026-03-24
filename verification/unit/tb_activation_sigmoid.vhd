--------------------------------------------------------------------------------
-- Testbench: tb_activation_sigmoid
-- Description: Unit testbench for Sigmoid activation function
--              Tests piecewise linear approximation across all 5 regions
--
-- Sigmoid Regions:
--   1. x < -4:       output = 0
--   2. -4 ≤ x < -2:  output = 0.125 + 0.0625*x
--   3. -2 ≤ x < 2:   output = 0.5 + 0.125*x
--   4. 2 ≤ x < 4:    output = 0.875 + 0.0625*x
--   5. x ≥ 4:        output = 1
--
-- Tolerance: ±1 LSB (±0.000488 in float)
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

library work;
use work.fixed_point_pkg.all;

entity tb_activation_sigmoid is
end entity tb_activation_sigmoid;

architecture behavioral of tb_activation_sigmoid is

    -- Constants
    constant C_CLK_PERIOD : time := 10 ns;
    constant C_DATA_WIDTH : positive := 16;
    constant C_TOLERANCE  : integer := 1;  -- ±1 LSB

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
    DUT : entity work.activation_sigmoid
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
        variable v_output    : integer;
        variable v_expected  : integer;
        variable v_diff      : integer;
        variable v_line      : line;

        -- Test procedure
        procedure test_sigmoid(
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
            v_diff := abs(v_output - expected_val);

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

            write(v_line, string'("  Diff:     "));
            write(v_line, v_diff);
            writeline(output, v_line);

            if v_diff <= C_TOLERANCE then
                write(v_line, string'("  [PASS] PASS"));
                writeline(output, v_line);
                test_passed <= test_passed + 1;
            else
                write(v_line, string'("  [FAIL] FAIL (tolerance exceeded)"));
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
        report "Starting Sigmoid Activation Tests" severity note;
        report "========================================" severity note;

        -- Region 1: x < -4 (output = 0)
        test_sigmoid(-10240, 0, "Region 1: x = -5.0");
        test_sigmoid(-12288, 0, "Region 1: x = -6.0");

        -- Region 2: -4 ≤ x < -2 (output = 0.125 + 0.0625*x)
        -- At x = -4: output = 0.125 + 0.0625*(-4) = 0.125 - 0.25 = -0.125 → saturate to 0
        test_sigmoid(-8192, 0, "Region 2: x = -4.0 (boundary)");
        -- At x = -3: output = 0.125 + 0.0625*(-3) = 0.125 - 0.1875 = -0.0625 → saturate to 0
        test_sigmoid(-6144, 0, "Region 2: x = -3.0");
        -- At x = -2.5: output = 0.125 + 0.0625*(-2.5) = 0.125 - 0.15625 = -0.03125 → saturate to 0
        test_sigmoid(-5120, 0, "Region 2: x = -2.5");

        -- Region 3: -2 ≤ x < 2 (output = 0.5 + 0.125*x)
        -- At x = -2: output = 0.5 + 0.125*(-2) = 0.5 - 0.25 = 0.25 = 512
        test_sigmoid(-4096, 512, "Region 3: x = -2.0 (boundary)");
        -- At x = -1: output = 0.5 + 0.125*(-1) = 0.375 = 768
        test_sigmoid(-2048, 768, "Region 3: x = -1.0");
        -- At x = 0: output = 0.5 = 1024
        test_sigmoid(0, 1024, "Region 3: x = 0.0");
        -- At x = 1: output = 0.5 + 0.125*1 = 0.625 = 1280
        test_sigmoid(2048, 1280, "Region 3: x = 1.0");

        -- Region 4: 2 ≤ x < 4 (output = 0.875 + 0.0625*x)
        -- At x = 2: output = 0.875 + 0.0625*2 = 0.875 + 0.125 = 1.0 = 2048
        test_sigmoid(4096, 2048, "Region 4: x = 2.0 (boundary, saturates to 1)");
        -- At x = 3: output = 0.875 + 0.0625*3 = 1.0625 → saturate to 1.0 = 2048
        test_sigmoid(6144, 2048, "Region 4: x = 3.0 (saturates to 1)");

        -- Region 5: x ≥ 4 (output = 1)
        test_sigmoid(8192, 2048, "Region 5: x = 4.0 (boundary)");
        test_sigmoid(10240, 2048, "Region 5: x = 5.0");

        -- Additional boundary tests
        test_sigmoid(-8193, 0, "Just below -4");
        test_sigmoid(-4097, 512, "Just below -2");
        test_sigmoid(4095, 1280, "Just below 2");
        test_sigmoid(8191, 2048, "Just below 4");

        -- Edge case: very large values
        test_sigmoid(16383, 2048, "Maximum positive");
        test_sigmoid(-16384, 0, "Maximum negative");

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
