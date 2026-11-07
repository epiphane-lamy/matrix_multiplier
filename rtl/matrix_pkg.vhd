----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/17/2026 11:06:55 AM
-- Design Name: 
-- Module Name: matrix_pkg - Behavioral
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
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values


-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

package matrix_pkg is
    constant DATA_W : positive := 8;
    constant ACCU_W : positive := 32;
    constant CST_M  : positive := 3;
    constant CST_N  : positive := 2;
    constant CST_P  : positive := 3;

    type coeff_A_t is array (0 to CST_M-1) of STD_LOGIC_VECTOR(DATA_W-1 downto 0);
    type coeff_B_t is array (0 to CST_P-1) of STD_LOGIC_VECTOR(DATA_W-1 downto 0);
    type coeff_result_t is array (0 to CST_P-1) of STD_LOGIC_VECTOR(ACCU_W-1 downto 0);
    type matrix_t is array (0 to CST_M-1) of coeff_result_t;
    	
    	
    type valid_row_t is array (0 to CST_M-1) of STD_LOGIC;
    
    type valid_t is array (0 to CST_P-1) of STD_LOGIC;
    type bus_valid_result_t is array (0 to CST_M-1) of valid_t;
end package matrix_pkg;

