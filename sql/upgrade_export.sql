\set ON_ERROR_STOP on
-- Estensione una tantum del nucleo già installato; nessun reset o dato riscritto.
BEGIN;
SET ROLE pw19_owner;
\ir migrations/004_estrazioni.sql
\ir migrations/005_impatto.sql
\ir grants_export.sql
\ir migrations/006_profilo_fornitori.sql
RESET ROLE;
COMMIT;
