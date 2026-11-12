library ieee;
use ieee.std_logic_1164.all;

entity tb_tremor_filter is
end entity tb_tremor_filter;

architecture test of tb_tremor_filter is
    constant DATA_WIDTH : positive := 16;
    constant CLOCK_PERIOD : time := 10 ns;

    signal clk              : std_logic := '0';
    signal reset            : std_logic := '1';
    signal sample_in        : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
    signal sample_valid_in  : std_logic := '0';
    signal sample_out       : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal sample_valid_out : std_logic;
begin
    clk <= not clk after CLOCK_PERIOD / 2;

    dut : entity work.tremor_filter
        generic map (
            DATA_WIDTH => DATA_WIDTH
        )
        port map (
            clk              => clk,
            reset            => reset,
            sample_in        => sample_in,
            sample_valid_in  => sample_valid_in,
            sample_out       => sample_out,
            sample_valid_out => sample_valid_out
        );

    stimulus : process
    begin
        wait until rising_edge(clk);
        wait for 1 ns;
        assert sample_out = (sample_out'range => '0')
            report "output should be zero during reset"
            severity failure;
        assert sample_valid_out = '0'
            report "output valid should be low during reset"
            severity failure;

        wait until falling_edge(clk);
        reset <= '0';
        sample_in <= x"1234";
        sample_valid_in <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;
        assert sample_out = x"1234"
            report "valid sample should pass through the starter design"
            severity failure;
        assert sample_valid_out = '1'
            report "output valid should assert for an input sample"
            severity failure;

        wait until falling_edge(clk);
        sample_valid_in <= '0';
        sample_in <= (others => '0');

        wait until rising_edge(clk);
        wait for 1 ns;
        assert sample_out = x"1234"
            report "output sample should hold when input valid is low"
            severity failure;
        assert sample_valid_out = '0'
            report "output valid should deassert when input valid is low"
            severity failure;

        report "tb_tremor_filter: PASS" severity note;
        std.env.stop;
        wait;
    end process;
end architecture test;
