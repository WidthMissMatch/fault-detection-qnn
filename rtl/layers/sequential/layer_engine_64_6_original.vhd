--------------------------------------------------------------------------------
-- Module Name: layer_engine_64_6
-- Description: Neural network layer: 6 inputs → 64 outputs
--              Implements: y = ReLU(W*x + b)
--              - Uses matrix_engine_complete_32x32 for matrix multiplication
--              - Splits 6×64 operation into two 6×32 operations
--              - Adds bias and applies ReLU activation
--              - Q4.11 fixed-point format
--
-- Architecture: 6 inputs → 64 outputs
--   Layer 0 of fault detection QNN
--
-- Operation:
--   1. Load weights (6×64 matrix stored as two 6×32 matrices)
--   2. Load input vector (6 elements)
--   3. Compute first 32 outputs using matrix engine (6×32)
--   4. Compute second 32 outputs using matrix engine (6×32)
--   5. Add bias to all 64 outputs
--   6. Apply ReLU activation
--
-- Revision History:
--   v1.0 - Initial creation
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.fixed_point_pkg.all;

entity layer_engine_64_6 is
    generic (
        G_DATA_WIDTH  : positive := 16;  -- Q4.11
        G_ACCUM_WIDTH : positive := 64;  -- Q16.47
        G_INPUT_SIZE  : positive := 6;
        G_OUTPUT_SIZE : positive := 64
    );
    port (
        clk         : in  std_logic;
        rst         : in  std_logic;

        -- Control
        i_start     : in  std_logic;
        o_done      : out std_logic;
        o_valid     : out std_logic;

        -- Input vector (6 elements, serial or parallel)
        i_input     : in  std_logic_vector(G_INPUT_SIZE*G_DATA_WIDTH-1 downto 0);

        -- Weight loading interface (for static weights)
        i_weights_loaded : in std_logic;  -- Indicate weights are pre-loaded

        -- Output vector (64 elements)
        o_output    : out std_logic_vector(G_OUTPUT_SIZE*G_DATA_WIDTH-1 downto 0);

        -- Weight and bias memory interface (external memory)
        -- For now, we'll use generics or internal constants
        -- In full system, this will connect to weight memory module
        i_weights_a : in  std_logic_vector(6*32*G_DATA_WIDTH-1 downto 0);  -- First 6×32
        i_weights_b : in  std_logic_vector(6*32*G_DATA_WIDTH-1 downto 0);  -- Second 6×32
        i_bias      : in  std_logic_vector(64*G_DATA_WIDTH-1 downto 0)     -- 64 biases
    );
end entity layer_engine_64_6;

architecture rtl of layer_engine_64_6 is

    -- FSM states
    type t_state is (IDLE, LOAD_WEIGHTS_A, COMPUTE_A, WAIT_A, LOAD_WEIGHTS_B,
                     COMPUTE_B, WAIT_B, ADD_BIAS, APPLY_RELU, OUTPUT_READY);
    signal r_state : t_state;

    -- Matrix engine signals (we'll need to instantiate matrix_engine_complete_32x32)
    signal s_me_start          : std_logic;
    signal s_me_done           : std_logic;
    signal s_me_valid          : std_logic;
    signal s_me_m_dim          : std_logic_vector(5 downto 0);
    signal s_me_k_dim          : std_logic_vector(5 downto 0);
    signal s_me_weight_we      : std_logic;
    signal s_me_weight_addr    : std_logic_vector(6 downto 0);
    signal s_me_weight_data    : std_logic_vector(G_DATA_WIDTH-1 downto 0);
    signal s_me_input_serial   : std_logic_vector(G_DATA_WIDTH-1 downto 0);
    signal s_me_input_load     : std_logic;
    signal s_me_result_serial  : std_logic_vector(G_ACCUM_WIDTH-1 downto 0);
    signal s_me_result_valid   : std_logic;

    -- Internal storage for results
    type t_accum_array_64 is array (0 to 63) of signed(G_ACCUM_WIDTH-1 downto 0);
    signal r_accumulator : t_accum_array_64;

    type t_output_array_64 is array (0 to 63) of signed(G_DATA_WIDTH-1 downto 0);
    signal r_output      : t_output_array_64;

    -- Counters
    signal r_weight_counter : unsigned(7 downto 0);
    signal r_input_counter  : unsigned(7 downto 0);
    signal r_output_counter : unsigned(7 downto 0);

    -- Input vector storage
    type t_input_array is array (0 to 5) of signed(G_DATA_WIDTH-1 downto 0);
    signal r_input_vec : t_input_array;

begin

    -- Extract input vector from std_logic_vector
    gen_input_extract: for i in 0 to 5 generate
        r_input_vec(i) <= signed(i_input((i+1)*G_DATA_WIDTH-1 downto i*G_DATA_WIDTH));
    end generate;

    -- Instantiate matrix engine (32×32)
    -- NOTE: This is a placeholder - actual instantiation will depend on
    -- the exact interface of matrix_engine_complete_32x32
    -- For now, we'll create a simplified behavioral model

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
                r_weight_counter <= (others => '0');
                r_input_counter <= (others => '0');
                r_output_counter <= (others => '0');
                r_accumulator <= (others => (others => '0'));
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
                        -- Compute first 32 outputs (columns 0-31)
                        -- For each output neuron (0 to 31):
                        --   result = sum(weight[i][j] * input[i]) for i=0 to 5

                        if r_output_counter < 32 then
                            v_col_idx := to_integer(r_output_counter);
                            v_accum := (others => '0');

                            -- Multiply-accumulate over 6 inputs
                            for i in 0 to 5 loop
                                -- Extract weight from i_weights_a
                                -- Format: i_weights_a contains 6×32 weights
                                -- weight[row][col] at position: row*32 + col
                                v_row_idx := i * 32 + v_col_idx;
                                v_weight := signed(i_weights_a((v_row_idx+1)*G_DATA_WIDTH-1 downto v_row_idx*G_DATA_WIDTH));

                                -- Multiply (Q4.11 × Q4.11 = Q8.22, extended to Q16.47)
                                v_accum := v_accum + resize(r_input_vec(i) * v_weight, G_ACCUM_WIDTH);
                            end loop;

                            r_accumulator(v_col_idx) <= v_accum;
                            r_output_counter <= r_output_counter + 1;
                        else
                            r_state <= COMPUTE_B;
                            r_output_counter <= (others => '0');
                        end if;

                    when COMPUTE_B =>
                        -- Compute second 32 outputs (columns 32-63)
                        if r_output_counter < 32 then
                            v_col_idx := to_integer(r_output_counter);
                            v_accum := (others => '0');

                            -- Multiply-accumulate over 6 inputs
                            for i in 0 to 5 loop
                                -- Extract weight from i_weights_b
                                v_row_idx := i * 32 + v_col_idx;
                                v_weight := signed(i_weights_b((v_row_idx+1)*G_DATA_WIDTH-1 downto v_row_idx*G_DATA_WIDTH));

                                -- Multiply (Q4.11 × Q4.11 = Q8.22, extended to Q16.47)
                                v_accum := v_accum + resize(r_input_vec(i) * v_weight, G_ACCUM_WIDTH);
                            end loop;

                            r_accumulator(32 + v_col_idx) <= v_accum;
                            r_output_counter <= r_output_counter + 1;
                        else
                            r_state <= ADD_BIAS;
                            r_output_counter <= (others => '0');
                        end if;

                    when ADD_BIAS =>
                        -- Add bias and apply ReLU to all 64 outputs
                        if r_output_counter < 64 then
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
    gen_output_pack: for i in 0 to 63 generate
        o_output((i+1)*G_DATA_WIDTH-1 downto i*G_DATA_WIDTH) <= std_logic_vector(r_output(i));
    end generate;

end architecture rtl;
