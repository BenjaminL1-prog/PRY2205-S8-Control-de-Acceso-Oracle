-- Ya conectado a la PDB aislada como administrador.
SET ECHO OFF
SET VERIFY OFF
ACCEPT pf_owner_password CHAR PROMPT 'Clave nueva del propietario: ' HIDE
ACCEPT pf_processor_password CHAR PROMPT 'Clave nueva del procesador: ' HIDE
@@00_admin.sql
