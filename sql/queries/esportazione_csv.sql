\set ON_ERROR_STOP on
-- Parametri psql obbligatori, ad esempio -v azienda=1 -v revisione=4.
-- Il client riceve il CSV senza scrivere nel filesystem del server.
COPY (
    SELECT * FROM pw19.profilo_acn_fornitori(:'azienda'::integer, :'revisione'::integer)
    ORDER BY id_fornitore, edizione_cpv COLLATE "C", codice_completo COLLATE "C"
) TO STDOUT WITH (FORMAT CSV, HEADER true, ENCODING 'UTF8');
