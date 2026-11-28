----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/09/2026 09:20:01 PM
-- Design Name: 
-- Module Name: mem_matrix_sender - Behavioral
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

entity mem_matrix_sender is
    Generic (ACCU_W  : positive;
             M     : positive;
             P     : positive;
             PAR_M : positive;
             PAR_P : positive;
             AW_C  : positive);
    Port (clk             : in  STD_LOGIC;
          rst             : in  STD_LOGIC;
 
          start_transfert : in  STD_LOGIC;  -- C complete -> transfert lance
          compute_done    : out STD_LOGIC;  -- impulsion : C transmise en entier
 
          -- AXI4-Stream Output C
          M_AXIS_C_TVALID : out std_logic;
          M_AXIS_C_TREADY : in  std_logic;
          M_AXIS_C_TDATA  : out std_logic_vector(ACCU_W-1 downto 0);
          M_AXIS_C_TLAST  : out std_logic;
 
          -- lecture de C (une adresse par banque, vecteurs aplatis)
          addr_C          : out STD_LOGIC_VECTOR((PAR_M * PAR_P) * AW_C - 1 downto 0);
          rdata_C         : in  STD_LOGIC_VECTOR((PAR_M * PAR_P) * ACCU_W - 1 downto 0));
end mem_matrix_sender;
 
architecture Behavioral of mem_matrix_sender is
 
    -- constantes evaluees a l'elaboration (pas de materiel)
    constant NTI_L   : positive := (M + PAR_M - 1) / PAR_M;
    constant NTJ_L   : positive := (P + PAR_P - 1) / PAR_P;
    constant LAST_JC : natural  := (P - 1) mod PAR_P;   -- dernier jc de la derniere tuile en colonne
    constant LAST_IR : natural  := (M - 1) mod PAR_M;   -- dernier ir de la derniere bande
 
    -- compteurs courants
    signal jc       : integer range 0 to PAR_P-1 := 0;
    signal tc       : integer range 0 to NTJ_L-1 := 0;
    signal ir       : integer range 0 to PAR_M-1 := 0;
    signal tr       : integer range 0 to NTI_L-1 := 0;
    signal row_base : integer range 0 to NTI_L*NTJ_L-1 := 0;
    signal brow     : integer range 0 to PAR_M*PAR_P-1 := 0;
 
    -- compteurs suivants (combinatoire)
--    signal n_jc       : integer range 0 to PAR_P-1;
--    signal n_tc       : integer range 0 to NTJ_L-1;
--    signal n_ir       : integer range 0 to PAR_M-1;
--    signal n_tr       : integer range 0 to NTI_L-1;
--    signal n_row_base : integer range 0 to NTI_L*NTJ_L-1;
--    signal n_brow     : integer range 0 to PAR_M*PAR_P-1;
    signal n_jc       : integer range 0 to PAR_P;
    signal n_tc       : integer range 0 to NTJ_L;
    signal n_ir       : integer range 0 to PAR_M;
    signal n_tr       : integer range 0 to NTI_L;
    signal n_row_base : integer range 0 to NTI_L*NTJ_L + NTJ_L;
    signal n_brow     : integer range 0 to PAR_M*PAR_P;
 
    signal bank_sel  : integer range 0 to PAR_M*PAR_P-1;
 
    signal c_sent    : STD_LOGIC := '1';   -- '1' : rien a envoyer
    signal tvalid_C  : STD_LOGIC;
    signal tlast_C   : STD_LOGIC;
    signal accept_C  : STD_LOGIC;
    signal col_last  : STD_LOGIC;          -- dernier element de la ligne r
 
begin
 
    tvalid_C <= not c_sent;
    accept_C <= tvalid_C and M_AXIS_C_TREADY;
 
    col_last <= '1' when (tc = NTJ_L-1 and jc = LAST_JC) else '0';
 
    -- dernier coefficient : derniere ligne ET derniere colonne
    tlast_C  <= '1' when (tvalid_C = '1' and col_last = '1' and
                          tr = NTI_L-1 and ir = LAST_IR) else '0';
 
    M_AXIS_C_TVALID <= tvalid_C;
    M_AXIS_C_TLAST  <= tlast_C;
 
    ------------------------------------------------------------------
    -- Etat suivant des compteurs (combinatoire)
    ------------------------------------------------------------------
    process(jc, tc, ir, tr, row_base, brow, accept_C, tlast_C, col_last)
    begin
        n_jc       <= jc;
        n_tc       <= tc;
        n_ir       <= ir;
        n_tr       <= tr;
        n_row_base <= row_base;
        n_brow     <= brow;
 
        if accept_C = '1' then
            if tlast_C = '1' then
                -- fin de matrice : retour a l'origine
                n_jc <= 0;  n_tc <= 0;  n_ir <= 0;
                n_tr <= 0;  n_row_base <= 0;  n_brow <= 0;
 
            elsif col_last = '1' then
                -- fin de ligne : on passe a la ligne suivante
                n_jc <= 0;
                n_tc <= 0;
                if ir = PAR_M-1 then
                    -- fin de bande : bande suivante
                    n_ir       <= 0;
                    n_brow     <= 0;
                    n_tr       <= tr + 1;
                    n_row_base <= row_base + NTJ_L;
                else
                    n_ir   <= ir + 1;
                    n_brow <= brow + PAR_P;
                end if;
 
            elsif jc = PAR_P-1 then
                -- fin de tuile en colonne : tuile suivante
                n_jc <= 0;
                n_tc <= tc + 1;
 
            else
                n_jc <= jc + 1;
            end if;
        end if;
    end process;
 
    ------------------------------------------------------------------
    -- Registres
    ------------------------------------------------------------------
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                jc <= 0;  tc <= 0;  ir <= 0;
                tr <= 0;  row_base <= 0;  brow <= 0;
                c_sent <= '1';
            else
                jc       <= n_jc;
                tc       <= n_tc;
                ir       <= n_ir;
                tr       <= n_tr;
                row_base <= n_row_base;
                brow     <= n_brow;
 
                -- c_sent sert de verrou : une impulsion start_transfert
                -- n'est jamais perdue meme si tready = 0 a cet instant
                if start_transfert = '1' then
                    c_sent <= '0';
                elsif accept_C = '1' and tlast_C = '1' then
                    c_sent <= '1';
                end if;
            end if;
        end if;
    end process;
 
    ------------------------------------------------------------------
    -- Adresse (compteurs SUIVANTS) : meme adresse pour toutes les banques
    ------------------------------------------------------------------
    GEN_ADDR_C : for b in 0 to PAR_M*PAR_P-1 generate
        addr_C((b+1)*AW_C-1 downto b*AW_C) <=
            STD_LOGIC_VECTOR(to_unsigned(n_row_base + n_tc, AW_C));
    end generate;
 
    ------------------------------------------------------------------
    -- Donnee (compteurs COURANTS) : selection de la banque
    ------------------------------------------------------------------
    bank_sel       <= brow + jc;
    M_AXIS_C_TDATA <= rdata_C((bank_sel+1)*ACCU_W-1 downto bank_sel*ACCU_W);
 
    compute_done   <= accept_C and tlast_C;
 
end Behavioral;
 
