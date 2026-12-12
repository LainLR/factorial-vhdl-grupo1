# =====================================================================
# run_all.tcl  -  Corre las pruebas P1..P5 y arma la tabla comparativa
#
# Para cada combinacion sintetiza e implementa wrap_core (fuera de
# contexto, sin pines), guarda los reportes de Vivado en reports/ y
# agrega una fila a reports/resultados.csv con:
#   LUTs, FFs, DSP48, WNS, ruta critica, Fmax y potencia dinamica.
# La latencia NO sale de Vivado: se copia de la simulacion (tb_*).
#
# Uso (terminal con Vivado en el PATH, desde la carpeta del repo):
#   vivado -mode batch -source scripts/run_all.tcl                  (todas)
#   vivado -mode batch -source scripts/run_all.tcl -tclargs P1 P5   (algunas)
# Tiempo aproximado: 1 a 2 min por corrida; todas son ~50 corridas.
#
# IMPORTANTE: los numeros finales del informe deben salir todos de la
# MISMA version de Vivado (acordado: 2025.2).
#
# Notas:
#  * FFs incluye los W + 7 flip-flops de la propia envoltura.
#  * P2: el script descomenta la linea "-- @DSP" de cada arquitectura y
#    pone "yes" o "no". Los archivos de src/ no se modifican.
#  * P3: "area" = Flow_AreaOptimized_high; "rend" = Flow_PerfOptimized_high
#    (mismas opciones que esas estrategias de la interfaz grafica).
#  * P4: baja el periodo hasta que el WNS es negativo y para ahi.
#  * La potencia solo es comparable en las corridas de 10 ns (100 MHz).
# Responsable: Joaquin
# =====================================================================
set root  [file normalize [file join [file dirname [info script]] ..]]
set part  xc7a35tcpg236-1
set build [file join $root build]
set rep   [file join $root reports]
file mkdir $build $rep

set tests $argv
if {[llength $tests] == 0} { set tests {P1 P2 P3 P4 P5} }

set arch_names {tabla cascada secuencial variante}
set src_order  {factorial_pkg factorial_core arch_tabla arch_cascada
                arch_secuencial arch_variante wrap_core}

set strat_opts(default) {}
set strat_opts(area)    {-directive AreaOptimized_high}
set strat_opts(rend)    {-fanout_limit 400 -fsm_extraction one_hot -keep_equivalent_registers -resource_sharing off -no_lc -shreg_min_size 5}

set csv [file join $rep resultados.csv]
if {![file exists $csv]} {
  set fh [open $csv w]
  puts $fh "prueba,arquitectura,W,estrategia,use_dsp,periodo_ns,LUTs,FFs,DSP48,WNS_ns,ruta_critica_ns,niveles_logicos,Fmax_MHz,P_dinamica_mW"
  close $fh
}

# --- Copia de las fuentes con el atributo use_dsp activado o no -------
proc prep_sources {dsp} {
  global root build src_order
  set dir [file join $build src_dsp_$dsp]
  file mkdir $dir
  foreach f $src_order {
    set fh [open [file join $root src $f.vhd] r]
    set txt [read $fh]
    close $fh
    if {$dsp ne "auto"} {
      # "-- attribute use_dsp of X : signal is "yes";   -- @DSP"  ->  activa
      regsub -all -line {^(\s*)--\s*(attribute use_dsp of [^;]*;)(.*@DSP.*)$} $txt {\1\2\3} txt
      if {$dsp eq "no"} {
        regsub -all -line {(attribute use_dsp of [^;]*is )"yes";} $txt {\1"no";} txt
      }
    }
    set fh [open [file join $dir $f.vhd] w]
    puts -nonewline $fh $txt
    close $fh
  }
  return $dir
}

proc util_num {rpt label} {
  set pat [format {^\|\s*%s\s*\|\s*([0-9]+)} $label]
  if {[regexp -line $pat $rpt -> v]} { return $v }
  return NA
}

# --- Una corrida completa: sintesis + implementacion + reportes -------
# Devuelve el WNS (o "NA" si fallo).
proc run_one {test arch W strat dsp period} {
  global part build rep csv arch_names src_order strat_opts
  set aname [lindex $arch_names $arch]
  set tag   "${test}_${aname}_W${W}_${strat}_dsp-${dsp}_T${period}"
  puts "\n================ $tag ================"

  set srcdir [prep_sources $dsp]
  set xdc [file join $build "clk_${period}.xdc"]
  set fh [open $xdc w]
  puts $fh "create_clock -period $period -name clk \[get_ports clk\]"
  close $fh

  set wns NA
  if {[catch {
    create_project -in_memory -part $part
    foreach f $src_order { read_vhdl [file join $srcdir $f.vhd] }
    read_xdc $xdc
    synth_design -top wrap_core -part $part -mode out_of_context \
                 -generic ARCH=$arch -generic W=$W {*}$strat_opts($strat)
    opt_design
    place_design
    route_design

    # Potencia en mW: en W, Vivado solo da 3 decimales (0.001 W) y todas
    # las arquitecturas saldrian iguales.
    catch {set_units -power mW}

    report_utilization    -file [file join $rep ${tag}_util.rpt]
    report_timing_summary -file [file join $rep ${tag}_timing.rpt]
    report_power          -file [file join $rep ${tag}_power.rpt]

    set u    [report_utilization -return_string]
    set luts [util_num $u {Slice LUTs\*?}]
    set ffs  [util_num $u {Slice Registers\*?}]
    set dsps [util_num $u {DSPs\*?}]

    set path [get_timing_paths -max_paths 1 -nworst 1 -setup]
    set wns  [format %.3f [get_property SLACK $path]]
    set dpd  [format %.3f [get_property DATAPATH_DELAY $path]]
    set lvl  [get_property LOGIC_LEVELS $path]
    set fmax [format %.1f [expr {1000.0 / ($period - $wns)}]]

    set pw  [report_power -return_string]
    set pdyn NA
    if {[regexp {Dynamic \((W|mW|uW)\)\s*\|\s*<?\s*([0-9.]+)} $pw -> unit pdv]} {
      switch -- $unit {
        W  { set pdyn [format %.3f [expr {$pdv * 1000.0}]] }
        mW { set pdyn [format %.3f $pdv] }
        uW { set pdyn [format %.3f [expr {$pdv / 1000.0}]] }
      }
    }

    set fh [open $csv a]
    puts $fh "$test,$aname,$W,$strat,$dsp,$period,$luts,$ffs,$dsps,$wns,$dpd,$lvl,$fmax,$pdyn"
    close $fh
    puts ">>> $tag : LUTs=$luts FFs=$ffs DSP=$dsps WNS=$wns ns Fmax=$fmax MHz P=$pdyn mW"
  } msg]} {
    puts "ERROR en $tag : $msg"
    set fh [open $csv a]
    puts $fh "$test,$aname,$W,$strat,$dsp,$period,ERROR,,,,,,,"
    close $fh
  }
  catch {close_project}
  return $wns
}

# --- Pruebas ----------------------------------------------------------
foreach t $tests {
  switch -- $t {
    P1 {
      foreach a {0 1 2 3} { run_one P1 $a 16 default auto 10 }
    }
    P2 {
      # Solo las arquitecturas con multiplicador o sumadores en la ruta
      foreach a {1 2 3} {
        foreach d {yes no} { run_one P2 $a 16 default $d 10 }
      }
    }
    P3 {
      foreach a {0 1 2 3} {
        foreach s {area rend} { run_one P3 $a 16 $s auto 10 }
      }
    }
    P4 {
      foreach a {0 1 2 3} {
        foreach T {10 8 6 5 4 3.5 3 2.5 2} {
          set w [run_one P4 $a 16 default auto $T]
          if {$w eq "NA" || $w < 0} { break }
        }
      }
    }
    P5 {
      foreach a {0 1 2 3} { run_one P5 $a 32 default auto 10 }
    }
    default { puts "Prueba desconocida: $t (usar P1..P5)" }
  }
}
puts "\nListo. Tabla en $csv"
