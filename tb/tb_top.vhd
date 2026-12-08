-- =====================================================================
-- tb_top.vhd  -  Banco de pruebas del sistema completo (top_basys3)
--
-- Simula lo que vera la docente en la placa: interruptores, pulsadores,
-- LEDs y puntos decimales. Usa antirrebote y refresco cortos para que la
-- simulacion sea rapida (en la placa se usan los valores reales).
-- Recorre las 4 arquitecturas (SW15..SW14) y n = 0..15 (SW3..SW0):
--   * LEDs = n! y puntos decimales apagados (dp = '1') si n <= 8
--   * puntos decimales encendidos (dp = '0') si n > 8
-- Tambien prueba el reset (BTNU) y el inicio con BTNC.
-- Sustituye a las fotos de la placa como evidencia de la integracion.
-- Responsable: Jerson
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_top is
end entity;

architecture sim of tb_top is
  constant TCLK : time := 10 ns;
  constant NMAX : natural := 8;

  function ref_fact(k : natural) return natural is
    variable f : natural := 1;
  begin
    for i in 2 to k loop
      f := f * i;
    end loop;
    return f;
  end function;

  signal clk     : std_logic := '0';
  signal running : boolean   := true;
  signal sw      : std_logic_vector(15 downto 0) := (others => '0');
  signal btnC    : std_logic := '0';
  signal btnU    : std_logic := '0';
  signal led     : std_logic_vector(15 downto 0);
  signal seg     : std_logic_vector(6 downto 0);
  signal dp      : std_logic;
  signal an      : std_logic_vector(3 downto 0);
begin

  clk <= not clk after TCLK / 2 when running else '0';

  dut : entity work.top_basys3
    generic map (W => 16, DEB_BITS => 3, REF_BITS => 4)
    port map (clk => clk, sw => sw, btnC => btnC, btnU => btnU,
              led => led, seg => seg, dp => dp, an => an);

  stim : process
    variable errors : natural := 0;
  begin
    report "=== tb_top: sistema completo en la Basys 3 (W = 16)";

    -- Reset con BTNU
    btnU <= '1';
    wait for 300 ns;
    btnU <= '0';
    wait for 300 ns;

    for a in 0 to 3 loop
      sw(15 downto 14) <= std_logic_vector(to_unsigned(a, 2));
      for i in 0 to 15 loop
        sw(3 downto 0) <= std_logic_vector(to_unsigned(i, 4));
        wait for 100 ns;
        -- Pulsacion de BTNC (con "rebote" simulado)
        btnC <= '1'; wait for 30 ns;
        btnC <= '0'; wait for 20 ns;
        btnC <= '1'; wait for 200 ns;
        btnC <= '0';
        wait for 400 ns;

        if i <= NMAX then
          if unsigned(led) /= ref_fact(i) or dp /= '1' then
            errors := errors + 1;
            report "FALLO arq " & integer'image(a) & ", n = " & integer'image(i) &
                   ": LEDs = " & integer'image(to_integer(unsigned(led)))
              severity error;
          end if;
        else
          if dp /= '0' or unsigned(led) /= 0 then
            errors := errors + 1;
            report "FALLO arq " & integer'image(a) & ", n = " & integer'image(i) &
                   ": no se encendieron los puntos de error"
              severity error;
          end if;
        end if;
      end loop;
      report "Arquitectura " & integer'image(a) & " revisada en el sistema completo";
    end loop;

    if errors = 0 then
      report "RESULTADO: PASS (sistema completo, 4 arquitecturas x 16 valores de n)";
    else
      report "RESULTADO: FAIL (" & integer'image(errors) & " errores)" severity error;
    end if;
    running <= false;
    wait;
  end process;

end architecture;
