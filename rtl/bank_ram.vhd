----------------------------------------------------------------------------------
-- Module Names: bank_ram, matrix_mem
-- Description:
--   bank_ram   : une banque = petite RAM, 1 port d'ecriture, 1 port de lecture
--                synchrone (latence 1 cycle). Le type de ressource est choisi
--                par le generic STYLE ("block", "distributed", "registers", "auto").
--
--   matrix_mem : PAR_M banques pour A + PAR_P banques pour B.
--                Les ports de lecture sont directement compatibles avec
--                tiling_ctrl (vecteurs aplatis, banque i = tranche i).
--
--   Rangement :
--     A[r][k] -> banque (r mod PAR_M), adresse (r / PAR_M)*N + k
--     B[k][c] -> banque (c mod PAR_P), adresse (c / PAR_P)*N + k
--
--   Ordre de compilation : ctrl_pkg (fichier tiling_ctrl.vhd) avant ce fichier.
----------------------------------------------------------------------------------
 
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
 
------------------------------------------------------------------------------
-- Une banque
------------------------------------------------------------------------------
entity bank_ram is
    Generic (
        DATA_W : positive := 8;
        DEPTH  : positive := 4;
        ADDR_W : positive := 2;
        STYLE  : string   := "auto");
    Port (
        clk   : in  STD_LOGIC;
        we    : in  STD_LOGIC;
        waddr : in  UNSIGNED(ADDR_W-1 downto 0);
        wdata : in  STD_LOGIC_VECTOR(DATA_W-1 downto 0);
        raddr : in  UNSIGNED(ADDR_W-1 downto 0);
        rdata : out STD_LOGIC_VECTOR(DATA_W-1 downto 0));
end bank_ram;
 
architecture Behavioral of bank_ram is
 
    type ram_t is array (0 to DEPTH-1) of STD_LOGIC_VECTOR(DATA_W-1 downto 0);
    signal mem : ram_t;-- := (others => (others => '0'));
 
    -- le generic pilote l'attribut : c'est ce qui permet de controler
    -- BRAM / LUTRAM / registres depuis l'exterieur
    attribute ram_style : string;
    attribute ram_style of mem : signal is STYLE;
 
begin
 
    process(clk)
    begin
        if rising_edge(clk) then
            if we = '1' then
                mem(to_integer(waddr)) <= wdata;
            end if;
            -- lecture synchrone : la donnee arrive 1 cycle apres l'adresse
            rdata <= mem(to_integer(raddr));
        end if;
    end process;
 
end Behavioral;
