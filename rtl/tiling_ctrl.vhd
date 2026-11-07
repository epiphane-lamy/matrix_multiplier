----------------------------------------------------------------------------------
-- Module Name: tiling_ctrl
-- Description: Controleur de tiling pour grille systolique PAR_M x PAR_P.
--
--   Organisation memoire attendue (une banque par ligne de A / colonne de B) :
--     banque A(i) : adresse ti*N + k  contient  A[ti*PAR_M + i][k]
--     banque B(j) : adresse tj*N + k  contient  B[k][tj*PAR_P + j]
--
--   Ordre des tuiles : ti (externe) / tj (interne).
--   Pour chaque MAC(i,j), le n-ieme pulse de valid_result correspond a la
--   tuile n = ti*NTJ + tj (utile pour l'ecriture dans la memoire C).
--
--   Latence memoire supposee : 1 cycle (lecture synchrone BRAM/LUTRAM).
--   -> valid_A est donc retarde d'un cycle par rapport a addr_A/addr_B,
--      pour arriver en meme temps que les donnees lues.
--
--   Les tuiles s'enchainent SANS vider la grille : la ligne i de la tuile
--   suivante demarre exactement quand la ligne i de la tuile courante finit.
--   Lignes/colonnes hors matrice (bords) : on lit des donnees quelconques et
--   on IGNORE les resultats correspondants a l'ecriture dans C.
----------------------------------------------------------------------------------

package ctrl_pkg is
    function clog2(n : positive) return positive;
    constant M      : positive := 4;
    constant N      : positive := 2;
    constant P      : positive := 4;
    constant PAR_M  : positive := 2;
    constant PAR_P  : positive := 2;
    constant AW_A   : positive := clog2(((M + PAR_M - 1) / PAR_M) * N);
    constant AW_B   : positive := clog2(((P + PAR_P - 1) / PAR_P) * N);
end package ctrl_pkg;

package body ctrl_pkg is
    function clog2(n : positive) return positive is
        variable r : positive := 1;
        variable v : positive := 2;
    begin
        while v < n loop
            v := v * 2;
            r := r + 1;
        end loop;
        return r;
    end function;
end package body ctrl_pkg;


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.ctrl_pkg.ALL;

entity tiling_ctrl is
    Port (
        clk        : in  STD_LOGIC;
        rst        : in  STD_LOGIC;
        start      : in  STD_LOGIC;   -- pulse 1 cycle : lance le calcul
        busy       : out STD_LOGIC;   -- '1' pendant l'emission des adresses
        issue_done : out STD_LOGIC;   -- pulse : derniere adresse emise

        -- vers memoires (banques aplaties : banque i = bits (i+1)*AW-1 downto i*AW)
        addr_A     : out STD_LOGIC_VECTOR(PAR_M*AW_A - 1 downto 0);
        addr_B     : out STD_LOGIC_VECTOR(PAR_P*AW_B - 1 downto 0);

        -- vers matrix_multiplier (aligne avec les donnees lues, latence 1)
        valid_A    : out STD_LOGIC_VECTOR(PAR_M - 1 downto 0));
end tiling_ctrl;

architecture Behavioral of tiling_ctrl is

    constant NTI : positive := (M + PAR_M - 1) / PAR_M;   -- tuiles en i
    constant NTJ : positive := (P + PAR_P - 1) / PAR_P;   -- tuiles en j

    type state_t is (IDLE, RUN);
    signal state : state_t := IDLE;

    -- compteurs du "flux de reference" (ligne 0 / colonne 0)
    signal k     : integer range 0 to N-1   := 0;
    signal ti    : integer range 0 to NTI-1 := 0;
    signal tj    : integer range 0 to NTJ-1 := 0;
    signal baseA : integer range 0 to NTI*N-1 := 0;  -- = ti*N + k
    signal baseB : integer range 0 to NTJ*N-1 := 0;  -- = tj*N + k

    -- lignes a retard : l'etage i correspond au retard (skew) de i cycles
    type addrA_arr_t is array (0 to PAR_M-1) of integer range 0 to NTI*N-1;
    type addrB_arr_t is array (0 to PAR_P-1) of integer range 0 to NTJ*N-1;
    signal aA : addrA_arr_t := (others => 0);
    signal aB : addrB_arr_t := (others => 0);
    signal vA : STD_LOGIC_VECTOR(PAR_M-1 downto 0) := (others => '0');

begin

    busy <= '1' when state = RUN else '0';

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state      <= IDLE;
                k <= 0; tj <= 0; ti <= 0;
                baseA      <= 0;
                baseB      <= 0;
                vA         <= (others => '0');
                aA         <= (others => 0);
                aB         <= (others => 0);
                issue_done <= '0';
            else
                issue_done <= '0';

                -- decalage : etage s <= etage s-1 (skew d'un cycle par ligne/colonne)
                for s in 1 to PAR_M-1 loop
                    vA(s) <= vA(s-1);
                    aA(s) <= aA(s-1);
                end loop;
                for s in 1 to PAR_P-1 loop
                    aB(s) <= aB(s-1);
                end loop;

                -- etage 0 : par defaut rien n'est emis
                vA(0) <= '0';

                case state is

                    when IDLE =>
                        if start = '1' then
                            state <= RUN;
                            k <= 0; tj <= 0; ti <= 0;
                            baseA <= 0;
                            baseB <= 0;
                        end if;

                    when RUN =>
                        -- emission de la valeur courante
                        vA(0) <= '1';
                        aA(0) <= baseA;
                        aB(0) <= baseB;

                        -- avancement des compteurs
                        if k /= N-1 then
                            -- au milieu d'un produit scalaire
                            k     <= k + 1;
                            baseA <= baseA + 1;
                            baseB <= baseB + 1;
                        else
                            k <= 0;
                            if tj /= NTJ-1 then
                                -- tuile suivante, meme bande de lignes de A :
                                -- on relit les memes lignes de A (retour a ti*N)
                                tj    <= tj + 1;
                                baseA <= baseA - (N-1);
                                baseB <= baseB + 1;          -- = (tj+1)*N
                            else
                                tj    <= 0;
                                baseB <= 0;
                                if ti /= NTI-1 then
                                    ti    <= ti + 1;
                                    baseA <= baseA + 1;      -- = (ti+1)*N
                                else
                                    -- derniere tuile terminee
                                    state      <= IDLE;
                                    baseA      <= 0;
                                    issue_done <= '1';
                                end if;
                            end if;
                        end if;

                end case;
            end if;
        end if;
    end process;

    -- sorties adresses (banque i = etage i de la ligne a retard)
    GEN_ADDR_A : for i in 0 to PAR_M-1 generate
        addr_A((i+1)*AW_A - 1 downto i*AW_A) <= STD_LOGIC_VECTOR(to_unsigned(aA(i), AW_A));
    end generate;

    GEN_ADDR_B : for j in 0 to PAR_P-1 generate
        addr_B((j+1)*AW_B - 1 downto j*AW_B) <= STD_LOGIC_VECTOR(to_unsigned(aB(j), AW_B));
    end generate;

    -- valid vers le coeur : 1 cycle de plus pour s'aligner sur la lecture memoire
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                valid_A <= (others => '0');
            else
                valid_A <= vA;
            end if;
        end if;
    end process;

end Behavioral;