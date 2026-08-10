library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_spikeDetection is
end tb_spikeDetection;

architecture Behavioral of tb_spikeDetection is

    -- testbench signals
    signal clk_tb  : std_logic := '0';
    signal rst_tb  : std_logic := '0';

    signal Data_in_tb      : STD_LOGIC_VECTOR(11 downto 0) := (others => '0');
    signal Move_Avg_out_tb : STD_LOGIC_VECTOR(11 downto 0) := (others => '0');

    signal Threshold_tb   : STD_LOGIC_VECTOR(11 downto 0) := (others => '0');
    signal Window_tb      : STD_LOGIC_VECTOR(11 downto 0) := (others => '0');
    signal Spike_Limit_tb : STD_LOGIC_VECTOR(11 downto 0) := (others => '0');

    signal Total_Spikes_tb        : STD_LOGIC_VECTOR(15 downto 0);
    signal Data_invalid_tb        : STD_LOGIC;
    signal Spike_detection_out_tb : STD_LOGIC;

begin

    -- DUT instantiation
    UUT: spikeDetection
        port map (
            clk                  => clk_tb,
            rst                  => rst_tb,
            Data_in              => Data_in_tb,
            Move_Avg_out         => Move_Avg_out_tb,
            Threshold            => Threshold_tb,
            Window               => Window_tb,
            Spike_Limit          => Spike_Limit_tb,
            Total_Spikes         => Total_Spikes_tb,
            Data_invalid         => Data_invalid_tb,
            Spike_detection_out  => Spike_detection_out_tb
        );

    --------------------------------------------------------------------
    -- Clock generation: 10 ns period (100 MHz)
    --------------------------------------------------------------------
    clk_process : process
    begin
        while true loop
            clk_tb <= '0';
            wait for 5 ns;
            clk_tb <= '1';
            wait for 5 ns;
        end loop;
    end process;

    --------------------------------------------------------------------
    -- Stimulus process
    --------------------------------------------------------------------
    stim_proc : process
        -- helper function to convert integer to 12-bit SLV
        function to_slv12(x : integer) return STD_LOGIC_VECTOR is
        begin
            return std_logic_vector(to_unsigned(x, 12));
        end function;
    begin

        -- apply reset
        rst_tb <= '1';
        wait for 20 ns;
        rst_tb <= '0';

        ----------------------------------------------------------------
        -- Parameter configuration:
        -- Threshold    = 50
        -- Window       = 16 samples
        -- Spike_Limit  = 3 spikes per window
        ----------------------------------------------------------------
        Threshold_tb   <= to_slv12(50);
        Window_tb      <= to_slv12(16);
        Spike_Limit_tb <= to_slv12(3);

        -- base case: Data_in close to Move_Avg_out (no spikes)
        Move_Avg_out_tb <= to_slv12(100);

        -- 1) several samples without spikes
        for i in 0 to 10 loop
            Data_in_tb <= to_slv12(100);  -- diff = 0
            wait until rising_edge(clk_tb);
        end loop;

        -- 2) one small spike (diff < Threshold => should not count as spike)
        Data_in_tb <= to_slv12(130);  -- diff = 30 < 50
        wait until rising_edge(clk_tb);

        -- several normal samples
        for i in 0 to 5 loop
            Data_in_tb <= to_slv12(100);
            wait until rising_edge(clk_tb);
        end loop;

        -- 3) multiple real spikes (diff > Threshold)
        -- here Spike_detection_out should be '1' and Total_Spikes should increment
        for i in 0 to 4 loop
            Data_in_tb <= to_slv12(200);  -- diff = 100 > 50
            wait until rising_edge(clk_tb);
        end loop;

        -- back to normal
        for i in 0 to 10 loop
            Data_in_tb <= to_slv12(100);
            wait until rising_edge(clk_tb);
        end loop;

        -- 4) too many spikes to exceed Spike_Limit within the same window
        for i in 0 to 8 loop
            Data_in_tb <= to_slv12(220);  -- large diff => spike
            wait until rising_edge(clk_tb);
        end loop;

        -- several normal samples until end of window
        for i in 0 to 20 loop
            Data_in_tb <= to_slv12(100);
            wait until rising_edge(clk_tb);
        end loop;

        -- end simulation
        wait for 100 ns;
        assert false report "tb_spikeDetection finished" severity failure;
    end process;

end Behavioral;
