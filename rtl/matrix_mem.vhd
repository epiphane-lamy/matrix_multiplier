------------------------------------------------------------------------------
-- Memoire complete A + B
------------------------------------------------------------------------------

package matrix_mem_pkg is
        function clog2(n : positive) return positive;
        constant DATA_W  : positive := 8;
        constant M       : positive := 4;
        constant N       : positive := 2;
        constant P       : positive := 4;
        constant PAR_M   : positive := 2;
        constant PAR_P   : positive := 2;
        constant STYLE_A : string   := "distributed";
        constant STYLE_B : string   := "distributed";
        constant DEPTH_A : positive := ((M + PAR_M - 1) / PAR_M) * N;
        constant DEPTH_B : positive := ((P + PAR_P - 1) / PAR_P) * N;
        constant AW_A    : positive := clog2(((M + PAR_M - 1) / PAR_M) * N);
        constant AW_B    : positive := clog2(((P + PAR_P - 1) / PAR_P) * N);
end package matrix_mem_pkg;


package body matrix_mem_pkg is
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
end package body matrix_mem_pkg;



library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.matrix_mem_pkg.ALL;
 
entity matrix_mem is
    Port (
        clk     : in  STD_LOGIC;
 
        -- ecriture de A : 1 coefficient par cycle (banque + adresse fournies)
        we_A    : in  STD_LOGIC;
        wbank_A : in  integer range 0 to PAR_M-1;
        waddr_A : in  UNSIGNED(AW_A-1 downto 0);
        wdata_A : in  STD_LOGIC_VECTOR(DATA_W-1 downto 0);
 
        -- ecriture de B
        we_B    : in  STD_LOGIC;
        wbank_B : in  integer range 0 to PAR_P-1;
        waddr_B : in  UNSIGNED(AW_B-1 downto 0);
        wdata_B : in  STD_LOGIC_VECTOR(DATA_W-1 downto 0);
 
        -- lecture : adresses venant de tiling_ctrl (vecteurs aplatis)
        addr_A  : in  STD_LOGIC_VECTOR(PAR_M*AW_A-1 downto 0);
        addr_B  : in  STD_LOGIC_VECTOR(PAR_P*AW_B-1 downto 0);
 
        -- donnees lues (1 cycle apres l'adresse), banque i = tranche i
        rdata_A : out STD_LOGIC_VECTOR(PAR_M*DATA_W-1 downto 0);
        rdata_B : out STD_LOGIC_VECTOR(PAR_P*DATA_W-1 downto 0));
end matrix_mem;
 
architecture Behavioral of matrix_mem is
begin
 
    GEN_BANKS_A : for i in 0 to PAR_M-1 generate
        signal we_i : STD_LOGIC;
    begin
        -- l'ecriture n'active que la banque designee
        we_i <= we_A when wbank_A = i else '0';
 
        BANK_A : entity work.bank_ram
            generic map (DATA_W => DATA_W, DEPTH => DEPTH_A,
                         ADDR_W => AW_A,   STYLE => STYLE_A)
            port map (
                clk   => clk,
                we    => we_i,
                waddr => waddr_A,
                wdata => wdata_A,
                raddr => UNSIGNED(addr_A((i+1)*AW_A-1 downto i*AW_A)),
                rdata => rdata_A((i+1)*DATA_W-1 downto i*DATA_W));
    end generate;
 
    GEN_BANKS_B : for j in 0 to PAR_P-1 generate
        signal we_j : STD_LOGIC;
    begin
        we_j <= we_B when wbank_B = j else '0';
 
        BANK_B : entity work.bank_ram
            generic map (DATA_W => DATA_W, DEPTH => DEPTH_B,
                         ADDR_W => AW_B,   STYLE => STYLE_B)
            port map (
                clk   => clk,
                we    => we_j,
                waddr => waddr_B,
                wdata => wdata_B,
                raddr => UNSIGNED(addr_B((j+1)*AW_B-1 downto j*AW_B)),
                rdata => rdata_B((j+1)*DATA_W-1 downto j*DATA_W));
    end generate;
 
end Behavioral;
