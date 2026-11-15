library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tremor_filter is
    generic (
        DATA_WIDTH : positive := 16;
        HISTORY_LEN : positive := 100  -- 100 samples historical window
    );
    port (
        clk              : in  std_logic;
        reset            : in  std_logic;
        sample_in        : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        sample_valid_in  : in  std_logic;
        sample_out       : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        sample_valid_out : out std_logic;
        error_out        : out std_logic -- High if input violates validity bounds
    );
end entity tremor_filter;

--TODO: Replace the simple history_buffer(0) pass-through with a multiplier-accumulator (MAC) loop that multiplies your history_buffer elements by your filter coefficients to generate the smoothed output.

architecture rtl of tremor_filter is

    -- Type definition for historical sample shift register
    type sample_history_t is array (0 to HISTORY_LEN - 1) of signed(DATA_WIDTH - 1 downto 0);
    signal history_buffer : sample_history_t;
    
    signal sample_count   : integer range 0 to HISTORY_LEN := 0;
    signal input_signed   : signed(DATA_WIDTH - 1 downto 0);
    
begin

    input_signed <= signed(sample_in);

    process (clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                history_buffer   <= (others => (others => '0'));
                sample_out       <= (others => '0');
                sample_valid_out <= '0';
                sample_count     <= 0;
                error_out        <= '0';
            else
                sample_valid_out <= '0'; -- Default low unless valid output is ready
                
                if sample_valid_in = '1' then
                    -- Simple Input Validity Check (e.g., checking for rail-to-rail saturation or out-of-bounds)
                    -- Adjust thresholds based on your expected fixed-point coordinate limits
                    --Validity bounds based on max movement speed?
                    if input_signed = x"7FFF" or input_signed = x"8000" then
                        error_out <= '1';
                    else
                        error_out <= '0';
                    end if;

                    -- Shift history buffer (store incoming sample)
                    for i in HISTORY_LEN - 1 downto 1 loop
                        history_buffer(i) <= history_buffer(i - 1);
                    end loop;
                    history_buffer(0) <= input_signed;

                    -- Track sample warm-up count (wait for 100 samples)
                    if sample_count < HISTORY_LEN then
                        sample_count <= sample_count + 1;
                    else
                        -- Once 100 samples are collected, compute filtered output every cycle
                        -- Placeholder: Replace this with your actual FIR/IIR filtering equation
                        -- e.g., accumulating history_buffer elements or applying filter coefficients
                        sample_out <= std_logic_vector(history_buffer(0)); 
                        sample_valid_out <= '1';
                    end if;
                end if;
            end if;
        end if;
    end process;

end architecture rtl;