--------------------------------------------------------------------------------
-- Module Name:    fd_qnn_weight_rom
-- Description:    Weight + Bias ROM for Fault Detection QNN (6→64→32→1)
--                 built on 32×32 matrix engine.
--
--                 Stores all 2,464 weights + 97 biases in flat BRAM arrays
--                 initialized from fault_detection_weights_pkg constants.
--
--                 Weight ROM layout (output-row-major):
--                   Addr 0..383     : Layer 1 (64 outputs × 6 inputs each)
--                   Addr 384..2431  : Layer 2 (32 outputs × 64 inputs each)
--                   Addr 2432..2463 : Layer 3 (1 output × 32 inputs)
--
--                 Bias ROM layout:
--                   Addr 0..63  : Layer 1 biases (64 outputs)
--                   Addr 64..95 : Layer 2 biases (32 outputs)
--                   Addr 96     : Layer 3 bias   (1 output)
--
-- Format:         Q4.11 fixed-point (16-bit signed)
-- Target Device:  Zynq UltraScale+ (ZCU106)
-- VHDL Standard:  VHDL-2008
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.fault_detection_weights_pkg.all;

entity fd_qnn_weight_rom is
    generic (
        G_DATA_WIDTH : positive := 16
    );
    port (
        clk            : in  std_logic;

        -- Weight ROM interface
        i_weight_addr  : in  std_logic_vector(11 downto 0);  -- 0..2463
        o_weight_data  : out std_logic_vector(G_DATA_WIDTH-1 downto 0);

        -- Bias ROM interface
        i_bias_addr    : in  std_logic_vector(6 downto 0);   -- 0..96
        o_bias_data    : out std_logic_vector(G_DATA_WIDTH-1 downto 0)
    );
end entity fd_qnn_weight_rom;

architecture rtl of fd_qnn_weight_rom is

    -- Total weights: 64×6 + 32×64 + 1×32 = 384 + 2048 + 32 = 2464
    constant C_WEIGHT_DEPTH : positive := 2464;
    -- Total biases: 64 + 32 + 1 = 97
    constant C_BIAS_DEPTH   : positive := 97;

    type t_weight_rom is array(0 to C_WEIGHT_DEPTH-1) of signed(G_DATA_WIDTH-1 downto 0);
    type t_bias_rom   is array(0 to C_BIAS_DEPTH-1)   of signed(G_DATA_WIDTH-1 downto 0);

    ---------------------------------------------------------------------------
    -- Initialize weight ROM from package constants
    -- Layout: for each layer, for each output j, store input weights i=0..K-1
    --   Layer 1: C_LAYER0_WEIGHTS(i, j) for j=0..63, i=0..5
    --   Layer 2: C_LAYER2_WEIGHTS(i, j) for j=0..31, i=0..63
    --   Layer 3: C_LAYER4_WEIGHTS(i)    for i=0..31
    ---------------------------------------------------------------------------
    function init_weight_rom return t_weight_rom is
        variable rom  : t_weight_rom;
        variable addr : integer := 0;
    begin
        -- Layer 1: 64 outputs × 6 inputs
        for j in 0 to 63 loop
            for i in 0 to 5 loop
                rom(addr) := to_signed(C_LAYER0_WEIGHTS(i, j), G_DATA_WIDTH);
                addr := addr + 1;
            end loop;
        end loop;
        -- Layer 2: 32 outputs × 64 inputs
        for j in 0 to 31 loop
            for i in 0 to 63 loop
                rom(addr) := to_signed(C_LAYER2_WEIGHTS(i, j), G_DATA_WIDTH);
                addr := addr + 1;
            end loop;
        end loop;
        -- Layer 3: 1 output × 32 inputs
        for i in 0 to 31 loop
            rom(addr) := to_signed(C_LAYER4_WEIGHTS(i), G_DATA_WIDTH);
            addr := addr + 1;
        end loop;
        return rom;
    end function;

    ---------------------------------------------------------------------------
    -- Initialize bias ROM from package constants
    ---------------------------------------------------------------------------
    function init_bias_rom return t_bias_rom is
        variable rom  : t_bias_rom;
        variable addr : integer := 0;
    begin
        -- Layer 1: 64 biases
        for j in 0 to 63 loop
            rom(addr) := to_signed(C_LAYER0_BIASES(j), G_DATA_WIDTH);
            addr := addr + 1;
        end loop;
        -- Layer 2: 32 biases
        for j in 0 to 31 loop
            rom(addr) := to_signed(C_LAYER2_BIASES(j), G_DATA_WIDTH);
            addr := addr + 1;
        end loop;
        -- Layer 3: 1 bias
        rom(addr) := to_signed(C_LAYER4_BIAS, G_DATA_WIDTH);
        return rom;
    end function;

    -- ROM arrays (Vivado infers BRAM)
    signal weight_rom : t_weight_rom := init_weight_rom;
    signal bias_rom   : t_bias_rom   := init_bias_rom;

    attribute ram_style : string;
    attribute ram_style of weight_rom : signal is "block";
    attribute ram_style of bias_rom   : signal is "block";

begin

    -- Registered read for BRAM inference
    proc_weight_read : process(clk)
    begin
        if rising_edge(clk) then
            o_weight_data <= std_logic_vector(
                weight_rom(to_integer(unsigned(i_weight_addr))));
        end if;
    end process;

    proc_bias_read : process(clk)
    begin
        if rising_edge(clk) then
            o_bias_data <= std_logic_vector(
                bias_rom(to_integer(unsigned(i_bias_addr))));
        end if;
    end process;

end architecture rtl;
