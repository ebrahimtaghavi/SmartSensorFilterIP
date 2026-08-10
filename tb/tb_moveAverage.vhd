library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_SIGNED.ALL;

entity tb_moveAverage is
end tb_moveAverage;

architecture Behavioral of tb_moveAverage is

    -- component under test
    component moveAverage
        Port (  clk                 : in  STD_LOGIC;
                Data_in             : in  STD_LOGIC_VECTOR (11 downto 0);
                rst                 : in  STD_LOGIC;
                spike_detection_in  : in  STD_LOGIC;
                Tap_sel             : in  STD_LOGIC_VECTOR (2 downto 0);
                Move_avg_out        : out STD_LOGIC_VECTOR (11 downto 0)
              );
    end component;

    -- testbench signals
    signal clk_tb                : STD_LOGIC := '0';
    signal rst_tb                : STD_LOGIC := '0';
    signal Data_in_tb            : STD_LOGIC_VECTOR (11 downto 0) := (others => '0');
    signal spike_detection_in_tb : STD_LOGIC := '0';
    signal Tap_sel_tb            : STD_LOGIC_VECTOR (2 downto 0) := "001";
    signal Move_avg_out_tb       : STD_LOGIC_VECTOR (11 downto 0);

    -- simple sample counter
    signal sample_cnt            : integer := 0;

begin

    -- DUT instantiation
    UUT: moveAverage
        port map (
            clk                 => clk_tb,
            Data_in             => Data_in_tb,
            rst                 => rst_tb,
            spike_detection_in  => spike_detection_in_tb,
            Tap_sel             => Tap_sel_tb,
            Move_avg_out        => Move_avg_out_tb
        );

    --------------------------------------------------------------------
    -- Clock generation: 10 ns period (100 MHz)
    --------------------------------------------------------------------
    clk_process : process
    begin
        clk_tb <= '0';
        wait for 5 ns;
        clk_tb <= '1';
        wait for 5 ns;
    end process;

    --------------------------------------------------------------------
    -- Stimulus process
    --------------------------------------------------------------------
    stim_proc : process
    begin

        -- initial reset
        rst_tb <= '1';
        wait for 20 ns;
        rst_tb <= '0';

        ----------------------------------------------------------------
        -- 1) Ramp input without spikes
        ----------------------------------------------------------------
        Tap_sel_tb <= "001";  -- N = 2
        spike_detection_in_tb <= '0';

        for i in 0 to 31 loop
            sample_cnt <= i;
            Data_in_tb <= conv_std_logic_vector(i * 10, 12);  -- values 0, 10, 20, ...
            wait until rising_edge(clk_tb);
        end loop;

        ----------------------------------------------------------------
        -- 2) Change Tap_sel to a larger window
        ----------------------------------------------------------------
        Tap_sel_tb <= "011";  -- N = 8

        for i in 32 to 63 loop
            sample_cnt <= i;
            Data_in_tb <= conv_std_logic_vector(i * 8, 12);
            wait until rising_edge(clk_tb);
        end loop;

        ----------------------------------------------------------------
        -- 3) Inject a few spikes
        ----------------------------------------------------------------
        Tap_sel_tb <= "100";  -- N = 16

        -- several normal samples
        for i in 64 to 70 loop
            sample_cnt <= i;
            Data_in_tb <= conv_std_logic_vector(500, 12);
            wait until rising_edge(clk_tb);
        end loop;

        -- one large spike
        sample_cnt <= 71;
        Data_in_tb <= conv_std_logic_vector(3000, 12);
        spike_detection_in_tb <= '1';   -- i.e., indicating the system detected a spike
        wait until rising_edge(clk_tb);

        -- after the spike, return to normal operation
        spike_detection_in_tb <= '0';
        for i in 72 to 80 loop
            sample_cnt <= i;
            Data_in_tb <= conv_std_logic_vector(520, 12);
            wait until rising_edge(clk_tb);
        end loop;

        ----------------------------------------------------------------
        -- end of simulation
        ----------------------------------------------------------------
        wait for 100 ns;
        assert false report "Simulation finished" severity failure;

    end process;

end Behavioral;
