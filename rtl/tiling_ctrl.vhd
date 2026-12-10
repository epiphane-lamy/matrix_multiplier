----------------------------------------------------------------------------------
-- Company: ENSEIRB-MATMECA
-- Engineer: Epiphane LAMY
-- 
-- Create Date: 11/07/2026 09:12:26 PM
-- Design Name: tiling_ctrl
-- Module Name: tiling_ctrl - Behavioral
-- Project Name: matrix_multiplier
-- Target Devices: xc7a100ticsg324-1L
-- Tool Versions: 2022.2
-- Description: 
--   Generates read addresses and valid signals for the A and B banks while
--   walking through the tiles of C. A delay line adds the one-cycle skew per
--   row and column. Tiles are chained without flushing the grid.
--   Assumes a 1-cycle memory read latency.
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

entity tiling_ctrl is
    Generic (AW_A  : positive;
             AW_B  : positive;
             NTI   : positive;
             NTJ   : positive;
             N     : positive;
             PAR_M : positive;
             PAR_P : positive);
    Port (
        clk        : in  STD_LOGIC;
        rst        : in  STD_LOGIC;
        start      : in  STD_LOGIC;   -- One-cycle pulse: starts the computation
        busy       : out STD_LOGIC;   -- '1' while addresses are being issued
        issue_done : out STD_LOGIC;   -- Pulse indicating that the last address has been issued


        -- To memories (flattened banks: bank i = bits (i+1)*AW-1 downto i*AW)
        addr_A     : out STD_LOGIC_VECTOR(PAR_M*AW_A - 1 downto 0);
        addr_B     : out STD_LOGIC_VECTOR(PAR_P*AW_B - 1 downto 0);

        -- To matrix_multiplier (aligned with the read data, 1-cycle latency)
        valid_A    : out STD_LOGIC_VECTOR(PAR_M - 1 downto 0));
end tiling_ctrl;

architecture Behavioral of tiling_ctrl is

    type state_t is (IDLE, RUN);
    signal state : state_t := IDLE;

    -- Reference stream counters (row 0 / column 0)
    signal k     : integer range 0 to N-1   := 0;
    signal ti    : integer range 0 to NTI-1 := 0;    -- row index of tile
    signal tj    : integer range 0 to NTJ-1 := 0;    -- column index of tile
    signal baseA : integer range 0 to NTI*N-1 := 0;  -- = ti*N + k
    signal baseB : integer range 0 to NTJ*N-1 := 0;  -- = tj*N + k

    -- Delay lines: stage i corresponds to a delay (skew) of i cycles
    type addrA_arr_t is array (0 to PAR_M-1) of integer range 0 to NTI*N-1;
    type addrB_arr_t is array (0 to PAR_P-1) of integer range 0 to NTJ*N-1;
    signal aA : addrA_arr_t := (others => 0);  --address A
    signal aB : addrB_arr_t := (others => 0);  --address B
    signal vA : STD_LOGIC_VECTOR(PAR_M-1 downto 0) := (others => '0');  --Valid A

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

                -- Shift: stage s <= stage s-1 (one-cycle skew per row/column)
                for s in 1 to PAR_M-1 loop
                    vA(s) <= vA(s-1);
                    aA(s) <= aA(s-1);
                end loop;
                for s in 1 to PAR_P-1 loop
                    aB(s) <= aB(s-1);
                end loop;

                -- Stage 0: no output at the Beginning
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

                        -- counters running
                        if k /= N-1 then
                            -- During MAC computation
                            k     <= k + 1;
                            baseA <= baseA + 1;
                            baseB <= baseB + 1;
                        else
                            k <= 0;
                            if tj /= NTJ-1 then
                                -- Next tile, same A row block:
                                -- Read the same A rows again (reset to ti*N)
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
                                    -- Last tile completed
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

    -- Address outputs (bank i = stage i of the delay line)
    GEN_ADDR_A : for i in 0 to PAR_M-1 generate
        addr_A((i+1)*AW_A - 1 downto i*AW_A) <= STD_LOGIC_VECTOR(to_unsigned(aA(i), AW_A));
    end generate;

    GEN_ADDR_B : for j in 0 to PAR_P-1 generate
        addr_B((j+1)*AW_B - 1 downto j*AW_B) <= STD_LOGIC_VECTOR(to_unsigned(aB(j), AW_B));
    end generate;

    -- Valid signal to the core: one additional cycle to align with the memory read latency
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