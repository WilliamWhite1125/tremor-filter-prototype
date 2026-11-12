library ieee;
use ieee.std_logic_1164.all;

entity tremor_filter is
    generic (
        DATA_WIDTH : positive := 16
    );
    port (
        clk              : in  std_logic;
        reset            : in  std_logic;
        sample_in        : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        sample_valid_in  : in  std_logic;
        sample_out       : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        sample_valid_out : out std_logic
    );
end entity tremor_filter;

architecture rtl of tremor_filter is
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                sample_out       <= (others => '0');
                sample_valid_out <= '0';
            else
                sample_valid_out <= sample_valid_in;
                if sample_valid_in = '1' then
                    -- Replace this pass-through with the tremor-filter algorithm.
                    sample_out <= sample_in;
                end if;
            end if;
        end if;
    end process;
end architecture rtl;
