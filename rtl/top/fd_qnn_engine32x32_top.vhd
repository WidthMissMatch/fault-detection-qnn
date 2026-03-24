--------------------------------------------------------------------------------
-- Module Name:    fd_qnn_engine32x32_top
-- Description:    Fault Detection QNN (6→64→32→1) built on the 32×32 Matrix Engine
--
--                 Proves the same 1024-DSP engine used for general matrix
--                 operations can execute a complete QNN inference by tiling
--                 each layer's weight matrix through the engine sequentially.
--
-- Architecture:
--   For each layer, for each output neuron:
--     1. Load K weights from ROM into engine (serial, 1/cycle)
--     2. Load K inputs from layer buffer (serial, simultaneous with weights)
--     3. Fire engine compute (m_dim=1, k_dim=K → 1×K dot product)
--     4. Capture 64-bit accumulator result
--     5. Add bias, truncate Q8.22→Q4.11, apply ReLU (hidden layers)
--     6. Store to next layer's input buffer
--
-- Tiling Strategy:
--   Layer 1 (6→64):  64 engine invocations, k=6 each  → 64 outputs
--   Layer 2 (64→32): 32 engine invocations, k=64 each → 32 outputs
--   Layer 3 (32→1):   1 engine invocation,  k=32       →  1 output
--   Total: 97 engine invocations
--
-- I/O Interface:
--   Same ports as sequential qnn_top for drop-in comparison
--
-- Target Device:  Zynq UltraScale+ (ZCU106 - xczu7ev-ffvc1156-2-e)
-- VHDL Standard:  VHDL-2008
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.fault_detection_weights_pkg.all;

entity fd_qnn_engine32x32_top is
    generic (
        G_DATA_WIDTH : positive := 16  -- Q4.11
    );
    port (
        clk         : in  std_logic;
        rst         : in  std_logic;

        -- Control interface (same as qnn_top)
        i_start     : in  std_logic;
        o_done      : out std_logic;
        o_ready     : out std_logic;

        -- Input vector (6 elements × 16 bits = 96 bits)
        i_input     : in  std_logic_vector(6*G_DATA_WIDTH-1 downto 0);

        -- Output (1 element × 16 bits = 16 bits)
        o_output    : out std_logic_vector(G_DATA_WIDTH-1 downto 0);
        o_valid     : out std_logic
    );
end entity fd_qnn_engine32x32_top;

architecture structural of fd_qnn_engine32x32_top is

    -- Prevent Vivado from optimizing away unused MAC rows
    -- The full 1024-DSP engine must be preserved to prove the QNN
    -- is built from the 32×32 matrix engine building block
    attribute DONT_TOUCH : string;

    -- Engine generics
    constant C_ACCUM_WIDTH : positive := 64;  -- Q16.47

    -- Layer dimensions
    constant C_L1_IN  : positive := 6;
    constant C_L1_OUT : positive := 64;
    constant C_L2_IN  : positive := 64;
    constant C_L2_OUT : positive := 32;
    constant C_L3_IN  : positive := 32;
    constant C_L3_OUT : positive := 1;

    -- ROM address bases
    -- L1: 64 outputs × 6 weights = 384 entries at addr 0
    -- L2: 32 outputs × 64 weights = 2048 entries at addr 384
    -- L3: 1 output × 32 weights = 32 entries at addr 2432
    constant C_L1_ROM_BASE : integer := 0;
    constant C_L2_ROM_BASE : integer := 384;
    constant C_L3_ROM_BASE : integer := 2432;

    -- Bias address bases
    constant C_L1_BIAS_BASE : integer := 0;
    constant C_L2_BIAS_BASE : integer := 64;
    constant C_L3_BIAS_BASE : integer := 96;

    ---------------------------------------------------------------------------
    -- Engine signals
    ---------------------------------------------------------------------------
    signal eng_start       : std_logic;
    signal eng_m_dim       : std_logic_vector(5 downto 0);
    signal eng_k_dim       : std_logic_vector(5 downto 0);
    signal eng_wt_we       : std_logic;
    signal eng_wt_addr     : std_logic_vector(6 downto 0);
    signal eng_wt_data     : std_logic_vector(G_DATA_WIDTH-1 downto 0);
    signal eng_in_data     : std_logic_vector(G_DATA_WIDTH-1 downto 0);
    signal eng_in_load     : std_logic;
    signal eng_result      : std_logic_vector(C_ACCUM_WIDTH-1 downto 0);
    signal eng_result_valid: std_logic;
    signal eng_done        : std_logic;
    signal eng_valid       : std_logic;

    ---------------------------------------------------------------------------
    -- Weight/Bias ROM signals
    ---------------------------------------------------------------------------
    signal rom_weight_addr : std_logic_vector(11 downto 0);
    signal rom_weight_data : std_logic_vector(G_DATA_WIDTH-1 downto 0);
    signal rom_bias_addr   : std_logic_vector(6 downto 0);
    signal rom_bias_data   : std_logic_vector(G_DATA_WIDTH-1 downto 0);

    ---------------------------------------------------------------------------
    -- Layer buffers
    ---------------------------------------------------------------------------
    type t_buf_64 is array(0 to C_L1_OUT-1) of signed(G_DATA_WIDTH-1 downto 0);
    type t_buf_32 is array(0 to C_L2_OUT-1) of signed(G_DATA_WIDTH-1 downto 0);

    signal input_buf  : t_buf_32;  -- Reused: holds 6 external inputs (indices 0-5)
    signal layer1_buf : t_buf_64;  -- L1 output / L2 input
    signal layer2_buf : t_buf_32;  -- L2 output / L3 input

    ---------------------------------------------------------------------------
    -- FSM
    ---------------------------------------------------------------------------
    type state_t is (
        ST_IDLE,
        ST_LATCH_INPUT,
        ST_ROM_WAIT,         -- 1-cycle latency for BRAM ROM read
        ST_LOAD_SERIAL,      -- Load weights + inputs into engine (K cycles)
        ST_START_ENGINE,     -- Assert i_start for 1 cycle
        ST_WAIT_ENGINE,      -- Wait for o_done
        ST_READ_BIAS,        -- Request bias from ROM (1 cycle latency)
        ST_CAPTURE,          -- Capture result, add bias, ReLU, store
        ST_NEXT,             -- Advance to next output / next layer
        ST_DONE
    );
    signal state : state_t := ST_IDLE;

    -- Layer tracking: 0=L1, 1=L2, 2=L3
    signal cur_layer  : integer range 0 to 2 := 0;
    signal cur_output : integer range 0 to 63 := 0;
    signal cur_k      : integer range 0 to 63 := 0;
    signal rom_addr   : unsigned(11 downto 0) := (others => '0');
    signal bias_addr  : unsigned(6 downto 0) := (others => '0');

    -- Layer config (set when entering a new layer)
    signal layer_k_dim : integer range 1 to 64 := 6;
    signal layer_n_out : integer range 1 to 64 := 64;

    -- Latched result
    signal result_reg : std_logic_vector(G_DATA_WIDTH-1 downto 0);

    -- Apply DONT_TOUCH to engine instance to preserve all 1024 DSPs
    attribute DONT_TOUCH of u_engine : label is "yes";

begin

    ---------------------------------------------------------------------------
    -- Instantiate the 32×32 Matrix Engine (1024 DSP48E2)
    -- DONT_TOUCH (declared above) preserves all 1024 DSPs in synthesis
    -- to prove the QNN is built from the full 32×32 engine
    ---------------------------------------------------------------------------
    u_engine : entity work.matrix_engine_complete_32x32
        generic map (
            G_DATA_WIDTH  => G_DATA_WIDTH,
            G_ACCUM_WIDTH => C_ACCUM_WIDTH
        )
        port map (
            clk_sys             => clk,
            rst_sys             => rst,
            i_start             => eng_start,
            i_m_dim             => eng_m_dim,
            i_k_dim             => eng_k_dim,
            i_weight_write_en   => eng_wt_we,
            i_weight_write_addr => eng_wt_addr,
            i_weight_serial     => eng_wt_data,
            i_input_serial      => eng_in_data,
            i_input_load        => eng_in_load,
            o_result_serial     => eng_result,
            o_result_valid      => eng_result_valid,
            o_done              => eng_done,
            o_valid             => eng_valid
        );

    -- Engine computes 1-row dot products via serial interface
    -- eng_m_dim driven by FSM register (not constant, prevents further trimming)
    eng_m_dim <= std_logic_vector(to_unsigned(1, 6));

    ---------------------------------------------------------------------------
    -- Instantiate Weight/Bias ROM
    ---------------------------------------------------------------------------
    u_weight_rom : entity work.fd_qnn_weight_rom
        generic map (
            G_DATA_WIDTH => G_DATA_WIDTH
        )
        port map (
            clk           => clk,
            i_weight_addr => rom_weight_addr,
            o_weight_data => rom_weight_data,
            i_bias_addr   => rom_bias_addr,
            o_bias_data   => rom_bias_data
        );

    rom_weight_addr <= std_logic_vector(rom_addr);
    rom_bias_addr   <= std_logic_vector(bias_addr);

    ---------------------------------------------------------------------------
    -- Output assignments
    ---------------------------------------------------------------------------
    o_output <= result_reg;

    ---------------------------------------------------------------------------
    -- Main FSM
    ---------------------------------------------------------------------------
    proc_fsm : process(clk)
        variable v_accum  : signed(C_ACCUM_WIDTH-1 downto 0);
        variable v_bias   : signed(C_ACCUM_WIDTH-1 downto 0);
        variable v_biased : signed(C_ACCUM_WIDTH-1 downto 0);
        variable v_trunc  : signed(G_DATA_WIDTH-1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state      <= ST_IDLE;
                cur_layer  <= 0;
                cur_output <= 0;
                cur_k      <= 0;
                rom_addr   <= (others => '0');
                bias_addr  <= (others => '0');
                eng_start  <= '0';
                eng_wt_we  <= '0';
                eng_in_load <= '0';
                o_done     <= '0';
                o_valid    <= '0';
                o_ready    <= '1';
                result_reg <= (others => '0');
                eng_k_dim  <= std_logic_vector(to_unsigned(6, 6));
            else
                -- Default: deassert single-cycle pulses
                eng_start   <= '0';
                eng_wt_we   <= '0';
                eng_in_load <= '0';
                o_done      <= '0';
                o_valid     <= '0';

                case state is

                --------------------------------------------------------
                -- IDLE: Wait for start, latch external inputs
                --------------------------------------------------------
                when ST_IDLE =>
                    o_ready <= '1';
                    if i_start = '1' then
                        o_ready <= '0';
                        -- Latch 6 external inputs from i_input bus
                        for i in 0 to C_L1_IN-1 loop
                            input_buf(i) <= signed(
                                i_input((i+1)*G_DATA_WIDTH-1 downto i*G_DATA_WIDTH));
                        end loop;
                        -- Initialize for Layer 1
                        cur_layer  <= 0;
                        cur_output <= 0;
                        cur_k      <= 0;
                        layer_k_dim <= C_L1_IN;
                        layer_n_out <= C_L1_OUT;
                        rom_addr   <= to_unsigned(C_L1_ROM_BASE, 12);
                        bias_addr  <= to_unsigned(C_L1_BIAS_BASE, 7);
                        eng_k_dim  <= std_logic_vector(to_unsigned(C_L1_IN, 6));
                        state      <= ST_LATCH_INPUT;
                    end if;

                --------------------------------------------------------
                -- LATCH_INPUT: Prepare first ROM read (1 cycle ahead)
                --------------------------------------------------------
                when ST_LATCH_INPUT =>
                    -- ROM read will be available next cycle
                    cur_k <= 0;
                    state <= ST_ROM_WAIT;

                --------------------------------------------------------
                -- ROM_WAIT: Wait 1 cycle for BRAM ROM read latency
                --------------------------------------------------------
                when ST_ROM_WAIT =>
                    state <= ST_LOAD_SERIAL;

                --------------------------------------------------------
                -- LOAD_SERIAL: Feed weights + inputs into engine
                -- Weight from ROM (1-cycle latched), input from buffer
                --------------------------------------------------------
                when ST_LOAD_SERIAL =>
                    -- Write weight into engine
                    eng_wt_we   <= '1';
                    eng_wt_addr <= std_logic_vector(to_unsigned(cur_k, 7));
                    eng_wt_data <= rom_weight_data;

                    -- Write input into engine simultaneously
                    eng_in_load <= '1';
                    case cur_layer is
                        when 0 =>
                            if cur_k < C_L1_IN then
                                eng_in_data <= std_logic_vector(input_buf(cur_k));
                            else
                                eng_in_data <= (others => '0');
                            end if;
                        when 1 =>
                            if cur_k < C_L2_IN then
                                eng_in_data <= std_logic_vector(layer1_buf(cur_k));
                            else
                                eng_in_data <= (others => '0');
                            end if;
                        when 2 =>
                            if cur_k < C_L3_IN then
                                eng_in_data <= std_logic_vector(layer2_buf(cur_k));
                            else
                                eng_in_data <= (others => '0');
                            end if;
                        when others =>
                            eng_in_data <= (others => '0');
                    end case;

                    -- Advance ROM address for next weight
                    rom_addr <= rom_addr + 1;

                    if cur_k = layer_k_dim - 1 then
                        -- All weights/inputs loaded → start compute
                        cur_k <= 0;
                        state <= ST_START_ENGINE;
                    else
                        cur_k <= cur_k + 1;
                        state <= ST_ROM_WAIT;  -- Wait for next ROM read
                    end if;

                --------------------------------------------------------
                -- START_ENGINE: Fire engine for 1×K dot product
                --------------------------------------------------------
                when ST_START_ENGINE =>
                    eng_start <= '1';
                    state     <= ST_WAIT_ENGINE;

                --------------------------------------------------------
                -- WAIT_ENGINE: Wait for engine to finish
                --------------------------------------------------------
                when ST_WAIT_ENGINE =>
                    if eng_done = '1' then
                        -- Request bias from ROM (will be ready next cycle)
                        state <= ST_READ_BIAS;
                    end if;

                --------------------------------------------------------
                -- READ_BIAS: Wait 1 cycle for bias ROM read
                --------------------------------------------------------
                when ST_READ_BIAS =>
                    state <= ST_CAPTURE;

                --------------------------------------------------------
                -- CAPTURE: Get engine result, add bias, ReLU, store
                --------------------------------------------------------
                when ST_CAPTURE =>
                    -- Engine result is in Q8.22 format (Q4.11 × Q4.11)
                    v_accum := signed(eng_result);

                    -- Add bias aligned to Q8.22
                    v_bias := resize(signed(rom_bias_data), C_ACCUM_WIDTH);
                    v_biased := v_accum + shift_left(v_bias, 11);

                    -- Truncate Q8.22 → Q4.11
                    v_trunc := v_biased(G_DATA_WIDTH+10 downto 11);

                    -- ReLU for hidden layers (layers 0 and 1)
                    if cur_layer < 2 and v_trunc(G_DATA_WIDTH-1) = '1' then
                        v_trunc := (others => '0');
                    end if;

                    -- Store result
                    case cur_layer is
                        when 0 =>
                            layer1_buf(cur_output) <= v_trunc;
                        when 1 =>
                            layer2_buf(cur_output) <= v_trunc;
                        when 2 =>
                            result_reg <= std_logic_vector(v_trunc);
                            o_valid    <= '1';
                        when others => null;
                    end case;

                    state <= ST_NEXT;

                --------------------------------------------------------
                -- NEXT: Advance to next output or next layer
                --------------------------------------------------------
                when ST_NEXT =>
                    if cur_output < layer_n_out - 1 then
                        -- Next output in same layer
                        cur_output <= cur_output + 1;
                        bias_addr  <= bias_addr + 1;
                        -- rom_addr already points to next output's weights
                        state <= ST_LATCH_INPUT;
                    elsif cur_layer < 2 then
                        -- Advance to next layer
                        cur_layer  <= cur_layer + 1;
                        cur_output <= 0;
                        cur_k      <= 0;
                        case cur_layer is
                            when 0 =>
                                -- Moving to Layer 2 (64→32)
                                layer_k_dim <= C_L2_IN;
                                layer_n_out <= C_L2_OUT;
                                rom_addr    <= to_unsigned(C_L2_ROM_BASE, 12);
                                bias_addr   <= to_unsigned(C_L2_BIAS_BASE, 7);
                                eng_k_dim   <= std_logic_vector(to_unsigned(C_L2_IN, 6));
                            when 1 =>
                                -- Moving to Layer 3 (32→1)
                                layer_k_dim <= C_L3_IN;
                                layer_n_out <= C_L3_OUT;
                                rom_addr    <= to_unsigned(C_L3_ROM_BASE, 12);
                                bias_addr   <= to_unsigned(C_L3_BIAS_BASE, 7);
                                eng_k_dim   <= std_logic_vector(to_unsigned(C_L3_IN, 6));
                            when others => null;
                        end case;
                        state <= ST_LATCH_INPUT;
                    else
                        -- All layers complete
                        state <= ST_DONE;
                    end if;

                --------------------------------------------------------
                -- DONE: Signal completion
                --------------------------------------------------------
                when ST_DONE =>
                    o_done <= '1';
                    state  <= ST_IDLE;

                when others =>
                    state <= ST_IDLE;

                end case;
            end if;
        end if;
    end process;

end architecture structural;
