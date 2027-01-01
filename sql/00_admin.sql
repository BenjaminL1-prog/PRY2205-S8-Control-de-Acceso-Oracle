-- Ejecutar con SYS o un administrador autorizado, en una PDB de laboratorio NUEVA.
-- Requiere variables SQL*Plus pf_owner_password y pf_processor_password.
-- Para ejecución manual use 00_admin_interactivo.sql.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
SET ECHO OFF
SET VERIFY OFF

BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME') IN ('CDB$ROOT','PDB$SEED') THEN
    RAISE_APPLICATION_ERROR(-20001, 'Cambie a una PDB de laboratorio antes de crear usuarios.');
  END IF;
END;
/

CREATE USER pf_bib_owner IDENTIFIED BY "&pf_owner_password"
  DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP QUOTA 25M ON USERS;
CREATE USER pf_bib_processor IDENTIFIED BY "&pf_processor_password"
  DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP;
CREATE ROLE pf_bib_report_role;

GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW TO pf_bib_owner;
GRANT CREATE SESSION, CREATE SYNONYM, CREATE SEQUENCE TO pf_bib_processor;
GRANT pf_bib_report_role TO pf_bib_processor;

UNDEFINE pf_owner_password
UNDEFINE pf_processor_password
PROMPT Usuarios y rol creados. No se crearon sinonimos publicos.
