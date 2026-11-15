library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_tremor_filter is
end entity tb_tremor_filter;

architecture test of tb_tremor_filter is
    constant DATA_WIDTH : positive := 16;
    constant HISTORY_LEN : positive := 100;
    constant CLOCK_PERIOD : time := 100 us;
    constant SAMPLE_PERIOD_CLOCKS : positive := 100;

    signal clk              : std_logic := '0';
    signal reset            : std_logic := '1';
    signal sample_in        : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
    signal sample_valid_in  : std_logic := '0';
    signal sample_out       : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal sample_valid_out : std_logic;
    signal error_out        : std_logic;
begin
    clk <= not clk after CLOCK_PERIOD / 2;

    dut : entity work.tremor_filter
        generic map (
            DATA_WIDTH => DATA_WIDTH,
            HISTORY_LEN => HISTORY_LEN
        )
        port map (
            clk              => clk,
            reset            => reset,
            sample_in        => sample_in,
            sample_valid_in  => sample_valid_in,
            sample_out       => sample_out,
            sample_valid_out => sample_valid_out,
            error_out        => error_out
        );

    stimulus : process
        file input_file : text open read_mode is
            "sampleInputs\001_DrinkGlas_RightWrist_Accelerometer_X_int16.txt";
        variable input_line  : line;
        variable input_value : integer;
        variable previous_value : integer := 0;
        variable sample_count : natural := 0;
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
        while not endfile(input_file) loop
            readline(input_file, input_line);
            read(input_line, input_value);
            sample_in <= std_logic_vector(to_signed(input_value, DATA_WIDTH));
            sample_valid_in <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;
            sample_count := sample_count + 1;
            assert error_out = '0'
                report "converted sample should not saturate the RTL input"
                severity failure;
            sample_valid_in <= '0';

            if sample_count <= HISTORY_LEN then
                assert sample_valid_out = '0'
                    report "output should remain invalid during history warm-up"
                    severity failure;
            else
                assert sample_valid_out = '1'
                    report "output should become valid after history warm-up"
                    severity failure;
                assert sample_out = std_logic_vector(to_signed(previous_value, DATA_WIDTH))
                    report "starter design should output the previous input sample"
                    severity failure;
            end if;

            previous_value := input_value;
            for i in 1 to SAMPLE_PERIOD_CLOCKS - 1 loop
                wait until rising_edge(clk);
            end loop;
            wait until falling_edge(clk);
        end loop;

        assert sample_count > HISTORY_LEN
            report "input file must contain more samples than HISTORY_LEN"
            severity failure;

        sample_valid_in <= '0';
        wait until rising_edge(clk);
        wait for 1 ns;
        assert sample_valid_out = '0'
            report "output valid should deassert when input valid is low"
            severity failure;

        report "tb_tremor_filter: PASS" severity note;
        std.env.stop;
        wait;
    end process;
end architecture test;
