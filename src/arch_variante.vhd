-- =====================================================================
-- arch_variante.vhd  -  Arquitectura 4 (VARIANTE PROPIA):
--   FACTORES IMPARES + DESPLAZAMIENTO FINAL, sin bloques DSP
--
-- Idea: cada factor k se separa en su parte impar y su potencia de 2,
--   k = kimp * 2^t(k)   =>   n! = (prod kimp) * 2^(sum t(k))
-- Solo se multiplican las partes impares (acumulador mas angosto) y la
-- potencia de 2 se aplica una sola vez al final con un desplazador.
--   W = 16: 8!  = 315    * 2^7   -> acumulador de  9 bits en vez de 16
--   W = 32: 12! = 467775 * 2^10  -> acumulador de 19 bits en vez de 32
-- Como kimp es impar y de 4 bits (1,3,5,...,15), su bit 0 siempre vale 1:
--   acc * kimp = acc + (acc<<1)*k1 + (acc<<2)*k2 + (acc<<3)*k3
-- es decir, a lo sumo 3 sumas desplazadas y ningun multiplicador.
--
-- Maquina de estados:
--   IDLE/FIN/ERR_S : start y n >  NMAX -> ERR_S
--                    start y n <= NMAX -> MULT (acc <= 1, s <= 0, cnt <= n)
--   MULT  : cnt <= 1 -> SHIFT
--           si no: acc <= acc*kimp(cnt), s <= s + t(cnt), cnt <= cnt-1;
--                  si cnt = 2 pasa a SHIFT
--   SHIFT : res <= acc << s  (desplazador de barril), -> FIN
-- Latencia: n = 0 o 1 -> 3 ciclos;  n >= 2 -> n + 1 ciclos.
-- Responsable: Alain
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.factorial_pkg.all;

architecture variante of factorial_core is

  constant NMAX : natural := nmax_of(W);
  constant WO   : natural := bits_of(odd_part_of_fact(NMAX, W));   -- 9 / 19
  constant VMAX : natural := v2_fact(NMAX);                         -- 7 / 10
  constant WS   : natural := bits_of(to_unsigned(VMAX, 8));         -- 3 / 4

  type state_t is (IDLE, MULT, SHIFT, FIN, ERR_S);
  signal st  : state_t := IDLE;
  signal acc : unsigned(WO - 1 downto 0) := (others => '0');  -- parte impar
  signal s   : unsigned(WS - 1 downto 0) := (others => '0');  -- exponente de 2
  signal cnt : unsigned(3 downto 0)      := (others => '0');
  signal res : unsigned(W - 1 downto 0)  := (others => '0');

  signal kimp  : unsigned(3 downto 0);        -- parte impar de cnt
  signal tk    : unsigned(1 downto 0);        -- ceros a la derecha de cnt
  signal acc_x : unsigned(WO - 1 downto 0);   -- acc * kimp por sumas

  attribute use_dsp : string;
  -- attribute use_dsp of acc_x : signal is "yes";   -- @DSP

begin

  -- Separacion de cnt (2..15) en parte impar y potencia de 2
  process (cnt)
  begin
    if cnt(0) = '1' then
      kimp <= cnt;                         tk <= "00";
    elsif cnt(1) = '1' then
      kimp <= "0" & cnt(3 downto 1);       tk <= "01";
    elsif cnt(2) = '1' then
      kimp <= "00" & cnt(3 downto 2);      tk <= "10";
    else
      kimp <= "000" & cnt(3);              tk <= "11";
    end if;
  end process;

  -- Multiplicacion por un impar de 4 bits con sumas y desplazamientos
  process (acc, kimp)
    variable a, t : unsigned(WO + 3 downto 0);
  begin
    a := resize(acc, WO + 4);
    t := a;                                            -- bit 0 = 1 siempre
    if kimp(1) = '1' then t := t + shift_left(a, 1); end if;
    if kimp(2) = '1' then t := t + shift_left(a, 2); end if;
    if kimp(3) = '1' then t := t + shift_left(a, 3); end if;
    acc_x <= resize(t, WO);
  end process;

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        st  <= IDLE;
        acc <= (others => '0');
        s   <= (others => '0');
        cnt <= (others => '0');
        res <= (others => '0');
      else
        case st is
          when IDLE | FIN | ERR_S =>
            if start = '1' then
              if to_integer(n) > NMAX then
                res <= (others => '0');
                st  <= ERR_S;
              else
                acc <= to_unsigned(1, WO);
                s   <= (others => '0');
                cnt <= n;
                st  <= MULT;
              end if;
            end if;

          when MULT =>
            if cnt <= 1 then
              st <= SHIFT;
            else
              acc <= acc_x;
              s   <= s + tk;
              cnt <= cnt - 1;
              if cnt = 2 then
                st <= SHIFT;
              end if;
            end if;

          when SHIFT =>
            res <= shift_left(resize(acc, W), to_integer(s));
            st  <= FIN;
        end case;
      end if;
    end if;
  end process;

  result <= res;
  err    <= '1' when st = ERR_S else '0';
  done   <= '1' when st = FIN or st = ERR_S else '0';

end architecture;
