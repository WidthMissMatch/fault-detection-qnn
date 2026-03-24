--------------------------------------------------------------------------------
-- Testbench: tb_qnn_top_fast
-- Description: Simple testbench for optimized Fault Detection QNN
--              Tests with minimal vectors for quick verification
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

library work;
use work.fixed_point_pkg.all;

entity tb_qnn_top_fast is
end entity tb_qnn_top_fast;

architecture behavioral of tb_qnn_top_fast is

    -- Constants
    constant C_CLK_PERIOD : time := 10 ns;
    constant C_DATA_WIDTH : positive := 16;

    -- DUT signals
    signal clk     : std_logic := '0';
    signal rst     : std_logic := '1';
    signal start   : std_logic := '0';
    signal done    : std_logic;
    signal ready   : std_logic;
    signal input   : std_logic_vector(6*C_DATA_WIDTH-1 downto 0);
    signal output  : std_logic_vector(C_DATA_WIDTH-1 downto 0);
    signal valid   : std_logic;

    -- Test control
    signal test_running : boolean := true;

begin

    -- Clock generation
    clk <= not clk after C_CLK_PERIOD/2 when test_running else '0';

    -- DUT instantiation
    DUT : entity work.qnn_top_fast
        generic map (
            G_DATA_WIDTH => C_DATA_WIDTH
        )
        port map (
            clk      => clk,
            rst      => rst,
            i_start  => start,
            o_done   => done,
            o_ready  => ready,
            i_input  => input,
            o_output => output,
            o_valid  => valid
        );

    -- Stimulus process
    process
        variable v_output_int : integer;
        variable v_line : line;
    begin
        -- Reset
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait for 100 ns;

        report "Starting QNN fast tests..." severity note;

        -- Test Vector 1: Random input
        report "Test Vector 1..." severity note;
        wait until ready = '1';

        -- Input: [0.192, 0.225, -1.075, 0.421, -0.306, -0.105]
        input(15 downto 0)   <= std_logic_vector(to_signed(394, 16));   -- 0.192
        input(31 downto 16)  <= std_logic_vector(to_signed(460, 16));   -- 0.225
        input(47 downto 32)  <= std_logic_vector(to_signed(-2201, 16)); -- -1.075
        input(63 downto 48)  <= std_logic_vector(to_signed(861, 16));   -- 0.421
        input(79 downto 64)  <= std_logic_vector(to_signed(-627, 16));  -- -0.306
        input(95 downto 80)  <= std_logic_vector(to_signed(-215, 16));  -- -0.105

        -- Start computation
        start <= '1';
        wait until rising_edge(clk);
        start <= '0';

        -- Wait for completion
        wait until done = '1';
        wait for 20 ns;

        -- Check output
        v_output_int := to_integer(signed(output));

        write(v_line, string'("  Output (Q4.11): "));
        write(v_line, v_output_int);
        write(v_line, string'(" (float: "));
        write(v_line, real(v_output_int) / 2048.0);
        write(v_line, string'(")"));
        writeline(std.textio.output, v_line);

        report "  Expected: 2048 (1.0)" severity note;
        if v_output_int > 1800 then
            report "  PASS (output in acceptable range)" severity note;
        else
            report "  FAIL (output too low)" severity error;
        end if;

        wait for 100 ns;

        -- Test Vector 2: Zero input
        report "Test Vector 2 (zeros)..." severity note;
        wait until ready = '1';

        input <= (others => '0');

        start <= '1';
        wait until rising_edge(clk);
        start <= '0';

        wait until done = '1';
        wait for 20 ns;

        v_output_int := to_integer(signed(output));

        write(v_line, string'("  Output (Q4.11): "));
        write(v_line, v_output_int);
        write(v_line, string'(" (float: "));
        write(v_line, real(v_output_int) / 2048.0);
        write(v_line, string'(")"));
        writeline(std.textio.output, v_line);

        report "  Expected: ~1400-1500 (0.7)" severity note;
        if v_output_int > 1000 and v_output_int < 2000 then
            report "  PASS (output in acceptable range)" severity note;
        else
            report "  FAIL (output out of range)" severity error;
        end if;

        wait for 100 ns;

        -- End of tests
        report "All tests completed!" severity note;
        test_running <= false;
        wait;
    end process;

end architecture behavioral;
