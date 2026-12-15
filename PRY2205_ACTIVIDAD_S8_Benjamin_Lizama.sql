-- PRY2205 | Semana 8 | DBMS COLLEGE | Oracle XE
-- Ejecutar por bloques (F5). Usar el mismo servicio de la PDB para las tres conexiones.
-- Primera instalacion: el bloque SYS presupone que los usuarios y roles aun no existen.
-- Las contrasenas se solicitan en la ejecucion. No guardarlas en el repositorio.

-- 1. SYS/SYSTEM | Caso 1: usuarios, roles y privilegios de sistema
-- En la instalacion local verificada, SYS abre en CDB$ROOT.
-- Cambiar a XEPDB1 en la sesion SYS antes de crear los usuarios locales.
ALTER SESSION SET CONTAINER = XEPDB1;

SET VERIFY OFF
ACCEPT clave_user1 CHAR PROMPT 'Clave nueva de PRY2205_USER1: ' HIDE
ACCEPT clave_user2 CHAR PROMPT 'Clave nueva de PRY2205_USER2: ' HIDE

CREATE USER PRY2205_USER1 IDENTIFIED BY "&clave_user1"
    DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP QUOTA 25M ON USERS;
CREATE USER PRY2205_USER2 IDENTIFIED BY "&clave_user2"
    DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP;

UNDEFINE clave_user1
UNDEFINE clave_user2

CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_P;

GRANT CREATE SESSION TO PRY2205_USER1, PRY2205_USER2;
GRANT CREATE TABLE, CREATE VIEW, CREATE SYNONYM TO PRY2205_ROL_D;
GRANT CREATE PUBLIC SYNONYM TO PRY2205_USER1;
GRANT CREATE SEQUENCE, CREATE PROCEDURE, CREATE ROLE TO PRY2205_ROL_P;
GRANT PRY2205_ROL_D TO PRY2205_USER1;
GRANT PRY2205_ROL_P TO PRY2205_USER2;

-- 2. PRY2205_USER1 | Cargar el esquema y configurar los accesos
-- En la conexion del propietario, usar el script oficial Forma B.
-- En un esquema nuevo, comenzar en la seccion CREACION DE TABLAS.
-- El bloque DROP del archivo oficial es para reinicializaciones.
-- Antes de poblar, fijar el formato usado por las fechas de ese script:
ALTER SESSION SET NLS_DATE_FORMAT = 'DD/MM/YYYY';
-- Ejecutar ahora el poblamiento oficial y continuar a partir de aqui.
-- El propietario ya puede indexar sus propias tablas.

CREATE PUBLIC SYNONYM S8_PRESTAMO FOR PRY2205_USER1.PRESTAMO;
CREATE PUBLIC SYNONYM S8_LIBRO FOR PRY2205_USER1.LIBRO;
CREATE PUBLIC SYNONYM S8_ALUMNO FOR PRY2205_USER1.ALUMNO;
CREATE PUBLIC SYNONYM S8_CARRERA FOR PRY2205_USER1.CARRERA;
CREATE PUBLIC SYNONYM S8_VALOR_MULTA FOR PRY2205_USER1.VALOR_MULTA_PRESTAMO;
CREATE PUBLIC SYNONYM S8_REBAJA_MULTA FOR PRY2205_USER1.REBAJA_MULTA;
CREATE PUBLIC SYNONYM S8_DETALLE FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;

-- Los sinonimos publicos resuelven nombres. El rol concede acceso efectivo.
GRANT SELECT ON PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON LIBRO TO PRY2205_ROL_P;
GRANT SELECT ON ALUMNO TO PRY2205_ROL_P;
GRANT SELECT ON CARRERA TO PRY2205_ROL_P;
GRANT SELECT ON VALOR_MULTA_PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON REBAJA_MULTA TO PRY2205_ROL_P;
GRANT SELECT, INSERT ON DETALLE_PRESTAMO_MENSUAL TO PRY2205_ROL_P;

CREATE OR REPLACE SYNONYM S8_RES_DETALLE FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;
CREATE OR REPLACE SYNONYM S8_RES_PRESTAMO FOR PRY2205_USER1.PRESTAMO;
CREATE OR REPLACE SYNONYM S8_RES_ALUMNO FOR PRY2205_USER1.ALUMNO;

-- 3. PRY2205_USER2 | Caso 2: detalle mensual
-- Crear la secuencia una vez. Ejecutar el INSERT por cada periodo.
CREATE SEQUENCE SEQ_DET_PRESTAMO_MENSUAL START WITH 1 INCREMENT BY 1
    MAXVALUE 999999 NOCYCLE;

-- Un prestamo pendiente tiene cero dias de atraso de devolucion y multa nula.
-- En rangos superpuestos, prevalece el tramo que comienza mas tarde.
-- Si no hay tarifa para los dias de atraso, se conserva una multa nula.
INSERT INTO S8_DETALLE (
    correlativo, fecha_proceso, prestamoid, libro, ejemplarid,
    alumno, carrera, dias_atraso_devolucion, valor_multa
)
SELECT SEQ_DET_PRESTAMO_MENSUAL.NEXTVAL,
       datos.fecha_proceso, datos.prestamoid, datos.libro, datos.ejemplarid,
       datos.alumno, datos.carrera, datos.dias_atraso,
       ROUND((SELECT MAX(t.valor_multa) KEEP (DENSE_RANK LAST ORDER BY t.cant_dias_ini)
              FROM S8_VALOR_MULTA t
              WHERE datos.dias_atraso BETWEEN t.cant_dias_ini AND t.cant_dias_ter)
             * (1 - datos.rebaja / 100))
FROM (
    SELECT TO_CHAR(SYSDATE, 'MM/YYYY') AS fecha_proceso,
           p.prestamoid, l.nombre_libro AS libro, p.ejemplarid,
           TRIM(a.nombre || ' ' || a.apaterno || ' ' || a.amaterno) AS alumno,
           c.descripcion AS carrera,
           GREATEST(0, NVL(TRUNC(p.fecha_entrega) - TRUNC(p.fecha_termino), 0)) AS dias_atraso,
           NVL(r.porc_rebaja_multa, 0) AS rebaja
    FROM S8_PRESTAMO p
    JOIN S8_LIBRO l ON l.libroid = p.libroid
    JOIN S8_ALUMNO a ON a.alumnoid = p.alumnoid
    JOIN S8_CARRERA c ON c.carreraid = a.carreraid
    LEFT JOIN S8_REBAJA_MULTA r ON r.carreraid = c.carreraid
    WHERE p.fecha_inicio >= ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -12)
      AND p.fecha_inicio < ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -11)
) datos
WHERE NOT EXISTS (
    SELECT 1 FROM S8_DETALLE d
    WHERE d.fecha_proceso = datos.fecha_proceso AND d.prestamoid = datos.prestamoid
);
COMMIT;

SELECT correlativo AS "Correlativo", fecha_proceso AS "Fecha proceso",
       prestamoid AS "ID préstamo", libro AS "Libro", ejemplarid AS "Ejemplar",
       alumno AS "Alumno", carrera AS "Carrera",
       dias_atraso_devolucion AS "Días atraso devolución",
       valor_multa AS "Valor multa"
FROM S8_DETALLE
WHERE fecha_proceso = TO_CHAR(SYSDATE, 'MM/YYYY')
ORDER BY correlativo;

-- 4. PRY2205_USER1 | Caso 3.1: resumen mensual de solo lectura
-- El ID de alumno permite contar personas distintas, incluso si hay homonimos.
-- Un alumno con varias devoluciones puede aparecer en ambas categorias.
CREATE OR REPLACE VIEW VW_RESUMEN_PRESTAMO_MENSUAL AS
SELECT ROW_NUMBER() OVER (
           PARTITION BY d.fecha_proceso ORDER BY d.carrera
       ) AS correlativo,
       d.fecha_proceso,
       d.carrera,
       MAX(matricula.total_alumnos) AS total_alumnos_carrera,
       COUNT(DISTINCT p.alumnoid) AS total_alumnos_solic_libro,
       COUNT(DISTINCT CASE WHEN p.fecha_entrega IS NOT NULL
                           AND d.dias_atraso_devolucion = 0
                           THEN p.alumnoid END) AS total_devol_en_plazo,
       COUNT(DISTINCT CASE WHEN d.dias_atraso_devolucion > 0
                           THEN p.alumnoid END) AS total_devol_fuera_plazo,
       NVL(SUM(d.valor_multa), 0) AS valor_total_multa
FROM S8_RES_DETALLE d
JOIN S8_RES_PRESTAMO p ON p.prestamoid = d.prestamoid
JOIN S8_RES_ALUMNO a ON a.alumnoid = p.alumnoid
JOIN (
    SELECT carreraid, COUNT(*) AS total_alumnos
    FROM S8_RES_ALUMNO
    GROUP BY carreraid
) matricula ON matricula.carreraid = a.carreraid
GROUP BY d.fecha_proceso, d.carrera
WITH READ ONLY;

SELECT *
FROM VW_RESUMEN_PRESTAMO_MENSUAL
WHERE fecha_proceso = TO_CHAR(SYSDATE, 'MM/YYYY')
ORDER BY carrera;

-- 5. PRY2205_USER1 | Caso 3.2: mismo filtro antes y despues del indice
EXPLAIN PLAN SET STATEMENT_ID = 'S8_ANTES' FOR
SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL
WHERE fecha_proceso = TO_CHAR(SYSDATE, 'MM/YYYY')
ORDER BY carrera;

SELECT PLAN_TABLE_OUTPUT FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'S8_ANTES', 'TYPICAL'));

-- La PK comienza por correlativo. Este indice comienza por el filtro mensual
-- y aporta el ID de prestamo necesario para la union.
CREATE INDEX IX_S8_DETALLE_PERIODO ON DETALLE_PRESTAMO_MENSUAL (fecha_proceso, prestamoid);

EXPLAIN PLAN SET STATEMENT_ID = 'S8_DESPUES' FOR
SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL
WHERE fecha_proceso = TO_CHAR(SYSDATE, 'MM/YYYY')
ORDER BY carrera;

SELECT PLAN_TABLE_OUTPUT FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'S8_DESPUES', 'TYPICAL'));


-- Validacion local con el poblamiento Forma B: 370 prestamos de origen,
-- 3 filas de detalle y 3 carreras en el periodo ejecutado.
-- El indice se creo. En esta muestra Oracle no lo eligio para el resumen
-- (costo estimado del plan posterior: 8). No se afirma una mejora medida.

-- Prueba complementaria de rendimiento en Oracle XE
-- Copia aislada: 36.003 filas, 120 meses sinteticos, PK original y
-- estadisticas de la tabla. Se consulto el mismo mes con la misma vista.
-- Antes: INDEX SKIP SCAN sobre la PK, costo total estimado 134.
-- Despues: INDEX RANGE SCAN sobre (fecha_proceso, prestamoid), costo 32.
-- Reduccion del costo estimado: 76,1 %. EXPLAIN PLAN no mide tiempo real.
-- Se retiraron la tabla y la vista de prueba. Se verificaron los 3
-- detalles oficiales y el indice IX_S8_DETALLE_PERIODO visible.
