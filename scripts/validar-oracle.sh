#!/usr/bin/env bash
set -euo pipefail
# Solo datos ficticios y una instancia descartable; no se publica ningun puerto.
# Ejecutar desde la raiz del repositorio con Docker disponible.
name="pf-oracle-${RANDOM}-$$"
root_pw="Aa1$(openssl rand -hex 12)"
owner_pw="Aa1$(openssl rand -hex 12)"
proc_pw="Aa1$(openssl rand -hex 12)"
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
  for pw in "$root_pw" "$owner_pw" "$proc_pw"; do echo "::add-mask::$pw"; done
fi
log="$(mktemp)"
trap 'docker rm -f "$name" >/dev/null 2>&1 || true; rm -f "$log"' EXIT

docker run -d --name "$name" -e ORACLE_PASSWORD="$root_pw" gvenzl/oracle-free:23-slim-faststart >/dev/null
ready=false
for i in $(seq 1 120); do
  if docker exec "$name" healthcheck.sh >/dev/null 2>&1; then ready=true; break; fi
  sleep 5
done
if [[ "$ready" != true ]]; then echo "Oracle no inicio a tiempo."; exit 1; fi
docker cp sql "$name:/tmp/pf_sql"
docker exec -i "$name" sqlplus -s /nolog <<SQL | tee "$log"
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
SET ECHO OFF
SET VERIFY OFF
CONNECT / AS SYSDBA
ALTER SESSION SET CONTAINER = FREEPDB1;
DEFINE pf_owner_password = "$owner_pw"
DEFINE pf_processor_password = "$proc_pw"
@/tmp/pf_sql/00_admin.sql
CONNECT pf_bib_owner/"$owner_pw"@//localhost:1521/FREEPDB1
@/tmp/pf_sql/01_esquema.sql
@/tmp/pf_sql/02_datos_demo.sql
CONNECT pf_bib_processor/"$proc_pw"@//localhost:1521/FREEPDB1
@/tmp/pf_sql/03_procesador.sql
@/tmp/pf_sql/04_generar_reporte.sql 2025-03-01
@/tmp/pf_sql/04_generar_reporte.sql 2025-03-01
@/tmp/pf_sql/06_validar.sql
CONNECT pf_bib_owner/"$owner_pw"@//localhost:1521/FREEPDB1
@/tmp/pf_sql/05_planes.sql
@/tmp/pf_sql/07_validar_propietario.sql
EXIT SUCCESS
SQL
if grep -Eq '^SP2-[0-9]+:' "$log"; then echo "Error de SQL*Plus"; exit 1; fi
grep -q "^VALIDACION_PROCESADOR_OK" "$log"
grep -q "^VALIDACION_PROPIETARIO_OK" "$log"
echo "VALIDACION_ORACLE_OK"
