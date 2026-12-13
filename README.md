# Cálculo del factorial en VHDL sobre Basys 3 — Grupo 1

**Proyecto final de Micro/Nano Sistemas Electrónicos** · FIEE – UNMSM · Diciembre 2026
**Docente:** MsC. Luz Adanaqué Infante

| Integrantes |
| --- |
| Ledesma Romero, Mathias Alain|
| Cachuan Villalva, Jheral Joaquin |
| Pupuche Ochoa, Jerson Raul |

## Contexto

Circuito digital que calcula **n!** en la tarjeta Basys 3 (FPGA Artix-7 XC7A35T, `xc7a35tcpg236-1`, reloj de 100 MHz). Trabaja con n de 0 a 8 en 16 bits y, en la versión de 32 bits, con n de 0 a 12. Para n fuera de rango activa una señal de error.

Se implementaron y compararon **cuatro arquitecturas** de una misma entidad VHDL:

| Arquitectura | Idea |
| --- | --- |
| Tabla | Los resultados se guardan como constantes (ROM en LUTs) |
| Cascada combinacional | Multiplicadores encadenados, sin reloj |
| Secuencial | Máquina de estados con un solo multiplicador |
| Variante propia | Multiplica solo las partes impares de cada factor y aplica la potencia de 2 con un desplazamiento final, sin DSP |

Las cuatro se midieron en área, ruta crítica, frecuencia máxima, latencia y potencia en las pruebas P1–P5, con datos de **Vivado 2025.2** después de la implementación.

## Dónde encontrar cada entregable

| Qué | Ruta |
| --- | --- |
| **Informe final (PDF)** | `docs/Informe_Proyecto_Final_G1.pdf` |
| **Bitstream para la placa** | `out/factorial_basys3_w16.bit` |
| **Instrucciones de uso en la placa** | `INSTRUCCIONES_PLACA.txt` |
| **Código VHDL** | `src/` |
| **Bancos de prueba** | `tb/` |
| **Restricciones (pines y reloj)** | `constr/basys3_top.xdc` |
| **Capturas de simulación** | `capturas/` |
| **Tabla de resultados P1–P5** | `reports/resultados.csv` |
| **Reportes de Vivado de cada prueba** | `reports/P<n>_<arquitectura>_W<bits>_..._{util,timing,power}.rpt` |
| **Reportes del diseño completo (top)** | `reports/top_basys3_*.rpt` |

### Uso rápido en la placa

| Control | Función |
| --- | --- |
| SW3–SW0 | n en binario |
| SW15–SW14 | Arquitectura mostrada: 00 tabla · 01 cascada · 10 secuencial · 11 variante |
| BTNC / BTNU | Iniciar cálculo / reset |
| LED15–LED0 y display | n! en binario y en hexadecimal (8! = `9D80`) |
| Puntos decimales encendidos | Error (n > 8) |

El detalle y la tabla de valores esperados están en `INSTRUCCIONES_PLACA.txt`.

### Código VHDL (`src/`)

| Archivo | Contenido |
| --- | --- |
| `factorial_core.vhd` | Entidad común de las cuatro arquitecturas |
| `arch_tabla.vhd`, `arch_cascada.vhd`, `arch_secuencial.vhd`, `arch_variante.vhd` | Las cuatro arquitecturas |
| `factorial_pkg.vhd` | Funciones de apoyo (n máximo, factorial, parte impar) |
| `board_utils.vhd` | Sincronizador, antirrebote, detector de flanco y display de 7 segmentos |
| `top_basys3.vhd` | Sistema completo de la placa con selector de arquitectura |
| `wrap_core.vhd` | Envoltura con registros de entrada y salida usada para medir |

### Capturas (`capturas/`)

| Archivo | Muestra |
| --- | --- |
| `sim_tabla.png`, `sim_tabla_32.png` | Tabla en 16 y 32 bits |
| `sim_tabla_consola.png` | Banco autoverificable terminando en `RESULTADO: PASS` |
| `sim_cascada.png` | Cascada combinacional |
| `sim_secuencial.png` | Secuencial: cálculo de 8! |
| `sim_variante.png` | Variante: parte impar, exponente y desplazamiento final |
| `sim_top.png`, `sim_top_display.png` | Sistema completo y multiplexado del display |
| `sim_post_impl.png` | Simulación con retardos reales después de la implementación |
| `timing_top.png` | Resumen de tiempos del diseño completo a 100 MHz |

## Resultados principales (16 bits, 100 MHz)

| Arquitectura | LUTs | FF | Fmax (MHz) | Latencia (ciclos) | Tiempo de cálculo (ns) | Potencia dinámica (mW) |
| --- | --- | --- | --- | --- | --- | --- |
| Tabla | 6 | 17 | 537,6 | 1 | 1,86 | 0,292 |
| Cascada | 68 | 22 | 141,4 | 1 | 7,07 | 1,144 |
| Secuencial | 77 | 47 | 171,1 | 8 | 46,74 | 0,686 |
| Variante | 72 | 58 | 169,8 | 9 | 53,00 | 0,981 |

El diseño completo cumple las restricciones a 100 MHz (WNS = 3,713 ns). Los resultados de las cinco pruebas y su análisis están en el informe.

## Cómo reproducir

1. Abrir Vivado y, en la Tcl Console: `cd <carpeta del repositorio>` y `source scripts/create_project.tcl`.
2. **Simular:** elegir un banco de `tb/` como *Top* y ejecutar *Run Behavioral Simulation*. Cada banco termina en `RESULTADO: PASS`.
3. **Pruebas P1–P5:** `vivado -mode batch -source scripts/run_all.tcl` (escribe `reports/resultados.csv`).
4. **Bitstream:** `vivado -mode batch -source scripts/build_bit.tcl`.
5. **Simulación post-implementación:** `source scripts/post_impl_sim.tcl` desde la Tcl Console.

## Distribución del trabajo

| | Alain | Joaquín | Jerson |
| --- | --- | --- | --- |
| Arquitectura | Tabla y variante propia | Cascada combinacional | Secuencial |
| Infraestructura | Sistema en placa, `.xdc` y bitstream | Envoltura de medición y script de pruebas | Bancos de prueba |
| Pruebas | Corrida de P1–P5 en Vivado 2025.2 | Análisis de P1–P3 y escenarios | P4, P5 y simulación post-implementación |
| Informe | Secciones 1, 2, 3.1 y 4 | Secciones 3.2, 3.4, 6 (P1–P3), 7 y 9 | Secciones 3.3, 5, 6 (P4–P5) y 8 |
| Exposición | Problema, sistema, tabla y variante | Cascada, comparación y conclusiones | Secuencial, verificación y 32 bits |
