library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_SmartSensorFilterIP is
end tb_SmartSensorFilterIP;

architecture Behavioral of tb_SmartSensorFilterIP is

    --------------------------------------------------------------------
    -- DUT component declaration
    --------------------------------------------------------------------
    component SmartSensorFilterIP is
        port (
            CLK      : in  std_logic;
            RST      : in  std_logic;

            EN       : in  std_logic;

            Data_in  : in  std_logic_vector(11 downto 0);

            CMD      : in  std_logic_vector(2 downto 0);
            W_R      : in  std_logic;  -- 0: ADC_MODE, 1: CFG_MODE

            Data_out   : out std_logic_vector(11 downto 0);
            Data_valid : out std_logic
        );
    end component;

    --------------------------------------------------------------------
    -- Testbench signals
    --------------------------------------------------------------------
    signal clk_tb       : std_logic := '0';
    signal rst_tb       : std_logic := '0';

    signal en_tb        : std_logic := '0';
    signal data_in_tb   : std_logic_vector(11 downto 0) := (others => '0');
    signal cmd_tb       : std_logic_vector(2 downto 0)  := (others => '0');
    signal wr_tb        : std_logic := '0';

    signal data_out_tb   : std_logic_vector(11 downto 0);
    signal data_valid_tb : std_logic;

    --------------------------------------------------------------------
    -- Helper function: integer to 12-bit vector
    --------------------------------------------------------------------
    function to_slv12(x : integer) return std_logic_vector is
    begin
        return std_logic_vector(to_unsigned(x, 12));
    end function;

begin

    --------------------------------------------------------------------
    -- DUT instantiation
    --------------------------------------------------------------------
    UUT : SmartSensorFilterIP
        port map (
            CLK       => clk_tb,
            RST       => rst_tb,
            EN        => en_tb,
            Data_in   => data_in_tb,
            CMD       => cmd_tb,
            W_R       => wr_tb,
            Data_out  => data_out_tb,
            Data_valid => data_valid_tb
        );

    --------------------------------------------------------------------
    -- Clock generation: 10 ns period
    --------------------------------------------------------------------
    clk_proc : process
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
    begin
        ----------------------------------------------------------------
        -- Global reset
        ----------------------------------------------------------------
        rst_tb <= '1';
        en_tb  <= '0';
        wr_tb  <= '0';
        cmd_tb <= (others => '0');
        data_in_tb <= (others => '0');

        wait for 50 ns;
        rst_tb <= '0';

        ----------------------------------------------------------------
        -- CONFIGURATION MODE: W_R='1', EN='0'
        -- Write threshold_reg, window_reg, spike_limit_reg, tap_sel_reg
        ----------------------------------------------------------------
        wr_tb <= '1';   -- CFG_MODE
        en_tb <= '0';   -- configuration interface active when EN='0'

        -- Write Threshold = 50 (CMD="000")
        cmd_tb      <= "000";
        data_in_tb  <= to_slv12(50);
        wait until rising_edge(clk_tb);

        -- Write Window = 16 (CMD="001")
        cmd_tb      <= "001";
        data_in_tb  <= to_slv12(16);
        wait until rising_edge(clk_tb);

        -- Write Spike_Limit = 3 (CMD="010")
        cmd_tb      <= "010";
        data_in_tb  <= to_slv12(3);
        wait until rising_edge(clk_tb);

        -- Write Tap_sel = "011" (N=8 taps for example) (CMD="011")
        cmd_tb      <= "011";
        -- only bits(2 downto 0) are used inside tap_sel_reg
        data_in_tb  <= "000000000011";  -- LSBs = "011"
        wait until rising_edge(clk_tb);

        -- Finish configuration
        cmd_tb <= (others => '0');
        wr_tb  <= '0';
        wait for 50 ns;

        ----------------------------------------------------------------
        -- ADC MODE: W_R='0', EN='1'
        -- Apply normal data and spikes on Data_in
        ----------------------------------------------------------------
        en_tb <= '1';
        wr_tb <= '0';   -- ADC_MODE

        -- 1) Normal samples around 100 (no spike)
        for i in 0 to 20 loop
            data_in_tb <= to_slv12(100);
            wait until rising_edge(clk_tb);
        end loop;

        -- 2) Small deviation (diff < Threshold => no spike)
        data_in_tb <= to_slv12(120);  -- diff = 20 < 50
        wait until rising_edge(clk_tb);

        for i in 0 to 10 loop
            data_in_tb <= to_slv12(100);
            wait until rising_edge(clk_tb);
        end loop;

        -- 3) Large spikes (diff > Threshold => spike)
        for i in 0 to 6 loop
            data_in_tb <= to_slv12(200);  -- diff = 100 > 50
            wait until rising_edge(clk_tb);
        end loop;

        for i in 0 to 10 loop
            data_in_tb <= to_slv12(100);
            wait until rising_edge(clk_tb);
        end loop;

        -- 4) More spikes to push spike counter over Spike_Limit
        for i in 0 to 10 loop
            data_in_tb <= to_slv12(220);  -- strong spikes
            wait until rising_edge(clk_tb);
        end loop;

        for i in 0 to 20 loop
            data_in_tb <= to_slv12(100);
            wait until rising_edge(clk_tb);
        end loop;

        ----------------------------------------------------------------
        -- End of simulation
        ----------------------------------------------------------------
        wait for 200 ns;
        assert false report "Simulation finished" severity failure;
    end process;

end Behavioral;
