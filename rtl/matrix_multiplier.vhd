----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 10/12/2026 04:51:04 PM
-- Design Name: matrix_multiplier
-- Module Name: matrix_multiplier - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
--   PAR_M x PAR_P systolic grid of MAC. A enters on the left, B on top.
--   PE (i,j) computes one coefficient of the current tile of C.
--   Ports are flattened: PE (i,j) uses index i*PAR_P + j.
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

entity matrix_multiplier is
    Generic (DATA_W_A : positive;
             DATA_W_B : positive;
             ACCU_W   : positive;
             N        : positive;
             PAR_M    : positive;
             PAR_P    : positive);
    Port (clk            : in STD_LOGIC;
          rst            : in STD_LOGIC;
          
          -- inputs matrix coeffs
          valid_coeff_in : in STD_LOGIC_VECTOR(PAR_M - 1 downto 0);
          coeff_A        : in STD_LOGIC_VECTOR(PAR_M*DATA_W_A-1 downto 0);
          coeff_B        : in STD_LOGIC_VECTOR(PAR_P*DATA_W_B-1 downto 0);
          
          -- output MAC result
          valid_result   : out STD_LOGIC_VECTOR(PAR_M*PAR_P-1 downto 0);
          coeff_C        : out STD_LOGIC_VECTOR(PAR_M*PAR_P*ACCU_W-1 downto 0));
end matrix_multiplier;
--          valid_result   : out bus_valid_result_t;
--          coeff_C        : out matrix_t);

architecture Behavioral of matrix_multiplier is

type row_t is array (0 to PAR_P) of STD_LOGIC_VECTOR(DATA_W_A-1 downto 0);
type bus_A_t is array (0 to PAR_M-1) of row_t;
signal A_bus : bus_A_t;

type col_t is array (0 to PAR_P-1) of STD_LOGIC_VECTOR(DATA_W_B-1 downto 0);
type bus_B_t is array (0 to PAR_M) of col_t;
signal B_bus : bus_B_t;

type row_valid_result_t is array (0 to PAR_P) of STD_LOGIC;
type grid_valid_result_t is array (0 to PAR_M-1) of row_valid_result_t;
signal valid_bus : grid_valid_result_t;

begin

    COEFF_A_IN : for i in 0 to PAR_M-1 generate
    begin
        A_bus(i)(0) <= coeff_A((i+1)*DATA_W_A-1 downto i*DATA_W_A);
    end generate COEFF_A_IN;
    
    COEFF_B_IN : for j in 0 to PAR_P-1 generate
    begin
        B_bus(0)(j) <= coeff_B((j+1)*DATA_W_B-1 downto j*DATA_W_B);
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
                DATA_W_A => DATA_W_A,
                DATA_W_B => DATA_W_B,
                ACCU_W   => ACCU_W,
                CST_N    => N)
            port map(
                clk          => clk,
                rst          => rst,
                
                valid_in     => valid_bus(i)(j),
                data_in_A    => A_bus(i)(j),
                data_in_B    => B_bus(i)(j),
                
                valid_out    => valid_bus(i)(j+1),
                data_out_A   => A_bus(i)(j+1),
                data_out_B   => B_bus(i+1)(j),
                
                valid_result => valid_result(i*PAR_P + j),
                result       => coeff_C((i*PAR_P+j+1)*ACCU_W-1 downto (i*PAR_P+j)*ACCU_W)
            );
            
        end generate GEN_COL;
    end generate GEN_ROW;

end Behavioral;
