library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity SmartSensorFilterIP is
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
end SmartSensorFilterIP;

architecture RTL of SmartSensorFilterIP is

    --------------------------------------------------------------------
    -- Configuration registers (to be completed with CMD/W_R logic)
    --------------------------------------------------------------------
    signal threshold_reg   : std_logic_vector(11 downto 0) := (others => '0');
    signal window_reg      : std_logic_vector(11 downto 0) := (others => '0');
    signal spike_limit_reg : std_logic_vector(11 downto 0) := (others => '0');
    signal tap_sel_reg     : std_logic_vector(2 downto 0)  := "001";  -- example: N=2

    --------------------------------------------------------------------
    -- Internal signals between moveAverage and spikeDetection
    --------------------------------------------------------------------
    signal move_avg_out_sig : std_logic_vector(11 downto 0);
    signal spike_detect_sig : std_logic;
    signal data_invalid_sig : std_logic;
    signal total_spikes_sig : std_logic_vector(15 downto 0);

    --------------------------------------------------------------------
    -- Internal output registers (never read from entity ports directly)
    --------------------------------------------------------------------
    signal data_out_reg   : std_logic_vector(11 downto 0) := (others => '0');
    signal data_valid_reg : std_logic := '0';
    
    signal data_in_sig : std_logic_vector(11 downto 0) := (others => '0');

begin

    --------------------------------------------------------------------
    -- Connect internal registers to entity outputs
    --------------------------------------------------------------------
    Data_out   <= data_out_reg;
    Data_valid <= data_valid_reg;
    data_in_sig <= Data_in when EN = '1' else (others => '0');
    --------------------------------------------------------------------
    -- Moving average filter block
    --------------------------------------------------------------------
    u_moveAverage : entity work.moveAverage
        port map (
            clk                => CLK,
            Data_in            => data_in_sig,
            rst                => RST,
            spike_detection_in => spike_detect_sig,
            Tap_sel            => tap_sel_reg,
            Move_avg_out       => move_avg_out_sig
        );

    --------------------------------------------------------------------
    -- Spike detection block
    --------------------------------------------------------------------
    u_spikeDetection : entity work.spikeDetection
        port map (
            clk                 => CLK,
            rst                 => RST,
            Data_in             => data_in_sig,
            Move_Avg_out        => move_avg_out_sig,
            Threshold           => threshold_reg,
            Window              => window_reg,
            Spike_Limit         => spike_limit_reg,
            Total_Spikes        => total_spikes_sig,
            Data_invalid        => data_invalid_sig,
            Spike_detection_out => spike_detect_sig
        );

    --------------------------------------------------------------------
    -- Main output logic: ADC_MODE vs CFG_MODE and data validity
    --------------------------------------------------------------------
    process(CLK, RST)
    begin
        if RST = '1' then
            data_out_reg   <= (others => '0');
            data_valid_reg <= '0';
            threshold_reg   <= (others => '0');
            window_reg      <= (others => '0');
            spike_limit_reg <= (others => '0');
            tap_sel_reg     <= "001";

        elsif rising_edge(CLK) then

            if EN = '1' then
                data_out_reg <= move_avg_out_sig;
                if data_invalid_sig = '0' then
                    data_valid_reg <= '1';
                else
                    data_valid_reg <= '0';
                end if;
            elsif (W_R = '1') and (EN = '0') then
                case CMD is
                    when "000" =>
                        threshold_reg <= Data_in;
                        null;
                    when "001" =>
                        -- TODO: write bus data to window_reg
                        window_reg <= Data_in;
                        null;
                    when "010" =>
                        -- TODO: write bus data to spike_limit_reg
                        spike_limit_reg <= Data_in;
                        null;
                    when "011" =>
                        -- TODO: write bus data to tap_sel_reg(2 downto 0)
                        tap_sel_reg(2 downto 0) <= Data_in(2 downto 0);
                        null;
                    when others =>
                        null;
                end case;
            elsif (W_R = '0') and (EN = '0') then
                case CMD is 
                    when "100" =>
                        data_out_reg <= total_spikes_sig(11 downto 0);
                        null;
                    when others =>                      
                        null;
                end case;
            end if;     
        end if;
    end process;
end RTL;
