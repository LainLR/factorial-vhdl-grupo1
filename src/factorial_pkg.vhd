-- =====================================================================
-- factorial_pkg.vhd
-- Funciones de apoyo usadas por todas las arquitecturas.
-- Se evaluan en elaboracion (no generan hardware por si mismas).
-- Proyecto final Micro/Nano Sistemas Electronicos - FIEE UNMSM - Grupo 1
-- =====================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package factorial_pkg is

  -- Mayor n (0..15) cuyo factorial cabe en W bits: W=16 -> 8, W=32 -> 12.
  function nmax_of(W : positive) return natural;

  -- n! en W bits (solo para constantes y tablas).
  function fact_u(n : natural; W : positive) return unsigned;

  -- Numero de bits necesarios para representar x (x >= 1).
  function bits_of(x : unsigned) return natural;

  -- Parte impar de NMAX! (usada por la variante para dimensionar su acumulador).
  function odd_part_of_fact(n : natural; W : positive) return unsigned;

  -- Exponente de 2 en n! (numero de factores 2): v2(n!).
  function v2_fact(n : natural) return natural;

end package;

package body factorial_pkg is

  function nmax_of(W : positive) return natural is
    variable f  : unsigned(W + 4 downto 0) := to_unsigned(1, W + 5);
    variable nf : unsigned(W + 4 downto 0);
  begin
    for k in 2 to 15 loop
      nf := resize(f * to_unsigned(k, 5), W + 5);
      if nf(W + 4 downto W) /= 0 then
        return k - 1;
      end if;
      f := nf;
    end loop;
    return 15;
  end function;

  function fact_u(n : natural; W : positive) return unsigned is
    variable f : unsigned(W - 1 downto 0) := to_unsigned(1, W);
  begin
    for k in 2 to n loop
      f := resize(f * to_unsigned(k, 5), W);
    end loop;
    return f;
  end function;

  function bits_of(x : unsigned) return natural is
    variable xv : unsigned(x'length - 1 downto 0) := x;
  begin
    for i in xv'high downto 0 loop
      if xv(i) = '1' then
        return i + 1;
      end if;
    end loop;
    return 1;
  end function;

  function odd_part_of_fact(n : natural; W : positive) return unsigned is
    variable f : unsigned(W - 1 downto 0) := fact_u(n, W);
  begin
    while f(0) = '0' and f /= 0 loop
      f := shift_right(f, 1);
    end loop;
    return f;
  end function;

  function v2_fact(n : natural) return natural is
    variable s : natural := 0;
    variable k : natural;
  begin
    for i in 2 to n loop
      k := i;
      while k mod 2 = 0 loop
        s := s + 1;
        k := k / 2;
      end loop;
    end loop;
    return s;
  end function;

end package body;
