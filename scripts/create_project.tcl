# =====================================================================
# create_project.tcl  -  Crea el proyecto de Vivado (interfaz grafica)
#
# Funciona igual en Vivado 2024.1 y 2025.2. Cada integrante genera SU
# proyecto con este script; en Git solo se comparten src/, tb/, constr/
# y scripts/ (un proyecto .xpr de 2025.2 no abre bien en 2024.1).
#
# Uso, en la consola Tcl de Vivado (Tcl Console, abajo):
#   cd C:/ruta/al/repositorio
#   source scripts/create_project.tcl
# =====================================================================
set root     [file normalize [file join [file dirname [info script]] ..]]
set part     xc7a35tcpg236-1
set proj_dir [file join $root vivado_proj]

create_project factorial_basys3 $proj_dir -part $part -force
set_property target_language VHDL [current_project]

# Fuentes de diseno (el orden lo resuelve Vivado)
foreach f {factorial_pkg factorial_core arch_tabla arch_cascada arch_secuencial
           arch_variante board_utils top_basys3 wrap_core} {
  add_files -norecurse [file join $root src $f.vhd]
}
add_files -fileset constrs_1 -norecurse [file join $root constr basys3_top.xdc]
set_property top top_basys3 [current_fileset]

# Bancos de prueba
add_files -fileset sim_1 -norecurse [glob [file join $root tb *.vhd]]
set_property top tb_secuencial [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts ""
puts "Proyecto creado en $proj_dir"
puts "  * Top de sintesis : top_basys3 (version de la demo con las 4 arquitecturas)"
puts "  * Top de simulacion: tb_secuencial. Para otra arquitectura: clic derecho"
puts "    sobre tb_tabla / tb_cascada / tb_variante / tb_top -> Set as Top."
puts "  * Run Simulation -> Run Behavioral Simulation; la consola termina con"
puts "    'RESULTADO: PASS'."
