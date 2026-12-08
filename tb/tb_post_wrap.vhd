-- =====================================================================
-- tb_post_wrap.vhd  -  Banco de pruebas para la SIMULACION POSTERIOR A
-- LA IMPLEMENTACION (Post-Implementation Timing Simulation).
--
-- Instancia wrap_core como COMPONENTE y SIN generic map: asi funciona
-- igual con el RTL (valores por defecto ARCH = 2 secuencial, W = 16) y
-- con el netlist implementado, que Vivado escribe en Verilog y ya no
-- tiene genericos. Las entradas cambian
-- en el flanco de bajada para no violar setup/hold en la simulacion
-- con retardos reales.
-- Responsable: Jerson
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_post_wrap is
end entity;

architecture sim of tb_post_wrap is
  constant TCLK : time := 10 ns;
  constant W    : positive := 16;
  constant NMAX : natural  := 8;

  function ref_fact(k : natural) return natural is
    variable f : natural := 1;
  begin
    for i in 2 to k loop
      f := f * i;
    end loop;
    return f;
  end function;

  component wrap_core is
    port (
      clk    : in  std_logic;
      rst    : in  std_logic;
      start  : in  std_logic;
      n      : in  std_logic_vector(3 downto 0);
      result : out std_logic_vector(15 downto 0);
      err    : out std_logic;
      done   : out std_logic
    );
  end component;

  signal clk     : std_logic := '0';
  signal running : boolean   := true;
  signal rst     : std_logic := '1';
  signal start   : std_logic := '0';
  signal n       : std_logic_vector(3 downto 0) := (others => '0');
  signal result  : std_logic_vector(W - 1 downto 0);
  signal err     : std_logic;
  signal done    : std_logic;
begin

  clk <= not clk after TCLK / 2 when running else '0';

  dut : wrap_core
    port map (clk => clk, rst => rst, start => start, n => n,
              result => result, err => err, done => done);

  stim : process
    variable errors : natural := 0;
    variable cyc    : natural;
  begin
    -- En la simulacion temporal el netlist necesita ~100 ns de GSR
    wait for 200 ns;
    wait until falling_edge(clk);
    rst <= '0';

    for i in 0 to 15 loop
      wait until falling_edge(clk);
      n     <= std_logic_vector(to_unsigned(i, 4));
      start <= '1';
      wait until falling_edge(clk);
      start <= '0';
      -- dos ciclos extra: registros de entrada y salida de la envoltura
      for k in 1 to 3 loop
        wait until falling_edge(clk);
      end loop;
      cyc := 0;
      while done /= '1' and cyc < 100 loop
        wait until falling_edge(clk);
        cyc := cyc + 1;
      end loop;

      if i <= NMAX then
        if unsigned(result) /= ref_fact(i) or err /= '0' then
          errors := errors + 1;
          report "FALLO n = " & integer'image(i) severity error;
        end if;
      elsif err /= '1' then
        errors := errors + 1;
        report "FALLO n = " & integer'image(i) & ": sin error" severity error;
      end if;
    end loop;

    if errors = 0 then
      report "RESULTADO: PASS (post-implementacion)";
    else
      report "RESULTADO: FAIL (" & integer'image(errors) & " errores)" severity error;
    end if;
    running <= false;
    wait;
  end process;

end architecture;
