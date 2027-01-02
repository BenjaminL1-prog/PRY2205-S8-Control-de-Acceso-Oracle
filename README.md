# Oracle SQL | Control de acceso y reportes de biblioteca

Laboratorio de bases de datos relacionales basado en una actividad académica de
la carrera de Analista Programador de Duoc UC. Demuestra gestión de accesos,
consultas SQL y PL/SQL, reportes y análisis del plan de ejecución en Oracle.

**Oracle Database · SQL · PL/SQL · SQL*Plus · GitHub Actions**

El laboratorio nuevo es autocontenido: no exige descargar el esquema de la
evaluación ni contiene datos personales. Las tarifas y los préstamos son
ficticios, diseñados para comprobar casos límite. El [SQL académico original](PRY2205_ACTIVIDAD_S8_Benjamin_Lizama.sql)
se conserva como antecedente; requiere el esquema oficial de la asignatura
y no es el script que debe ejecutarse para esta demo.

## Diseño

- **Propietario** (`PF_BIB_OWNER`): crea y administra siete tablas, la vista
  de resumen de solo lectura y el índice del laboratorio.
- **Procesador** (`PF_BIB_PROCESSOR`): accede a las tablas de origen mediante
  un rol de lectura, crea sus propios sinónimos privados y una secuencia,
  e inserta en el detalle mensual. No puede modificar los préstamos, borrar
  el detalle ni actualizar el resumen.
- **Administrador de la PDB**: crea los dos usuarios y el rol, sin
  utilizar roles administrativos para el trabajo diario.

```mermaid
erDiagram
    CARRERA ||--o{ ALUMNO : agrupa
    ALUMNO ||--o{ PRESTAMO : realiza
    LIBRO ||--o{ PRESTAMO : referencia
    CARRERA ||--o| REBAJA_MULTA : aplica
    PRESTAMO ||--o{ DETALLE : genera
    CARRERA ||--o{ DETALLE : clasifica
    ALUMNO ||--o{ DETALLE : identifica
```

La tabla de tarifas define rangos de días. Si se superponen, el tramo con el
inicio más alto prevalece. La clave única del detalle protege contra duplicados
por préstamo y periodo. El reporte registra una **instantánea** del estado al
momento de procesarlo; no actualiza filas ya generadas.

## Ejecutar el laboratorio

Utiliza una instancia **nueva, desechable y sin información real**.

### Opción A: Docker (recomendada para reproducibilidad)

Requiere Docker, Bash y OpenSSL. Desde el repositorio:

```bash
git clone https://github.com/BenjaminL1-prog/PRY2205-S8-Control-de-Acceso-Oracle.git
cd PRY2205-S8-Control-de-Acceso-Oracle
bash scripts/validar-oracle.sh
```

El script usa la imagen comunitaria
[`gvenzl/oracle-free:23-slim-faststart`](https://hub.docker.com/r/gvenzl/oracle-free),
crea una instancia aislada sin publicar puertos y genera contraseñas aleatorias
de un solo uso. El contenedor se elimina al finalizar; no elimina ni toca otros
contenedores. La descarga inicial puede tardar por el tamaño de la imagen.

GitHub Actions ejecuta el mismo procedimiento y falla si una comprobación
SQL no se cumple.

### Opción B: SQL*Plus y una PDB nueva de laboratorio

Oracle XE/Free, con tablas USERS y TEMP disponibles. El administrador debe
conectarse a la PDB de pruebas (por ejemplo XEPDB1 o FREEPDB1) y comprobar
`SHOW CON_NAME`. No utilizar CDB$ROOT ni una base de producción.

Ejecutar en SQL*Plus estos archivos desde la raíz, cambiando de conexión
según se indica. Puede usarse SQL Developer en modo ejecutar script (F5),
pero la validación automática utiliza SQL*Plus.

| Paso | Conexión | Archivo |
| --- | --- | --- |
| 1 | Administrador de la PDB | `@sql/00_admin_interactivo.sql` |
| 2 | PF_BIB_OWNER | `@sql/01_esquema.sql`, `@sql/02_datos_demo.sql` |
| 3 | PF_BIB_PROCESSOR | `@sql/03_procesador.sql` |
| 4 | PF_BIB_PROCESSOR | `@sql/04_generar_reporte.sql 2025-03-01` (dos veces) |
| 5 | PF_BIB_PROCESSOR | `@sql/06_validar.sql` |
| 6 | PF_BIB_OWNER | `@sql/05_planes.sql`, `@sql/07_validar_propietario.sql` |

Las claves se piden de manera oculta y no se versionan; para el laboratorio
utilice contraseñas aleatorias largas alfanuméricas (no espacios, comillas ni
ampersands, por la sustitución de SQL*Plus). Si ya existen los objetos
`PF_*`, use una instancia nueva: los scripts de creación no reinicializan
ni eliminan esquemas existentes. El script de reporte es el único diseñado
para volver a ejecutarse para el mismo periodo.

## Resultado esperado del escenario

El periodo de proceso es marzo de 2025: se analizan los préstamos iniciados
entre el 1 de marzo y el 1 de abril de 2024 (exclusivo). Se incluye una fila
fuera del rango para verificar el límite.

| Carrera | Préstamos | Alumnos distintos | En plazo | Atrasados | Pendientes | Sin tarifa | Multa |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sistemas | 3 | 2 | 1 | 1 | 1 | 0 | 800 |
| Diseño (Diseno en SQL) | 3 | 2 | 0 | 3 | 0 | 1 | 3500 |
| Total | 6 | 4 | 1 | 4 | 1 | 1 | 4300 |

No se cobra una multa a un préstamo pendiente. Una devolución en plazo tiene
multa de 0; un atraso sin tarifa se distingue por una multa nula. No se
confunde el número de devoluciones con el de alumnos distintos.

## Planes de ejecución

`05_planes.sql` compara el mismo filtro mensual mediante `EXPLAIN PLAN` antes
y después de crear el índice `PF_IX_DET_PERIODO`. Se recopilan estadísticas
en ambos escenarios. El optimizador decide si usa el índice.

En la ejecución verificada, Oracle pasó de INDEX SKIP SCAN a INDEX RANGE SCAN
sobre el nuevo índice. El costo total estimado fue 3 en ambos planes. La muestra
tiene solamente seis filas, por lo que no se afirma una mejora de rendimiento: el costo estimado no equivale a tiempo de ejecución.
Las observaciones previas de la evaluación original están documentadas en
su archivo SQL, separadas de este laboratorio.

## Otros ejercicios de SQL

Son prácticas académicas con esquemas de origen independientes; no se han
fusionado ni se presentan como parte del laboratorio ejecutable.

| Tema | Repositorio |
| --- | --- |
| Agregaciones, `GROUP BY`, `HAVING`, `CASE` | [Consultas de propiedades y empleados](https://github.com/BenjaminL1-prog/PRY2205_ACTIVIDAD_S3) |
| Joins y reportes relacionales | [Joins y trabajadores](https://github.com/BenjaminL1-prog/PRY2205-Semana-4-JOINS) |
| Subconsultas, conjuntos y DML | [Reportería de clientes](https://github.com/BenjaminL1-prog/PRY2205-Actividad-S6) |
| Vistas, sinónimos e índices | [Optimización de consultas](https://github.com/BenjaminL1-prog/PRY2205_ACTIVIDAD_S7) |

## Límites

- Laboratorio de desarrollo, no un sistema de multas real.
- El rol del procesador tiene permiso de inserción directa en el detalle.
  En producción se debería encapsular la operación y reforzar auditoría
  y validaciones.
- No se ejecuta ningún script sobre una base de datos personal ni se exige
  compartir credenciales. No se publican datos de otras evaluaciones privadas.

## Autor

Benjamín Lizama — estudiante de Analista Programador, Duoc UC, Chile.
[GitHub](https://github.com/BenjaminL1-prog)
