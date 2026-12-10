----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 11/07/2026 10:58:35 PM
-- Design Name: matrix_mem
-- Module Name: matrix_mem - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
--   Input memories: PAR_M banks for A and PAR_P banks for B. One coefficient
--   is written per cycle (bank + address). All banks are read in parallel
--   through flattened address and data buses.
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.matrix_multiplier_pkg.ALL;
 
entity matrix_mem is
    Generic (DATA_W_A   : positive;
             DATA_W_B   : positive;
             AW_A       : positive;
             AW_B       : positive;
             PAR_M      : positive;
             PAR_P      : positive;
             USE_BRAM_A : natural;
             USE_BRAM_B : natural;
             DEPTH_A    : positive;
             DEPTH_B    : positive);
    Port (
        clk     : in  STD_LOGIC;
        
        -- Write A: one coefficient per cycle (bank and address provided)
        we_A    : in  STD_LOGIC;
        wbank_A : in  integer range 0 to PAR_M-1;
        waddr_A : in  UNSIGNED(AW_A-1 downto 0);
        wdata_A : in  STD_LOGIC_VECTOR(DATA_W_A-1 downto 0);
 
        -- Write B: one coefficient per cycle (bank and address provided)
        we_B    : in  STD_LOGIC;
        wbank_B : in  integer range 0 to PAR_P-1;
        waddr_B : in  UNSIGNED(AW_B-1 downto 0);
        wdata_B : in  STD_LOGIC_VECTOR(DATA_W_B-1 downto 0);
        
        -- Read: addresses provided by tiling_ctrl (flattened vectors)
        addr_A  : in  STD_LOGIC_VECTOR(PAR_M*AW_A-1 downto 0);
        addr_B  : in  STD_LOGIC_VECTOR(PAR_P*AW_B-1 downto 0);
        
        -- Read data, bank i = slice i
        rdata_A : out STD_LOGIC_VECTOR(PAR_M*DATA_W_A-1 downto 0);
        rdata_B : out STD_LOGIC_VECTOR(PAR_P*DATA_W_B-1 downto 0));
end matrix_mem;
 
architecture Behavioral of matrix_mem is
begin
 
    GEN_BANKS_A : for i in 0 to PAR_M-1 generate
        signal we_i : STD_LOGIC;
    begin
        -- Enable the selected bank
        we_i <= we_A when wbank_A = i else '0';
 
        BANK_A : entity work.bank_ram
            generic map (DATA_W => DATA_W_A, DEPTH => DEPTH_A,
                         ADDR_W => AW_A,   STYLE => mem_style(USE_BRAM_A))
            port map (
                clk   => clk,
                we    => we_i,
                waddr => waddr_A,
                wdata => wdata_A,
                raddr => UNSIGNED(addr_A((i+1)*AW_A-1 downto i*AW_A)),
                rdata => rdata_A((i+1)*DATA_W_A-1 downto i*DATA_W_A));
    end generate;
 
    GEN_BANKS_B : for j in 0 to PAR_P-1 generate
        signal we_j : STD_LOGIC;
    begin
        we_j <= we_B when wbank_B = j else '0';
 
        BANK_B : entity work.bank_ram
            generic map (DATA_W => DATA_W_B, DEPTH => DEPTH_B,
                         ADDR_W => AW_B,   STYLE => mem_style(USE_BRAM_B))
            port map (
                clk   => clk,
                we    => we_j,
                waddr => waddr_B,
                wdata => wdata_B,
                raddr => UNSIGNED(addr_B((j+1)*AW_B-1 downto j*AW_B)),
                rdata => rdata_B((j+1)*DATA_W_B-1 downto j*DATA_W_B));
    end generate;
 
end Behavioral;
