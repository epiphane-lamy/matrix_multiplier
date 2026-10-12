----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/12/2026 04:50:28 PM
-- Design Name: 
-- Module Name: MAC - Behavioral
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

entity MAC is
    Generic (DATA_W : INTEGER);
    Port (clk           : in STD_LOGIC;
          rst           : in STD_LOGIC;
          
          valid_in      : in STD_LOGIC;
          data_in1      : in STD_LOGIC_VECTOR (DATA_W - 1 downto 0);
          data_in2      : in STD_LOGIC_VECTOR (DATA_W - 1 downto 0);
          
          valid_out     : out STD_LOGIC;
          data_out      : out STD_LOGIC_VECTOR (DATA_W - 1 downto 0);
          result        : out STD_LOGIC_VECTOR (DATA_W - 1 downto 0));
end MAC;

architecture Behavioral of MAC is

signal data_in1_s : signed(DATA_W - 1 downto 0);
signal data_in2_s : signed(DATA_W - 1 downto 0);
signal result_s   : signed(DATA_W - 1 downto 0);

begin

process(clk)
    begin
        if(clk'event and clk='1')then
            if(rst = '1')then
                data_out <= (others => '0');
            else
                if(valid_in = '1')then
                    result_s <= (data_in1_s * data_in2_s) + result_s;
                end if;
            end if;
        end if;
end process;

data_in1_s <= signed(data_in1);
data_in2_s <= signed(data_in2);

result     <= STD_LOGIC_VECTOR(result_s);


process(clk)
    begin
        if(clk'event and clk='1')then
            valid_out <= valid_in;
            data_out  <= data_in1;
        end if;
end process;

end Behavioral;
