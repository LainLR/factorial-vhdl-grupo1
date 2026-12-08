-- =====================================================================
-- factorial_core.vhd
-- Interfaz comun de las cuatro arquitecturas del factorial.
-- Las arquitecturas estan en archivos separados:
--   arch_tabla.vhd       (tabla)       -> Alain
--   arch_cascada.vhd     (cascada)     -> Joaquin
--   arch_secuencial.vhd  (secuencial)  -> Jerson
--   arch_variante.vhd    (variante)    -> Alain
-- Para instanciar una arquitectura concreta:
--   u : entity work.factorial_core(secuencial) generic map (W => 16) port map (...);
-- Proyecto final Micro/Nano Sistemas Electronicos - FIEE UNMSM - Grupo 1
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity factorial_core is
  generic (
    W : positive := 16                       -- 16 (n <= 8) o 32 (n <= 12)
  );
  port (
    clk    : in  std_logic;
    rst    : in  std_logic;                  -- sincrono, activo en alto
    start  : in  std_logic;                  -- pulso de 1 ciclo (solo secuenciales)
    n      : in  unsigned(3 downto 0);
    result : out unsigned(W - 1 downto 0);   -- vale 0 cuando hay error
    err    : out std_logic;                  -- '1' si n > NMAX
    done   : out std_logic                   -- '1' cuando result es valido
  );
end entity;
