-- =====================================================================
-- top_basys3.vhd  -  Diseno completo para la Basys 3 (version de la demo)
--
-- Uso en la placa:
--   SW3..SW0    : n (0..15). De 9 a 15 (16 bits) se enciende el error.
--   SW15..SW14  : arquitectura mostrada
--                 00 = tabla, 01 = cascada, 10 = secuencial, 11 = variante
--   SW13        : solo con W = 32: '0' muestra los 16 bits bajos, '1' los altos
--   BTNC        : iniciar calculo (secuenciales)
--   BTNU        : reset
--   LED15..LED0 : resultado en binario
--   Display     : resultado en hexadecimal (8! = 9D80)
--   Puntos dec. : los cuatro encendidos = error (n fuera de rango)
--
-- Las versiones secuenciales tambien se reinician solas cuando n cambia,
-- asi la demo funciona aunque no se pulse BTNC.
-- Responsable: Alain
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity top_basys3 is
  generic (
    W        : positive := 16;     -- 16 o 32
    DEB_BITS : positive := 20;     -- antirrebote (~10 ms); en simulacion, 3
    REF_BITS : positive := 18      -- refresco del display; en simulacion, 4
  );
  port (
    clk  : in  std_logic;                       -- 100 MHz
    sw   : in  std_logic_vector(15 downto 0);
    btnC : in  std_logic;
    btnU : in  std_logic;
    led  : out std_logic_vector(15 downto 0);
    seg  : out std_logic_vector(6 downto 0);
    dp   : out std_logic;
    an   : out std_logic_vector(3 downto 0)
  );
end entity;

architecture rtl of top_basys3 is

  type res_arr_t is array (0 to 3) of unsigned(W - 1 downto 0);

  signal sw_s              : std_logic_vector(15 downto 0);
  signal btn_raw, btn_s    : std_logic_vector(1 downto 0);
  signal btnc_db, btnu_db  : std_logic;
  signal btnc_p            : std_logic;
  signal rst, start        : std_logic;

  signal n, n_prev         : unsigned(3 downto 0) := (others => '0');
  signal n_chg             : std_logic;

  signal res               : res_arr_t;
  signal errv, donev       : std_logic_vector(3 downto 0);
  signal sel               : integer range 0 to 3;
  signal res_sel           : unsigned(W - 1 downto 0);
  signal err_sel           : std_logic;
  signal show16            : std_logic_vector(15 downto 0);

begin

  -- -------- Sincronizacion de entradas asincronas --------
  u_sync_sw : entity work.sync2
    generic map (N => 16)
    port map (clk => clk, d => sw, q => sw_s);

  btn_raw <= btnU & btnC;
  u_sync_btn : entity work.sync2
    generic map (N => 2)
    port map (clk => clk, d => btn_raw, q => btn_s);

  u_db_c : entity work.debounce
    generic map (CNT_BITS => DEB_BITS)
    port map (clk => clk, d => btn_s(0), q => btnc_db);

  u_db_u : entity work.debounce
    generic map (CNT_BITS => DEB_BITS)
    port map (clk => clk, d => btn_s(1), q => btnu_db);

  u_edge : entity work.edge_rise
    port map (clk => clk, d => btnc_db, p => btnc_p);

  rst <= btnu_db;
  n   <= unsigned(sw_s(3 downto 0));
  sel <= to_integer(unsigned(sw_s(15 downto 14)));

  -- Reinicio automatico de las secuenciales cuando cambia n
  process (clk)
  begin
    if rising_edge(clk) then
      n_prev <= n;
    end if;
  end process;
  n_chg <= '1' when n /= n_prev else '0';
  start <= btnc_p or n_chg;

  -- -------- Las cuatro arquitecturas --------
  u_tabla : entity work.factorial_core(tabla)
    generic map (W => W)
    port map (clk => clk, rst => rst, start => start, n => n,
              result => res(0), err => errv(0), done => donev(0));

  u_cascada : entity work.factorial_core(cascada)
    generic map (W => W)
    port map (clk => clk, rst => rst, start => start, n => n,
              result => res(1), err => errv(1), done => donev(1));

  u_secuencial : entity work.factorial_core(secuencial)
    generic map (W => W)
    port map (clk => clk, rst => rst, start => start, n => n,
              result => res(2), err => errv(2), done => donev(2));

  u_variante : entity work.factorial_core(variante)
    generic map (W => W)
    port map (clk => clk, rst => rst, start => start, n => n,
              result => res(3), err => errv(3), done => donev(3));

  -- -------- Seleccion de la arquitectura mostrada --------
  res_sel <= res(sel);
  err_sel <= errv(sel);

  g16 : if W <= 16 generate
    show16 <= std_logic_vector(resize(res_sel, 16));
  end generate;

  g32 : if W > 16 generate
    show16 <= std_logic_vector(res_sel(31 downto 16)) when sw_s(13) = '1'
              else std_logic_vector(res_sel(15 downto 0));
  end generate;

  led <= show16;

  u_disp : entity work.seven_seg
    generic map (REF_BITS => REF_BITS)
    port map (clk => clk, value => show16, dp_on => err_sel,
              seg => seg, dp => dp, an => an);

end architecture;
