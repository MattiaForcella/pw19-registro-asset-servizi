SET search_path = pw19, pg_catalog;

-- JSON è solo un parametro/stato di lavoro: il deposito rimane nelle 33 relazioni tipizzate.
CREATE FUNCTION _rows(s jsonb,t text) RETURNS TABLE(value jsonb)
LANGUAGE sql IMMUTABLE AS $$ SELECT value FROM jsonb_each(coalesce(s->t,'{}'::jsonb)) $$;

CREATE FUNCTION _different(x jsonb,y jsonb,fields text[]) RETURNS boolean
LANGUAGE sql IMMUTABLE AS $$ SELECT EXISTS (SELECT FROM unnest(fields) f WHERE x->f IS DISTINCT FROM y->f) $$;

-- Ricostruisce tutte le famiglie alla stessa revisione. La revisione 0 indica
-- lo stato vuoto usato soltanto prima della prima registrazione aziendale.
CREATE FUNCTION _snapshot(a integer,r integer) RETURNS jsonb
LANGUAGE plpgsql STABLE SET search_path=pg_catalog,pw19,pg_temp AS $$
DECLARE result jsonb='{}'; t text; v jsonb; k text;
BEGIN
  FOR t,k IN SELECT key,value->>'id' FROM jsonb_each(pw19._meta()) LOOP
    IF r=0 THEN v='{}'; ELSE
      EXECUTE format('SELECT coalesce(jsonb_object_agg(x.%I::text,to_jsonb(x)),''{}''::jsonb) FROM pw19.%I($1,$2) x',k,t||'_a') INTO v USING a,r;
    END IF;
    result=jsonb_set(result,ARRAY[t],v);
  END LOOP;
  RETURN result;
END $$;

-- Lettura pubblica: una fotografia raccoglie lo stato di una sola azienda
-- a una revisione esistente, comprese le schede ritirate.
CREATE FUNCTION fotografia(a integer,r integer) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN PERFORM pw19._require_revision(a,r); RETURN pw19._snapshot(a,r); END $$;

-- Per decidere quali esami rifare, i collegamenti si percorrono nei due versi.
-- Questa componente non è la ricerca di impatto orientata di 005_impatto.sql.
-- I prefissi A:/S: distinguono asset e servizi con lo stesso ID; UNION evita cicli infiniti.
CREATE FUNCTION _component(s jsonb,seeds text[]) RETURNS text[]
LANGUAGE sql IMMUTABLE SET search_path=pg_catalog,pw19,pg_temp AS $$
WITH RECURSIVE nodes(n) AS (
 SELECT 'A:'||(x->>'id_asset') FROM pw19._rows(s,'asset') x WHERE x->>'stato_record'='attivo'
 UNION SELECT 'S:'||(x->>'id_servizio') FROM pw19._rows(s,'servizio') x WHERE x->>'stato_record'='attivo'
), raw_edges(u,v) AS (
 SELECT 'A:'||(x->>'id_asset'),'S:'||(x->>'id_servizio') FROM pw19._rows(s,'supporto') x WHERE x->>'stato_record'='attivo'
 UNION ALL SELECT 'A:'||(x->>'id_dipendente'),'A:'||(x->>'id_necessario') FROM pw19._rows(s,'dipendenza_asset') x WHERE x->>'stato_record'='attivo'
 UNION ALL SELECT 'S:'||(x->>'id_dipendente'),'S:'||(x->>'id_necessario') FROM pw19._rows(s,'dipendenza_servizio') x WHERE x->>'stato_record'='attivo'
), edges(u,v) AS (
 SELECT u,v FROM raw_edges WHERE u IN (SELECT n FROM nodes) AND v IN (SELECT n FROM nodes)
 UNION SELECT v,u FROM raw_edges WHERE u IN (SELECT n FROM nodes) AND v IN (SELECT n FROM nodes)
), walk(n) AS (
 SELECT n FROM nodes WHERE n=ANY(seeds)
 UNION SELECT e.v FROM walk w JOIN edges e ON e.u=w.n
) SELECT coalesce(array_agg(n ORDER BY n),'{}'::text[]) FROM walk
$$;

-- Dalla componente raggiunta risale alle forniture attive e ai loro fornitori.
CREATE FUNCTION _suppliers(s jsonb,nodes text[]) RETURNS text[]
LANGUAGE sql IMMUTABLE SET search_path=pg_catalog,pw19,pg_temp AS $$
SELECT coalesce(array_agg(DISTINCT f->>'id_fornitore'),'{}'::text[])
FROM pw19._rows(s,'fornitura') f WHERE f->>'stato_record'='attivo' AND (
 EXISTS (SELECT FROM pw19._rows(s,'copertura_asset') c WHERE c->>'stato_record'='attivo' AND c->>'id_fornitura'=f->>'id_fornitura' AND ('A:'||(c->>'id_asset'))=ANY(nodes))
 OR EXISTS (SELECT FROM pw19._rows(s,'copertura_servizio') c WHERE c->>'stato_record'='attivo' AND c->>'id_fornitura'=f->>'id_fornitura' AND ('S:'||(c->>'id_servizio'))=ANY(nodes)))
$$;

-- Verifica lo stato finale proposto, prima di salvarlo. Una FK garantisce
-- che un’identità esista; qui si controlla anche che sia attiva nella fotografia.
-- Unicità degli incarichi e dei legami si valutano su questa stessa fotografia.
CREATE FUNCTION _validate(s jsonb,a integer) RETURNS void
LANGUAGE plpgsql SET search_path=pg_catalog,pw19,pg_temp AS $$
DECLARE t text; m jsonb; x jsonb; ref jsonb; target jsonb; u jsonb; k text; seen text[]; token text; f jsonb; p jsonb;
BEGIN
 FOR t,m IN SELECT * FROM jsonb_each(pw19._meta()) LOOP
  FOR x IN SELECT * FROM pw19._rows(s,t) LOOP
   IF (x->>'id_azienda')::integer IS DISTINCT FROM a THEN RAISE EXCEPTION 'PW01 azienda incoerente in %: %',t,x; END IF;
   IF x->>'stato_record'='attivo' THEN
    IF t<>'azienda' AND s->'azienda'->a::text->>'stato_record' IS DISTINCT FROM 'attivo' THEN RAISE EXCEPTION 'PW03 azienda ritirata'; END IF;
    FOR ref IN SELECT value FROM jsonb_array_elements(m->'references') LOOP
     IF ref->>'target'='codice_cpv' THEN CONTINUE; END IF;
     target=s->(ref->>'target')->(x->>(ref->>'column'));
     IF target->>'stato_record' IS DISTINCT FROM 'attivo' THEN RAISE EXCEPTION 'PW03 estremo inattivo %.%',t,ref->>'column' USING ERRCODE='23514'; END IF;
    END LOOP;
    IF t='persona' AND x->>'id_fornitore_affiliazione' IS NOT NULL AND s->'fornitore'->(x->>'id_fornitore_affiliazione')->>'stato_record' IS DISTINCT FROM 'attivo' THEN
      RAISE EXCEPTION 'PW03 affiliazione inattiva' USING ERRCODE='23514';
    END IF;
    IF t='fornitura' AND x->>'id_persona_referente' IS NOT NULL THEN
      p=s->'persona'->(x->>'id_persona_referente');
      IF p->>'stato_record' IS DISTINCT FROM 'attivo' OR (p->>'id_fornitore_affiliazione' IS NOT NULL AND p->>'id_fornitore_affiliazione' IS DISTINCT FROM x->>'id_fornitore') THEN
        RAISE EXCEPTION 'PW04 referente inattivo o affiliato ad altro fornitore' USING ERRCODE='23514';
      END IF;
    END IF;
    IF t LIKE 'incarico_%' AND (t='incarico_servizio' OR x->>'ruolo'='responsabile_principale') AND s->'persona'->(x->>'id_persona')->>'id_fornitore_affiliazione' IS NOT NULL THEN
      RAISE EXCEPTION 'PW04 responsabile principale esterno' USING ERRCODE='23514';
    END IF;
   END IF;
  END LOOP;
 END LOOP;
 FOR u IN SELECT value FROM jsonb_array_elements(pw19._uniqueness()) LOOP
  seen='{}';
  FOR x IN SELECT * FROM pw19._rows(s,u->>'table') WHERE value->>'stato_record'='attivo' LOOP
   SELECT jsonb_agg(x->c ORDER BY ord)::text INTO token FROM jsonb_array_elements_text(u->'columns') WITH ORDINALITY z(c,ord);
   IF token=ANY(seen) THEN RAISE EXCEPTION 'PW02 % associazione attiva duplicata',u->>'id' USING ERRCODE='23505'; END IF;
   seen=array_append(seen,token);
  END LOOP;
 END LOOP;
 FOR t IN SELECT unnest(ARRAY['incarico_asset','incarico_servizio','incarico_azienda']) LOOP
  seen='{}'; k=CASE t WHEN 'incarico_asset' THEN 'id_asset' WHEN 'incarico_servizio' THEN 'id_servizio' ELSE 'id_azienda' END;
  FOR x IN SELECT * FROM pw19._rows(s,t) WHERE value->>'stato_record'='attivo' AND (t='incarico_servizio' OR value->>'ruolo'='responsabile_principale') LOOP
   token=x->>k;
   IF token=ANY(seen) THEN RAISE EXCEPTION 'PW04 secondo responsabile principale %',t USING ERRCODE='23505'; END IF;
   seen=array_append(seen,token);
  END LOOP;
 END LOOP;
 seen='{}';
 FOR x IN SELECT * FROM pw19._rows(s,'fornitore') WHERE value->>'stato_fiscale'='noto' LOOP
  token=jsonb_build_array(x->>'paese',x->>'identificativo_fiscale')::text;
  IF token=ANY(seen) THEN RAISE EXCEPTION 'PW01 U10 fiscale duplicato' USING ERRCODE='23505'; END IF;
  seen=array_append(seen,token);
 END LOOP;
END $$;

-- Punto di ingresso per ogni scrittura: restituisce il numero della nuova revisione.
-- attesa è l’ultima revisione letta dal chiamante; cambiamenti contiene le schede
-- nuove o i soli campi da modificare. Gli esami dei fornitori hanno un parametro separato.
-- Un errore annulla la chiamata; il COMMIT della transazione resta al chiamante.
CREATE FUNCTION scrivi_revisione(a integer,attesa integer,motivo text,cambiamenti jsonb,esami jsonb DEFAULT '[]',contesto_generale boolean DEFAULT false) RETURNS integer
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
DECLARE
 base integer; nr integer; stamp timestamptz; prima jsonb; dopo jsonb; s jsonb; meta jsonb=pw19._meta();
 t text; m jsonb; x jsonb; old jsonb; normal jsonb; rowid text; k text; fld text; u jsonb;
 touched text[]='{}'; seeds text[]='{}'; clear_nodes text[]='{}'; supplies text[]='{}'; affected text[]='{}';
 fields text[]; n text; supplier text; review_r integer; expected_ids jsonb; submitted_ids jsonb; cols text;
BEGIN
 IF a IS NULL OR a<=0 OR attesa IS NULL OR attesa<0 OR motivo IS NULL OR btrim(motivo)='' OR cambiamenti IS NULL OR jsonb_typeof(cambiamenti)<>'object' OR esami IS NULL OR jsonb_typeof(esami)<>'array' OR contesto_generale IS NULL THEN
   RAISE EXCEPTION 'PW_INPUT parametri mancanti o non validi' USING ERRCODE='22023';
 END IF;
 -- Un snapshot Repeatable Read acquisito prima del lock potrebbe essere obsoleto.
 IF current_setting('transaction_isolation')<>'read committed' THEN RAISE EXCEPTION 'PW_ISO usare READ COMMITTED' USING ERRCODE='25001'; END IF;
 -- Il lock della funzione è anche una guardia di rientro. Vale dopo RELEASE SAVEPOINT
 -- e non dipende da xmin (XID di sotto-transazione o contatore a 32 bit).
 IF EXISTS (SELECT FROM pg_locks WHERE locktype='advisory' AND pid=pg_backend_pid()
            AND classid=191900::oid AND objid=a::oid AND objsubid=2 AND granted) THEN
   RAISE EXCEPTION 'PW_TX una revisione per azienda e transazione; lock riservato alla API' USING ERRCODE='25001';
 END IF;
 -- Un solo scrittore per azienda: il lock dura fino a COMMIT/ROLLBACK.
 -- Dopo l’attesa si rilegge la revisione corrente e si respinge un input ormai superato.
 PERFORM pg_advisory_xact_lock(191900,a);
 SELECT coalesce(max(numero_revisione),0),max(registrata_il) INTO base,stamp FROM pw19.revisione WHERE id_azienda=a;
 IF base<>attesa THEN RAISE EXCEPTION 'PW_CONFLICT attesa %, corrente %',attesa,base USING ERRCODE='40001'; END IF;
 nr=base+1; prima=pw19._snapshot(a,base); dopo=prima;
 -- 1. Costruzione in memoria dello stato finale: nessun UPDATE dei dati storici.
 -- I campi di identità restano fissi; quelli omessi nella modifica conservano il valore precedente.
 FOR t,u IN SELECT * FROM jsonb_each(cambiamenti) LOOP
  m=meta->t;
  IF m IS NULL OR jsonb_typeof(u)<>'array' THEN RAISE EXCEPTION 'PW_INPUT tipo sconosciuto o lista non valida: %',t USING ERRCODE='22023'; END IF;
  k=m->>'id';
  FOR x IN SELECT value FROM jsonb_array_elements(u) LOOP
   IF jsonb_typeof(x)<>'object' THEN RAISE EXCEPTION 'PW_INPUT scheda non oggetto'; END IF;
   IF x ? 'id_azienda' AND (x->>'id_azienda')::integer IS DISTINCT FROM a THEN RAISE EXCEPTION 'PW01 azienda estranea' USING ERRCODE='23514'; END IF;
   IF t='azienda' THEN x=x||jsonb_build_object('id_azienda',a); END IF;
   rowid=((x->>k)::integer)::text;
   IF rowid IS NULL OR rowid::integer<=0 THEN RAISE EXCEPTION 'PW_INPUT identificatore mancante/non positivo'; END IF;
   IF (t||':'||rowid)=ANY(touched) THEN RAISE EXCEPTION 'PW05 doppia immagine richiesta' USING ERRCODE='23505'; END IF;
   touched=array_append(touched,t||':'||rowid);
   FOR fld IN SELECT jsonb_object_keys(x) LOOP
    IF NOT (m->'columns' ? fld) OR fld IN ('numero_revisione','contesto_modificato_in') THEN RAISE EXCEPTION 'PW_INPUT campo non scrivibile: %.%',t,fld USING ERRCODE='22023'; END IF;
   END LOOP;
   old=prima->t->rowid;
   IF old IS NOT NULL THEN
    FOR fld IN SELECT jsonb_array_elements_text(m->'identity') LOOP
     IF x ? fld AND x->fld IS DISTINCT FROM old->fld THEN RAISE EXCEPTION 'PW10 fatto stabile: %.%',t,fld USING ERRCODE='55000'; END IF;
    END LOOP;
   END IF;
   x=coalesce(old,'{}')||x||jsonb_build_object('id_azienda',a,'numero_revisione',nr);
   IF t='fornitore' THEN
    x=x||jsonb_build_object('contesto_modificato_in',coalesce((old->>'contesto_modificato_in')::integer,nr));
    IF x->>'stato_esame'='esaminato' AND (old IS NULL OR old->>'stato_esame'<>'esaminato' OR pw19._different(old,x,ARRAY['criterio_ict','criterio_impatto','motivazione_ict','motivazione_impatto','data_esame','riferimento_evidenza'])) THEN
      RAISE EXCEPTION 'PW09 pubblicare esami tramite parametro esami' USING ERRCODE='23514';
    END IF;
   END IF;
   -- La conversione nei tipi delle tabelle intercetta valori incompatibili.
   -- I nomi delle tabelle provengono dai metadati verificati, non dall’input libero.
   EXECUTE format('SELECT to_jsonb(ir.*)||to_jsonb(vr.*) FROM jsonb_populate_record(NULL::pw19.%I,$1) ir CROSS JOIN jsonb_populate_record(NULL::pw19.%I,$1) vr',t,t||'_versione') INTO normal USING x;
   dopo=jsonb_set(dopo,ARRAY[t,rowid],normal);
  END LOOP;
 END LOOP;
 -- Incompletezza derivata: mutamenti funzionali o degli utilizzi richiedono un nuovo esame.
 FOR t IN SELECT unnest(ARRAY['asset','servizio','supporto']) LOOP
  FOR x IN SELECT * FROM pw19._rows(dopo,t) LOOP
   rowid=x->>(meta->t->>'id'); old=prima->t->rowid;
   IF t='supporto' THEN
    IF pw19._different(old,x,ARRAY['stato_record','funzione','modalita']) THEN
     clear_nodes=clear_nodes||ARRAY['A:'||(x->>'id_asset'),'S:'||(x->>'id_servizio')];
    END IF;
   ELSIF old IS NOT NULL AND pw19._different(old,x,CASE t WHEN 'asset' THEN ARRAY['descrizione','tipo','regime_utilizzo','stato_operativo','stato_record'] ELSE ARRAY['descrizione','natura','destinatari','stato_operativo','stato_record'] END) THEN
    clear_nodes=array_append(clear_nodes,(CASE t WHEN 'asset' THEN 'A:' ELSE 'S:' END)||rowid);
   END IF;
  END LOOP;
 END LOOP;
 FOR n IN SELECT DISTINCT unnest(clear_nodes) LOOP
  t=CASE left(n,2) WHEN 'A:' THEN 'asset' ELSE 'servizio' END; rowid=substr(n,3);
  IF prima->t->rowid IS NOT NULL THEN
   x=dopo->t->rowid;
   dopo=jsonb_set(dopo,ARRAY[t,rowid],x||jsonb_build_object('data_valutazione',NULL,'riferimento_evidenza',NULL,'numero_revisione',nr));
  END IF;
 END LOOP;
 IF prima->'azienda'->a::text->>'modello_servizi' IS DISTINCT FROM dopo->'azienda'->a::text->>'modello_servizi' AND base>0 THEN
  FOR x IN SELECT * FROM pw19._rows(dopo,'servizio') WHERE value->>'stato_record'='attivo' LOOP
   IF NOT EXISTS (SELECT FROM pw19.macroarea WHERE id_macroarea=(x->>'id_macroarea')::integer AND edizione_modello=dopo->'azienda'->a::text->>'modello_servizi') THEN
    dopo=jsonb_set(dopo,ARRAY['servizio',x->>'id_servizio'],x||jsonb_build_object('data_valutazione',NULL,'riferimento_evidenza',NULL,'numero_revisione',nr));
   END IF;
  END LOOP;
 END IF;
 -- V09: campi pertinenti, componenti prima/dopo separate e titolari anche senza coperture.
 FOR t IN SELECT unnest(ARRAY['asset','servizio','supporto','dipendenza_asset','dipendenza_servizio','fornitura','copertura_asset','copertura_servizio','fornitura_cpv']) LOOP
  SELECT array_agg(value) INTO fields FROM jsonb_array_elements_text(meta->t->'version') WHERE value NOT IN ('id_azienda',meta->t->>'id','numero_revisione','nome','nota_titolarita','id_persona_referente');
  FOR x IN SELECT * FROM pw19._rows(dopo,t) LOOP
   old=prima->t->(x->>(meta->t->>'id'));
   IF NOT pw19._different(old,x,fields) THEN CONTINUE; END IF;
   CASE t
    WHEN 'asset' THEN seeds=array_append(seeds,'A:'||(x->>'id_asset'));
    WHEN 'servizio' THEN seeds=array_append(seeds,'S:'||(x->>'id_servizio'));
    WHEN 'supporto' THEN seeds=seeds||ARRAY['A:'||(x->>'id_asset'),'S:'||(x->>'id_servizio')];
    WHEN 'dipendenza_asset' THEN seeds=seeds||ARRAY['A:'||(x->>'id_dipendente'),'A:'||(x->>'id_necessario')];
    WHEN 'dipendenza_servizio' THEN seeds=seeds||ARRAY['S:'||(x->>'id_dipendente'),'S:'||(x->>'id_necessario')];
    ELSE supplies=array_append(supplies,x->>'id_fornitura');
   END CASE;
  END LOOP;
 END LOOP;
 -- Si esaminano separatamente i collegamenti prima e dopo la modifica:
 -- anche la rimozione di un arco può cambiare il contesto di un fornitore.
 FOREACH s IN ARRAY ARRAY[prima,dopo] LOOP
  FOR x IN SELECT * FROM pw19._rows(s,'fornitura') WHERE value->>'id_fornitura'=ANY(supplies) LOOP affected=array_append(affected,x->>'id_fornitore'); END LOOP;
  FOR x IN SELECT * FROM pw19._rows(s,'copertura_asset') WHERE value->>'stato_record'='attivo' AND value->>'id_fornitura'=ANY(supplies) LOOP seeds=array_append(seeds,'A:'||(x->>'id_asset')); END LOOP;
  FOR x IN SELECT * FROM pw19._rows(s,'copertura_servizio') WHERE value->>'stato_record'='attivo' AND value->>'id_fornitura'=ANY(supplies) LOOP seeds=array_append(seeds,'S:'||(x->>'id_servizio')); END LOOP;
 END LOOP;
 affected=affected||pw19._suppliers(prima,pw19._component(prima,seeds))||pw19._suppliers(dopo,pw19._component(dopo,seeds));
 IF contesto_generale OR pw19._different(prima->'azienda'->a::text,dopo->'azienda'->a::text,ARRAY['settore','ipotesi_inquadramento','stato_nis_dichiarato','fonte_inquadramento','modello_servizi','stato_record']) THEN
  SELECT affected||coalesce(array_agg(value->>'id_fornitore'),'{}') INTO affected FROM pw19._rows(dopo,'fornitore');
 END IF;
 FOR x IN SELECT * FROM pw19._rows(dopo,'fornitore') WHERE value->>'stato_record'='attivo' LOOP
  rowid=x->>'id_fornitore'; old=prima->'fornitore'->rowid;
  IF rowid=ANY(affected) OR old->>'stato_record' IS DISTINCT FROM 'attivo' THEN
   x=x||jsonb_build_object('contesto_modificato_in',nr,'numero_revisione',nr,'stato_esame',CASE WHEN x->>'stato_esame'='esaminato' THEN 'da_riesaminare' ELSE x->>'stato_esame' END);
   dopo=jsonb_set(dopo,ARRAY['fornitore',rowid],x);
  END IF;
 END LOOP;
 -- 2. Un dossier è applicabile solo a un contesto già registrato e ancora pertinente.
 -- Deve elencare tutte le forniture attive della revisione esaminata.
 -- Il riferimento SHA-256 identifica il dossier esterno: qui non se ne legge il contenuto.
 touched='{}';
 FOR u IN SELECT value FROM jsonb_array_elements(esami) LOOP
  IF jsonb_typeof(u)<>'object' OR NOT (u ?& ARRAY['id_fornitore','revisione_esaminata','forniture','criterio_ict','criterio_impatto','motivazione_ict','motivazione_impatto','data_esame','riferimento_evidenza']) OR EXISTS (SELECT FROM jsonb_object_keys(u) f WHERE f<>ALL(ARRAY['id_fornitore','revisione_esaminata','forniture','criterio_ict','criterio_impatto','motivazione_ict','motivazione_impatto','data_esame','riferimento_evidenza'])) THEN RAISE EXCEPTION 'PW09 scheda esame non valida'; END IF;
  rowid=((u->>'id_fornitore')::integer)::text; review_r=(u->>'revisione_esaminata')::integer; x=dopo->'fornitore'->rowid;
  IF rowid IS NULL OR rowid=ANY(touched) OR x->>'stato_record' IS DISTINCT FROM 'attivo' THEN RAISE EXCEPTION 'PW09 fornitore assente/ritirato o esame duplicato'; END IF;
  touched=array_append(touched,rowid);
  IF review_r IS NULL OR review_r>base OR review_r<(x->>'contesto_modificato_in')::integer THEN RAISE EXCEPTION 'PW09 dossier obsoleto o futuro' USING ERRCODE='40001'; END IF;
  PERFORM pw19._require_revision(a,review_r);
  SELECT coalesce(jsonb_agg(id_fornitura ORDER BY id_fornitura),'[]') INTO expected_ids FROM pw19.fornitura_a(a,review_r) WHERE id_fornitore=rowid::integer AND stato_record='attivo';
  IF jsonb_typeof(u->'forniture') IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'PW09 elenco forniture assente'; END IF;
  SELECT coalesce(jsonb_agg(v::integer ORDER BY v::integer),'[]') INTO submitted_ids FROM jsonb_array_elements_text(u->'forniture') j(v);
  IF expected_ids<>submitted_ids THEN RAISE EXCEPTION 'PW09 dossier non copre tutte le forniture'; END IF;
  x=x||(u-ARRAY['id_fornitore','revisione_esaminata','forniture'])||jsonb_build_object('stato_esame','esaminato','numero_revisione',nr);
  dopo=jsonb_set(dopo,ARRAY['fornitore',rowid],x);
 END LOOP;
 -- 3. Controllo dell’insieme finale, poi inserimento delle sole nuove identità/versioni.
 -- Anche i vincoli SQL successivi partecipano alla stessa transazione atomica.
 PERFORM pw19._validate(dopo,a);
 -- Prima tutte le identità, in ordine topologico delle FK; poi revisione e versioni.
 FOREACH t IN ARRAY ARRAY['azienda','asset','servizio','fornitore','persona','fornitura','supporto','dipendenza_asset','dipendenza_servizio','copertura_asset','copertura_servizio','fornitura_cpv','incarico_asset','incarico_servizio','incarico_azienda'] LOOP
  FOR x IN SELECT * FROM pw19._rows(dopo,t) LOOP
   rowid=x->>(meta->t->>'id');
   IF prima->t->rowid IS NULL THEN
    EXECUTE format('INSERT INTO pw19.%I SELECT * FROM jsonb_populate_record(NULL::pw19.%I,$1)',t,t) USING x;
   END IF;
  END LOOP;
 END LOOP;
 -- L’autore tecnico è l’utente della connessione. Il timestamp viene registrato
 -- durante la chiamata e non rappresenta l’istante esatto del COMMIT.
 INSERT INTO pw19.revisione VALUES(a,nr,greatest(clock_timestamp(),stamp),session_user,motivo);
 FOR t IN SELECT jsonb_object_keys(meta) LOOP
  FOR x IN SELECT * FROM pw19._rows(dopo,t) LOOP
   rowid=x->>(meta->t->>'id'); old=prima->t->rowid;
   IF x IS DISTINCT FROM old THEN
    x=x||jsonb_build_object('numero_revisione',nr);
    EXECUTE format('INSERT INTO pw19.%I SELECT * FROM jsonb_populate_record(NULL::pw19.%I,$1)',t||'_versione',t||'_versione') USING x;
   END IF;
  END LOOP;
 END LOOP;
 -- Anche una creazione azienda priva della scheda fallisce, senza identità/revisione residue.
 IF NOT EXISTS (SELECT FROM pw19.azienda_versione WHERE id_azienda=a) THEN RAISE EXCEPTION 'PW05 azienda senza versione'; END IF;
 RETURN nr;
END $$;
