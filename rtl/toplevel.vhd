----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 11/08/2026 08:30:01 PM
-- Design Name: matrix_multiplier
-- Module Name: toplevel - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
--   Connects the loader, the input memories, the tiling controller, the
--   systolic core, the result memory and the sender. Generics set the matrix
--   sizes, the grid size (PAR_M x PAR_P = number of DSP), the data widths and
--   the memory type of each matrix.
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

entity toplevel is
    Generic (DATA_W_A   : positive := 8;
             DATA_W_B   : positive := 8;
             ACCU_W     : positive := 32;
             M          : positive := 4;
             N          : positive := 2;
             P          : positive := 4;
             PAR_M      : positive := 2;
             PAR_P      : positive := 2;
             USE_BRAM_A : natural  := 0;
             USE_BRAM_B : natural  := 0;
             USE_BRAM_C : natural  := 0);
    Port (
        clk             : in  STD_LOGIC;
        rst             : in  STD_LOGIC;
        
        busy       : out STD_LOGIC;   -- '1' while addresses are being issued
        issue_done : out STD_LOGIC;   -- Pulse indicating that the last address has been issued
        
        -- AXI4-Stream Input A
        S_AXIS_A_TVALID : in  std_logic;
        S_AXIS_A_TREADY : out std_logic;
        S_AXIS_A_TDATA  : in  std_logic_vector(DATA_W_A-1 downto 0);
        S_AXIS_A_TLAST  : in  std_logic;
      
        -- AXI4-Stream Input B
        S_AXIS_B_TVALID : in  std_logic;
        S_AXIS_B_TREADY : out std_logic;
        S_AXIS_B_TDATA  : in  std_logic_vector(DATA_W_B-1 downto 0);
        S_AXIS_B_TLAST  : in  std_logic;
        
        -- AXI4-Stream Output C
        M_AXIS_C_TVALID : out std_logic;
        M_AXIS_C_TREADY : in  std_logic;
        M_AXIS_C_TDATA  : out std_logic_vector(ACCU_W-1 downto 0);
        M_AXIS_C_TLAST  : out std_logic);
end toplevel;

architecture Behavioral of toplevel is

constant NTI     : positive := ceil_div(M, PAR_M);
constant NTJ     : positive := ceil_div(P, PAR_P);

constant DEPTH_A : positive := ((M + PAR_M - 1) / PAR_M) * N;
constant DEPTH_B : positive := ((P + PAR_P - 1) / PAR_P) * N;
constant DEPTH_C : positive := NTI * NTJ;

constant AW_A    : positive := clog2(DEPTH_A);
constant AW_B    : positive := clog2(DEPTH_B);
constant AW_C    : positive := clog2(DEPTH_C);


signal start        : STD_LOGIC;  -- (A/B loaded): One-cycle pulse: starts the computation
signal compute_done : STD_LOGIC;  -- Computation completed -> A/B can be reloaded

-- Write A: one coefficient per cycle (bank and address provided)
signal we_A    : STD_LOGIC;
signal wbank_A : integer range 0 to PAR_M-1;
signal waddr_A : UNSIGNED(AW_A-1 downto 0);
signal wdata_A : STD_LOGIC_VECTOR(DATA_W_A-1 downto 0);

-- Write B: one coefficient per cycle (bank and address provided)
signal we_B    : STD_LOGIC;
signal wbank_B : integer range 0 to PAR_P-1;
signal waddr_B : UNSIGNED(AW_B-1 downto 0);
signal wdata_B : STD_LOGIC_VECTOR(DATA_W_B-1 downto 0);

          
-- To memories (flattened banks: bank i = bits (i+1)*AW-1 downto i*AW)
signal addr_A  : STD_LOGIC_VECTOR(PAR_M*AW_A - 1 downto 0);
signal addr_B  : STD_LOGIC_VECTOR(PAR_P*AW_B - 1 downto 0);

-- To matrix_multiplier (aligned with the read data, 1-cycle latency)
signal valid_A : STD_LOGIC_VECTOR(PAR_M - 1 downto 0);
signal coeff_A : STD_LOGIC_VECTOR(PAR_M*DATA_W_A-1 downto 0);
signal coeff_B : STD_LOGIC_VECTOR(PAR_P*DATA_W_B-1 downto 0);
        
signal start_transfert : STD_LOGIC;

signal valid_result : STD_LOGIC_VECTOR(PAR_M*PAR_P-1 downto 0);
signal coeff_C      : STD_LOGIC_VECTOR(PAR_M*PAR_P*ACCU_W-1 downto 0);

-- Read C matrix
signal addr_C  : STD_LOGIC_VECTOR((PAR_M * PAR_P) * AW_C - 1 downto 0);
signal rdata_C : STD_LOGIC_VECTOR((PAR_M * PAR_P) * ACCU_W - 1 downto 0);

begin

--tiling_controller
tiling_controller : entity work.tiling_ctrl
generic map (AW_A   => AW_A,
             AW_B   => AW_B,
             NTI    => NTI,
             NTJ    => NTJ,
             N      => N,
             PAR_M  => PAR_M,
             PAR_P  => PAR_P)
port map(clk        => clk,
         rst        => rst,
      
         start      => start,
         busy       => busy,
         issue_done => issue_done,
        
         addr_A     => addr_A,
         addr_B     => addr_B,
      
         valid_A    => valid_A);

--memory matrix loader
mem_matrix_loader : entity work.matrix_loader
generic map (DATA_W_A => DATA_W_A,
             DATA_W_B => DATA_W_B,
             AW_A     => AW_A, 
             AW_B     => AW_B,
             N        => N,
             M        => M,
             PAR_M    => PAR_M,
             PAR_P    => PAR_P)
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
generic map (DATA_W_A => DATA_W_A,
             DATA_W_B => DATA_W_B,
             AW_A       => AW_A,
             AW_B       => AW_B,
             PAR_M      => PAR_M,
             PAR_P      => PAR_P,
             USE_BRAM_A => USE_BRAM_A,
             USE_BRAM_B => USE_BRAM_B,
             DEPTH_A    => DEPTH_A,
             DEPTH_B    => DEPTH_B)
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
generic map (DATA_W_A => DATA_W_A,
             DATA_W_B => DATA_W_B,
             ACCU_W => ACCU_W,
             N      => N,
             PAR_M  => PAR_M,
             PAR_P  => PAR_P)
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
generic map (ACCU_W      => ACCU_W,
             PAR_M       => PAR_M,
             PAR_P       => PAR_P,
             AW_C        => AW_C,
             DEPTH_C     => DEPTH_C,
             USE_BRAM_C  => USE_BRAM_C)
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
generic map (ACCU_W      => ACCU_W,
             M           => M,
             P           => P,
             PAR_M       => PAR_M,
             PAR_P       => PAR_P,
             AW_C        => AW_C)
port map(
    clk             => clk,
    rst             => rst,
    
    start_transfert => start_transfert,
    compute_done    => compute_done,
    
    M_AXIS_C_TVALID => M_AXIS_C_TVALID,
    M_AXIS_C_TREADY => M_AXIS_C_TREADY,
    M_AXIS_C_TDATA  => M_AXIS_C_TDATA,
    M_AXIS_C_TLAST  => M_AXIS_C_TLAST,
    
    addr_C          => addr_C,
    rdata_C         => rdata_C);

end Behavioral;
