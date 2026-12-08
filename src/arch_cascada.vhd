-- =====================================================================
-- arch_cascada.vhd  -  Arquitectura 2: CASCADA COMBINACIONAL
-- NMAX-1 multiplicadores encadenados, sin reloj:
--   p(1) = 1
--   p(k) = p(k-1) * (k si k <= n, si no 1)     k = 2..NMAX
--   n!   = p(NMAX)
-- El factor de cada etapa tiene solo 4 bits: cada etapa es W x 4.
--
-- Prueba P2 (use_dsp): la linea marcada con "@DSP" esta comentada.
--   * Para "yes": descomentarla.  * Para "no": descomentarla y poner "no".
--   El script run_all.tcl lo hace solo; en la interfaz grafica, a mano.
-- Responsable: Joaquin
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.factorial_pkg.all;

architecture cascada of factorial_core is

  constant NMAX : natural := nmax_of(W);

  type arr_t is array (1 to NMAX) of unsigned(W - 1 downto 0);
  signal p : arr_t;

  attribute use_dsp : string;
  -- attribute use_dsp of p : signal is "yes";   -- @DSP

begin

  p(1) <= to_unsigned(1, W);

  etapas : for k in 2 to NMAX generate
    signal f : unsigned(3 downto 0);
  begin
    f    <= to_unsigned(k, 4) when to_integer(n) >= k else to_unsigned(1, 4);
    p(k) <= resize(p(k - 1) * f, W);
  end generate;

  result <= p(NMAX) when to_integer(n) <= NMAX else (others => '0');
  err    <= '1'     when to_integer(n) >  NMAX else '0';
  done   <= '1';                              -- combinacional: siempre listo

end architecture;
