----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 11/07/2026 10:52:00 PM
-- Design Name: bank_ram
-- Module Name: bank_ram - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
--   One memory bank: one write port, one synchronous read port (1-cycle
--   latency). The generic STYLE selects BRAM or LUTRAM (ram_style attribute).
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

entity bank_ram is
    Generic (
        DATA_W : positive := 8;
        DEPTH  : positive := 4;
        ADDR_W : positive := 2;
        STYLE  : string   := "auto");
    Port (
        clk   : in  STD_LOGIC;
        we    : in  STD_LOGIC;
        waddr : in  UNSIGNED(ADDR_W-1 downto 0);
        wdata : in  STD_LOGIC_VECTOR(DATA_W-1 downto 0);
        raddr : in  UNSIGNED(ADDR_W-1 downto 0);
        rdata : out STD_LOGIC_VECTOR(DATA_W-1 downto 0));
end bank_ram;
 
architecture Behavioral of bank_ram is
 
    type ram_t is array (0 to DEPTH-1) of STD_LOGIC_VECTOR(DATA_W-1 downto 0);
    signal mem : ram_t;-- := (others => (others => '0'));
 
    -- le generic pilote l'attribut : c'est ce qui permet de controler
    -- BRAM / LUTRAM / registres depuis l'exterieur
    attribute ram_style : string;
    attribute ram_style of mem : signal is STYLE;
 
begin
 
    process(clk)
    begin
        if rising_edge(clk) then
            if we = '1' then
                mem(to_integer(waddr)) <= wdata;
            end if;
            -- lecture synchrone : la donnee arrive 1 cycle apres l'adresse
            rdata <= mem(to_integer(raddr));
        end if;
    end process;
 
end Behavioral;
