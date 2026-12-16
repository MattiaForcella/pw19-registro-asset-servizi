\set ON_ERROR_STOP on
-- Installazione unica, atomica, in database dedicato vuoto. Non effettua reset.
BEGIN;
DO $$ DECLARE n text; BEGIN
 FOREACH n IN ARRAY ARRAY['pw19_owner','pw19_reader','pw19_writer'] LOOP
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname=n) THEN
   EXECUTE format('CREATE ROLE %I NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE',n);
  ELSIF EXISTS (SELECT FROM pg_roles WHERE rolname=n AND (rolcanlogin OR rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)) THEN
   RAISE EXCEPTION 'Ruolo preesistente incompatibile: %',n;
  END IF;
 END LOOP;
END $$;
GRANT pw19_reader TO pw19_writer;
CREATE SCHEMA pw19 AUTHORIZATION pw19_owner;
SET ROLE pw19_owner;
ALTER DEFAULT PRIVILEGES IN SCHEMA pw19 REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
\ir migrations/001_schema.sql
\ir migrations/002_api.sql
\ir migrations/003_diagnostica.sql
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
RESET ROLE;
COMMIT;
