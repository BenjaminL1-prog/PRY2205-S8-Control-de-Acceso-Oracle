WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
SET LINESIZE 150
SET PAGESIZE 100
-- Como propietario. Mismo filtro y vista antes/despues.
BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'PF_DETALLE', cascade => TRUE);
END;
/
EXPLAIN PLAN SET STATEMENT_ID = 'PF_ANTES' FOR
SELECT * FROM pf_resumen_mensual WHERE periodo = DATE '2025-03-01';
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'PF_ANTES','TYPICAL'));

CREATE INDEX pf_ix_det_periodo ON pf_detalle(periodo, carrera_id);
BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'PF_DETALLE', cascade => TRUE);
END;
/
EXPLAIN PLAN SET STATEMENT_ID = 'PF_DESPUES' FOR
SELECT * FROM pf_resumen_mensual WHERE periodo = DATE '2025-03-01';
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'PF_DESPUES','TYPICAL'));
-- No se exige que el indice sea elegido: seis filas no prueban mejor rendimiento.
