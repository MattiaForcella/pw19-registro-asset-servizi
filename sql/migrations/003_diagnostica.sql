SET search_path = pw19, pg_catalog;

-- CI-1 richiede punteggi, motivazione, data ed evidenza. Un dato mancante
-- lascia la valutazione ignota, anche se un altro punteggio è già alto.
CREATE FUNCTION _ci_completo(x jsonb) RETURNS boolean LANGUAGE sql IMMUTABLE AS $$
 SELECT (x->>'c' IS NOT NULL AND x->>'i' IS NOT NULL AND x->>'a' IS NOT NULL AND
 x->>'scenario_impatto' IS NOT NULL AND x->>'motivazione_ci' IS NOT NULL AND
 x->>'data_valutazione' IS NOT NULL AND x->>'riferimento_evidenza' IS NOT NULL)
$$;

-- Controllo sintattico minimo: non verifica che la casella esista o riceva messaggi.
CREATE FUNCTION _email(x jsonb) RETURNS boolean LANGUAGE sql IMMUTABLE AS $$
 SELECT coalesce(x->>'email_professionale' ~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$',false)
$$;

-- Combina i due criteri del caso: basta un sì; due no escludono la rilevanza.
-- Lo stato dell’esame viene valutato a parte: un vecchio sì non vale come riesame aggiornato.
CREATE FUNCTION _rilevanza(x jsonb) RETURNS text LANGUAGE sql IMMUTABLE AS $$
 SELECT CASE WHEN x->>'criterio_ict'='si' OR x->>'criterio_impatto'='si' THEN 'si'
 WHEN x->>'criterio_ict'='no' AND x->>'criterio_impatto'='no' THEN 'no' ELSE 'ignoto' END
$$;

-- Diagnosi di cicli ORIENTATI per entrambe le famiglie e tutte le componenti.
-- UNION elimina le coppie già visitate. Due percorsi possono convergere senza formare un ciclo.
-- Il controllo cerca un percorso che ritorna al nodo di partenza.
CREATE FUNCTION _cicli(s jsonb,t text) RETURNS SETOF integer
LANGUAGE sql IMMUTABLE SET search_path=pg_catalog,pw19,pg_temp AS $$
 WITH RECURSIVE edges(u,v) AS (
 SELECT (x->>'id_dipendente')::integer,(x->>'id_necessario')::integer
 FROM pw19._rows(s,t) x WHERE x->>'stato_record'='attivo'
 ), reach(u,v) AS (SELECT * FROM edges UNION SELECT r.u,e.v FROM reach r JOIN edges e ON e.u=r.v)
 SELECT u FROM reach WHERE u=v ORDER BY u
$$;

-- Restituisce una riga per ogni lacuna o avviso nella revisione richiesta.
-- Le lacune possono essere salvate: bloccano l’export controllato, non l’inventario.
-- Le regole sono quelle del prototipo, non una certificazione normativa.
CREATE FUNCTION diagnostica(a integer,r integer)
RETURNS TABLE(regola text,tipo text,id integer,gravita text,messaggio text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
DECLARE s jsonb; x jsonb; p jsonb; f jsonb; t text; k text; c record; v record; azi jsonb; required boolean; ok boolean;
BEGIN
 PERFORM pw19._require_revision(a,r); s=pw19._snapshot(a,r); azi=s->'azienda'->a::text;
 FOR t,k IN SELECT key,value->>'id' FROM jsonb_each(pw19._meta()) LOOP
  FOR x IN SELECT * FROM pw19._rows(s,t) WHERE value->>'stato_record'='attivo' LOOP
   tipo=t; id=(x->>k)::integer; gravita='bloccante';
   IF x->>'stato_operativo'='bozza' THEN regola='V13_BOZZA'; messaggio='Scheda in bozza inclusa nel perimetro'; RETURN NEXT; END IF;
   IF t IN ('azienda','fornitore') AND x->>'stato_fiscale'='da_acquisire' THEN regola='FISCALE'; messaggio='Identificativo fiscale da acquisire'; RETURN NEXT; END IF;
   IF t='asset' THEN
    IF NOT pw19._ci_completo(x) THEN regola='V07_CI'; messaggio='CI incompleto: esito ignoto'; RETURN NEXT; END IF;
    required=x->>'stato_operativo'='in_esercizio' AND pw19._ci_completo(x) AND greatest((x->>'c')::int,(x->>'i')::int,(x->>'a')::int)>=3;
   ELSIF t='servizio' THEN
    SELECT * INTO v FROM pw19.macroarea WHERE id_macroarea=(x->>'id_macroarea')::integer;
    IF v.id_macroarea IS NULL OR v.edizione_modello IS DISTINCT FROM azi->>'modello_servizi' OR x->>'categoria_assegnata' IS NULL OR x->>'data_valutazione' IS NULL OR x->>'motivazione_categoria' IS NULL OR (v.categoria_preassegnata IS DISTINCT FROM x->>'categoria_assegnata' AND x->>'riferimento_evidenza' IS NULL) THEN
     regola='V08_CATEGORIA'; messaggio='Categoria incompleta, edizione incoerente o scostamento senza dossier'; RETURN NEXT;
    END IF;
    required=x->>'stato_operativo'='in_esercizio';
   ELSE required=false;
   END IF;
   IF required THEN
    ok=false;
    FOR p IN SELECT * FROM pw19._rows(s,'incarico_'||t) WHERE value->>'stato_record'='attivo' AND value->>('id_'||t)=id::text AND (t='servizio' OR value->>'ruolo'='responsabile_principale') LOOP
     IF pw19._email(s->'persona'->(p->>'id_persona')) THEN ok=true; END IF;
    END LOOP;
    IF NOT ok THEN regola='V06_RESPONSABILE'; messaggio='Manca responsabile principale con email utilizzabile'; RETURN NEXT; END IF;
   END IF;
   IF t LIKE 'incarico_%' AND NOT pw19._email(s->'persona'->(x->>'id_persona')) THEN regola='V06_CONTATTO'; messaggio='Incarico privo di email utilizzabile'; RETURN NEXT; END IF;
   IF t='fornitore' AND x->>'stato_esame'<>'esaminato' THEN regola='V09_ESAME'; messaggio='Esame assente o da riesaminare; i criteri conservati non sono un esame aggiornato'; RETURN NEXT; END IF;
   IF t='fornitura' THEN
    f=s->'fornitore'->(x->>'id_fornitore'); p=s->'persona'->(x->>'id_persona_referente');
    IF x->>'id_persona_referente' IS NOT NULL AND NOT pw19._email(p) THEN regola='V06_REFERENTE'; messaggio='Referente privo di email utilizzabile'; RETURN NEXT; END IF;
    IF x->>'stato_operativo'='in_essere' AND NOT EXISTS (SELECT FROM pw19._rows(s,'copertura_asset') q WHERE q->>'stato_record'='attivo' AND q->>'id_fornitura'=id::text) AND NOT EXISTS (SELECT FROM pw19._rows(s,'copertura_servizio') q WHERE q->>'stato_record'='attivo' AND q->>'id_fornitura'=id::text) THEN regola='V11_COPERTURA'; messaggio='Fornitura in essere senza copertura'; RETURN NEXT; END IF;
    IF pw19._rilevanza(f)='si' AND NOT pw19._email(p) THEN regola='V11_REFERENTE'; messaggio='Fornitore rilevante: referente utilizzabile mancante'; RETURN NEXT; END IF;
    SELECT EXISTS (SELECT FROM pw19._rows(s,'fornitura_cpv') q WHERE q->>'stato_record'='attivo' AND q->>'id_fornitura'=id::text) INTO ok;
    IF x->>'stato_cpv'='da_acquisire' OR (x->>'stato_cpv'='classificato' AND NOT ok) OR (x->>'stato_cpv'='non_applicabile' AND (ok OR x->>'motivo_cpv' IS NULL)) THEN regola='V11_CPV'; messaggio='CPV mancante o non applicabilità incoerente'; RETURN NEXT; END IF;
   END IF;
  END LOOP;
 END LOOP;
 FOR t IN SELECT unnest(ARRAY['dipendenza_asset','dipendenza_servizio']) LOOP
  FOR c IN SELECT * FROM pw19._cicli(s,t) n LOOP
   regola='V02_CICLO'; tipo=t; id=c.n; gravita='avviso'; messaggio='Nodo appartenente a un ciclo orientato ammesso'; RETURN NEXT;
  END LOOP;
 END LOOP;
END $$;

-- Termina con errore se esiste almeno una lacuna bloccante.
-- Gli avvisi sui cicli ammessi non impediscono da soli il superamento del controllo.
CREATE FUNCTION verifica_completezza(a integer,r integer) RETURNS boolean
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 IF EXISTS (SELECT FROM pw19.diagnostica(a,r) WHERE gravita='bloccante') THEN RAISE EXCEPTION 'PW13 lacune bloccanti: consultare diagnostica' USING ERRCODE='23514'; END IF;
 RETURN true;
END $$;
