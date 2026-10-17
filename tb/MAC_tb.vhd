----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/17/2026 07:40:31 AM
-- Design Name: 
-- Module Name: MAC_tb - Behavioral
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

entity MAC_tb is
--  Port ( );
end MAC_tb;

architecture Behavioral of MAC_tb is

constant DATA_W : INTEGER := 8;
constant ACCU_W : INTEGER := 32;
constant CST_N  : INTEGER := 3;

component MAC is
    Generic (DATA_W : INTEGER;
             ACCU_W : INTEGER;
             CST_N  : INTEGER);
    Port (clk           : in STD_LOGIC;
          rst           : in STD_LOGIC;
          
          -- inputs matrix coeffs
          valid_in      : in STD_LOGIC;
          data_in_A     : in STD_LOGIC_VECTOR ((DATA_W - 1) downto 0);
          data_in_B     : in STD_LOGIC_VECTOR ((DATA_W - 1) downto 0);
          
          -- outputs matrix coeffs
          valid_out     : out STD_LOGIC;
          data_out_A    : out STD_LOGIC_VECTOR ((DATA_W - 1) downto 0);
          data_out_B    : out STD_LOGIC_VECTOR ((DATA_W - 1) downto 0);
          
          -- output MAC result
          valid_result  : out STD_LOGIC;
          result        : out STD_LOGIC_VECTOR ((ACCU_W - 1) downto 0));
end component MAC;


signal clk          : STD_LOGIC := '0';
signal rst          : STD_LOGIC := '0';

signal valid_in     : STD_LOGIC := '0';
signal data_in_A    : STD_LOGIC_VECTOR ((DATA_W - 1) downto 0);
signal data_in_B    : STD_LOGIC_VECTOR ((DATA_W - 1) downto 0);

signal valid_out    : STD_LOGIC := '0';
signal data_out_A   : STD_LOGIC_VECTOR ((DATA_W - 1) downto 0);
signal data_out_B   : STD_LOGIC_VECTOR ((DATA_W - 1) downto 0);


signal valid_result : STD_LOGIC := '0';
signal result       : STD_LOGIC_VECTOR ((ACCU_W - 1) downto 0);


constant clock_period: time := 10 ns;
signal stop_the_clock: boolean := false;

begin


UUT: MAC
generic map(
    DATA_W  => DATA_W,
    ACCU_W  => ACCU_W,
    CST_N   => CST_N)
port map(
    clk          => clk,
    rst          => rst,
    
    valid_in     => valid_in,
    data_in_A    => data_in_A,
    data_in_B    => data_in_B,
    
    valid_out     => valid_out,
    data_out_A    => data_out_A,
    data_out_B    => data_out_B,
    
    valid_result => valid_result,
    result       => result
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
    rst <= '1';
    valid_in <= '0';
    data_in_A <= x"00";
    data_in_B <= x"00";
    wait for 2 * clock_period;
    
    rst <= '0';
    wait for clock_period;
    
    valid_in <= '1';
    data_in_A <= x"02";
    data_in_B <= x"0A";
    
    wait for clock_period;
    
    valid_in <= '0';
    
    wait for clock_period;
    
    valid_in <= '1';
    data_in_A <= x"01";
    data_in_B <= x"01";
    
    wait for clock_period;
    
    valid_in <= '1';
    data_in_A <= x"01";
    data_in_B <= x"01";
    
    
    wait for 20 * clock_period;


    stop_the_clock <= true;
    wait;
end process;

end Behavioral;