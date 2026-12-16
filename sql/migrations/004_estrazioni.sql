-- Generato da scripts/genera_estrazioni.py. Nessuna tabella aggiunta.

SET search_path=pw19,pg_catalog;

-- x01_asset_critici: una riga per la chiave id_asset.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x01_asset_critici(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_asset integer, codice text, nome text, tipo text, c smallint, i smallint, a smallint, scenario_impatto text, motivazione_ci text, data_valutazione date, riferimento_evidenza text, metodo_ci text, criticita smallint, id_responsabile_principale integer)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_asset AS id_asset, x.codice AS codice, x.nome AS nome, x.tipo AS tipo, x.c AS c, x.i AS i, x.a AS a, x.scenario_impatto AS scenario_impatto, x.motivazione_ci AS motivazione_ci, x.data_valutazione AS data_valutazione, x.riferimento_evidenza AS riferimento_evidenza, 'CI-1/v1'::text AS metodo_ci, greatest(x.c,x.i,x.a) AS criticita, ia.id_persona AS id_responsabile_principale FROM pw19.asset_a($1,$2) x LEFT JOIN pw19.incarico_asset_a($1,$2) ia ON ia.id_asset=x.id_asset AND ia.stato_record='attivo' AND ia.ruolo='responsabile_principale' WHERE x.stato_record='attivo' AND x.stato_operativo='in_esercizio' AND pw19._ci_completo(to_jsonb(x)) AND greatest(x.c,x.i,x.a)>=3;
END $$;

-- x02_servizi: una riga per la chiave id_servizio.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x02_servizi(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_servizio integer, codice text, nome text, descrizione text, natura text, destinatari text, stato_operativo text, id_macroarea integer, categoria_assegnata text, data_valutazione date, motivazione_categoria text, riferimento_evidenza text, edizione_modello text, codice_macroarea text, macroarea text, categoria_preassegnata text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_servizio AS id_servizio, x.codice AS codice, x.nome AS nome, x.descrizione AS descrizione, x.natura AS natura, x.destinatari AS destinatari, x.stato_operativo AS stato_operativo, x.id_macroarea AS id_macroarea, x.categoria_assegnata AS categoria_assegnata, x.data_valutazione AS data_valutazione, x.motivazione_categoria AS motivazione_categoria, x.riferimento_evidenza AS riferimento_evidenza, m.edizione_modello AS edizione_modello, m.codice_macroarea AS codice_macroarea, m.denominazione AS macroarea, m.categoria_preassegnata AS categoria_preassegnata FROM pw19.servizio_a($1,$2) x LEFT JOIN pw19.macroarea m ON m.id_macroarea=x.id_macroarea WHERE x.stato_record='attivo';
END $$;

-- x03_fornitori: una riga per la chiave id_fornitore.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x03_fornitori(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_fornitore integer, codice text, denominazione text, paese text, identificativo_fiscale text, stato_fiscale text, motivo_assenza text, criterio_ict text, criterio_impatto text, motivazione_ict text, motivazione_impatto text, data_esame date, riferimento_evidenza text, stato_esame text, contesto_modificato_in integer, esito_derivato text, esito_aggiornato text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_fornitore AS id_fornitore, x.codice AS codice, x.denominazione AS denominazione, x.paese AS paese, x.identificativo_fiscale AS identificativo_fiscale, x.stato_fiscale AS stato_fiscale, x.motivo_assenza AS motivo_assenza, x.criterio_ict AS criterio_ict, x.criterio_impatto AS criterio_impatto, x.motivazione_ict AS motivazione_ict, x.motivazione_impatto AS motivazione_impatto, x.data_esame AS data_esame, x.riferimento_evidenza AS riferimento_evidenza, x.stato_esame AS stato_esame, x.contesto_modificato_in AS contesto_modificato_in, pw19._rilevanza(to_jsonb(x)) AS esito_derivato, CASE WHEN x.stato_esame='esaminato' THEN pw19._rilevanza(to_jsonb(x)) ELSE 'ignoto' END AS esito_aggiornato FROM pw19.fornitore_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x04_forniture: una riga per la chiave id_fornitura.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x04_forniture(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_fornitura integer, codice text, id_fornitore integer, oggetto text, descrizione text, natura text, stato_operativo text, riferimento_accordo text, stato_cpv text, motivo_cpv text, id_persona_referente integer)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_fornitura AS id_fornitura, x.codice AS codice, x.id_fornitore AS id_fornitore, x.oggetto AS oggetto, x.descrizione AS descrizione, x.natura AS natura, x.stato_operativo AS stato_operativo, x.riferimento_accordo AS riferimento_accordo, x.stato_cpv AS stato_cpv, x.motivo_cpv AS motivo_cpv, x.id_persona_referente AS id_persona_referente FROM pw19.fornitura_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x05_cpv_forniture: una riga per la chiave id_fornitura_cpv.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x05_cpv_forniture(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_fornitura_cpv integer, id_fornitura integer, edizione_cpv text, codice_completo text, motivazione_pertinenza text, denominazione_cpv text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_fornitura_cpv AS id_fornitura_cpv, x.id_fornitura AS id_fornitura, x.edizione_cpv AS edizione_cpv, x.codice_completo AS codice_completo, x.motivazione_pertinenza AS motivazione_pertinenza, c.denominazione AS denominazione_cpv FROM pw19.fornitura_cpv_a($1,$2) x JOIN pw19.codice_cpv c ON c.edizione_cpv=x.edizione_cpv AND c.codice_completo=x.codice_completo WHERE x.stato_record='attivo';
END $$;

-- x06_coperture_asset: una riga per la chiave id_copertura_asset.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x06_coperture_asset(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_copertura_asset integer, id_fornitura integer, id_asset integer, funzione text, condizioni text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_copertura_asset AS id_copertura_asset, x.id_fornitura AS id_fornitura, x.id_asset AS id_asset, x.funzione AS funzione, x.condizioni AS condizioni FROM pw19.copertura_asset_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x06_coperture_servizi: una riga per la chiave id_copertura_servizio.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x06_coperture_servizi(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_copertura_servizio integer, id_fornitura integer, id_servizio integer, funzione text, condizioni text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_copertura_servizio AS id_copertura_servizio, x.id_fornitura AS id_fornitura, x.id_servizio AS id_servizio, x.funzione AS funzione, x.condizioni AS condizioni FROM pw19.copertura_servizio_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x07_supporti: una riga per la chiave id_supporto.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x07_supporti(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_supporto integer, id_servizio integer, id_asset integer, funzione text, modalita text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_supporto AS id_supporto, x.id_servizio AS id_servizio, x.id_asset AS id_asset, x.funzione AS funzione, x.modalita AS modalita FROM pw19.supporto_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x08_dipendenze_asset: una riga per la chiave id_dipendenza_asset.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x08_dipendenze_asset(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_dipendenza_asset integer, id_dipendente integer, id_necessario integer, natura text, descrizione text, condizione text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_dipendenza_asset AS id_dipendenza_asset, x.id_dipendente AS id_dipendente, x.id_necessario AS id_necessario, x.natura AS natura, x.descrizione AS descrizione, x.condizione AS condizione FROM pw19.dipendenza_asset_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x08_dipendenze_servizi: una riga per la chiave id_dipendenza_servizio.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x08_dipendenze_servizi(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_dipendenza_servizio integer, id_dipendente integer, id_necessario integer, natura text, descrizione text, condizione text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_dipendenza_servizio AS id_dipendenza_servizio, x.id_dipendente AS id_dipendente, x.id_necessario AS id_necessario, x.natura AS natura, x.descrizione AS descrizione, x.condizione AS condizione FROM pw19.dipendenza_servizio_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x09_incarichi_asset: una riga per la chiave id_incarico_asset.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x09_incarichi_asset(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_incarico_asset integer, id_asset integer, id_persona integer, ruolo text, descrizione_mandato text, riferimento_designazione text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_incarico_asset AS id_incarico_asset, x.id_asset AS id_asset, x.id_persona AS id_persona, x.ruolo AS ruolo, x.descrizione_mandato AS descrizione_mandato, x.riferimento_designazione AS riferimento_designazione FROM pw19.incarico_asset_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x09_incarichi_servizi: una riga per la chiave id_incarico_servizio.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x09_incarichi_servizi(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_incarico_servizio integer, id_servizio integer, id_persona integer, descrizione_mandato text, riferimento_designazione text, ruolo text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_incarico_servizio AS id_incarico_servizio, x.id_servizio AS id_servizio, x.id_persona AS id_persona, x.descrizione_mandato AS descrizione_mandato, x.riferimento_designazione AS riferimento_designazione, 'responsabile_principale'::text AS ruolo FROM pw19.incarico_servizio_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x09_incarichi_azienda: una riga per la chiave id_incarico_azienda.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x09_incarichi_azienda(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_incarico_azienda integer, id_persona integer, ruolo text, descrizione_mandato text, riferimento_designazione text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_incarico_azienda AS id_incarico_azienda, x.id_persona AS id_persona, x.ruolo AS ruolo, x.descrizione_mandato AS descrizione_mandato, x.riferimento_designazione AS riferimento_designazione FROM pw19.incarico_azienda_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

-- x10_contatti: una riga per la chiave id_persona.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x10_contatti(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_persona integer, codice text, nome_visualizzato text, email_professionale text, telefono_professionale text, id_fornitore_affiliazione integer)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_persona AS id_persona, x.codice AS codice, x.nome_visualizzato AS nome_visualizzato, x.email_professionale AS email_professionale, x.telefono_professionale AS telefono_professionale, x.id_fornitore_affiliazione AS id_fornitore_affiliazione FROM pw19.persona_a($1,$2) x  WHERE x.stato_record='attivo' AND x.id_persona IN (SELECT q.id_persona FROM pw19.incarico_asset_a($1,$2) q WHERE q.stato_record='attivo' UNION SELECT q.id_persona FROM pw19.incarico_servizio_a($1,$2) q WHERE q.stato_record='attivo' UNION SELECT q.id_persona FROM pw19.incarico_azienda_a($1,$2) q WHERE q.stato_record='attivo' UNION SELECT q.id_persona_referente FROM pw19.fornitura_a($1,$2) q WHERE q.stato_record='attivo');
END $$;

-- x11_anomalie: una riga per la chiave regola, tipo, id, gravita, messaggio.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x11_anomalie(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, regola text, tipo text, id integer, gravita text, messaggio text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1,$2,x.regola,x.tipo,x.id,x.gravita,x.messaggio FROM pw19.diagnostica($1,$2) x;
END $$;

-- x12_asset: una riga per la chiave id_asset.
-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.

CREATE FUNCTION x12_asset(azienda integer,r integer) RETURNS TABLE(id_azienda integer, revisione integer, id_asset integer, codice text, nome text, descrizione text, tipo text, stato_operativo text, regime_utilizzo text, nota_titolarita text, c smallint, i smallint, a smallint, scenario_impatto text, motivazione_ci text, data_valutazione date, riferimento_evidenza text, metodo_ci text, criticita smallint, esito_ci text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT $1 AS id_azienda, $2 AS revisione, x.id_asset AS id_asset, x.codice AS codice, x.nome AS nome, x.descrizione AS descrizione, x.tipo AS tipo, x.stato_operativo AS stato_operativo, x.regime_utilizzo AS regime_utilizzo, x.nota_titolarita AS nota_titolarita, x.c AS c, x.i AS i, x.a AS a, x.scenario_impatto AS scenario_impatto, x.motivazione_ci AS motivazione_ci, x.data_valutazione AS data_valutazione, x.riferimento_evidenza AS riferimento_evidenza, 'CI-1/v1'::text AS metodo_ci, CASE WHEN pw19._ci_completo(to_jsonb(x)) THEN greatest(x.c,x.i,x.a) END AS criticita, CASE WHEN NOT pw19._ci_completo(to_jsonb(x)) THEN 'ignoto' WHEN greatest(x.c,x.i,x.a)>=3 THEN 'critico' ELSE 'non_critico' END AS esito_ci FROM pw19.asset_a($1,$2) x  WHERE x.stato_record='attivo';
END $$;

CREATE FUNCTION fornitori_rilevanti(azienda integer,r integer)
RETURNS TABLE(id_azienda integer, revisione integer, id_fornitore integer, codice text, denominazione text, paese text, identificativo_fiscale text, stato_fiscale text, motivo_assenza text, criterio_ict text, criterio_impatto text, motivazione_ict text, motivazione_impatto text, data_esame date, riferimento_evidenza text, stato_esame text, contesto_modificato_in integer, esito_derivato text, esito_aggiornato text) LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT * FROM pw19.x03_fornitori($1,$2) x WHERE x.esito_aggiornato='si';
END $$;
