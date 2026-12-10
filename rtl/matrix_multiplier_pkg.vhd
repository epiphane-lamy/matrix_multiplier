----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 11/08/2026 09:18:32 PM
-- Design Name: matrix_multiplier_pkg
-- Module Name: matrix_multiplier_pkg - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
--   Parameter-free utility functions: clog2, ceil_div and mem_style.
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

package matrix_multiplier_pkg is

    -- Number of bits required to address N words (at least 1)
    function clog2(n : positive) return positive;

    -- Integer division rounded up: ceil(a / b)
    function ceil_div(a : positive; b : positive) return positive;

    -- 1 -> "block" (BRAM), other -> "distributed" (LUTRAM)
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