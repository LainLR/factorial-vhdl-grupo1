-- =====================================================================
-- tb_factorial.vhd  -  Banco de pruebas AUTOVERIFICABLE generico
--
-- Recorre n = 0..15 sobre la arquitectura elegida con ARCH:
--   0 tabla | 1 cascada | 2 secuencial | 3 variante
--   * n <= NMAX : exige result = n! y err = '0'
--   * n >  NMAX : exige err = '1' y result = 0
-- El valor esperado se calcula aqui con enteros, de forma independiente
-- del paquete del diseno, para que un error en el diseno no se "copie"
-- en el valor esperado.
-- Tambien mide la latencia en ciclos (0 = combinacional).
-- Al final imprime "RESULTADO: PASS" o "RESULTADO: FAIL (k errores)" y
-- detiene el reloj; en Vivado basta "run all".
-- Responsable: Jerson
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_factorial is
  generic (
    ARCH : natural  := 2;
    W    : positive := 16
  );
end entity;

architecture sim of tb_factorial is

  constant TCLK : time := 10 ns;

  -- Referencia independiente del diseno
  function ref_nmax(ww : positive) return natural is
  begin
    if ww = 16 then return 8;
    elsif ww = 32 then return 12;
    else return 0;
    end if;
  end function;

  function ref_fact(k : natural) return natural is
    variable f : natural := 1;
  begin
    for i in 2 to k loop
      f := f * i;
    end loop;
    return f;
  end function;

  function arch_name(a : natural) return string is
  begin
    case a is
      when 0      => return "tabla";
      when 1      => return "cascada";
      when 2      => return "secuencial";
      when others => return "variante";
    end case;
  end function;

  constant NMAX : natural := ref_nmax(W);

  function ok_txt(b : boolean) return string is
  begin
    if b then return "OK"; else return "FALLO"; end if;
  end function;

  -- Bits que se imprimen en los mensajes (integer de VHDL: 31 bits)
  function print_bits(ww : positive) return natural is
  begin
    if ww > 31 then return 31; else return ww; end if;
  end function;
  constant WP : natural := print_bits(W);

  signal clk     : std_logic := '0';
  signal running : boolean   := true;
  signal rst     : std_logic := '1';
  signal start   : std_logic := '0';
  signal n       : unsigned(3 downto 0) := (others => '0');
  signal result  : unsigned(W - 1 downto 0);
  signal err     : std_logic;
  signal done    : std_logic;

begin

  clk <= not clk after TCLK / 2 when running else '0';

  g0 : if ARCH = 0 generate
    dut : entity work.factorial_core(tabla) generic map (W => W)
      port map (clk, rst, start, n, result, err, done);
  end generate;
  g1 : if ARCH = 1 generate
    dut : entity work.factorial_core(cascada) generic map (W => W)
      port map (clk, rst, start, n, result, err, done);
  end generate;
  g2 : if ARCH = 2 generate
    dut : entity work.factorial_core(secuencial) generic map (W => W)
      port map (clk, rst, start, n, result, err, done);
  end generate;
  g3 : if ARCH = 3 generate
    dut : entity work.factorial_core(variante) generic map (W => W)
      port map (clk, rst, start, n, result, err, done);
  end generate;

  stim : process
    variable errors : natural := 0;
    variable lat    : natural;
    variable exp    : unsigned(W - 1 downto 0);
  begin
    assert NMAX > 0
      report "Este banco de pruebas solo admite W = 16 o W = 32"
      severity failure;

    report "=== tb_factorial: arquitectura " & arch_name(ARCH) &
           ", W = " & integer'image(W) & ", NMAX = " & integer'image(NMAX);

    -- Reset de 3 ciclos
    for i in 1 to 3 loop
      wait until rising_edge(clk);
    end loop;
    rst <= '0';

    for i in 0 to 15 loop
      -- Aplicar n y un pulso de start de un ciclo
      wait until rising_edge(clk);
      n     <= to_unsigned(i, 4);
      start <= '1';
      wait until rising_edge(clk);          -- aqui el DUT muestrea start
      start <= '0';
      lat := 1;
      wait for 1 ns;
      while done /= '1' loop
        wait until rising_edge(clk);
        wait for 1 ns;
        lat := lat + 1;
        if lat > 100 then
          report "TIMEOUT esperando done con n = " & integer'image(i)
            severity error;
          errors := errors + 1;
          exit;
        end if;
      end loop;
      if ARCH <= 1 then
        lat := 0;                           -- combinacional: sin reloj
      end if;

      -- Verificacion automatica
      if i <= NMAX then
        exp := to_unsigned(ref_fact(i), W);
        if result /= exp or err /= '0' then
          errors := errors + 1;
        end if;
        assert result = exp and err = '0'
          report "FALLO n = " & integer'image(i) &
                 ": esperado " & integer'image(ref_fact(i)) &
                 ", obtenido " & integer'image(to_integer(result(WP - 1 downto 0))) &
                 ", err = " & std_logic'image(err)
          severity error;
        report "n = " & integer'image(i) & "  ->  " & integer'image(ref_fact(i)) &
               "  latencia = " & integer'image(lat) & " ciclos  " & ok_txt(result = exp and err = '0');
      else
        if err /= '1' or result /= 0 then
          errors := errors + 1;
        end if;
        assert err = '1' and result = 0
          report "FALLO n = " & integer'image(i) & ": no se activo el error"
          severity error;
        report "n = " & integer'image(i) & "  ->  error esperado  " & ok_txt(err = '1' and result = 0);
      end if;
    end loop;

    if errors = 0 then
      report "RESULTADO: PASS (" & arch_name(ARCH) & ", W = " &
             integer'image(W) & ")";
    else
      report "RESULTADO: FAIL (" & integer'image(errors) & " errores)"
        severity error;
    end if;

    running <= false;                       -- detiene el reloj y la simulacion
    wait;
  end process;

end architecture;
