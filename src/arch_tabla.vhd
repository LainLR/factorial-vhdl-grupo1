-- =====================================================================
-- arch_tabla.vhd  -  Arquitectura 1: TABLA (ROM / LUT), combinacional
-- Los valores 0!..NMAX! se guardan como constantes en un arreglo de 16
-- posiciones indexado por n. Las posiciones fuera de rango valen 0.
-- Las constantes se calculan en elaboracion con fact_u(), asi la misma
-- descripcion sirve para W = 16 y W = 32. Para W = 16 la tabla queda:
--   0:1  1:1  2:2  3:6  4:24  5:120  6:720  7:5040  8:40320  9..15:0
-- Responsable: Alain
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.factorial_pkg.all;

architecture tabla of factorial_core is

  constant NMAX : natural := nmax_of(W);

  type rom_t is array (0 to 15) of unsigned(W - 1 downto 0);

  function init_rom return rom_t is
    variable r : rom_t;
  begin
    for i in 0 to 15 loop
      if i <= NMAX then
        r(i) := fact_u(i, W);
      else
        r(i) := (others => '0');
      end if;
    end loop;
    return r;
  end function;

  constant ROM : rom_t := init_rom;

begin

  result <= ROM(to_integer(n));
  err    <= '1' when to_integer(n) > NMAX else '0';
  done   <= '1';                              -- combinacional: siempre listo

end architecture;
