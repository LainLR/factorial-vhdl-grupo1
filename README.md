# Factorial en VHDL sobre Basys 3 — Grupo 1

Proyecto final de Micro/Nano Sistemas Electrónicos (FIEE-UNMSM), docente MsC. Luz Adanaqué Infante.
Integrantes: Alain, Joaquín y Jerson.

Circuito que calcula n! (n de 0 a 8 en 16 bits, n de 0 a 12 en 32 bits) en cuatro arquitecturas: tabla, cascada combinacional, secuencial y una variante propia (factores impares con desplazamiento final, sin DSP).

## Estructura

| Carpeta / archivo | Contenido | Responsable |
| --- | --- | --- |
| `src/factorial_pkg.vhd` | Funciones de apoyo (NMAX, n!, parte impar, v2) | Todos |
| `src/factorial_core.vhd` | Entidad común de las 4 arquitecturas | Todos |
| `src/arch_tabla.vhd` | Arquitectura 1: tabla (ROM/LUT) | Alain |
| `src/arch_cascada.vhd` | Arquitectura 2: cascada combinacional | Joaquín |
| `src/arch_secuencial.vhd` | Arquitectura 3: secuencial (FSM + 1 multiplicador) | Jerson |
| `src/arch_variante.vhd` | Arquitectura 4: variante propia | Alain |
| `src/board_utils.vhd` | Sincronizador, antirrebote, flanco, display 7 seg | Alain |
| `src/top_basys3.vhd` | Sistema completo para la placa (demo) | Alain |
| `src/wrap_core.vhd` | Envoltura con registros para medir (P1–P5) | Joaquín |
| `tb/tb_factorial.vhd` | Banco de pruebas autoverificable genérico | Jerson |
| `tb/tb_tabla.vhd` … `tb_variante.vhd` | Un banco por arquitectura (pide el enunciado) | Jerson |
| `tb/tb_top.vhd` | Prueba del sistema completo (LEDs, error, botones) | Jerson |
| `tb/tb_post_wrap.vhd` | Banco para la simulación post-implementación | Jerson |
| `constr/basys3_top.xdc` | Pines de la Basys 3 (del XDC oficial de Digilent) | Alain |
| `constr/wrap_clk.xdc` | Reloj de la envoltura | Joaquín |
| `scripts/create_project.tcl` | Crea el proyecto para la interfaz gráfica | — |
| `scripts/run_all.tcl` | Corre P1–P5 y genera `reports/resultados.csv` | Joaquín |
| `scripts/post_impl_sim.tcl` | Simulación temporal post-implementación | Jerson |
| `scripts/build_bit.tcl` | Genera el `.bit` de la demo | Alain |

Estado al 8/12/2026: las 4 arquitecturas pasan su banco de pruebas en 16 y 32 bits, `tb_top` y `tb_post_wrap` pasan (simulación RTL con GHDL), y todo el diseño es sintetizable. Falta lo que solo Vivado puede dar: reportes, Fmax, potencia, simulación post-implementación y el `.bit`.

## Versiones de Vivado

Alain y Jerson usan 2025.2; Joaquín, 2024.1. Para que no haya problemas:

1. **En Git solo van** `src/`, `tb/`, `constr/`, `scripts/`. Nunca la carpeta del proyecto (`vivado_proj/`), porque un proyecto de 2025.2 no abre bien en 2024.1. Cada uno genera el suyo con `create_project.tcl`.
2. **Los números del informe salen todos de 2025.2.** Joaquín puede desarrollar en 2024.1, pero la corrida final de `run_all.tcl` la hace Alain o Jerson en 2025.2 (o Joaquín instala 2025.2). Mezclar versiones en la misma tabla la invalida.
3. El `.bit` no depende de la versión: la docente lo puede programar con cualquier Vivado.

## Cómo usar

**Simular (interfaz gráfica)**

1. Abrir Vivado → *Tcl Console*:
   ```tcl
   cd C:/ruta/al/repositorio
   source scripts/create_project.tcl
   ```
2. *Run Simulation → Run Behavioral Simulation*. La consola debe terminar en `RESULTADO: PASS`.
3. Para otra arquitectura: en *Simulation Sources*, clic derecho sobre `tb_tabla`, `tb_cascada`, `tb_variante` o `tb_top` → *Set as Top*.
4. Para 32 bits, en la consola Tcl (y relanzar la simulación):
   ```tcl
   set_property -name {xsim.elaborate.xelab.more_options} -value {-generic_top "W=32"} -objects [get_filesets sim_1]
   ```
   Para volver a 16 bits, el mismo comando con `-value {}`.

**Tabla comparativa (P1–P5)**, en una terminal con Vivado en el PATH (en Windows: *Vivado 2025.2 Tcl Shell*):

```
vivado -mode batch -source scripts/run_all.tcl
vivado -mode batch -source scripts/run_all.tcl -tclargs P1 P5     (solo algunas)
```

Deja los reportes en `reports/` y una fila por corrida en `reports/resultados.csv`. La latencia se copia de la simulación (cada banco la imprime por n).

**Simulación post-implementación**: en la consola Tcl de la GUI, `source scripts/post_impl_sim.tcl`.

**Bitstream de la demo**: `vivado -mode batch -source scripts/build_bit.tcl` → `out/factorial_basys3_w16.bit`.

## Para la prueba P2 en la interfaz gráfica

Cada arquitectura con multiplicador tiene una línea comentada que termina en `-- @DSP`:

```vhdl
-- attribute use_dsp of prod : signal is "yes";   -- @DSP
```

Descomentarla para `"yes"`, o descomentarla y cambiar a `"no"`. `run_all.tcl` lo hace solo sobre una copia, sin tocar `src/`.
