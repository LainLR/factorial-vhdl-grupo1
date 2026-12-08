# =====================================================================
# post_impl_sim.tcl  -  Simulacion posterior a la implementacion
#
# Crea un proyecto aparte con wrap_core (arquitectura secuencial, W = 16)
# como top, lo implementa y abre la simulacion temporal con los retardos
# reales del ruteo (netlist + SDF), usando tb/tb_post_wrap.vhd.
#
# Uso, en la consola Tcl de la interfaz grafica de Vivado:
#   cd C:/ruta/al/repositorio
#   source scripts/post_impl_sim.tcl
# Para otra arquitectura, cambiar ARCH abajo (0 tabla, 1 cascada,
# 2 secuencial, 3 variante).
# Responsable: Jerson
# =====================================================================
set ARCH 2
set root [file normalize [file join [file dirname [info script]] ..]]
set part xc7a35tcpg236-1

create_project post_sim [file join $root vivado_post] -part $part -force
set_property target_language VHDL [current_project]
foreach f {factorial_pkg factorial_core arch_tabla arch_cascada arch_secuencial
           arch_variante wrap_core} {
  add_files -norecurse [file join $root src $f.vhd]
}
add_files -fileset constrs_1 -norecurse [file join $root constr wrap_clk.xdc]
set_property top wrap_core [current_fileset]
set_property generic "ARCH=$ARCH W=16" [current_fileset]

add_files -fileset sim_1 -norecurse [file join $root tb tb_post_wrap.vhd]
set_property top tb_post_wrap [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

# Sin pines asignados Vivado no podria generar un bitstream, pero si
# implementar y simular, que es lo unico que se necesita aqui.
launch_runs impl_1 -jobs 4
wait_on_run impl_1
open_run impl_1
launch_simulation -mode post-implementation -type timing

puts "Revisar en la consola: 'RESULTADO: PASS (post-implementacion)'."
puts "Para la captura: hacer zoom sobre un flanco de reloj y medir el retardo"
puts "entre clk y el cambio de result (es el retardo real del ruteo)."
