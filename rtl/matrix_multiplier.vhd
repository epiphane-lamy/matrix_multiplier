----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/12/2026 04:51:04 PM
-- Design Name: 
-- Module Name: matrix_multiplier - Behavioral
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

use work.matrix_multiplier_pkg.ALL;

entity matrix_multiplier is
    Generic (NB_DSP      : INTEGER:=4);
    Port (clk            : in STD_LOGIC;
          rst            : in STD_LOGIC;
          
          -- inputs matrix coeffs
          valid_coeff_in : in STD_LOGIC_VECTOR(PAR_M - 1 downto 0);
          coeff_A        : in STD_LOGIC_VECTOR(PAR_M*DATA_W-1 downto 0);
          coeff_B        : in STD_LOGIC_VECTOR(PAR_P*DATA_W-1 downto 0);
          
          -- output MAC result
          valid_result   : out bus_valid_result_t;
          coeff_C        : out matrix_t);
end matrix_multiplier;

architecture Behavioral of matrix_multiplier is


function get_use_dsp(index : INTEGER; nb_dsp : INTEGER) return STRING is
begin
    if index < nb_dsp then
        return "yes";
    else
        return "no";
    end if;
end function;


type row_t is array (0 to PAR_P) of STD_LOGIC_VECTOR(DATA_W-1 downto 0);
type bus_A_t is array (0 to PAR_M-1) of row_t;
signal A_bus : bus_A_t;

type col_t is array (0 to PAR_P-1) of STD_LOGIC_VECTOR(DATA_W-1 downto 0);
type bus_B_t is array (0 to PAR_M) of col_t;
signal B_bus : bus_B_t;

type row_valid_result_t is array (0 to PAR_P) of STD_LOGIC;
type grid_valid_result_t is array (0 to PAR_M-1) of row_valid_result_t;
signal valid_bus : grid_valid_result_t;

begin

    COEFF_A_IN : for i in 0 to PAR_M-1 generate
    begin
        A_bus(i)(0) <= coeff_A((i+1)*DATA_W-1 downto i*DATA_W);
    end generate COEFF_A_IN;
    
    COEFF_B_IN : for j in 0 to PAR_P-1 generate
    begin
        B_bus(0)(j) <= coeff_B((j+1)*DATA_W-1 downto j*DATA_W);
    end generate COEFF_B_IN;
    
    VALID_IN : for k in 0 to PAR_M-1 generate
    begin
        valid_bus(k)(0) <= valid_coeff_in(k);
    end generate VALID_IN;

    -- MACs
    GEN_ROW : for i in 0 to PAR_M-1 generate
        GEN_COL : for j in 0 to PAR_P-1 generate
            
            MAC_INST : entity work.MAC
            generic map(
                DATA_W  => DATA_W,
                ACCU_W  => ACCU_W,
                CST_N   => N,
                DSP     => get_use_dsp(i*PAR_P + j, NB_DSP))
            port map(
                clk          => clk,
                rst          => rst,
                
                valid_in     => valid_bus(i)(j),
                data_in_A    => A_bus(i)(j),
                data_in_B    => B_bus(i)(j),
                
                valid_out    => valid_bus(i)(j+1),
                data_out_A   => A_bus(i)(j+1),
                data_out_B   => B_bus(i+1)(j),
                
                valid_result => valid_result(i)(j),
                result       => coeff_C(i)(j)
            );
            
        end generate GEN_COL;
    end generate GEN_ROW;

end Behavioral;
