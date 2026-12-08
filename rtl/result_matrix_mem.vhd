----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 11/09/2026 07:30:28 PM
-- Design Name: result_matrix_mem
-- Module Name: result_matrix_mem - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
--   Output memory with one bank per PE. Each result is stored when the PE
--   raises valid_result, at the address given by a per-bank counter (the n-th
--   result of a PE belongs to the n-th tile). All banks are read in parallel.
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


entity result_matrix_mem is
    Generic (ACCU_W     : positive;
             PAR_M      : positive;
             PAR_P      : positive;
             AW_C       : positive;
             DEPTH_C    : positive;
             USE_BRAM_C : natural);
    Port (
        clk             : in  STD_LOGIC;
        rst             : in  STD_LOGIC;
        
        start_transfert : out STD_LOGIC;
        
--        valid_result    : in bus_valid_result_t;
--        coeff_C         : in matrix_t;
        valid_result    : in STD_LOGIC_VECTOR(PAR_M*PAR_P-1 downto 0);
        coeff_C         : in STD_LOGIC_VECTOR(PAR_M*PAR_P*ACCU_W-1 downto 0);
        
        -- lecture de C : 1 coefficient par cycle (banque + adresse)
        addr_C          : in  STD_LOGIC_VECTOR((PAR_M * PAR_P) * AW_C - 1 downto 0);
        rdata_C         : out STD_LOGIC_VECTOR((PAR_M * PAR_P) * ACCU_W - 1 downto 0));
end result_matrix_mem;

architecture Behavioral of result_matrix_mem is


type row_cnt_t is array (0 to PAR_P-1) of integer range 0 to (DEPTH_C - 1);
type matrix_cnt_t is array (0 to PAR_M-1) of row_cnt_t;
signal cnt_addr : matrix_cnt_t;

begin

    GEN_BANKS_C_COL : for i in 0 to PAR_M-1 generate
        GEN_BANKS_C_ROW : for j in 0 to PAR_P-1 generate
        
            signal waddr : unsigned(AW_C-1 downto 0);
            
            begin
            
            waddr <= to_unsigned(cnt_addr(i)(j), AW_C);
            
            process(clk)
            begin
                if rising_edge(clk) then
                    if(rst = '1')then
                        cnt_addr(i)(j) <= 0;
                    else
                        if(valid_result(i*PAR_P + j) = '1')then
                            if (cnt_addr(i)(j) = DEPTH_C - 1) then
                                cnt_addr(i)(j) <= 0;
                            else
                                cnt_addr(i)(j) <= cnt_addr(i)(j) + 1;
                            end if;
                        end if;
                    end if;
                end if;
            end process;

            BANK_C : entity work.bank_ram
                generic map (DATA_W => ACCU_W,
                             DEPTH  => DEPTH_C,
                             ADDR_W => AW_C,
                             STYLE  => mem_style(USE_BRAM_C))
                port map (
                    clk   => clk,
                    we    => valid_result(i*PAR_P + j),
                    waddr => waddr,
                    wdata => coeff_C((i*PAR_P+j+1)*ACCU_W-1 downto (i*PAR_P+j)*ACCU_W),
                    raddr => UNSIGNED(addr_C((i * PAR_P + j + 1)*AW_C-1 downto (i * PAR_P + j)*AW_C)),
                    rdata => rdata_C((i * PAR_P + j + 1)*ACCU_W-1 downto (i * PAR_P + j)*ACCU_W));
        end generate;
    end generate;
    
    -- impulsion d'un cycle, une fois la derniere ecriture effectuee
    process(clk)
    begin
        if rising_edge(clk) then
            if(cnt_addr(PAR_M-1)(PAR_P-1) = DEPTH_C-1)then
                start_transfert <= valid_result((PAR_M-1)*PAR_P + (PAR_P-1));
            else
                start_transfert <= '0';
            end if;
        end if;
    end process;

end Behavioral;
