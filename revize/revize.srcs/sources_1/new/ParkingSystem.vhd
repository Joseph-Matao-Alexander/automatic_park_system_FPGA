library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity ParkingSystem is
    Port ( 
        CLK100MHZ : in STD_LOGIC;
        SW        : in STD_LOGIC_VECTOR (3 downto 0); 
        BTN_C     : in STD_LOGIC;           -- Manuel Giriş Butonu
        BTN_D     : in STD_LOGIC;           -- Çıkış Butonu
        BTN_U     : in STD_LOGIC;           -- Reset
        SENSOR_IN : in STD_LOGIC;           -- Hareket Sensörü
        SEG       : out STD_LOGIC_VECTOR (6 downto 0); 
        AN        : out STD_LOGIC_VECTOR (7 downto 0); 
        LED       : out STD_LOGIC_VECTOR (15 downto 0);
        BUZZER    : out STD_LOGIC
    );
end ParkingSystem;

architecture Behavioral of ParkingSystem is

    COMPONENT ila_0
    PORT (
        clk : IN STD_LOGIC;
        probe0 : IN STD_LOGIC_VECTOR(3 DOWNTO 0);
        probe1 : IN STD_LOGIC_VECTOR(3 DOWNTO 0);
        probe2 : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        probe3 : IN STD_LOGIC_VECTOR(0 DOWNTO 0)
    );
    END COMPONENT;

    constant PASSWORD : std_logic_vector(3 downto 0) := "1010"; 
    constant MAX_CAPACITY : integer := 16; 

    -- === MARIO NOTA FREKANSLARI ===
    constant N_REST : integer := 0;      
    constant N_C3   : integer := 382219; constant N_E3   : integer := 303370; 
    constant N_G3   : integer := 255102; constant N_A3   : integer := 227272; 
    constant N_B3   : integer := 202429; constant N_C4   : integer := 191570; 
    constant N_D4   : integer := 170648; constant N_E4   : integer := 151975; 
    constant N_F4   : integer := 143266; constant N_G4   : integer := 127551; 
    constant N_C5   : integer := 95602;  constant N_E5   : integer := 75872;  
    constant N_G5   : integer := 63775;  

    type note_record is record
        divisor : integer;
        duration_ms : integer;
    end record;
    
    -- Win Melodisi
    type melody_win_t is array (0 to 8) of note_record;
    constant MARIO_WIN : melody_win_t := (
        (N_E5, 100), (N_E5, 100), (N_REST, 50), 
        (N_E5, 100), (N_REST, 50), (N_C5, 100), 
        (N_E5, 150), (N_REST, 50), (N_G5, 300)
    );

    -- Die Melodisi
    type melody_die_t is array (0 to 8) of note_record;
    constant MARIO_DIE : melody_die_t := (
        (N_B3, 100), (N_F4, 100), (N_REST, 50),
        (N_F4, 100), (N_F4, 100), (N_E4, 100),
        (N_D4, 100), (N_C4, 100), (N_E3, 300)
    );

    type state_type is (IDLE, SHOW_TRUE, SHOW_FALSE, SHOW_FULL);
    signal current_state : state_type := IDLE;
    
    signal car_count : integer range 0 to MAX_CAPACITY := 0;
    
    -- ILA Bağlantı Sinyalleri (DÜZELTME İÇİN GEREKLİ)
    signal debug_car_count : std_logic_vector(3 downto 0); 
    signal monitor_signal : std_logic_vector(0 downto 0); -- Yeni eklenen ara sinyal

    -- Müzik Kontrol
    signal note_index : integer := 0;
    signal note_timer : integer := 0;
    signal tone_freq_cnt : integer := 0;
    signal current_divisor : integer := 0;
    signal buzzer_driver : std_logic := '0';

    -- Buton ve Sensör Sinyalleri
    signal btn_enter_prev, btn_exit_prev, sensor_prev : std_logic := '0';
    signal enter_pulse, exit_pulse, sensor_pulse : std_logic := '0';

    -- Ekran
    signal refresh_counter : unsigned(19 downto 0) := (others => '0');
    signal anode_select : std_logic_vector(2 downto 0);
    signal digit_ones : integer range 0 to 9;
    signal digit_tens : integer range 0 to 1;

    -- Segment Tanımları
    constant C_NULL : std_logic_vector(6 downto 0) := "1111111"; 
    constant C_0    : std_logic_vector(6 downto 0) := "1000000";
    constant C_1    : std_logic_vector(6 downto 0) := "1111001";
    constant C_2    : std_logic_vector(6 downto 0) := "0100100";
    constant C_3    : std_logic_vector(6 downto 0) := "0110000";
    constant C_4    : std_logic_vector(6 downto 0) := "0011001";
    constant C_5    : std_logic_vector(6 downto 0) := "0010010";
    constant C_6    : std_logic_vector(6 downto 0) := "0000010";
    constant C_7    : std_logic_vector(6 downto 0) := "1111000";
    constant C_8    : std_logic_vector(6 downto 0) := "0000000";
    constant C_9    : std_logic_vector(6 downto 0) := "0010000"; 
    
    constant L_T : std_logic_vector(6 downto 0) := "0000111"; 
    constant L_R : std_logic_vector(6 downto 0) := "0101111"; 
    constant L_U : std_logic_vector(6 downto 0) := "1000001"; 
    constant L_E : std_logic_vector(6 downto 0) := "0000110"; 
    constant L_F : std_logic_vector(6 downto 0) := "0001110"; 
    constant L_A : std_logic_vector(6 downto 0) := "0001000"; 
    constant L_L : std_logic_vector(6 downto 0) := "1000111"; 
    constant L_S : std_logic_vector(6 downto 0) := "0010010"; 
    constant L_O : std_logic_vector(6 downto 0) := "1000000"; 
    constant L_P : std_logic_vector(6 downto 0) := "0001100"; 
    constant L_N : std_logic_vector(6 downto 0) := "0101011"; 

    function get_seg(num : integer) return std_logic_vector is
    begin
        case num is
            when 0 => return C_0; when 1 => return C_1; when 2 => return C_2;
            when 3 => return C_3; when 4 => return C_4; when 5 => return C_5;
            when 6 => return C_6; when 7 => return C_7; when 8 => return C_8;
            when 9 => return C_9; when others => return C_NULL;
        end case;
    end function;

begin
    -- !!! DÜZELTME BURADA YAPILDI !!!
    -- ILA Debug: Buton veya Sensör hareketini ara sinyale aktarıyoruz
    monitor_signal(0) <= BTN_C or SENSOR_IN;
    debug_car_count <= std_logic_vector(to_unsigned(car_count, 5)(3 downto 0));
    
    ila_inst : ila_0
    PORT MAP (
        clk => CLK100MHZ, 
        probe0 => SW, 
        probe1 => debug_car_count,
        probe2 => monitor_signal, -- Artık doğrudan sinyale bağlı, hata vermez
        probe3(0) => BTN_D 
    );

    -- Basamak Hesaplama
    process(car_count)
    begin
        if car_count >= 10 then digit_tens <= 1; digit_ones <= car_count - 10;
        else digit_tens <= 0; digit_ones <= car_count; end if;
    end process;

    -- LEDler
    process(car_count)
    begin
        LED <= (others => '0');
        for i in 0 to 15 loop
            if i < car_count then LED(i) <= '1'; end if;
        end loop;
    end process;

    -- Buzzer Sürücüsü
    process(CLK100MHZ)
    begin
        if rising_edge(CLK100MHZ) then
            if current_divisor > 0 then
                if tone_freq_cnt < current_divisor then tone_freq_cnt <= tone_freq_cnt + 1;
                else tone_freq_cnt <= 0; buzzer_driver <= not buzzer_driver; end if;
            else buzzer_driver <= '0'; tone_freq_cnt <= 0; end if;
        end if;
    end process;
    BUZZER <= buzzer_driver;

    -- DURUM MAKİNESİ (MANTIK)
    process(CLK100MHZ)
    begin
        if rising_edge(CLK100MHZ) then
            if BTN_U = '1' then
                car_count <= 0; current_state <= IDLE; note_index <= 0; current_divisor <= 0;
            else
                -- Buton Algılama (Enter)
                enter_pulse <= '0';
                if BTN_C = '1' and btn_enter_prev = '0' then enter_pulse <= '1'; end if;
                btn_enter_prev <= BTN_C;

                -- Buton Algılama (Exit)
                exit_pulse <= '0';
                if BTN_D = '1' and btn_exit_prev = '0' then exit_pulse <= '1'; end if;
                btn_exit_prev <= BTN_D;
                
                -- Sensör Algılama
                sensor_pulse <= '0';
                if SENSOR_IN = '1' and sensor_prev = '0' then sensor_pulse <= '1'; end if;
                sensor_prev <= SENSOR_IN;

                case current_state is
                    when IDLE =>
                        current_divisor <= 0;
                        
                        -- Giriş Mantığı: (Manuel + Şifre) VEYA (Sensör)
                        if (enter_pulse = '1' and SW = PASSWORD) or (sensor_pulse = '1') then
                            if car_count < MAX_CAPACITY then
                                car_count <= car_count + 1;
                                current_state <= SHOW_TRUE; 
                                note_index <= 0;
                                note_timer <= MARIO_WIN(0).duration_ms * 100000;
                                current_divisor <= MARIO_WIN(0).divisor;
                            else
                                current_state <= SHOW_FULL; 
                                note_index <= 0;
                                note_timer <= MARIO_DIE(0).duration_ms * 100000;
                                current_divisor <= MARIO_DIE(0).divisor;
                            end if;
                        
                        elsif (enter_pulse = '1' and SW /= PASSWORD) then
                            current_state <= SHOW_FALSE; 
                            note_index <= 0;
                            note_timer <= MARIO_DIE(0).duration_ms * 100000;
                            current_divisor <= MARIO_DIE(0).divisor;
                        end if;
                        
                        if exit_pulse = '1' then
                            if car_count > 0 then car_count <= car_count - 1; end if;
                        end if;

                    when SHOW_TRUE =>
                        if note_timer > 0 then note_timer <= note_timer - 1;
                        else
                            if note_index < 8 then
                                note_index <= note_index + 1;
                                current_divisor <= MARIO_WIN(note_index + 1).divisor;
                                note_timer <= MARIO_WIN(note_index + 1).duration_ms * 100000;
                            else
                                current_state <= IDLE;
                            end if;
                        end if;

                    when SHOW_FALSE =>
                        if note_timer > 0 then note_timer <= note_timer - 1;
                        else
                            if note_index < 8 then
                                note_index <= note_index + 1;
                                current_divisor <= MARIO_DIE(note_index + 1).divisor;
                                note_timer <= MARIO_DIE(note_index + 1).duration_ms * 100000;
                            else
                                current_state <= IDLE;
                            end if;
                        end if;

                    when SHOW_FULL =>
                        if note_timer > 0 then note_timer <= note_timer - 1;
                        else
                            if note_index < 8 then
                                note_index <= note_index + 1;
                                current_divisor <= MARIO_DIE(note_index + 1).divisor;
                                note_timer <= MARIO_DIE(note_index + 1).duration_ms * 100000;
                            else
                                current_state <= IDLE;
                            end if;
                        end if;

                    when others => current_state <= IDLE;
                end case;
            end if;
        end if;
    end process;

    -- Ekran Tarama
    process(CLK100MHZ)
    begin
        if rising_edge(CLK100MHZ) then refresh_counter <= refresh_counter + 1; end if;
    end process;
    anode_select <= std_logic_vector(refresh_counter(19 downto 17));

    process(anode_select, current_state, digit_ones, digit_tens, car_count)
    begin
        AN <= "11111111"; SEG <= "1111111"; 
        case anode_select is
            when "000" => AN <= "11111110"; SEG <= get_seg(digit_ones);
            when "001" => if digit_tens > 0 then AN <= "11111101"; SEG <= get_seg(digit_tens); else AN <= "11111111"; end if;
            when "111" => AN <= "01111111"; if current_state=SHOW_TRUE then SEG<=L_T; elsif current_state=SHOW_FALSE then SEG<=L_F; elsif car_count=MAX_CAPACITY then SEG<=L_F; else SEG<=L_O; end if;
            when "110" => AN <= "10111111"; if current_state=SHOW_TRUE then SEG<=L_R; elsif current_state=SHOW_FALSE then SEG<=L_A; elsif car_count=MAX_CAPACITY then SEG<=L_U; else SEG<=L_P; end if;
            when "101" => AN <= "11011111"; if current_state=SHOW_TRUE then SEG<=L_U; elsif current_state=SHOW_FALSE then SEG<=L_L; elsif car_count=MAX_CAPACITY then SEG<=L_L; else SEG<=L_E; end if;
            when "100" => AN <= "11101111"; if current_state=SHOW_TRUE then SEG<=L_E; elsif current_state=SHOW_FALSE then SEG<=L_S; elsif car_count=MAX_CAPACITY then SEG<=L_L; else SEG<=L_N; end if;
            when others => AN <= "11111111"; SEG <= C_NULL;
        end case;
    end process;

end Behavioral;