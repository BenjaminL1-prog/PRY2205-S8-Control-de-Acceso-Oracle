WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
-- Datos completamente ficticios y deterministas. Ejecutar una sola vez como propietario.
INSERT INTO pf_carrera VALUES (1, 'Sistemas');
INSERT INTO pf_carrera VALUES (2, 'Diseno');
INSERT INTO pf_alumno VALUES (1, 1);
INSERT INTO pf_alumno VALUES (2, 1);
INSERT INTO pf_alumno VALUES (3, 2);
INSERT INTO pf_alumno VALUES (4, 2);
INSERT INTO pf_libro VALUES (1, 'Introduccion a SQL - Demo');
INSERT INTO pf_libro VALUES (2, 'Modelado relacional - Demo');
INSERT INTO pf_tarifa_multa VALUES (1, 3, 1000);
INSERT INTO pf_tarifa_multa VALUES (4, 7, 2500);
INSERT INTO pf_rebaja_multa VALUES (1, 20);

INSERT INTO pf_prestamo VALUES (1, 1, 1, DATE '2024-03-01', DATE '2024-03-08', DATE '2024-03-10');
INSERT INTO pf_prestamo VALUES (2, 1, 2, DATE '2024-03-05', DATE '2024-03-12', DATE '2024-03-12');
INSERT INTO pf_prestamo VALUES (3, 2, 1, DATE '2024-03-15', DATE '2024-03-22', NULL);
INSERT INTO pf_prestamo VALUES (4, 3, 2, DATE '2024-03-01', DATE '2024-03-08', DATE '2024-03-13');
INSERT INTO pf_prestamo VALUES (5, 3, 1, DATE '2024-03-07', DATE '2024-03-14', DATE '2024-03-28');
INSERT INTO pf_prestamo VALUES (6, 4, 1, DATE '2024-03-31', DATE '2024-04-07', DATE '2024-04-08');
-- Fuera del periodo: no debe aparecer en el reporte.
INSERT INTO pf_prestamo VALUES (7, 4, 2, DATE '2024-04-01', DATE '2024-04-08', DATE '2024-04-08');
COMMIT;
