----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/08/2026 09:18:32 PM
-- Design Name: 
-- Module Name: matrix_multiplier_pkg - Behavioral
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


package matrix_multiplier_pkg is
    function clog2(n : positive) return positive;
    constant DATA_W  : positive := 8;
    constant ACCU_W  : positive := 32;
    constant M       : positive := 4;
    constant N       : positive := 2;
    constant P       : positive := 4;
    constant PAR_M   : positive := 2;
    constant PAR_P   : positive := 2;
    constant STYLE_A : string   := "distributed";
    constant STYLE_B : string   := "distributed";
    constant DEPTH_A : positive := ((M + PAR_M - 1) / PAR_M) * N;
    constant DEPTH_B : positive := ((P + PAR_P - 1) / PAR_P) * N;
    constant NTI     : positive := (M + PAR_M - 1) / PAR_M;   -- tuiles en i
    constant NTJ     : positive := (P + PAR_P - 1) / PAR_P;   -- tuiles en j
    constant AW_A    : positive := clog2(((M + PAR_M - 1) / PAR_M) * N);
    constant AW_B    : positive := clog2(((P + PAR_P - 1) / PAR_P) * N);
    constant STYLE_C : string   := "distributed";
    constant DEPTH_C : positive := NTI * NTJ;
    constant AW_C    : positive := clog2(DEPTH_C);
    
    type coeff_result_t is array (0 to PAR_P-1) of STD_LOGIC_VECTOR(ACCU_W-1 downto 0);
    type matrix_t is array (0 to PAR_M-1) of coeff_result_t;
    type valid_t is array (0 to PAR_P-1) of STD_LOGIC;
    type bus_valid_result_t is array (0 to PAR_M-1) of valid_t;
end package matrix_multiplier_pkg;

package body matrix_multiplier_pkg is
    function clog2(n : positive) return positive is
        variable r : positive := 1;
        variable v : positive := 2;
    begin
        while v < n loop
            v := v * 2;
            r := r + 1;
        end loop;
        return r;
    end function;
end package body matrix_multiplier_pkg;
