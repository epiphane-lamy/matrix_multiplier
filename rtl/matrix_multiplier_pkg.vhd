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

    -- nombre de bits pour adresser n mots (au moins 1)
    function clog2(n : positive) return positive;

    -- division entiere par exces : ceil(a / b)
        function ceil_div(a : positive; b : positive) return positive;

    -- 1 -> "block" (BRAM), autre -> "distributed" (LUTRAM)
    function mem_style(use_bram : natural) return string;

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

    function ceil_div(a : positive; b : positive) return positive is
    begin
        return (a + b - 1) / b;
    end function;

    function mem_style(use_bram : natural) return string is
    begin
        if use_bram = 1 then
            return "block";
        else
            return "distributed";
        end if;
    end function;

end package body matrix_multiplier_pkg;