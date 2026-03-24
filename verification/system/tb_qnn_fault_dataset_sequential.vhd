--------------------------------------------------------------------------------
-- Testbench: tb_qnn_fault_dataset_sequential
-- Description: System testbench for QNN with full dataset validation
--              Tests qnn_top (sequential variant) against dataset samples
--
-- Test Strategy:
--   1. Load test vectors from dataset_test_vectors_pkg
--   2. For each sample:
--      a. Apply 6 input features
--      b. Start inference
--      c. Wait for completion
--      d. Read output
--      e. Apply threshold (0.5) to get prediction
--      f. Compare with label
--   3. Calculate and report accuracy metrics
--
-- Metrics Calculated:
--   - Accuracy (% correct)
--   - Confusion matrix (TP, TN, FP, FN)
--   - Precision, Recall, F1-score
--   - Average latency (cycles per inference)
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

library work;
use work.fixed_point_pkg.all;
use work.dataset_test_vectors_pkg.all;

entity tb_qnn_fault_dataset_sequential is
end entity tb_qnn_fault_dataset_sequential;

architecture behavioral of tb_qnn_fault_dataset_sequential is

    -- Constants
    constant C_CLK_PERIOD : time := 10 ns;
    constant C_DATA_WIDTH : positive := 16;
    constant C_THRESHOLD  : integer := 1024;  -- 0.5 in Q4.11 format

    -- DUT signals
    signal clk      : std_logic := '0';
    signal rst      : std_logic := '1';
    signal i_start  : std_logic := '0';
    signal o_done   : std_logic;
    signal o_ready  : std_logic;
    signal i_input  : std_logic_vector(6*C_DATA_WIDTH-1 downto 0);
    signal o_output : std_logic_vector(C_DATA_WIDTH-1 downto 0);
    signal o_valid  : std_logic;

    -- Test control
    signal test_running : boolean := true;

    -- Metrics
    signal total_samples   : integer := 0;
    signal correct_count   : integer := 0;
    signal true_positives  : integer := 0;
    signal true_negatives  : integer := 0;
    signal false_positives : integer := 0;
    signal false_negatives : integer := 0;
    signal total_cycles    : integer := 0;

begin

    -- Clock generation
    clk <= not clk after C_CLK_PERIOD/2 when test_running else '0';

    -- DUT instantiation (sequential variant)
    DUT : entity work.qnn_top
        generic map (
            G_DATA_WIDTH => C_DATA_WIDTH
        )
        port map (
            clk      => clk,
            rst      => rst,
            i_start  => i_start,
            o_done   => o_done,
            o_ready  => o_ready,
            i_input  => i_input,
            o_output => o_output,
            o_valid  => o_valid
        );

    -- Stimulus process
    process
        variable v_line        : line;
        variable v_output_int  : integer;
        variable v_prediction  : integer;
        variable v_label       : integer;
        variable v_cycle_start : integer;
        variable v_cycle_count : integer;
        variable v_accuracy    : real;
        variable v_precision   : real;
        variable v_recall      : real;
        variable v_f1_score    : real;

    begin
        -- Reset
        rst <= '1';
        wait for 200 ns;
        rst <= '0';
        wait for 100 ns;

        -- Wait for ready
        wait until o_ready = '1';
        wait for 50 ns;

        report "========================================" severity note;
        report "Starting Dataset Validation (Sequential)" severity note;
        report "Dataset: " & integer'image(C_NUM_SAMPLES) & " samples" severity note;
        report "========================================" severity note;

        -- Process each sample
        for i in 0 to C_NUM_SAMPLES-1 loop
            total_samples <= i + 1;

            -- Pack input vector
            for j in 0 to 5 loop
                i_input((j+1)*16-1 downto j*16) <=
                    std_logic_vector(C_TEST_INPUTS(i)(j));
            end loop;

            -- Wait for ready
            wait until o_ready = '1';
            wait until rising_edge(clk);

            -- Start inference and measure cycles
            v_cycle_start := 0;
            i_start <= '1';
            wait until rising_edge(clk);
            i_start <= '0';

            -- Wait for completion and count cycles
            while o_done /= '1' loop
                wait until rising_edge(clk);
                v_cycle_start := v_cycle_start + 1;
            end loop;

            total_cycles <= total_cycles + v_cycle_start;

            -- Read output
            wait for 10 ns;
            v_output_int := to_integer(signed(o_output));

            -- Apply threshold to get binary prediction
            if v_output_int >= C_THRESHOLD then
                v_prediction := 1;  -- Fault detected
            else
                v_prediction := 0;  -- Normal
            end if;

            -- Get expected label
            v_label := C_TEST_LABELS(i);

            -- Update confusion matrix
            if v_label = 1 and v_prediction = 1 then
                true_positives <= true_positives + 1;
                correct_count <= correct_count + 1;
            elsif v_label = 0 and v_prediction = 0 then
                true_negatives <= true_negatives + 1;
                correct_count <= correct_count + 1;
            elsif v_label = 0 and v_prediction = 1 then
                false_positives <= false_positives + 1;
            elsif v_label = 1 and v_prediction = 0 then
                false_negatives <= false_negatives + 1;
            end if;

            -- Progress reporting (every 100 samples)
            if (i + 1) mod 100 = 0 or i = 0 or i = C_NUM_SAMPLES-1 then
                write(v_line, string'("Sample "));
                write(v_line, i + 1);
                write(v_line, string'("/"));
                write(v_line, C_NUM_SAMPLES);
                write(v_line, string'(": Output="));
                write(v_line, v_output_int);
                write(v_line, string'(" Pred="));
                write(v_line, v_prediction);
                write(v_line, string'(" Label="));
                write(v_line, v_label);
                if v_prediction = v_label then
                    write(v_line, string'(" [PASS]"));
                else
                    write(v_line, string'(" [FAIL]"));
                end if;
                write(v_line, string'(" Cycles="));
                write(v_line, v_cycle_start);
                writeline(output, v_line);
            end if;

            wait for 50 ns;
        end loop;

        -- Calculate final metrics
        wait for 200 ns;

        report "========================================" severity note;
        report "Test Results - Sequential Variant" severity note;
        report "========================================" severity note;

        -- Accuracy
        v_accuracy := (real(correct_count) / real(total_samples)) * 100.0;
        write(v_line, string'("Total Samples:   "));
        write(v_line, total_samples);
        writeline(output, v_line);

        write(v_line, string'("Correct:         "));
        write(v_line, correct_count);
        writeline(output, v_line);

        write(v_line, string'("Accuracy:        "));
        write(v_line, integer(v_accuracy * 100.0) / 100);
        write(v_line, string'("."));
        write(v_line, integer(v_accuracy * 100.0) mod 100);
        write(v_line, string'("%"));
        writeline(output, v_line);

        -- Confusion Matrix
        write(v_line, string'(""));
        writeline(output, v_line);
        write(v_line, string'("Confusion Matrix:"));
        writeline(output, v_line);
        write(v_line, string'("  True Positives:  "));
        write(v_line, true_positives);
        writeline(output, v_line);
        write(v_line, string'("  True Negatives:  "));
        write(v_line, true_negatives);
        writeline(output, v_line);
        write(v_line, string'("  False Positives: "));
        write(v_line, false_positives);
        writeline(output, v_line);
        write(v_line, string'("  False Negatives: "));
        write(v_line, false_negatives);
        writeline(output, v_line);

        -- Precision, Recall, F1
        if (true_positives + false_positives) > 0 then
            v_precision := real(true_positives) / real(true_positives + false_positives);
        else
            v_precision := 0.0;
        end if;

        if (true_positives + false_negatives) > 0 then
            v_recall := real(true_positives) / real(true_positives + false_negatives);
        else
            v_recall := 0.0;
        end if;

        if (v_precision + v_recall) > 0.0 then
            v_f1_score := 2.0 * (v_precision * v_recall) / (v_precision + v_recall);
        else
            v_f1_score := 0.0;
        end if;

        write(v_line, string'(""));
        writeline(output, v_line);
        write(v_line, string'("Metrics:"));
        writeline(output, v_line);
        write(v_line, string'("  Precision: "));
        write(v_line, integer(v_precision * 10000.0) / 100);
        write(v_line, string'("."));
        write(v_line, integer(v_precision * 10000.0) mod 100);
        writeline(output, v_line);
        write(v_line, string'("  Recall:    "));
        write(v_line, integer(v_recall * 10000.0) / 100);
        write(v_line, string'("."));
        write(v_line, integer(v_recall * 10000.0) mod 100);
        writeline(output, v_line);
        write(v_line, string'("  F1-Score:  "));
        write(v_line, integer(v_f1_score * 10000.0) / 100);
        write(v_line, string'("."));
        write(v_line, integer(v_f1_score * 10000.0) mod 100);
        writeline(output, v_line);

        -- Performance
        write(v_line, string'(""));
        writeline(output, v_line);
        write(v_line, string'("Performance:"));
        writeline(output, v_line);
        write(v_line, string'("  Total Cycles:    "));
        write(v_line, total_cycles);
        writeline(output, v_line);
        write(v_line, string'("  Avg Cycles/Inf:  "));
        write(v_line, total_cycles / total_samples);
        writeline(output, v_line);

        -- Pass/Fail verdict
        write(v_line, string'(""));
        writeline(output, v_line);
        if v_accuracy >= 99.0 then
            report "[PASS] PASS: Accuracy >= 99%" severity note;
        else
            report "[FAIL] FAIL: Accuracy < 99%" severity error;
        end if;

        report "========================================" severity note;

        test_running <= false;
        wait;
    end process;

end architecture behavioral;
