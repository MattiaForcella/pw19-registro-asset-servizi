\set ON_ERROR_STOP on
-- Ruoli globali minimi: riutilizzabili in installazione e ripristino. Nessun LOGIN.
DO $$ DECLARE n text; BEGIN
 FOREACH n IN ARRAY ARRAY['pw19_owner','pw19_reader','pw19_writer'] LOOP
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname=n) THEN
   EXECUTE format('CREATE ROLE %I NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE',n);
  ELSIF EXISTS (SELECT FROM pg_roles WHERE rolname=n AND (rolcanlogin OR rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)) THEN
   RAISE EXCEPTION 'Ruolo preesistente incompatibile: %',n;
  END IF;
 END LOOP;
END $$;
-- Lo scrittore può anche leggere; nessun ruolo applicativo eredita il proprietario.
GRANT pw19_reader TO pw19_writer;
