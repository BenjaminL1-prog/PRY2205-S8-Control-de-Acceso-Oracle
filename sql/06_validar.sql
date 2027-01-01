WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
SET SERVEROUTPUT ON
-- Como procesador, despues de ejecutar 04 dos veces con el mismo mes.
DECLARE
  n NUMBER;
  total NUMBER;
  PROCEDURE comprobar(condicion BOOLEAN, mensaje VARCHAR2) IS
  BEGIN
    IF condicion IS NULL OR NOT condicion THEN RAISE_APPLICATION_ERROR(-20010,mensaje); END IF;
    DBMS_OUTPUT.PUT_LINE('OK: ' || mensaje);
  END;
BEGIN
  SELECT COUNT(*), SUM(multa) INTO n,total FROM pf_detalle WHERE periodo = DATE '2025-03-01';
  comprobar(n = 6 AND total = 4300, '6 prestamos del mes y multa total 4300');
  SELECT COUNT(*) INTO n FROM pf_detalle WHERE periodo = DATE '2025-03-01' AND prestamo_id = 1 AND multa = 800;
  comprobar(n = 1, 'rebaja de 20 por ciento');
  SELECT COUNT(*) INTO n FROM pf_detalle WHERE periodo = DATE '2025-03-01' AND prestamo_id = 2
      AND estado = 'EN_PLAZO' AND multa = 0;
  comprobar(n = 1, 'devolucion sin atraso');
  SELECT COUNT(*) INTO n FROM pf_detalle WHERE periodo = DATE '2025-03-01' AND prestamo_id = 3
      AND estado = 'PENDIENTE' AND multa IS NULL;
  comprobar(n = 1, 'pendiente sin multa');
  SELECT COUNT(*) INTO n FROM pf_detalle WHERE periodo = DATE '2025-03-01' AND prestamo_id = 5
      AND estado = 'ATRASADO' AND multa IS NULL;
  comprobar(n = 1, 'atraso sin tarifa no se convierte en cero');
  SELECT COUNT(*) INTO n FROM pf_detalle WHERE periodo = DATE '2025-03-01' AND prestamo_id = 7;
  comprobar(n = 0, 'exclusion de limite superior del mes');
  SELECT COUNT(*) INTO n FROM pf_resumen_mensual WHERE periodo = DATE '2025-03-01' AND carrera_id = 1
      AND total_prestamos = 3 AND alumnos_distintos = 2 AND devol_en_plazo = 1
      AND devol_atrasadas = 1 AND pendientes = 1 AND sin_tarifa = 0 AND total_multa = 800;
  comprobar(n = 1, 'resumen Sistemas distingue prestamos y alumnos');
  SELECT COUNT(*) INTO n FROM pf_resumen_mensual WHERE periodo = DATE '2025-03-01' AND carrera_id = 2
      AND total_prestamos = 3 AND alumnos_distintos = 2 AND devol_en_plazo = 0
      AND devol_atrasadas = 3 AND pendientes = 0 AND sin_tarifa = 1 AND total_multa = 3500;
  comprobar(n = 1, 'resumen Diseno');
  BEGIN
    EXECUTE IMMEDIATE 'UPDATE pf_prestamo SET fecha_entrega = NULL WHERE prestamo_id = 1';
    RAISE_APPLICATION_ERROR(-20011, 'El procesador pudo actualizar el origen');
  EXCEPTION WHEN OTHERS THEN
    IF SQLCODE NOT IN (-1031, -942, -41900) THEN RAISE; END IF;
    DBMS_OUTPUT.PUT_LINE('OK: procesador no puede actualizar origen');
  END;
  BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM pf_detalle WHERE prestamo_id = 1';
    RAISE_APPLICATION_ERROR(-20012, 'El procesador pudo borrar detalle');
  EXCEPTION WHEN OTHERS THEN
    IF SQLCODE NOT IN (-1031, -942, -41900) THEN RAISE; END IF;
    DBMS_OUTPUT.PUT_LINE('OK: procesador no puede borrar detalle');
  END;
  BEGIN
    EXECUTE IMMEDIATE 'UPDATE pf_resumen_mensual SET total_multa = 0';
    RAISE_APPLICATION_ERROR(-20013, 'El procesador pudo actualizar resumen');
  EXCEPTION WHEN OTHERS THEN
    IF SQLCODE NOT IN (-1031, -942, -41900, -42399, -1732) THEN RAISE; END IF;
    DBMS_OUTPUT.PUT_LINE('OK: resumen no modificable');
  END;
  ROLLBACK;
END;
/
PROMPT VALIDACION_PROCESADOR_OK
