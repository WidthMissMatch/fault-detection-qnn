--------------------------------------------------------------------------------
-- Module Name: layer_engine_1_32
-- Description: Neural network layer: 32 inputs → 1 output
--              Implements: y = sigmoid(W*x + b)
--              - Simple dot product (32-element vector)
--              - Adds bias and applies sigmoid activation
--              - Q4.11 fixed-point format
--
-- Architecture: 32 inputs → 1 output
--   Layer 3 (output layer) of fault detection QNN
--
-- Operation:
--   1. Load weights (32×1 weight vector)
--   2. Load input vector (32 elements)
--   3. Compute dot product: sum(weight[i] * input[i])
--   4. Add bias
--   5. Apply sigmoid activation
--
-- Revision History:
--   v1.0 - Initial creation
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.fixed_point_pkg.all;

entity layer_engine_1_32 is
    generic (
        G_DATA_WIDTH  : positive := 16;  -- Q4.11
        G_ACCUM_WIDTH : positive := 64;  -- Q16.47
        G_INPUT_SIZE  : positive := 32;
        G_OUTPUT_SIZE : positive := 1
    );
    port (
        clk         : in  std_logic;
        rst         : in  std_logic;

        -- Control
        i_start     : in  std_logic;
        o_done      : out std_logic;
        o_valid     : out std_logic;

        -- Input vector (32 elements)
        i_input     : in  std_logic_vector(G_INPUT_SIZE*G_DATA_WIDTH-1 downto 0);

        -- Weight loading interface
        i_weights_loaded : in std_logic;

        -- Output (1 element)
        o_output    : out std_logic_vector(G_DATA_WIDTH-1 downto 0);

        -- Weight and bias memory interface
        i_weights   : in  std_logic_vector(32*G_DATA_WIDTH-1 downto 0);  -- 32 weights
        i_bias      : in  std_logic_vector(G_DATA_WIDTH-1 downto 0)      -- 1 bias
    );
end entity layer_engine_1_32;

architecture rtl of layer_engine_1_32 is

    -- FSM states
    type t_state is (IDLE, COMPUTE, ADD_BIAS, APPLY_SIGMOID, OUTPUT_READY);
    signal r_state : t_state;

    -- Internal storage
    signal r_accumulator : signed(G_ACCUM_WIDTH-1 downto 0);
    signal r_output      : signed(G_DATA_WIDTH-1 downto 0);
    signal r_temp        : signed(G_DATA_WIDTH-1 downto 0);

    -- Counter
    signal r_compute_counter : unsigned(5 downto 0);

    -- Input vector storage
    type t_input_array_32 is array (0 to 31) of signed(G_DATA_WIDTH-1 downto 0);
    signal r_input_vec : t_input_array_32;

    -- Weight storage
    type t_weight_array_32 is array (0 to 31) of signed(G_DATA_WIDTH-1 downto 0);
    signal r_weights : t_weight_array_32;

begin

    -- Extract input vector from std_logic_vector
    gen_input_extract: for i in 0 to 31 generate
        r_input_vec(i) <= signed(i_input((i+1)*G_DATA_WIDTH-1 downto i*G_DATA_WIDTH));
    end generate;

    -- Extract weights from std_logic_vector
    gen_weight_extract: for i in 0 to 31 generate
        r_weights(i) <= signed(i_weights((i+1)*G_DATA_WIDTH-1 downto i*G_DATA_WIDTH));
    end generate;

    -- Main FSM
    process(clk)
        variable v_bias : signed(G_DATA_WIDTH-1 downto 0);
        variable v_temp : signed(G_DATA_WIDTH-1 downto 0);
        variable v_accum : signed(G_ACCUM_WIDTH-1 downto 0);
        variable v_product : signed(31 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r_state <= IDLE;
                o_done <= '0';
                o_valid <= '0';
                r_compute_counter <= (others => '0');
                r_accumulator <= (others => '0');
                r_output <= (others => '0');
                r_temp <= (others => '0');

            else
                case r_state is
                    when IDLE =>
                        o_done <= '0';
                        o_valid <= '0';
                        r_accumulator <= (others => '0');
                        if i_start = '1' and i_weights_loaded = '1' then
                            r_state <= COMPUTE;
                            r_compute_counter <= (others => '0');
                        end if;

                    when COMPUTE =>
                        -- Compute dot product: sum(weight[i] * input[i]) for i=0 to 31
                        -- Do this over multiple cycles to avoid excessive combinational logic

                        if r_compute_counter < 32 then
                            -- Multiply and accumulate one element per cycle
                            v_product := r_input_vec(to_integer(r_compute_counter)) *
                                        r_weights(to_integer(r_compute_counter));
                            r_accumulator <= r_accumulator + resize(v_product, G_ACCUM_WIDTH);
                            r_compute_counter <= r_compute_counter + 1;
                        else
                            r_state <= ADD_BIAS;
                        end if;

                    when ADD_BIAS =>
                        -- Saturate accumulator to Q4.11 and add bias
                        v_bias := signed(i_bias);
                        v_temp := saturate_accum_to_fixed(r_accumulator);
                        r_temp <= v_temp + v_bias;
                        r_state <= APPLY_SIGMOID;

                    when APPLY_SIGMOID =>
                        -- Apply sigmoid activation using piecewise linear approximation
                        -- Use the sigmoid_approx function from fixed_point_pkg
                        r_output <= sigmoid_approx(r_temp);
                        r_state <= OUTPUT_READY;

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

    -- Output assignment
    o_output <= std_logic_vector(r_output);

end architecture rtl;
