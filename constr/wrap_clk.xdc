## =====================================================================
## wrap_clk.xdc  -  Restriccion de reloj para la envoltura de medicion
## (solo se usa en la simulacion posterior a la implementacion; las
## corridas de run_all.tcl generan su propio .xdc con cada periodo).
## =====================================================================
create_clock -period 10.000 -name clk [get_ports clk]
