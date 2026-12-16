SET search_path=pw19,pg_catalog;
-- Esposizione potenziale: coperture esplicite, poi necessario -> dipendente.
-- UNION su (tipo,id) termina anche con cicli; nessuna enumerazione di tutti i percorsi.
CREATE FUNCTION impatto_fornitore(azienda integer,r integer,fornitore integer)
RETURNS TABLE(id_azienda integer,revisione integer,id_fornitore integer,tipo_oggetto text,id_oggetto integer,codice text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 IF NOT EXISTS (SELECT FROM pw19.fornitore_a($1,$2) f WHERE f.id_fornitore=$3 AND f.stato_record='attivo') THEN
  RAISE EXCEPTION 'PW_EXPORT fornitore assente o ritirato nella revisione' USING ERRCODE='22023';
 END IF;
 RETURN QUERY
 WITH RECURSIVE
 -- Si parte dalle coperture del fornitore e si risale a chi usa le risorse coinvolte.
 -- Tutte le letture usano la stessa azienda/revisione, evitando percorsi fra epoche diverse.
 forniture AS (SELECT f.id_fornitura FROM pw19.fornitura_a($1,$2) f WHERE f.stato_record='attivo' AND f.id_fornitore=$3),
 semi(tipo,id) AS (
  SELECT 'asset'::text,c.id_asset FROM pw19.copertura_asset_a($1,$2) c JOIN forniture f ON f.id_fornitura=c.id_fornitura WHERE c.stato_record='attivo'
  UNION SELECT 'servizio',c.id_servizio FROM pw19.copertura_servizio_a($1,$2) c JOIN forniture f ON f.id_fornitura=c.id_fornitura WHERE c.stato_record='attivo'
 -- Un guasto della risorsa necessaria può coinvolgere il dipendente, non il contrario.
 -- Il supporto propaga dall’asset al servizio; non collega automaticamente due asset.
 ), archi(tipo_da,id_da,tipo_a,id_a) AS (
  SELECT 'asset'::text,d.id_necessario,'asset'::text,d.id_dipendente FROM pw19.dipendenza_asset_a($1,$2) d WHERE d.stato_record='attivo'
  UNION ALL SELECT 'servizio',d.id_necessario,'servizio',d.id_dipendente FROM pw19.dipendenza_servizio_a($1,$2) d WHERE d.stato_record='attivo'
  UNION ALL SELECT 'asset',s.id_asset,'servizio',s.id_servizio FROM pw19.supporto_a($1,$2) s WHERE s.stato_record='attivo'
 ), raggiunti(tipo,id) AS (
  SELECT * FROM semi
  UNION SELECT e.tipo_a,e.id_a FROM raggiunti n JOIN archi e ON e.tipo_da=n.tipo AND e.id_da=n.id
 ), oggetti(tipo,id,codice) AS (
  SELECT 'asset'::text,x.id_asset,x.codice FROM pw19.asset_a($1,$2) x WHERE x.stato_record='attivo'
  UNION ALL SELECT 'servizio',x.id_servizio,x.codice FROM pw19.servizio_a($1,$2) x WHERE x.stato_record='attivo'
 )
 -- Ogni oggetto compare una sola volta. Il risultato indica esposizione potenziale,
 -- senza stimare durata del fermo, probabilità o efficacia di eventuali alternative.
 SELECT $1,$2,$3,n.tipo,n.id,o.codice FROM raggiunti n JOIN oggetti o ON o.tipo=n.tipo AND o.id=n.id;
END $$;
