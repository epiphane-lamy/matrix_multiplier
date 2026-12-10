----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 11/08/2026 11:02:37 PM
-- Design Name: matrix_loader
-- Module Name: matrix_loader - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
--   AXI-Stream slave for A (row by row) and B (column by column). Counters
--   place each coefficient in the right bank and address. tready drops once a
--   matrix is loaded, tlast ends a frame, and start is raised when both
--   matrices are loaded.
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
use work.matrix_multiplier_pkg.ALL;
use IEEE.NUMERIC_STD.ALL;

entity matrix_loader is
    Generic (DATA_W_A : positive;
             DATA_W_B : positive;
             AW_A     : positive;
             AW_B     : positive;
             N        : positive;
             M        : positive;
             PAR_M    : positive;
             PAR_P    : positive);
    Port (clk            : in  STD_LOGIC;
          rst            : in  STD_LOGIC;
          
          start        : out STD_LOGIC; -- A/B loaded -> computation starts
          compute_done : in  STD_LOGIC; -- Computation completed -> A/B can be reloaded
          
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
          
          
          -- Write A: one coefficient per cycle (bank and address provided)
          we_A    : out  STD_LOGIC;
          wbank_A : out  integer range 0 to PAR_M-1;
          waddr_A : out  UNSIGNED(AW_A-1 downto 0);
          wdata_A : out  STD_LOGIC_VECTOR(DATA_W_A-1 downto 0);

          -- Write B: one coefficient per cycle (bank and address provided)
          we_B    : out  STD_LOGIC;
          wbank_B : out  integer range 0 to PAR_P-1;
          waddr_B : out  UNSIGNED(AW_B-1 downto 0);
          wdata_B : out  STD_LOGIC_VECTOR(DATA_W_B-1 downto 0));
end matrix_loader;


architecture Behavioral of matrix_loader is

-- Matrix A signals
signal accept_A      : STD_LOGIC;
signal tready_A      : STD_LOGIC;
signal a_loaded      : STD_LOGIC;

signal cnt_bank_A    : integer range 0 to (PAR_M - 1):= 0;
signal cnt_row_k     : integer range 0 to (N - 1):= 0;
signal cnt_base_A    : integer range 0 to (N * M):= 0;


-- Matrix B signals
signal accept_B      : STD_LOGIC;
signal tready_B      : STD_LOGIC;
signal b_loaded      : STD_LOGIC;

signal cnt_bank_B    : integer range 0 to (PAR_P - 1):= 0;
signal cnt_col_k     : integer range 0 to (N - 1):= 0;
signal cnt_base_B    : integer range 0 to (N * M):= 0;


signal both_loaded   : STD_LOGIC;
signal both_loaded_d : STD_LOGIC;

begin

-- Process computing the address counter for matrix A coefficients
process(clk)
    begin
        if(clk'event and clk='1')then
            if(rst = '1')then
                a_loaded   <= '0';
                cnt_bank_A <= 0;
                cnt_base_A <= 0;
                cnt_row_k  <= 0;
            else
                if(compute_done = '1')then
                    a_loaded <= '0';
                else
                    if(accept_A = '1' and S_AXIS_A_TLAST = '1')then
                        a_loaded   <= '1';
                        cnt_bank_A <= 0;
                        cnt_base_A <= 0;
                        cnt_row_k  <= 0;
                    else                    
                        if(accept_A = '1')then
                            if(cnt_row_k = N - 1)then
                                cnt_row_k <= 0;
                                if(cnt_bank_A = PAR_M - 1)then
                                    cnt_bank_A <= 0;
                                    cnt_base_A <= cnt_base_A + N;
                                else
                                    cnt_bank_A <= cnt_bank_A + 1;
                                end if;
                            else
                                cnt_row_k <= cnt_row_k + 1;
                            end if;
                        end if;
                    end if;
                end if;
            end if;
        end if;
end process;

accept_A        <= S_AXIS_A_TVALID and tready_A;
tready_A        <= not a_loaded;
S_AXIS_A_TREADY <= tready_A;

we_A    <= accept_A;
wbank_A <= cnt_bank_A;
waddr_A <= to_unsigned(cnt_base_A + cnt_row_k, AW_A);
wdata_A <= S_AXIS_A_TDATA;

-- Process computing the address counter for matrix B coefficients
process(clk)
    begin
        if(clk'event and clk='1')then
            if(rst = '1')then
                b_loaded   <= '0';
                cnt_bank_B <= 0;
                cnt_base_B <= 0;
                cnt_col_k  <= 0;
            else
                if(compute_done = '1')then
                    b_loaded <= '0';
                else
                    if(accept_B = '1' and S_AXIS_B_TLAST = '1')then
                        b_loaded   <= '1';
                        cnt_bank_B <= 0;
                        cnt_base_B <= 0;
                        cnt_col_k  <= 0;
                    else                    
                        if(accept_B = '1')then
                            if(cnt_col_k = N - 1)then
                                cnt_col_k <= 0;
                                if(cnt_bank_B = PAR_P - 1)then
                                    cnt_bank_B <= 0;
                                    cnt_base_B <= cnt_base_B + N;
                                else
                                    cnt_bank_B <= cnt_bank_B + 1;
                                end if;
                            else
                                cnt_col_k <= cnt_col_k + 1;
                            end if;
                        end if;
                    end if;
                end if;
            end if;
        end if;
end process;

accept_B        <= S_AXIS_B_TVALID and tready_B;
tready_B        <= not b_loaded;
S_AXIS_B_TREADY <= tready_B;

we_B    <= accept_B;
wbank_B <= cnt_bank_B;
waddr_B <= to_unsigned(cnt_base_B + cnt_col_k, AW_B);
wdata_B <= S_AXIS_B_TDATA;


process(clk)
    begin
        if(clk'event and clk='1')then
            both_loaded_d <= both_loaded;
        end if;
end process;

both_loaded <= a_loaded and b_loaded;

start <= both_loaded and (not both_loaded_d);




end Behavioral;
