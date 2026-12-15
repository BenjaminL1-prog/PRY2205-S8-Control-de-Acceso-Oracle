# PRY2205 · Semana 8 · Control de acceso en Oracle

Actividad sumativa de Consulta de Bases de Datos, Duoc UC. El caso DBMS College aborda la gestión de préstamos y multas de una biblioteca, el control de acceso por roles y la optimización de un informe mensual.

## Contenido

| Caso | Implementación |
| --- | --- |
| 1. Estrategia de seguridad | Usuarios `PRY2205_USER1` y `PRY2205_USER2`, roles, privilegios y sinónimos. |
| 2. Detalle mensual | Inserción del informe de préstamos mediante `INSERT … SELECT`, correlativo generado por secuencia y cálculo de multas y rebajas. |
| 3.1. Resumen mensual | Vista de solo lectura `VW_RESUMEN_PRESTAMO_MENSUAL` con totales por carrera. |
| 3.2. Optimización | Índice sobre período e ID de préstamo y comparación con `EXPLAIN PLAN`. |

## Ejecución en Oracle SQL Developer

1. Abre [PRY2205_ACTIVIDAD_S8.sql](PRY2205_ACTIVIDAD_S8.sql) y ejecuta el bloque de administración como `SYS` en Oracle XE. El script indica cómo cambiar a `XEPDB1` desde `CDB$ROOT`.
2. Conéctate a `XEPDB1` como `PRY2205_USER1`. En el punto indicado del bloque del propietario, carga el script oficial de poblamiento **Forma B**, disponible en el AVA. En una instalación nueva, comienza en la sección de creación de tablas. Completa luego los permisos y sinónimos.
3. Conéctate como `PRY2205_USER2` y ejecuta el bloque del detalle mensual. El período analizado corresponde al mismo mes del año anterior a la ejecución.
4. Vuelve a la conexión `PRY2205_USER1` y ejecuta los bloques de la vista y de comparación de planes.

## Validación

Con los datos oficiales se cargaron 370 préstamos. El período probado generó 3 filas de detalle y un resumen de 3 carreras.

En una copia de prueba de 36.003 filas, Oracle eligió un `INDEX RANGE SCAN` tras crear el índice por período e ID de préstamo. El costo estimado del plan bajó de 134 a 32. El resultado y las consultas para comparar los planes están documentados en el archivo SQL.

