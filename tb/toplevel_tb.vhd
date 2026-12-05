----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/08/2026 09:34:21 PM
-- Design Name: 
-- Module Name: toplevel_tb - Behavioral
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

entity toplevel_tb is
--  Port ( );
end toplevel_tb;

architecture Behavioral of toplevel_tb is

constant DATA_W_A   : positive := 8;
constant DATA_W_B   : positive := 9;
constant ACCU_W     : positive := 32;

constant M          : positive := 4;
constant N          : positive := 2;
constant P          : positive := 4;

constant PAR_M      : positive := 1;
constant PAR_P      : positive := 4;

constant USE_BRAM_A : natural := 0;
constant USE_BRAM_B : natural := 0;
constant USE_BRAM_C : natural := 0;
 
    component toplevel is
        Generic (
            DATA_W_A   : positive;
            DATA_W_B   : positive;
            ACCU_W     : positive;
            M          : positive;
            N          : positive;
            P          : positive;
            PAR_M      : positive;
            PAR_P      : positive;
            USE_BRAM_A : natural;
            USE_BRAM_B : natural;
            USE_BRAM_C : natural);
        Port (
            clk        : in  STD_LOGIC;
            rst        : in  STD_LOGIC;
     
            busy       : out STD_LOGIC;
            issue_done : out STD_LOGIC;
     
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
end component toplevel;

signal clk        : STD_LOGIC := '0';
signal rst        : STD_LOGIC := '0';
 
signal busy       : STD_LOGIC;
signal issue_done : STD_LOGIC;
 
signal start_A    : std_logic := '0';
signal start_B    : std_logic := '0';
 
-- AXI4-Stream Input A  (pilote UNIQUEMENT par PROCESS_A)
signal S_AXIS_A_TVALID : std_logic := '0';
signal S_AXIS_A_TREADY : std_logic;
signal S_AXIS_A_TDATA  : std_logic_vector(DATA_W_A-1 downto 0) := (others => '0');
signal S_AXIS_A_TLAST  : std_logic := '0';
 
-- AXI4-Stream Input B  (pilote UNIQUEMENT par PROCESS_B)
signal S_AXIS_B_TVALID : std_logic := '0';
signal S_AXIS_B_TREADY : std_logic;
signal S_AXIS_B_TDATA  : std_logic_vector(DATA_W_B-1 downto 0) := (others => '0');
signal S_AXIS_B_TLAST  : std_logic := '0';
 
-- AXI4-Stream Output C  (TREADY pilote UNIQUEMENT par stimulus)
signal M_AXIS_C_TVALID : std_logic;
signal M_AXIS_C_TREADY : std_logic := '1';
signal M_AXIS_C_TDATA  : std_logic_vector(ACCU_W-1 downto 0);
signal M_AXIS_C_TLAST  : std_logic;
 
constant clock_period : time := 10 ns;
signal stop_the_clock : boolean := false;
 
constant M_TB : positive := M;
constant N_TB : positive := N;
constant P_TB : positive := P;
 
type int_mat_t is array (natural range <>, natural range <>) of integer;
 
-- A : 4 x 2  (a adapter si M ou N changent dans le package)
constant A_MAT : int_mat_t(0 to M_TB-1, 0 to N_TB-1) :=
    ((1, 2),
     (3, 4),
     (5, 6),
     (7, 8));
 
-- B : 2 x 4
constant B_MAT : int_mat_t(0 to N_TB-1, 0 to P_TB-1) :=
    ((1, 2, 3, 4),
     (5, 6, 7, 8));
 
-- Resultat attendu C = A x B : 4 x 4
--   11  14  17  20
--   23  30  37  44
--   35  46  57  68
--   47  62  77  92

-- A : 1 x 4  (a adapter si M ou N changent dans le package)
--constant A_MAT : int_mat_t(0 to M_TB-1, 0 to N_TB-1) :=
--    (0 => (1, 2, 3, 4));
 
---- B : 4 x 4
--constant B_MAT : int_mat_t(0 to N_TB-1, 0 to P_TB-1) :=
--    ((5, 6, 7, 8),
--     (6, 7, 8, 5),
--     (7, 8, 5, 6),
--     (8, 5, 6, 3));
 
-- Resultat attendu C = A x B : 1 x 4
--   70  64  62  48
 
begin

UUT: entity work.toplevel
generic map (DATA_W_A   => DATA_W_A,
             DATA_W_B   => DATA_W_B,
             ACCU_W     => ACCU_W,
             M          => M,
             N          => N,
             P          => P,
             PAR_M      => PAR_M,
             PAR_P      => PAR_P,
             USE_BRAM_A => USE_BRAM_A,
             USE_BRAM_B => USE_BRAM_B,
             USE_BRAM_C => USE_BRAM_C)
port map(
    clk        => clk,
    rst        => rst,
 
    busy       => busy,
    issue_done => issue_done,
 
    S_AXIS_A_TVALID => S_AXIS_A_TVALID,
    S_AXIS_A_TREADY => S_AXIS_A_TREADY,
    S_AXIS_A_TDATA  => S_AXIS_A_TDATA,
    S_AXIS_A_TLAST  => S_AXIS_A_TLAST,
 
    S_AXIS_B_TVALID => S_AXIS_B_TVALID,
    S_AXIS_B_TREADY => S_AXIS_B_TREADY,
    S_AXIS_B_TDATA  => S_AXIS_B_TDATA,
    S_AXIS_B_TLAST  => S_AXIS_B_TLAST,
 
    M_AXIS_C_TVALID => M_AXIS_C_TVALID,
    M_AXIS_C_TREADY => M_AXIS_C_TREADY,
    M_AXIS_C_TDATA  => M_AXIS_C_TDATA,
    M_AXIS_C_TLAST  => M_AXIS_C_TLAST
);
 
clocking: process
begin
    while not stop_the_clock loop
        clk <= '0', '1' after clock_period / 2;
        wait for clock_period;
    end loop;
    wait;
end process;
 
----------------------------------------------------------------------
-- Maitre AXI-Stream pour A : seul process a piloter les signaux A
----------------------------------------------------------------------
PROCESS_A : process
begin
    -- initialisation ICI (et plus dans stimulus)
    S_AXIS_A_TVALID <= '0';
    S_AXIS_A_TDATA  <= (others => '0');
    S_AXIS_A_TLAST  <= '0';
 
    wait until start_A = '1';
 
    for r in 0 to M_TB-1 loop
        for k in 0 to N_TB-1 loop
            S_AXIS_A_TVALID <= '1';
            S_AXIS_A_TDATA  <= STD_LOGIC_VECTOR(to_signed(A_MAT(r, k), DATA_W_A));
 
            if (r = M_TB-1 and k = N_TB-1) then
                S_AXIS_A_TLAST <= '1';
            else
                S_AXIS_A_TLAST <= '0';
            end if;
 
            -- le transfert a lieu quand TVALID=1 ET TREADY=1 a un front montant
            wait until rising_edge(clk) and S_AXIS_A_TREADY = '1';
        end loop;
    end loop;
 
    S_AXIS_A_TVALID <= '0';
    S_AXIS_A_TLAST  <= '0';
 
    wait;
end process;
 
----------------------------------------------------------------------
-- Maitre AXI-Stream pour B : seul process a piloter les signaux B
-- (B envoyee colonne par colonne : B_MAT(k, c) avec k varie le plus vite)
----------------------------------------------------------------------
PROCESS_B : process
begin
    S_AXIS_B_TVALID <= '0';
    S_AXIS_B_TDATA  <= (others => '0');
    S_AXIS_B_TLAST  <= '0';
 
    wait until start_B = '1';
 
    for c in 0 to P_TB-1 loop
        for k in 0 to N_TB-1 loop
            S_AXIS_B_TVALID <= '1';
            S_AXIS_B_TDATA  <= STD_LOGIC_VECTOR(to_signed(B_MAT(k, c), DATA_W_B));
 
            if (c = P_TB-1 and k = N_TB-1) then
                S_AXIS_B_TLAST <= '1';
            else
                S_AXIS_B_TLAST <= '0';
            end if;
 
            wait until rising_edge(clk) and S_AXIS_B_TREADY = '1';
        end loop;
    end loop;
 
    S_AXIS_B_TVALID <= '0';
    S_AXIS_B_TLAST  <= '0';
 
    wait;
end process;
 
----------------------------------------------------------------------
-- Stimulus : reset, declenchement des envois, contre-pression sur C
----------------------------------------------------------------------
stimulus: process
begin
    rst     <= '1';
    start_A <= '0';
    start_B <= '0';
 
    wait for 2 * clock_period;
    rst <= '0';
    wait for clock_period;
 
    -- lance PROCESS_A et PROCESS_B en parallele
    start_A <= '1';
    start_B <= '1';
    wait for clock_period;
    start_A <= '0';
    start_B <= '0';
    
    M_AXIS_C_TREADY <= '1';


    wait until M_AXIS_C_TLAST = '1';
    
    wait for 5 * clock_period;

    stop_the_clock <= true;
    wait;
end process;
 
end Behavioral;
 