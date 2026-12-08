-- =====================================================================
-- board_utils.vhd  -  Infraestructura de la placa Basys 3
--   sync2      : sincronizador de 2 flip-flops (entradas asincronas)
--   debounce   : antirrebote por contador para pulsadores
--   edge_rise  : detector de flanco de subida (pulso de 1 ciclo)
--   seven_seg  : display de 4 digitos multiplexado (hexadecimal)
-- Responsable: Alain
-- =====================================================================

-- ---------------------------------------------------------------------
-- sync2: reduce la probabilidad de metaestabilidad. Cada bit pasa por
-- dos flip-flops en cascada. ASYNC_REG ayuda a Vivado a colocarlos juntos.
-- ---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity sync2 is
  generic ( N : positive := 1 );
  port (
    clk : in  std_logic;
    d   : in  std_logic_vector(N - 1 downto 0);
    q   : out std_logic_vector(N - 1 downto 0)
  );
end entity;

architecture rtl of sync2 is
  signal s1, s2 : std_logic_vector(N - 1 downto 0) := (others => '0');
  attribute ASYNC_REG : string;
  attribute ASYNC_REG of s1 : signal is "TRUE";
  attribute ASYNC_REG of s2 : signal is "TRUE";
begin
  process (clk)
  begin
    if rising_edge(clk) then
      s1 <= d;
      s2 <= s1;
    end if;
  end process;
  q <= s2;
end architecture;

-- ---------------------------------------------------------------------
-- debounce: la salida solo cambia cuando la entrada (ya sincronizada)
-- se mantiene estable 2^CNT_BITS ciclos.
-- CNT_BITS = 20 -> 1 048 576 ciclos = 10,5 ms a 100 MHz.
-- En simulacion se usa un valor pequeno (p. ej. 3).
-- ---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity debounce is
  generic ( CNT_BITS : positive := 20 );
  port (
    clk : in  std_logic;
    d   : in  std_logic;
    q   : out std_logic
  );
end entity;

architecture rtl of debounce is
  signal cnt   : unsigned(CNT_BITS - 1 downto 0) := (others => '0');
  signal state : std_logic := '0';
begin
  process (clk)
  begin
    if rising_edge(clk) then
      if d = state then
        cnt <= (others => '0');
      else
        cnt <= cnt + 1;
        if cnt = (cnt'range => '1') then
          state <= d;
          cnt   <= (others => '0');
        end if;
      end if;
    end if;
  end process;
  q <= state;
end architecture;

-- ---------------------------------------------------------------------
-- edge_rise: pulso de un ciclo en cada flanco de subida de d.
-- ---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity edge_rise is
  port (
    clk : in  std_logic;
    d   : in  std_logic;
    p   : out std_logic
  );
end entity;

architecture rtl of edge_rise is
  signal d_q : std_logic := '0';
begin
  process (clk)
  begin
    if rising_edge(clk) then
      d_q <= d;
    end if;
  end process;
  p <= d and not d_q;
end architecture;

-- ---------------------------------------------------------------------
-- seven_seg: muestra value (16 bits) en hexadecimal en los 4 digitos.
-- Segmentos, punto decimal y anodos son ACTIVOS EN BAJO.
-- seg(0) = CA ... seg(6) = CG.
-- Los 2 bits altos de un contador de REF_BITS bits eligen el digito:
-- REF_BITS = 18 -> cada digito se refresca a ~381 Hz (100 MHz / 2^18).
-- dp_on = '1' enciende los cuatro puntos decimales (senal de error).
-- ---------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity seven_seg is
  generic ( REF_BITS : positive := 18 );
  port (
    clk   : in  std_logic;
    value : in  std_logic_vector(15 downto 0);
    dp_on : in  std_logic;
    seg   : out std_logic_vector(6 downto 0);
    dp    : out std_logic;
    an    : out std_logic_vector(3 downto 0)
  );
end entity;

architecture rtl of seven_seg is
  signal refresh : unsigned(REF_BITS - 1 downto 0) := (others => '0');
  signal digit   : unsigned(1 downto 0);
  signal nibble  : std_logic_vector(3 downto 0);
begin
  process (clk)
  begin
    if rising_edge(clk) then
      refresh <= refresh + 1;
    end if;
  end process;

  digit <= refresh(REF_BITS - 1 downto REF_BITS - 2);

  with digit select
    nibble <= value(3 downto 0)   when "00",
              value(7 downto 4)   when "01",
              value(11 downto 8)  when "10",
              value(15 downto 12) when others;

  with digit select
    an <= "1110" when "00",       -- digito de la derecha
          "1101" when "01",
          "1011" when "10",
          "0111" when others;     -- digito de la izquierda

  --                gfedcba
  with nibble select
    seg <= "1000000" when x"0",
           "1111001" when x"1",
           "0100100" when x"2",
           "0110000" when x"3",
           "0011001" when x"4",
           "0010010" when x"5",
           "0000010" when x"6",
           "1111000" when x"7",
           "0000000" when x"8",
           "0010000" when x"9",
           "0001000" when x"A",
           "0000011" when x"B",
           "1000110" when x"C",
           "0100001" when x"D",
           "0000110" when x"E",
           "0001110" when others;

  dp <= not dp_on;
end architecture;
