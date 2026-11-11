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
        clk             : in  STD_LOGIC;
        rst             : in  STD_LOGIC;
        
        busy            : out STD_LOGIC;   -- '1' pendant l'emission des adresses
        issue_done      : out STD_LOGIC;   -- pulse : derniere adresse emise
        
        -- AXI4-Stream Input A
        S_AXIS_A_TVALID : in  std_logic;
        S_AXIS_A_TREADY : out std_logic;
        S_AXIS_A_TDATA  : in  std_logic_vector(DATA_W-1 downto 0);
        S_AXIS_A_TLAST  : in  std_logic;
      
        -- AXI4-Stream Input B
        S_AXIS_B_TVALID : in  std_logic;
        S_AXIS_B_TREADY : out std_logic;
        S_AXIS_B_TDATA  : in  std_logic_vector(DATA_W-1 downto 0);
        S_AXIS_B_TLAST  : in  std_logic;
        
        -- AXI4-Stream Output C
        S_AXIS_C_TVALID : out std_logic;
        S_AXIS_C_TREADY : in  std_logic;
        S_AXIS_C_TDATA  : out std_logic_vector(ACCU_W-1 downto 0);
        S_AXIS_C_TLAST  : out std_logic);
end toplevel;

architecture Behavioral of toplevel is


signal start   : STD_LOGIC;--A/B chargé -> calcul lancé
signal compute_done : STD_LOGIC;  -- impulsion : C transmise en entier

-- ecriture de A : 1 coefficient par cycle (banque + adresse)
signal we_A    : STD_LOGIC;
signal wbank_A : integer range 0 to PAR_M-1;
signal waddr_A : UNSIGNED(AW_A-1 downto 0);
signal wdata_A : STD_LOGIC_VECTOR(DATA_W-1 downto 0);

-- ecriture de B
signal we_B    : STD_LOGIC;
signal wbank_B : integer range 0 to PAR_P-1;
signal waddr_B : UNSIGNED(AW_B-1 downto 0);
signal wdata_B : STD_LOGIC_VECTOR(DATA_W-1 downto 0);

          
-- vers memoires (banques aplaties : banque i = bits (i+1)*AW-1 downto i*AW)
signal addr_A  : STD_LOGIC_VECTOR(PAR_M*AW_A - 1 downto 0);
signal addr_B  : STD_LOGIC_VECTOR(PAR_P*AW_B - 1 downto 0);

-- vers matrix_multiplier (aligne avec les donnees lues, latence 1)
signal valid_A : STD_LOGIC_VECTOR(PAR_M - 1 downto 0);
signal coeff_A : STD_LOGIC_VECTOR(PAR_M*DATA_W-1 downto 0);
signal coeff_B : STD_LOGIC_VECTOR(PAR_P*DATA_W-1 downto 0);
        
signal start_transfert : STD_LOGIC;

signal valid_result : bus_valid_result_t;
signal coeff_C      : matrix_t;

-- lecture de C : 1 coefficient par cycle (banque + adresse)
signal addr_C  : STD_LOGIC_VECTOR((PAR_M * PAR_P) * AW_C - 1 downto 0);
signal rdata_C : STD_LOGIC_VECTOR((PAR_M * PAR_P) * ACCU_W - 1 downto 0);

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

--memory matrix loader
mem_matrix_loader : entity work.matrix_loader
port map(
    clk             => clk,
    rst             => rst,
  
    start           => start,
    compute_done    => compute_done,
    
    S_AXIS_A_TVALID => S_AXIS_A_TVALID,
    S_AXIS_A_TREADY => S_AXIS_A_TREADY,
    S_AXIS_A_TDATA  => S_AXIS_A_TDATA,
    S_AXIS_A_TLAST  => S_AXIS_A_TLAST,
  
    S_AXIS_B_TVALID => S_AXIS_B_TVALID,
    S_AXIS_B_TREADY => S_AXIS_B_TREADY,
    S_AXIS_B_TDATA  => S_AXIS_B_TDATA,
    S_AXIS_B_TLAST  => S_AXIS_B_TLAST,
    
    we_A            => we_A,
    wbank_A         => wbank_A,
    waddr_A         => waddr_A,
    wdata_A         => wdata_A,
    
    we_B            => we_B,
    wbank_B         => wbank_B,
    waddr_B         => waddr_B,
    wdata_B         => wdata_B);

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

--result matrix_multiplier
result_matrix_memory : entity work.result_matrix_mem
port map(
    clk             => clk,
    rst             => rst,
    
    start_transfert => start_transfert,
    
    valid_result    => valid_result,
    coeff_C         => coeff_C,
    
    addr_C          => addr_C,
    rdata_C         => rdata_C);
   
--memory matrix sender
memory_matrix_sender : entity work.mem_matrix_sender
port map(
    clk             => clk,
    rst             => rst,
    
    start_transfert => start_transfert,
    compute_done    => compute_done,
    
    S_AXIS_C_TVALID => S_AXIS_C_TVALID,
    S_AXIS_C_TREADY => S_AXIS_C_TREADY,
    S_AXIS_C_TDATA  => S_AXIS_C_TDATA,
    S_AXIS_C_TLAST  => S_AXIS_C_TLAST,
    
    addr_C          => addr_C,
    rdata_C         => rdata_C);

end Behavioral;
