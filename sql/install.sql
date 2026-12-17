\set ON_ERROR_STOP on
-- Installazione unica, atomica, in database dedicato vuoto. Non effettua reset.
BEGIN;
\ir ruoli.sql
CREATE SCHEMA pw19 AUTHORIZATION pw19_owner;
SET ROLE pw19_owner;
-- Le funzioni non diventano eseguibili da tutti: i permessi vengono concessi
-- esplicitamente a lettore e scrittore dopo la creazione degli oggetti.
ALTER DEFAULT PRIVILEGES IN SCHEMA pw19 REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
\ir migrations/001_schema.sql
\ir migrations/002_api.sql
\ir migrations/003_diagnostica.sql
\ir migrations/004_estrazioni.sql
\ir migrations/005_impatto.sql
\ir seed/reference/cataloghi.sql
REVOKE ALL ON ALL TABLES IN SCHEMA pw19 FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA pw19 FROM PUBLIC;
GRANT USAGE ON SCHEMA pw19 TO pw19_reader,pw19_writer;
GRANT SELECT ON ALL TABLES IN SCHEMA pw19 TO pw19_reader;
GRANT EXECUTE ON FUNCTION pw19.scrivi_revisione(integer,integer,text,jsonb,jsonb,boolean) TO pw19_writer;
GRANT EXECUTE ON FUNCTION pw19.fotografia(integer,integer),pw19.diagnostica(integer,integer),pw19.verifica_completezza(integer,integer) TO pw19_reader;
-- Le letture tipizzate chiamano il controllo di revisione (sola lettura).
GRANT EXECUTE ON FUNCTION pw19._require_revision(integer,integer) TO pw19_reader;
DO $$ DECLARE t text; BEGIN
  FOR t IN SELECT jsonb_object_keys(pw19._meta()) LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION pw19.%I(integer,integer) TO pw19_reader',t||'_a');
  END LOOP;
END $$;
\ir grants_export.sql
\ir migrations/006_profilo_fornitori.sql
RESET ROLE;
COMMIT;
