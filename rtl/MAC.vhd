----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 10/12/2026 04:50:28 PM
-- Design Name: MAC
-- Module Name: MAC - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
--   Processing element (PE) of the systolic grid. Multiplies signed operands
--   and accumulates N products in one DSP. The accumulator restarts at the
--   first operand of each dot product, and valid_result pulses when the
--   result is final. Operands and valid are registered and forwarded to the
--   next PE (one-cycle skew per PE).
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


entity MAC is
    Generic (DATA_W_A : INTEGER;
             DATA_W_B : INTEGER;
             ACCU_W   : INTEGER;
             CST_N    : INTEGER;
             DSP      : STRING:="yes");
    Port (clk           : in STD_LOGIC;
          rst           : in STD_LOGIC;
          
          -- inputs matrix coeffs
          valid_in      : in STD_LOGIC;
          data_in_A     : in STD_LOGIC_VECTOR ((DATA_W_A - 1) downto 0);
          data_in_B     : in STD_LOGIC_VECTOR ((DATA_W_B - 1) downto 0);
          
          -- outputs matrix coeffs
          valid_out     : out STD_LOGIC;
          data_out_A    : out STD_LOGIC_VECTOR ((DATA_W_A - 1) downto 0);
          data_out_B    : out STD_LOGIC_VECTOR ((DATA_W_B - 1) downto 0);
          
          -- output MAC result
          valid_result  : out STD_LOGIC;
          result        : out STD_LOGIC_VECTOR ((ACCU_W - 1) downto 0));
end MAC;

architecture Behavioral of MAC is

signal data_in_A_s : signed((DATA_W_A - 1) downto 0);
signal data_in_B_s : signed((DATA_W_B - 1) downto 0);
signal result_s    : signed((ACCU_W - 1) downto 0);

signal cnt_valid   : integer range 0 to (CST_N - 1):= 0;

attribute use_dsp : string;
attribute use_dsp of result_s : signal is DSP;

begin

-- process computing the MAC
process(clk)
    begin
        if(clk'event and clk='1')then
            if(rst = '1')then
                result_s <= (others => '0');
            else
                if(valid_in = '1')then
                    if(cnt_valid = 0)then
                        -- premier element d'un produit scalaire : on repart de zero
                        result_s <= resize(data_in_A_s * data_in_B_s, ACCU_W);
                    else
                        result_s <= resize(data_in_A_s * data_in_B_s, ACCU_W) + result_s;
                    end if;
                end if;
            end if;
        end if;
end process;

data_in_A_s <= signed(data_in_A);
data_in_B_s <= signed(data_in_B);

result      <= STD_LOGIC_VECTOR(result_s);

-- process producing valid_result for the MAC result
process(clk)
    begin
        if(clk'event and clk='1')then
            if(rst = '1')then
                cnt_valid <= 0;
                valid_result <= '0';
            else
                valid_result <= '0';
                
                if(valid_in = '1')then
                    if(cnt_valid = (CST_N - 1))then
                        cnt_valid <= 0;
                        valid_result <= '1';
                    else
                        cnt_valid <= cnt_valid + 1;
                    end if;
                end if;
            end if;
        end if;
end process;



-- process passing matrix coeffs to next MAC
process(clk)
    begin
        if(clk'event and clk='1')then
            valid_out  <= valid_in;
            data_out_A <= data_in_A;
            data_out_B <= data_in_B;
        end if;
end process;

end Behavioral;
