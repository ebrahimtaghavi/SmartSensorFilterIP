------------------------------------------------------------------------------
-- spikeDetection.vhd
--
-- Entity: spikeDetection
-- Description:
--   Real-time spike detection module for 12-bit sensor data.
--   Computes the absolute difference between raw input and moving-average output,
--   compares it to a programmable threshold, and flags spikes.
--   Maintains a total spikes counter and a sliding-window counter.
--   If spikes within the window exceed Spike_Limit, Data_invalid is asserted.
--
-- Ports:
--   clk                 : system clock
--   rst                 : synchronous reset
--   Data_in             : raw 12-bit sensor sample
--   Move_Avg_out        : 12-bit filtered sample from moveAverage
--   Threshold           : threshold for spike detection (12-bit)
--   Window              : sliding-window length (12-bit)
--   Spike_Limit         : maximum allowed spikes per window (12-bit)
--   Total_Spikes        : 16-bit total spike count
--   Data_invalid        : asserted when spikes exceed limit in current window
--   Spike_detection_out : instantaneous spike flag
--
-- Author: ebrahimtaghavi
-- Date:   2026-08-10
-- Version: 1.0
------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity spikeDetection is
    port(
        clk  : in  STD_LOGIC;
        rst  : in  STD_LOGIC;

        Data_in      : in  STD_LOGIC_VECTOR(11 downto 0);
        Move_Avg_out : in  STD_LOGIC_VECTOR(11 downto 0);

        Threshold   : in  STD_LOGIC_VECTOR(11 downto 0);
        Window      : in  STD_LOGIC_VECTOR(11 downto 0);
        Spike_Limit : in  STD_LOGIC_VECTOR(11 downto 0);

        Total_Spikes        : out STD_LOGIC_VECTOR(15 downto 0);
        Data_invalid        : out STD_LOGIC;
        Spike_detection_out : out STD_LOGIC
    );
end spikeDetection;

architecture RTL of spikeDetection is

    signal data_u      : unsigned(11 downto 0);
    signal avg_u       : unsigned(11 downto 0);
    signal threshold_u : unsigned(11 downto 0);
    
    signal diff_u      : unsigned(11 downto 0);

    signal spikes_counter_u    : unsigned(15 downto 0) := (others => '0'); -- total spikes counter
    signal spikes_per_window_u : unsigned(11 downto 0) := (others => '0');
    signal window_counter_u    : unsigned(11 downto 0) := (others => '0');

    signal spike_detected : std_logic := '0';
    
    signal init_counter    : unsigned(7 downto 0) := (others => '0');
begin

    data_u      <= unsigned(Data_in);
    avg_u       <= unsigned(Move_Avg_out);
    threshold_u <= unsigned(Threshold);

    -- diff = |Data_in - Move_Avg_out|
    diff_u <= (data_u - avg_u) when (data_u >= avg_u) else (avg_u - data_u);

    -- spike if diff > Threshold
    spike_detected <= '1' when ((diff_u > threshold_u) and (init_counter >= "00010100")) else '0';

    Spike_detection_out <= spike_detected;
    Total_Spikes        <= std_logic_vector(spikes_counter_u);

    process(clk, rst)
        variable win_u        : unsigned(11 downto 0);
        variable limit_u      : unsigned(11 downto 0);

        variable win_cnt_v    : unsigned(11 downto 0);
        variable spikes_win_v : unsigned(11 downto 0);
        variable total_v      : unsigned(15 downto 0);

        variable invalid_v    : std_logic;
    begin
        if rst = '1' then
            spikes_counter_u    <= (others => '0');
            window_counter_u    <= (others => '0');
            spikes_per_window_u <= (others => '0');
            Data_invalid        <= '0';

        elsif rising_edge(clk) then

            win_u   := unsigned(Window);
            limit_u := unsigned(Spike_Limit);

            -- copy registers into local variables
            win_cnt_v    := window_counter_u;
            spikes_win_v := spikes_per_window_u;
            total_v      := spikes_counter_u;

            -- 1) Total spikes: increment total counter on each detected spike
            if spike_detected = '1' then
                total_v := total_v + 1;
            end if;

            -- 2) Window handling
            if win_u = 0 then
                -- Window = 0 => window disabled, all zero
                win_cnt_v    := (others => '0');
                spikes_win_v := (others => '0');
                invalid_v    := '0';
            else
                -- inside window: count spikes
                if spike_detected = '1' then
                    spikes_win_v := spikes_win_v + 1;
                end if;

                -- decide invalid flag based on spikes per window
                if spikes_win_v > limit_u then
                    invalid_v := '1';  -- too many spikes => data invalid
                else
                    invalid_v := '0';
                end if;

                -- window end management
                if win_cnt_v = (win_u - 1) then
                    win_cnt_v    := (others => '0');
                    spikes_win_v := (others => '0');
                else
                    win_cnt_v := win_cnt_v + 1;
                end if;

                -- initialization counter (used to mask early spikes)
                init_counter <= init_counter + 1;
            end if;

            -- clamp init_counter to maximum value
            if init_counter > "00010100" then
               init_counter <= "00010100";
            end if;

            -- write back updated values into signals
            spikes_counter_u    <= total_v;
            window_counter_u    <= win_cnt_v;
            spikes_per_window_u <= spikes_win_v;
            Data_invalid        <= invalid_v;

        end if;
    end process;

end RTL;
