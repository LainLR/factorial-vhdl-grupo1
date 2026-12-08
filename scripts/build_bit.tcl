# =====================================================================
# build_bit.tcl  -  Genera el .bit de la demo (top_basys3) sin abrir la GUI
#
# Uso (en una terminal con Vivado en el PATH, desde la carpeta del repo):
#   vivado -mode batch -source scripts/build_bit.tcl              (W = 16)
#   vivado -mode batch -source scripts/build_bit.tcl -tclargs 32  (W = 32)
# Resultado: out/factorial_basys3_w16.bit y sus reportes en out/.
# Responsable: Alain
# =====================================================================
set root [file normalize [file join [file dirname [info script]] ..]]
set part xc7a35tcpg236-1
set W    16
if {[llength $argv] > 0} { set W [lindex $argv 0] }

set out [file join $root out]
file mkdir $out

create_project -in_memory -part $part
foreach f {factorial_pkg factorial_core arch_tabla arch_cascada arch_secuencial
           arch_variante board_utils top_basys3} {
  read_vhdl [file join $root src $f.vhd]
}
read_xdc [file join $root constr basys3_top.xdc]

synth_design -top top_basys3 -part $part -generic W=$W
opt_design
place_design
route_design

report_utilization    -file [file join $out top_w${W}_util.rpt]
report_timing_summary -file [file join $out top_w${W}_timing.rpt]
report_power          -file [file join $out top_w${W}_power.rpt]
write_bitstream -force [file join $out factorial_basys3_w${W}.bit]

set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
puts ""
puts "Bitstream: [file join $out factorial_basys3_w${W}.bit]"
puts "WNS a 100 MHz: $wns ns  (debe ser >= 0)"
