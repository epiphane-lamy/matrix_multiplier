----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 10/17/2026 01:56:51 PM
-- Design Name: matrix_multiplier_tb
-- Module Name: matrix_multiplier_tb - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
-- Testbench. Manually provides operands to the systolic core.
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.matrix_multiplier_pkg.ALL;

entity matrix_multiplier_tb is
--  Port ( );
end matrix_multiplier_tb;

architecture Behavioral of matrix_multiplier_tb is

constant DATA_W_A   : positive := 8;
constant DATA_W_B   : positive := 8;
constant ACCU_W     : positive := 32;

constant N          : positive := 2;

constant PAR_M      : positive := 3;
constant PAR_P      : positive := 3;


component matrix_multiplier is
    Generic (
        DATA_W_A   : positive;
        DATA_W_B   : positive;
        ACCU_W     : positive;
        N          : positive;
        PAR_M      : positive;
        PAR_P      : positive);
    Port (clk            : in STD_LOGIC;
          rst            : in STD_LOGIC;
          
          valid_coeff_in : in STD_LOGIC_VECTOR(PAR_M - 1 downto 0);
          coeff_A        : in STD_LOGIC_VECTOR(PAR_M*DATA_W_A-1 downto 0);
          coeff_B        : in STD_LOGIC_VECTOR(PAR_P*DATA_W_B-1 downto 0);
          
          valid_result   : out STD_LOGIC_VECTOR(PAR_M*PAR_P-1 downto 0);
          coeff_C        : out STD_LOGIC_VECTOR(PAR_M*PAR_P*ACCU_W-1 downto 0));
end component matrix_multiplier;


signal clk            : STD_LOGIC := '0';
signal rst            : STD_LOGIC := '0';

signal valid_coeff_in : STD_LOGIC_VECTOR(PAR_M - 1 downto 0);
signal coeff_A        : STD_LOGIC_VECTOR(PAR_M*DATA_W_A-1 downto 0);
signal coeff_B        : STD_LOGIC_VECTOR(PAR_P*DATA_W_B-1 downto 0);

signal valid_result   : STD_LOGIC_VECTOR(PAR_M*PAR_P-1 downto 0);
signal coeff_C        : STD_LOGIC_VECTOR(PAR_M*PAR_P*ACCU_W-1 downto 0);



constant clock_period: time := 10 ns;
signal stop_the_clock: boolean := false;

begin


UUT: matrix_multiplier
generic map (DATA_W_A   => DATA_W_A,
             DATA_W_B   => DATA_W_B,
             ACCU_W     => ACCU_W,
             N          => N,
             PAR_M      => PAR_M,
             PAR_P      => PAR_P)
port map(
    clk            => clk,
    rst            => rst,
    
    valid_coeff_in => valid_coeff_in,
    coeff_A        => coeff_A,
    coeff_B        => coeff_B,
    
    valid_result   => valid_result,
    coeff_C        => coeff_C
);


clocking: process
begin
    while not stop_the_clock loop
        clk <= '0', '1' after clock_period / 2;
        wait for clock_period;
    end loop;
    wait;
end process;

stimulus: process
begin    
    rst            <= '1';
    valid_coeff_in <= (others => '0');
    
    wait for 2 * clock_period;
    rst <= '0';
    wait for clock_period;
    
    --start matrix 3x2 X 2x3
    valid_coeff_in(0) <= '1';
    coeff_A(1*DATA_W_A-1 downto 0*DATA_W_A) <= x"01";
    coeff_B(1*DATA_W_B-1 downto 0*DATA_W_B) <= x"01";
    
    wait for clock_period;
    
    valid_coeff_in(1) <= '1';
    coeff_A(1*DATA_W_A-1 downto 0*DATA_W_A) <= x"02";
    coeff_B(1*DATA_W_B-1 downto 0*DATA_W_B) <= x"03";
    coeff_A(2*DATA_W_A-1 downto 1*DATA_W_A) <= x"03";
    coeff_B(2*DATA_W_B-1 downto 1*DATA_W_B) <= x"02";
    
    wait for clock_period;
    valid_coeff_in(0) <= '0';
    coeff_A(2*DATA_W_A-1 downto 1*DATA_W_A) <= x"04";
    coeff_B(2*DATA_W_B-1 downto 1*DATA_W_B) <= x"04";
    valid_coeff_in(2) <= '1';
    coeff_A(3*DATA_W_A-1 downto 2*DATA_W_A) <= x"05";
    coeff_B(3*DATA_W_B-1 downto 2*DATA_W_B) <= x"05";
    
    wait for clock_period;
    valid_coeff_in(1) <= '0';
    coeff_A(3*DATA_W_A-1 downto 2*DATA_W_A) <= x"06";
    coeff_B(3*DATA_W_B-1 downto 2*DATA_W_B) <= x"06";
    
    
    wait for clock_period;
    valid_coeff_in(2) <= '0';
    
    --end matrix 3x2 X 2x3
       
    wait for 20 * clock_period;


    stop_the_clock <= true;
    wait;
end process;

end Behavioral;
