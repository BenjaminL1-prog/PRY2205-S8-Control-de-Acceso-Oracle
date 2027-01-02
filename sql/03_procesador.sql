WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
BEGIN
  IF SYS_CONTEXT('USERENV','SESSION_USER') <> 'PF_BIB_PROCESSOR' THEN
    RAISE_APPLICATION_ERROR(-20003, 'Ejecute como PF_BIB_PROCESSOR.');
  END IF;
END;
/
-- Privados: no ocupan el espacio de nombres de otros usuarios.
CREATE SYNONYM pf_carrera FOR pf_bib_owner.pf_carrera;
CREATE SYNONYM pf_alumno FOR pf_bib_owner.pf_alumno;
CREATE SYNONYM pf_libro FOR pf_bib_owner.pf_libro;
CREATE SYNONYM pf_prestamo FOR pf_bib_owner.pf_prestamo;
CREATE SYNONYM pf_tarifa_multa FOR pf_bib_owner.pf_tarifa_multa;
CREATE SYNONYM pf_rebaja_multa FOR pf_bib_owner.pf_rebaja_multa;
CREATE SYNONYM pf_detalle FOR pf_bib_owner.pf_detalle;
CREATE SYNONYM pf_resumen_mensual FOR pf_bib_owner.pf_resumen_mensual;
CREATE SEQUENCE pf_seq_detalle START WITH 1 INCREMENT BY 1 NOCYCLE;
