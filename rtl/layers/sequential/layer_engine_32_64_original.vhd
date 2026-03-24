--------------------------------------------------------------------------------
-- Module Name: layer_engine_32_64
-- Description: Neural network layer: 64 inputs → 32 outputs
--              Implements: y = ReLU(W*x + b)
--              - Uses matrix operations for matrix multiplication
--              - 64×32 weight matrix (split into two 32×32 operations)
--              - Adds bias and applies ReLU activation
--              - Q4.11 fixed-point format
--
-- Architecture: 64 inputs → 32 outputs
--   Layer 2 of fault detection QNN
--
-- Operation:
--   1. Load weights (64×32 matrix stored as two 32×32 matrices)
--   2. Load input vector (64 elements)
--   3. Compute outputs using matrix operations
--   4. Add bias to all 32 outputs
--   5. Apply ReLU activation
--
-- Revision History:
--   v1.0 - Initial creation
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.fixed_point_pkg.all;

entity layer_engine_32_64 is
    generic (
        G_DATA_WIDTH  : positive := 16;  -- Q4.11
        G_ACCUM_WIDTH : positive := 64;  -- Q16.47
        G_INPUT_SIZE  : positive := 64;
        G_OUTPUT_SIZE : positive := 32
    );
    port (
        clk         : in  std_logic;
        rst         : in  std_logic;

        -- Control
        i_start     : in  std_logic;
        o_done      : out std_logic;
        o_valid     : out std_logic;

        -- Input vector (64 elements)
        i_input     : in  std_logic_vector(G_INPUT_SIZE*G_DATA_WIDTH-1 downto 0);

        -- Weight loading interface
        i_weights_loaded : in std_logic;

        -- Output vector (32 elements)
        o_output    : out std_logic_vector(G_OUTPUT_SIZE*G_DATA_WIDTH-1 downto 0);

        -- Weight and bias memory interface
        -- 64×32 weights split into two 32×32 blocks
        i_weights_a : in  std_logic_vector(32*32*G_DATA_WIDTH-1 downto 0);  -- First 32 rows
        i_weights_b : in  std_logic_vector(32*32*G_DATA_WIDTH-1 downto 0);  -- Second 32 rows
        i_bias      : in  std_logic_vector(32*G_DATA_WIDTH-1 downto 0)     -- 32 biases
    );
end entity layer_engine_32_64;

architecture rtl of layer_engine_32_64 is

    -- FSM states
    type t_state is (IDLE, COMPUTE_A, COMPUTE_B, ADD_BIAS, OUTPUT_READY);
    signal r_state : t_state;

    -- Internal storage for partial and final results
    type t_accum_array_32 is array (0 to 31) of signed(G_ACCUM_WIDTH-1 downto 0);
    signal r_accumulator : t_accum_array_32;
    signal r_partial_a   : t_accum_array_32;
    signal r_partial_b   : t_accum_array_32;

    type t_output_array_32 is array (0 to 31) of signed(G_DATA_WIDTH-1 downto 0);
    signal r_output      : t_output_array_32;

    -- Counters
    signal r_output_counter : unsigned(7 downto 0);

    -- Input vector storage
    type t_input_array_64 is array (0 to 63) of signed(G_DATA_WIDTH-1 downto 0);
    signal r_input_vec : t_input_array_64;

begin

    -- Extract input vector from std_logic_vector
    gen_input_extract: for i in 0 to 63 generate
        r_input_vec(i) <= signed(i_input((i+1)*G_DATA_WIDTH-1 downto i*G_DATA_WIDTH));
    end generate;

    -- Main FSM
    process(clk)
        variable v_bias : signed(G_DATA_WIDTH-1 downto 0);
        variable v_temp : signed(G_DATA_WIDTH-1 downto 0);
        variable v_row_idx : integer;
        variable v_col_idx : integer;
        variable v_weight : signed(G_DATA_WIDTH-1 downto 0);
        variable v_accum : signed(G_ACCUM_WIDTH-1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r_state <= IDLE;
                o_done <= '0';
                o_valid <= '0';
                r_output_counter <= (others => '0');
                r_accumulator <= (others => (others => '0'));
                r_partial_a <= (others => (others => '0'));
                r_partial_b <= (others => (others => '0'));
                r_output <= (others => (others => '0'));

            else
                case r_state is
                    when IDLE =>
                        o_done <= '0';
                        o_valid <= '0';
                        if i_start = '1' and i_weights_loaded = '1' then
                            r_state <= COMPUTE_A;
                            r_output_counter <= (others => '0');
                        end if;

                    when COMPUTE_A =>
                        -- Compute partial results from first 32 inputs (rows 0-31)
                        -- For each output neuron (0 to 31):
                        --   partial_a[j] = sum(weight[i][j] * input[i]) for i=0 to 31

                        if r_output_counter < 32 then
                            v_col_idx := to_integer(r_output_counter);
                            v_accum := (others => '0');

                            -- Multiply-accumulate over first 32 inputs
                            for i in 0 to 31 loop
                                -- Extract weight from i_weights_a
                                -- Format: i_weights_a contains 32×32 weights
                                -- weight[row][col] at position: row*32 + col
                                v_row_idx := i * 32 + v_col_idx;
                                v_weight := signed(i_weights_a((v_row_idx+1)*G_DATA_WIDTH-1 downto v_row_idx*G_DATA_WIDTH));

                                -- Multiply and accumulate
                                v_accum := v_accum + resize(r_input_vec(i) * v_weight, G_ACCUM_WIDTH);
                            end loop;

                            r_partial_a(v_col_idx) <= v_accum;
                            r_output_counter <= r_output_counter + 1;
                        else
                            r_state <= COMPUTE_B;
                            r_output_counter <= (others => '0');
                        end if;

                    when COMPUTE_B =>
                        -- Compute partial results from second 32 inputs (rows 32-63)
                        -- and accumulate with partial_a
                        if r_output_counter < 32 then
                            v_col_idx := to_integer(r_output_counter);
                            v_accum := r_partial_a(v_col_idx);  -- Start with partial from A

                            -- Multiply-accumulate over second 32 inputs
                            for i in 0 to 31 loop
                                -- Extract weight from i_weights_b
                                v_row_idx := i * 32 + v_col_idx;
                                v_weight := signed(i_weights_b((v_row_idx+1)*G_DATA_WIDTH-1 downto v_row_idx*G_DATA_WIDTH));

                                -- Multiply and accumulate (input indices 32-63)
                                v_accum := v_accum + resize(r_input_vec(32 + i) * v_weight, G_ACCUM_WIDTH);
                            end loop;

                            r_accumulator(v_col_idx) <= v_accum;
                            r_output_counter <= r_output_counter + 1;
                        else
                            r_state <= ADD_BIAS;
                            r_output_counter <= (others => '0');
                        end if;

                    when ADD_BIAS =>
                        -- Add bias and apply ReLU to all 32 outputs
                        if r_output_counter < 32 then
                            v_col_idx := to_integer(r_output_counter);

                            -- Extract bias
                            v_bias := signed(i_bias((v_col_idx+1)*G_DATA_WIDTH-1 downto v_col_idx*G_DATA_WIDTH));

                            -- Saturate accumulator to Q4.11 and add bias
                            v_temp := saturate_accum_to_fixed(r_accumulator(v_col_idx));
                            v_temp := v_temp + v_bias;

                            -- Apply ReLU and store
                            if v_temp < 0 then
                                r_output(v_col_idx) <= (others => '0');
                            else
                                r_output(v_col_idx) <= v_temp;
                            end if;

                            r_output_counter <= r_output_counter + 1;
                        else
                            r_state <= OUTPUT_READY;
                        end if;

                    when OUTPUT_READY =>
                        o_valid <= '1';
                        o_done <= '1';
                        if i_start = '0' then
                            r_state <= IDLE;
                        end if;

                    when others =>
                        r_state <= IDLE;
                end case;
            end if;
        end if;
    end process;

    -- Pack output vector
    gen_output_pack: for i in 0 to 31 generate
        o_output((i+1)*G_DATA_WIDTH-1 downto i*G_DATA_WIDTH) <= std_logic_vector(r_output(i));
    end generate;

end architecture rtl;
