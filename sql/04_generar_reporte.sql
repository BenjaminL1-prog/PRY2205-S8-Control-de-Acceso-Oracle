WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
SET VERIFY OFF
-- SQL*Plus: @04_generar_reporte.sql 2025-03-01
-- El argumento es un mes de proceso (primer dia, formato YYYY-MM-DD).
-- Se seleccionan los prestamos iniciados en el mismo mes del anio anterior.
DEFINE pf_periodo = '&1'
BEGIN
  IF SYS_CONTEXT('USERENV','SESSION_USER') <> 'PF_BIB_PROCESSOR' THEN
    RAISE_APPLICATION_ERROR(-20003, 'Ejecute como PF_BIB_PROCESSOR.');
  END IF;
  IF TO_DATE('&pf_periodo','FXYYYY-MM-DD') <> TRUNC(TO_DATE('&pf_periodo','FXYYYY-MM-DD'),'MM') THEN
    RAISE_APPLICATION_ERROR(-20004, 'El periodo debe empezar el primer dia del mes.');
  END IF;
END;
/

INSERT INTO pf_detalle (
  detalle_id, periodo, prestamo_id, alumno_id, carrera_id, carrera,
  libro, estado, dias_atraso, multa
)
WITH base AS (
  SELECT TO_DATE('&pf_periodo','FXYYYY-MM-DD') periodo, p.prestamo_id, p.alumno_id,
         c.carrera_id, c.nombre carrera, l.titulo libro,
         CASE WHEN p.fecha_entrega IS NULL THEN 'PENDIENTE'
              WHEN TRUNC(p.fecha_entrega) <= TRUNC(p.fecha_termino) THEN 'EN_PLAZO'
              ELSE 'ATRASADO' END estado,
         GREATEST(0, NVL(TRUNC(p.fecha_entrega) - TRUNC(p.fecha_termino), 0)) dias_atraso,
         NVL(r.porcentaje, 0) rebaja
  FROM pf_prestamo p
  JOIN pf_alumno a ON a.alumno_id = p.alumno_id
  JOIN pf_carrera c ON c.carrera_id = a.carrera_id
  JOIN pf_libro l ON l.libro_id = p.libro_id
  LEFT JOIN pf_rebaja_multa r ON r.carrera_id = c.carrera_id
  WHERE p.fecha_inicio >= ADD_MONTHS(TO_DATE('&pf_periodo','FXYYYY-MM-DD'), -12)
    AND p.fecha_inicio < ADD_MONTHS(TO_DATE('&pf_periodo','FXYYYY-MM-DD'), -11)
)
SELECT pf_seq_detalle.NEXTVAL, b.periodo, b.prestamo_id, b.alumno_id,
       b.carrera_id, b.carrera, b.libro, b.estado, b.dias_atraso,
       CASE WHEN b.estado = 'PENDIENTE' THEN NULL
            WHEN b.estado = 'EN_PLAZO' THEN 0
            ELSE ROUND((SELECT MAX(t.valor) KEEP (DENSE_RANK LAST ORDER BY t.dias_desde)
                        FROM pf_tarifa_multa t
                        WHERE b.dias_atraso BETWEEN t.dias_desde AND t.dias_hasta)
                       * (1 - b.rebaja / 100), 2)
       END
FROM base b
WHERE NOT EXISTS (
  SELECT 1 FROM pf_detalle d WHERE d.prestamo_id = b.prestamo_id AND d.periodo = b.periodo
);

COMMIT;
SELECT prestamo_id, carrera, estado, dias_atraso, multa
FROM pf_detalle WHERE periodo = TO_DATE('&pf_periodo','FXYYYY-MM-DD') ORDER BY prestamo_id;
SELECT carrera, total_prestamos, alumnos_distintos, devol_en_plazo,
       devol_atrasadas, pendientes, sin_tarifa, total_multa
FROM pf_resumen_mensual
WHERE periodo = TO_DATE('&pf_periodo','FXYYYY-MM-DD') ORDER BY carrera_id;
UNDEFINE pf_periodo
