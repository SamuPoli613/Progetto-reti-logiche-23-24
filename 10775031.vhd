library IEEE;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity project_reti_logiche is
    Port ( i_clk : in STD_LOGIC;
           i_rst : in STD_LOGIC;
           i_start : in STD_LOGIC;
           i_add : in STD_LOGIC_VECTOR(15 downto 0);
           i_k : in STD_LOGIC_VECTOR(9 downto 0);
           o_done : out STD_LOGIC;
           o_mem_addr : out STD_LOGIC_VECTOR(15 downto 0);
           i_mem_data : in STD_LOGIC_VECTOR(7 downto 0);
           o_mem_data : out STD_LOGIC_VECTOR(7 downto 0);
           o_mem_we : out STD_LOGIC;
           o_mem_en : out STD_LOGIC);
end project_reti_logiche;

architecture Behavioral of project_reti_logiche is

TYPE state_type is (idle,ready,ask_value,wait_value,rcv_value,set_value,done);
SIGNAL curr_state: state_type := idle;
SIGNAL curr_add: STD_LOGIC_VECTOR(15 downto 0); 
SIGNAL curr_data : STD_LOGIC_VECTOR(7 downto 0);
SIGNAL prev_data : STD_LOGIC_VECTOR(7 downto 0);
SIGNAL C: INTEGER range 0 to 31;
SIGNAL flag: BOOLEAN;
SIGNAL start_flag: BOOLEAN := false;

begin

    process(i_clk, i_rst, i_start)

    begin
        --REIMPOSTO TUTTI I VALORI IN CASO DI RESET        
        if(i_rst = '1') then
            curr_state <= ready;
            o_done <= '0';
            o_mem_we <= '0';
            o_mem_en <= '0';
            curr_add <= "0000000000000000";
            curr_data <= "00000000";
            prev_data <= "00000000";
            flag <= true;
            C <= 31;
            start_flag <= false;

        --AGGIORNO LO STATO SUL FRONTE DI SALITA        
        elsif(rising_edge(i_clk)) then                   
            CASE curr_state is
            WHEN idle => --IDLE E' UNO STATO INIZIALE UNDEFINED
        
            WHEN ready =>
                o_done<= '0';
                if(i_start = '0' and start_flag = false) then
                    start_flag <= true;
                end if;
                --SE START=1 INIZIO A LEGGERE I VALORI IN MEMORIA
                if(i_start = '1' and start_flag ) then
                    curr_add<= i_add;
                    curr_state <= ask_value;
                end if;
            --STATO DI LETTURA
            WHEN ask_value =>
                o_mem_we <= '0';
                --CONTROLLO SE L'INDIRIZZO E' VALIDO (UTILIZZO DI SHIFT LOGICO A SINISTRA PER LA MOLTIPLICAZIONE PER 2)
                if(to_integer(unsigned(curr_add)) < to_integer(unsigned(i_add)) + to_integer(unsigned(i_k & '0'))) then
                    --CONTROLLO SE L'OFFSET E' PARI, SE LO E' LEGGO LA MEMORIA
                    if(curr_add(0) = i_add(0)) then
                        o_mem_en <= '1';
                        o_mem_addr <= curr_add;
                        curr_state <= wait_value;
                    else
                    --SE LEGGO DA UN OFFSET DISPARI DEVO SEMPRE SCRIVERE, NON HA SENSO FARE WAIT
                        curr_state <= rcv_value;
                    end if;
                else --INDIRIZZO OLTRE ADD+2K ==> FINE 
                    o_done <= '1';
                    o_mem_en <= '0';
                    o_mem_we <= '0';
                    curr_state <= done;
                end if;        
        
            --STATO DI ATTESA 
            WHEN wait_value =>
                curr_state <= rcv_value;
        
            --STATO DI RICEZIONE DEL VALORE
            WHEN rcv_value =>
                o_mem_en <= '0';     
                if (curr_add(0) = i_add(0)) then
                    if(i_mem_data = "00000000") then
                    --EDGE CASE (IL PRIMO VALORE è UNO 0)
                        if(flag = true) then -- POSSO AUMENTARE L'INDIRIZZO DI 2 PERCHè NON HO BISOGNO DI SCRIVERE NULLA
                            C <= 0;
                            curr_add <= STD_LOGIC_VECTOR(unsigned(curr_add) + 2);
                            curr_state <= ask_value;
                        else 
                            if(C > 0) then 
                                C <= C - 1;
                            end if;
                            curr_data <= prev_data; 
                            curr_state <= set_value;
                        end if;
                    else --LEGGO UN VALORE DIVERSO DA 0
                        C <= 31;
                        prev_data <= i_mem_data;
                        curr_data <= i_mem_data; 
                        flag <= false;
                        curr_state <= ask_value;
                        curr_add <= STD_LOGIC_VECTOR(unsigned(curr_add) + 1);
                    end if;
                else
                    curr_data <= STD_LOGIC_VECTOR(to_unsigned(C,8));
                    curr_state <= set_value;
                end if;
         
        
            --STATO CHE AGGIORNA I VALORI IN MEMORIA 
            WHEN set_value =>
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_mem_addr <= curr_add;
                o_mem_data <= curr_data;
                curr_add <= STD_LOGIC_VECTOR(unsigned(curr_add) + 1);
                curr_state <= ask_value;
            
            --STATO CHE ASPETTA UN CICLO DI CLOCK PER POI CAMBIARE STATO
            WHEN done =>
                curr_state <= ready;
            end case;
        end if;
    
    end process;
end Behavioral;