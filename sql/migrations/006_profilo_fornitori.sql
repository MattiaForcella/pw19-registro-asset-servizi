-- Preparazione dei dati per il foglio fornitori. I criteri riguardano il
-- fornitore nel suo insieme, anche quando compare con più codici CPV.
CREATE FUNCTION pw19.profilo_acn_fornitori(azienda integer, revisione_richiesta integer)
RETURNS TABLE (
    id_azienda integer, revisione integer, id_fornitore integer,
    paese text, identificativo_fiscale text, denominazione text,
    edizione_cpv text, codice_completo text, criterio_ict text, criterio_impatto text
)
LANGUAGE plpgsql STABLE SECURITY INVOKER
SET search_path = pg_catalog, pw19, pg_temp AS $$
BEGIN
    PERFORM pw19.verifica_completezza($1, $2);
    -- Più forniture dello stesso fornitore possono avere lo stesso CPV.
    RETURN QUERY
    SELECT DISTINCT f.id_azienda, f.revisione, f.id_fornitore,
           f.paese, f.identificativo_fiscale, f.denominazione,
           c.edizione_cpv, c.codice_completo, f.criterio_ict, f.criterio_impatto
    FROM pw19.fornitori_rilevanti($1, $2) f
    JOIN pw19.x04_forniture($1, $2) p
      ON (p.id_azienda, p.revisione, p.id_fornitore) =
         (f.id_azienda, f.revisione, f.id_fornitore)
    JOIN pw19.x05_cpv_forniture($1, $2) c
      ON (c.id_azienda, c.revisione, c.id_fornitura) =
         (p.id_azienda, p.revisione, p.id_fornitura);
END $$;

REVOKE ALL ON FUNCTION pw19.profilo_acn_fornitori(integer, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION pw19.profilo_acn_fornitori(integer, integer) TO pw19_reader;
