-- =====================================================================
-- wrap_core.vhd  -  Envoltura de medicion (pruebas P1-P5)
--
-- Coloca UNA arquitectura entre registros de entrada y de salida, para
-- que Vivado mida una ruta registro -> registro tambien en las versiones
-- combinacionales (lo pide el enunciado). Se usa la misma envoltura para
-- las cuatro, sin display ni antirrebote, asi el area es comparable.
--   ARCH = 0 tabla | 1 cascada | 2 secuencial | 3 variante
-- Los puertos son std_logic_vector a proposito: el netlist de la
-- simulacion posterior a la implementacion tiene esos mismos tipos, y
-- asi tb_post_wrap sirve antes y despues de implementar.
-- Area propia de la envoltura (restarla si se quiere el nucleo solo):
--   flip-flops = 4 (n) + 1 (start) + W (result) + 2 (err, done) = W + 7
-- Responsable: Joaquin
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity wrap_core is
  generic (
    ARCH : natural  := 2;
    W    : positive := 16
  );
  port (
    clk    : in  std_logic;
    rst    : in  std_logic;
    start  : in  std_logic;
    n      : in  std_logic_vector(3 downto 0);
    result : out std_logic_vector(W - 1 downto 0);
    err    : out std_logic;
    done   : out std_logic
  );
end entity;

architecture rtl of wrap_core is
  signal n_r              : unsigned(3 downto 0) := (others => '0');
  signal start_r          : std_logic := '0';
  signal res_c            : unsigned(W - 1 downto 0);
  signal err_c, done_c    : std_logic;
  signal res_r            : std_logic_vector(W - 1 downto 0) := (others => '0');
  signal err_r, done_r    : std_logic := '0';
begin

  -- Registros de entrada
  process (clk)
  begin
    if rising_edge(clk) then
      n_r     <= unsigned(n);
      start_r <= start;
    end if;
  end process;

  g0 : if ARCH = 0 generate
    u : entity work.factorial_core(tabla) generic map (W => W)
      port map (clk, rst, start_r, n_r, res_c, err_c, done_c);
  end generate;
  g1 : if ARCH = 1 generate
    u : entity work.factorial_core(cascada) generic map (W => W)
      port map (clk, rst, start_r, n_r, res_c, err_c, done_c);
  end generate;
  g2 : if ARCH = 2 generate
    u : entity work.factorial_core(secuencial) generic map (W => W)
      port map (clk, rst, start_r, n_r, res_c, err_c, done_c);
  end generate;
  g3 : if ARCH = 3 generate
    u : entity work.factorial_core(variante) generic map (W => W)
      port map (clk, rst, start_r, n_r, res_c, err_c, done_c);
  end generate;

  -- Registros de salida
  process (clk)
  begin
    if rising_edge(clk) then
      res_r  <= std_logic_vector(res_c);
      err_r  <= err_c;
      done_r <= done_c;
    end if;
  end process;

  result <= res_r;
  err    <= err_r;
  done   <= done_r;

end architecture;
