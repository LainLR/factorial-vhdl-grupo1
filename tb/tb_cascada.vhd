-- =====================================================================
-- tb_cascada.vhd  -  Banco de pruebas de la arquitectura "cascada"
-- Reutiliza el banco generico tb_factorial con ARCH = 1.
-- Para la prueba de 32 bits: cambiar el valor por defecto de W a 32, o
-- en la consola Tcl de Vivado:
--   set_property -name {xsim.elaborate.xelab.more_options} \
--     -value {-generic_top "W=32"} -objects [get_filesets sim_1]
-- =====================================================================
entity tb_cascada is
  generic ( W : positive := 16 );
end entity;

architecture sim of tb_cascada is
begin
  u : entity work.tb_factorial generic map (ARCH => 1, W => W);
end architecture;
