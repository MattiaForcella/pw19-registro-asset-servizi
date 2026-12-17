\set ON_ERROR_STOP on
-- Solo per database già aggiornati alla migrazione 005.
BEGIN;
SET ROLE pw19_owner;
\ir migrations/006_profilo_fornitori.sql
RESET ROLE;
COMMIT;
