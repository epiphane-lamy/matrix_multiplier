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

component toplevel is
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
end component toplevel;


signal clk            : STD_LOGIC := '0';
signal rst            : STD_LOGIC := '0';
    
signal start      : STD_LOGIC;   -- pulse 1 cycle : lance le calcul
signal busy       : STD_LOGIC;   -- '1' pendant l'emission des adresses
signal issue_done : STD_LOGIC;   -- pulse : derniere adresse emise

-- ecriture de A : 1 coefficient par cycle (banque + adresse fournies)
signal we_A       : STD_LOGIC;
signal wbank_A    : integer range 0 to PAR_M-1;
signal waddr_A    : UNSIGNED(AW_A-1 downto 0);
signal wdata_A    : STD_LOGIC_VECTOR(DATA_W-1 downto 0);

-- ecriture de B
signal we_B       : STD_LOGIC;
signal wbank_B    : integer range 0 to PAR_P-1;
signal waddr_B    : UNSIGNED(AW_B-1 downto 0);
signal wdata_B    : STD_LOGIC_VECTOR(DATA_W-1 downto 0);


signal valid_result : bus_valid_result_t;
signal coeff_C      : matrix_t;


constant clock_period: time := 10 ns;
signal stop_the_clock: boolean := false;


constant M_TB : positive := M;
constant N_TB : positive := N;
constant P_TB : positive := P;


type int_mat_t is array (natural range <>, natural range <>) of integer;

-- A : 4 x 2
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



begin


UUT: toplevel
port map(
    clk        => clk,
    rst        => rst,
    
    start      => start,
    busy       => busy,
    issue_done => issue_done,
    
    we_A       => we_A,
    wbank_A    => wbank_A,
    waddr_A    => waddr_A,
    wdata_A    => wdata_A,
    
    we_B       => we_B,
    wbank_B    => wbank_B,
    waddr_B    => waddr_B,
    wdata_B    => wdata_B,
    
    valid_result   => valid_result,
    coeff_C        => coeff_C
);


clocking: process
begin
    while not stop_the_clock loop
        clk <= '0', '1' after clock_period / 2;
        wait for clock_period;
    end loop;
    wait;
end process;

-- Processus de stimulus
stimulus: process
begin
    -- Initialisation et Reset
    
    rst     <= '1';
    start   <= '0';
    
    we_A    <= '0';
    wbank_A <= 0;
    waddr_A <= to_unsigned(0, AW_A);
    wdata_A <= (others => '0');
    
    we_B    <= '0';
    wbank_B <= 0;
    waddr_B <= to_unsigned(0, AW_B);
    wdata_B <= (others => '0');
    
    
    wait for 2 * clock_period;
    rst <= '0';
    wait for clock_period;
    
    ------------------------------------------------------------------
    -- Chargement de A : A[r][k] -> banque (r mod PAR_M),
    --                              adresse (r / PAR_M)*N + k
    ------------------------------------------------------------------
    for r in 0 to M_TB-1 loop
        for k in 0 to N_TB-1 loop
            we_A    <= '1';
            wbank_A <= r mod PAR_M;
            waddr_A <= to_unsigned((r / PAR_M) * N_TB + k, AW_A);
            wdata_A <= STD_LOGIC_VECTOR(to_signed(A_MAT(r, k), DATA_W));
            wait for clock_period;
        end loop;
    end loop;
    we_A <= '0';
 
    ------------------------------------------------------------------
    -- Chargement de B : B[k][c] -> banque (c mod PAR_P),
    --                              adresse (c / PAR_P)*N + k
    ------------------------------------------------------------------
    for c in 0 to P_TB-1 loop
        for k in 0 to N_TB-1 loop
            we_B    <= '1';
            wbank_B <= c mod PAR_P;
            waddr_B <= to_unsigned((c / PAR_P) * N_TB + k, AW_B);
            wdata_B <= STD_LOGIC_VECTOR(to_signed(B_MAT(k, c), DATA_W));
            wait for clock_period;
        end loop;
    end loop;
    we_B <= '0';
 
    wait for clock_period;
 
    ------------------------------------------------------------------
    -- Lancement du calcul
    ------------------------------------------------------------------
    start <= '1';
    wait for clock_period;
    start <= '0';
 
    -- 4 tuiles x N=2 cycles + skew + latences : 30 cycles de marge
    wait for 30 * clock_period;
 
    stop_the_clock <= true;
    wait;
end process;

end Behavioral;