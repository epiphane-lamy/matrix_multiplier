----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/17/2026 01:56:51 PM
-- Design Name: 
-- Module Name: matrix_multiplier_tb - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

use work.matrix_pkg.ALL;

entity matrix_multiplier_tb is
--  Port ( );
end matrix_multiplier_tb;

architecture Behavioral of matrix_multiplier_tb is


component matrix_multiplier is
    Port (clk            : in STD_LOGIC;
          rst            : in STD_LOGIC;
          
          -- inputs matrix coeffs
          valid_coeff_in : in valid_t;
          coeff_A        : in coeff_A_t;
          coeff_B        : in coeff_B_t;
          
          -- output MAC result
          valid_result   : out bus_valid_result_t;
          coeff_C        : out matrix_t);
end component matrix_multiplier;


signal clk            : STD_LOGIC := '0';
signal rst            : STD_LOGIC := '0';

signal valid_coeff_in : valid_t;
signal coeff_A        : coeff_A_t;
signal coeff_B        : coeff_B_t;

signal valid_result   : bus_valid_result_t;
signal coeff_C        : matrix_t;



constant clock_period: time := 10 ns;
signal stop_the_clock: boolean := false;

begin


UUT: matrix_multiplier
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

-- Processus de stimulus
stimulus: process
begin
    -- Initialisation et Reset
    
    rst            <= '1';
    valid_coeff_in <= (others => '0');
    
    wait for 2 * clock_period;
    rst <= '0';
    wait for clock_period;
    
    
    -- start matrix 2x2 X 2x2
    valid_coeff_in(0) <= '1';
    coeff_A(0)        <= x"01";
    coeff_B(0)        <= x"01";
    
    wait for clock_period;
    
    valid_coeff_in(1) <= '1';
    coeff_A(0)        <= x"02";
    coeff_B(0)        <= x"03";
    coeff_A(1)        <= x"03";
    coeff_B(1)        <= x"02";
    
    wait for clock_period;
    valid_coeff_in(0) <= '0';
    coeff_A(1)        <= x"04";
    coeff_B(1)        <= x"04";
    
    wait for clock_period;
    valid_coeff_in(1) <= '0';
    
    -- end matrix 2x2 X 2x2
    
    
    --start matrix 3x2 X 2x2
--    valid_coeff_in(0) <= '1';
--    coeff_A(0)        <= x"01";
--    coeff_B(0)        <= x"01";
    
--    wait for clock_period;
    
--    valid_coeff_in(1) <= '1';
--    coeff_A(0)        <= x"02";
--    coeff_B(0)        <= x"03";
--    coeff_A(1)        <= x"03";
--    coeff_B(1)        <= x"02";
    
--    wait for clock_period;
--    valid_coeff_in(0) <= '0';
--    coeff_A(1)        <= x"04";
--    coeff_B(1)        <= x"04";
--    valid_coeff_in(2) <= '1';
--    coeff_A(2)        <= x"05";
    
--    wait for clock_period;
--    valid_coeff_in(1) <= '0';
--    coeff_A(2)        <= x"06";
    
    
--    wait for clock_period;
--    valid_coeff_in(2) <= '0';
    
    -- end matrix 3x2 X 2x2
    
    --start matrix 3x2 X 2x3
--    valid_coeff_in(0) <= '1';
--    coeff_A(0)        <= x"01";
--    coeff_B(0)        <= x"01";
    
--    wait for clock_period;
    
--    valid_coeff_in(1) <= '1';
--    coeff_A(0)        <= x"02";
--    coeff_B(0)        <= x"03";
--    coeff_A(1)        <= x"03";
--    coeff_B(1)        <= x"02";
    
--    wait for clock_period;
--    valid_coeff_in(0) <= '0';
--    coeff_A(1)        <= x"04";
--    coeff_B(1)        <= x"04";
--    valid_coeff_in(2) <= '1';
--    coeff_A(2)        <= x"05";
--    coeff_B(2)        <= x"05";
    
--    wait for clock_period;
--    valid_coeff_in(1) <= '0';
--    coeff_A(2)        <= x"06";
--    coeff_B(2)        <= x"06";
    
    
--    wait for clock_period;
--    valid_coeff_in(2) <= '0';
    
    -- end matrix 3x2 X 2x3
       
    wait for 20 * clock_period;


    stop_the_clock <= true;
    wait;
end process;

end Behavioral;
