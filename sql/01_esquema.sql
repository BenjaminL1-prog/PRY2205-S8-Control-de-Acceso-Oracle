WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
SET ECHO OFF

BEGIN
  IF SYS_CONTEXT('USERENV','SESSION_USER') <> 'PF_BIB_OWNER' THEN
    RAISE_APPLICATION_ERROR(-20002, 'Ejecute como PF_BIB_OWNER.');
  END IF;
END;
/

CREATE TABLE pf_carrera (
  carrera_id NUMBER(6) PRIMARY KEY,
  nombre VARCHAR2(100) NOT NULL UNIQUE
);
CREATE TABLE pf_alumno (
  alumno_id NUMBER(6) PRIMARY KEY,
  carrera_id NUMBER(6) NOT NULL REFERENCES pf_carrera(carrera_id)
);
CREATE TABLE pf_libro (
  libro_id NUMBER(6) PRIMARY KEY,
  titulo VARCHAR2(160) NOT NULL
);
CREATE TABLE pf_prestamo (
  prestamo_id NUMBER(10) PRIMARY KEY,
  alumno_id NUMBER(6) NOT NULL REFERENCES pf_alumno(alumno_id),
  libro_id NUMBER(6) NOT NULL REFERENCES pf_libro(libro_id),
  fecha_inicio DATE NOT NULL,
  fecha_termino DATE NOT NULL,
  fecha_entrega DATE,
  CONSTRAINT pf_ck_fechas CHECK (
    fecha_termino >= fecha_inicio AND (fecha_entrega IS NULL OR fecha_entrega >= fecha_inicio)
  )
);
CREATE TABLE pf_tarifa_multa (
  dias_desde NUMBER(5) PRIMARY KEY CHECK (dias_desde > 0),
  dias_hasta NUMBER(5) NOT NULL,
  valor NUMBER(12,2) NOT NULL CHECK (valor >= 0),
  CONSTRAINT pf_ck_rango_tarifa CHECK (dias_hasta >= dias_desde)
);
CREATE TABLE pf_rebaja_multa (
  carrera_id NUMBER(6) PRIMARY KEY REFERENCES pf_carrera(carrera_id),
  porcentaje NUMBER(5,2) NOT NULL CHECK (porcentaje BETWEEN 0 AND 100)
);
CREATE TABLE pf_detalle (
  detalle_id NUMBER(12) PRIMARY KEY,
  periodo DATE NOT NULL CHECK (periodo = TRUNC(periodo,'MM')),
  prestamo_id NUMBER(10) NOT NULL REFERENCES pf_prestamo(prestamo_id),
  alumno_id NUMBER(6) NOT NULL REFERENCES pf_alumno(alumno_id),
  carrera_id NUMBER(6) NOT NULL REFERENCES pf_carrera(carrera_id),
  carrera VARCHAR2(100) NOT NULL,
  libro VARCHAR2(160) NOT NULL,
  estado VARCHAR2(16) NOT NULL CHECK (estado IN ('PENDIENTE', 'EN_PLAZO', 'ATRASADO')),
  dias_atraso NUMBER(5) NOT NULL CHECK (dias_atraso >= 0),
  multa NUMBER(12,2) CHECK (multa >= 0),
  CONSTRAINT pf_uq_detalle UNIQUE (prestamo_id, periodo),
  CONSTRAINT pf_ck_detalle CHECK (
    (estado = 'PENDIENTE' AND dias_atraso = 0 AND multa IS NULL)
    OR (estado = 'EN_PLAZO' AND dias_atraso = 0 AND multa IS NOT NULL AND multa = 0)
    OR (estado = 'ATRASADO' AND dias_atraso > 0)
  )
);

CREATE OR REPLACE VIEW pf_resumen_mensual AS
SELECT periodo, carrera_id, carrera,
       COUNT(*) total_prestamos,
       COUNT(DISTINCT alumno_id) alumnos_distintos,
       SUM(CASE WHEN estado = 'EN_PLAZO' THEN 1 ELSE 0 END) devol_en_plazo,
       SUM(CASE WHEN estado = 'ATRASADO' THEN 1 ELSE 0 END) devol_atrasadas,
       SUM(CASE WHEN estado = 'PENDIENTE' THEN 1 ELSE 0 END) pendientes,
       SUM(CASE WHEN estado = 'ATRASADO' AND multa IS NULL THEN 1 ELSE 0 END) sin_tarifa,
       NVL(SUM(multa), 0) total_multa
FROM pf_detalle
GROUP BY periodo, carrera_id, carrera
WITH READ ONLY;

GRANT SELECT ON pf_carrera TO pf_bib_report_role;
GRANT SELECT ON pf_alumno TO pf_bib_report_role;
GRANT SELECT ON pf_libro TO pf_bib_report_role;
GRANT SELECT ON pf_prestamo TO pf_bib_report_role;
GRANT SELECT ON pf_tarifa_multa TO pf_bib_report_role;
GRANT SELECT ON pf_rebaja_multa TO pf_bib_report_role;
GRANT SELECT, INSERT ON pf_detalle TO pf_bib_report_role;
GRANT SELECT ON pf_resumen_mensual TO pf_bib_report_role;
