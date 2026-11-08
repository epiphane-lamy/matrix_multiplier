----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/08/2026 08:30:01 PM
-- Design Name: 
-- Module Name: toplevel - Behavioral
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
use work.matrix_multiplier_pkg.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity toplevel is
    Port (
        clk        : in  STD_LOGIC;
        rst        : in  STD_LOGIC;
        
        start      : in  STD_LOGIC;   -- pulse 1 cycle : lance le calcul
        busy       : out STD_LOGIC;   -- '1' pendant l'emission des adresses
        issue_done : out STD_LOGIC;   -- pulse : derniere adresse emise
        
        -- ecriture de A : 1 coefficient par cycle (banque + adresse fournies)
        we_A       : in  STD_LOGIC;
        wbank_A    : in  integer range 0 to PAR_M-1;
        waddr_A    : in  UNSIGNED(AW_A-1 downto 0);
        wdata_A    : in  STD_LOGIC_VECTOR(DATA_W-1 downto 0);
 
        -- ecriture de B
        we_B       : in  STD_LOGIC;
        wbank_B    : in  integer range 0 to PAR_P-1;
        waddr_B    : in  UNSIGNED(AW_B-1 downto 0);
        wdata_B    : in  STD_LOGIC_VECTOR(DATA_W-1 downto 0);
        
        
        valid_result : out bus_valid_result_t;
        coeff_C      : out matrix_t);
end toplevel;

architecture Behavioral of toplevel is

-- vers memoires (banques aplaties : banque i = bits (i+1)*AW-1 downto i*AW)
signal addr_A  : STD_LOGIC_VECTOR(PAR_M*AW_A - 1 downto 0);
signal addr_B  : STD_LOGIC_VECTOR(PAR_P*AW_B - 1 downto 0);

-- vers matrix_multiplier (aligne avec les donnees lues, latence 1)
signal valid_A : STD_LOGIC_VECTOR(PAR_M - 1 downto 0);
signal coeff_A : STD_LOGIC_VECTOR(PAR_M*DATA_W-1 downto 0);
signal coeff_B : STD_LOGIC_VECTOR(PAR_P*DATA_W-1 downto 0);

begin

--tiling_controler
tiling_controler : entity work.tiling_ctrl
port map(
    clk        => clk,
    rst        => rst,
  
    start      => start,
    busy       => busy,
    issue_done => issue_done,
    
    addr_A     => addr_A,
    addr_B     => addr_B,
  
    valid_A    => valid_A);


--matrix_memory_bank
matrix_memory : entity work.matrix_mem
port map(
    clk     => clk,
  
    we_A    => we_A,
    wbank_A => wbank_A,
    waddr_A => waddr_A,
    wdata_A => wdata_A,
    
    we_B    => we_B,
    wbank_B => wbank_B,
    waddr_B => waddr_B,
    wdata_B => wdata_B,
    
    addr_A  => addr_A,
    addr_B  => addr_B,
    
    rdata_A => coeff_A,
    rdata_B => coeff_B);

--core matrix_multiplier
core_matrix_multiplier : entity work.matrix_multiplier
port map(
    clk            => clk,
    rst            => rst,
  
    valid_coeff_in => valid_A,
    coeff_A        => coeff_A,
    coeff_B        => coeff_B,
    
    valid_result   => valid_result,  
    coeff_C        => coeff_C);
   

end Behavioral;
