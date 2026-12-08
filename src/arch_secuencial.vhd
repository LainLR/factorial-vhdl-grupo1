-- =====================================================================
-- arch_secuencial.vhd  -  Arquitectura 3: SECUENCIAL
-- Un solo multiplicador (W x 4), un acumulador acc y un contador cnt.
--
-- Maquina de estados:
--   IDLE  : espera start.                       (tambien FIN y ERR_S)
--           start y n >  NMAX -> ERR_S (acc <= 0)
--           start y n <= NMAX -> MULT  (acc <= 1, cnt <= n)
--   MULT  : cnt <= 1 -> FIN                     (casos n = 0 y n = 1)
--           cnt  = 2 -> acc <= acc*2, FIN       (ultima multiplicacion)
--           otro     -> acc <= acc*cnt, cnt <= cnt-1
--   FIN   : done = '1'; un nuevo start reinicia el calculo
--   ERR_S : done = '1', err = '1', result = 0
--
-- Latencia (flancos desde que se muestrea start hasta done = '1'):
--   n = 0 o 1 -> 2 ciclos;  n >= 2 -> n ciclos  (peor caso n = 8: 8 ciclos)
-- Nota: los nombres FIN y ERR_S evitan chocar con los puertos done y err
-- (VHDL no distingue mayusculas de minusculas).
--
-- Prueba P2 (use_dsp): ver la linea marcada con "@DSP".
-- Responsable: Jerson
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.factorial_pkg.all;

architecture secuencial of factorial_core is

  constant NMAX : natural := nmax_of(W);

  type state_t is (IDLE, MULT, FIN, ERR_S);
  signal st   : state_t := IDLE;
  signal acc  : unsigned(W - 1 downto 0) := (others => '0');
  signal cnt  : unsigned(3 downto 0)     := (others => '0');
  signal prod : unsigned(W + 3 downto 0);

  attribute use_dsp : string;
  -- attribute use_dsp of prod : signal is "yes";   -- @DSP

begin

  prod <= acc * cnt;                          -- el unico multiplicador

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        st  <= IDLE;
        acc <= (others => '0');
        cnt <= (others => '0');
      else
        case st is
          when IDLE | FIN | ERR_S =>
            if start = '1' then
              if to_integer(n) > NMAX then
                acc <= (others => '0');
                st  <= ERR_S;
              else
                acc <= to_unsigned(1, W);
                cnt <= n;
                st  <= MULT;
              end if;
            end if;

          when MULT =>
            if cnt <= 1 then
              st <= FIN;
            elsif cnt = 2 then
              acc <= resize(prod, W);
              st  <= FIN;
            else
              acc <= resize(prod, W);
              cnt <= cnt - 1;
            end if;
        end case;
      end if;
    end if;
  end process;

  result <= acc;
  err    <= '1' when st = ERR_S else '0';
  done   <= '1' when st = FIN or st = ERR_S else '0';

end architecture;
