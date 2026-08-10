library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_SIGNED.ALL;

entity moveAverage is
    Port (  clk                 : in  STD_LOGIC;
            Data_in             : in  STD_LOGIC_VECTOR (11 downto 0);
            rst                 : in  STD_LOGIC;
            spike_detection_in  : in  STD_LOGIC;
            Tap_sel             : in  STD_LOGIC_VECTOR (2 downto 0);
            Move_avg_out        : out STD_LOGIC_VECTOR (11 downto 0)
          );
end moveAverage;

architecture Behavioral of moveAverage is

    type tap is array (1 to 64) of std_logic_vector(17 downto 0);

    signal avg_out    : STD_LOGIC_VECTOR (11 downto 0);
    signal x_n        : STD_LOGIC_VECTOR (11 downto 0) := (others => '0');
    signal tap_avg    : tap := (others => (others => '0'));
    signal shifter_in : STD_LOGIC_VECTOR(17 downto 0);

begin

    process(clk, rst)
        variable i : integer range 1 to 64 := 1;
    begin
        if rst = '1' then
            tap_avg    <= (others => (others => '0'));
            avg_out    <= (others => '0');
            x_n        <= (others => '0');
            shifter_in <= (others => '0');

        elsif rising_edge(clk) then

            -- spike feedback
            if spike_detection_in = '0' then
                x_n <= Data_in;
            else
                x_n <= avg_out;
            end if;

            -- tap accumulation
            tap_avg(1) <= "000000" & x_n;
            for i in 1 to 63 loop
                tap_avg(i+1) <= tap_avg(i) + ("000000" & x_n);
            end loop;

            -- tap select + shifting
            case Tap_sel is
                when "001" =>
                    shifter_in <= tap_avg(2);
                    avg_out    <= shifter_in(12 downto 1);

                when "010" =>
                    shifter_in <= tap_avg(4);
                    avg_out    <= shifter_in(13 downto 2);

                when "011" =>
                    shifter_in <= tap_avg(8);
                    avg_out    <= shifter_in(14 downto 3);

                when "100" =>
                    shifter_in <= tap_avg(16);
                    avg_out    <= shifter_in(15 downto 4);

                when "101" =>
                    shifter_in <= tap_avg(32);
                    avg_out    <= shifter_in(16 downto 5);

                when "110" =>
                    shifter_in <= tap_avg(64) + ("000000" & x_n);
                    avg_out    <= shifter_in(17 downto 6);

                when others =>
                    shifter_in <= (others => '0');
                    avg_out    <= (others => '0');
            end case;

        end if;
    end process;

    Move_avg_out <= avg_out;

end Behavioral;
