--------------------------------------------------------------------------------
-- Testbench: tb_inter_layer_buffer_32
-- Description: Unit testbench for 32-element inter-layer buffer
--              Tests write/read operations and data integrity
--
-- Test Coverage:
--   - Reset behavior (all zeros)
--   - Write sequential pattern [1, 2, 3, ..., 32]
--   - Read back and verify
--   - Write random pattern
--   - Read and verify
--   - Valid signal behavior
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

library work;
use work.fixed_point_pkg.all;

entity tb_inter_layer_buffer_32 is
end entity tb_inter_layer_buffer_32;

architecture behavioral of tb_inter_layer_buffer_32 is

    -- Constants
    constant C_CLK_PERIOD : time := 10 ns;
    constant C_DATA_WIDTH : positive := 16;
    constant C_SIZE       : positive := 32;

    -- DUT signals
    signal clk       : std_logic := '0';
    signal rst       : std_logic := '1';
    signal i_wr_en   : std_logic := '0';
    signal i_wr_data : std_logic_vector(C_SIZE*C_DATA_WIDTH-1 downto 0);
    signal i_rd_en   : std_logic := '0';
    signal o_rd_data : std_logic_vector(C_SIZE*C_DATA_WIDTH-1 downto 0);
    signal o_valid   : std_logic;

    -- Test control
    signal test_running : boolean := true;
    signal test_count   : integer := 0;
    signal test_passed  : integer := 0;
    signal test_failed  : integer := 0;

begin

    -- Clock generation
    clk <= not clk after C_CLK_PERIOD/2 when test_running else '0';

    -- DUT instantiation
    DUT : entity work.inter_layer_buffer_32
        generic map (
            G_DATA_WIDTH => C_DATA_WIDTH,
            G_SIZE       => C_SIZE
        )
        port map (
            clk       => clk,
            rst       => rst,
            i_wr_en   => i_wr_en,
            i_wr_data => i_wr_data,
            i_rd_en   => i_rd_en,
            o_rd_data => o_rd_data,
            o_valid   => o_valid
        );

    -- Stimulus process
    process
        variable v_line       : line;
        variable v_write_val  : integer;
        variable v_read_val   : integer;
        variable v_errors     : integer;

    begin
        -- Reset
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait for 50 ns;

        report "========================================" severity note;
        report "Starting 32-Element Buffer Tests" severity note;
        report "========================================" severity note;

        -- Test 1: Verify reset (all zeros)
        test_count <= test_count + 1;
        write(v_line, string'("Test 1: Reset behavior"));
        writeline(output, v_line);

        v_errors := 0;
        for i in 0 to C_SIZE-1 loop
            v_read_val := to_integer(signed(o_rd_data((i+1)*16-1 downto i*16)));
            if v_read_val /= 0 then
                v_errors := v_errors + 1;
            end if;
        end loop;

        if v_errors = 0 then
            write(v_line, string'("  [PASS] PASS: All elements are zero after reset"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: "));
            write(v_line, v_errors);
            write(v_line, string'(" elements not zero"));
            writeline(output, v_line);
            test_failed <= test_failed + 1;
        end if;
        write(v_line, string'(""));
        writeline(output, v_line);
        wait for 50 ns;

        -- Test 2: Write sequential pattern [1, 2, 3, ..., 32]
        test_count <= test_count + 1;
        write(v_line, string'("Test 2: Write sequential pattern"));
        writeline(output, v_line);

        -- Prepare write data (scaled to Q4.11: value * 64 to make visible differences)
        for i in 0 to C_SIZE-1 loop
            v_write_val := (i + 1) * 64;  -- Scale values
            i_wr_data((i+1)*16-1 downto i*16) <= std_logic_vector(to_signed(v_write_val, 16));
        end loop;

        -- Write
        i_wr_en <= '1';
        wait until rising_edge(clk);
        i_wr_en <= '0';
        wait until rising_edge(clk);

        -- Check valid signal
        if o_valid = '1' then
            write(v_line, string'("  [PASS] Valid signal asserted after write"));
            writeline(output, v_line);
        else
            write(v_line, string'("  [FAIL] Valid signal not asserted"));
            writeline(output, v_line);
        end if;

        -- Read and verify
        wait for 50 ns;
        v_errors := 0;
        for i in 0 to C_SIZE-1 loop
            v_read_val := to_integer(signed(o_rd_data((i+1)*16-1 downto i*16)));
            v_write_val := (i + 1) * 64;
            if v_read_val /= v_write_val then
                v_errors := v_errors + 1;
                if v_errors <= 5 then  -- Only report first 5 errors
                    write(v_line, string'("    Error at index "));
                    write(v_line, i);
                    write(v_line, string'(": expected "));
                    write(v_line, v_write_val);
                    write(v_line, string'(", got "));
                    write(v_line, v_read_val);
                    writeline(output, v_line);
                end if;
            end if;
        end loop;

        if v_errors = 0 then
            write(v_line, string'("  [PASS] PASS: All 32 elements match"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: "));
            write(v_line, v_errors);
            write(v_line, string'(" element(s) mismatch"));
            writeline(output, v_line);
            test_failed <= test_failed + 1;
        end if;
        write(v_line, string'(""));
        writeline(output, v_line);
        wait for 50 ns;

        -- Test 3: Read enable clears valid
        test_count <= test_count + 1;
        write(v_line, string'("Test 3: Read enable behavior"));
        writeline(output, v_line);

        i_rd_en <= '1';
        wait until rising_edge(clk);
        i_rd_en <= '0';
        wait until rising_edge(clk);

        if o_valid = '0' then
            write(v_line, string'("  [PASS] PASS: Valid cleared after read enable"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: Valid still asserted"));
            writeline(output, v_line);
            test_failed <= test_failed + 1;
        end if;
        write(v_line, string'(""));
        writeline(output, v_line);
        wait for 50 ns;

        -- Test 4: Write random pattern
        test_count <= test_count + 1;
        write(v_line, string'("Test 4: Write random pattern"));
        writeline(output, v_line);

        -- Use pseudo-random pattern (alternating positive/negative)
        for i in 0 to C_SIZE-1 loop
            if (i mod 2) = 0 then
                v_write_val := (i * 19) mod 4096;  -- Pseudo-random positive
            else
                v_write_val := -((i * 31) mod 4096);  -- Pseudo-random negative
            end if;
            i_wr_data((i+1)*16-1 downto i*16) <= std_logic_vector(to_signed(v_write_val, 16));
        end loop;

        -- Write
        i_wr_en <= '1';
        wait until rising_edge(clk);
        i_wr_en <= '0';
        wait until rising_edge(clk);
        wait for 50 ns;

        -- Verify
        v_errors := 0;
        for i in 0 to C_SIZE-1 loop
            v_read_val := to_integer(signed(o_rd_data((i+1)*16-1 downto i*16)));
            if (i mod 2) = 0 then
                v_write_val := (i * 19) mod 4096;
            else
                v_write_val := -((i * 31) mod 4096);
            end if;
            if v_read_val /= v_write_val then
                v_errors := v_errors + 1;
            end if;
        end loop;

        if v_errors = 0 then
            write(v_line, string'("  [PASS] PASS: Random pattern stored correctly"));
            writeline(output, v_line);
            test_passed <= test_passed + 1;
        else
            write(v_line, string'("  [FAIL] FAIL: "));
            write(v_line, v_errors);
            write(v_line, string'(" element(s) mismatch"));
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
