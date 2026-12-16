-- Generato da scripts/genera_sql.py; modificare il generatore, non questo file.

SET search_path = pw19, pg_catalog;

CREATE FUNCTION _immutabile() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pw19, pg_temp AS $$ BEGIN RAISE EXCEPTION 'PW10 archivio immutabile' USING ERRCODE='55000'; END $$;

-- azienda: identità stabile, separata dai dati che cambiano.

CREATE TABLE azienda (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  codice text NOT NULL CHECK (btrim(codice)<>''),
  PRIMARY KEY (id_azienda),
  UNIQUE (codice)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON azienda FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN azienda.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN azienda.codice IS 'Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo.';

-- azienda_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE azienda_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  denominazione text NOT NULL CHECK (btrim(denominazione)<>''),
  paese text NOT NULL CHECK (btrim(paese)<>'') CHECK (paese ~ '^[A-Z]{2}$'),
  identificativo_fiscale text CHECK (btrim(identificativo_fiscale)<>''),
  stato_fiscale text NOT NULL CHECK (btrim(stato_fiscale)<>'') CHECK (stato_fiscale IN ('noto', 'da_acquisire', 'non_applicabile')),
  motivo_assenza text CHECK (btrim(motivo_assenza)<>''),
  settore text NOT NULL CHECK (btrim(settore)<>''),
  ipotesi_inquadramento text NOT NULL CHECK (btrim(ipotesi_inquadramento)<>''),
  stato_nis_dichiarato text NOT NULL CHECK (btrim(stato_nis_dichiarato)<>'') CHECK (stato_nis_dichiarato IN ('importante', 'essenziale', 'da_verificare')),
  fonte_inquadramento text CHECK (btrim(fonte_inquadramento)<>''),
  modello_servizi text NOT NULL CHECK (btrim(modello_servizi)<>''),
  PRIMARY KEY (id_azienda, numero_revisione),
  CHECK ((stato_fiscale='noto') = (identificativo_fiscale IS NOT NULL)),
  CHECK (stato_fiscale<>'non_applicabile' OR motivo_assenza IS NOT NULL)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON azienda_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN azienda_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN azienda_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN azienda_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN azienda_versione.denominazione IS 'Denominazione registrata, modificabile e non identificante.';

COMMENT ON COLUMN azienda_versione.paese IS 'Codice territoriale; nessuna descrizione geografica duplicata.';

COMMENT ON COLUMN azienda_versione.identificativo_fiscale IS 'Testo; presente se e solo se stato_fiscale=noto. Mai identificativi reali nel campione.';

COMMENT ON COLUMN azienda_versione.stato_fiscale IS 'noto | da_acquisire | non_applicabile.';

COMMENT ON COLUMN azienda_versione.motivo_assenza IS 'Motivazione; obbligatoria se non_applicabile.';

COMMENT ON COLUMN azienda_versione.settore IS 'Settore dichiarato nel caso simulato.';

COMMENT ON COLUMN azienda_versione.ipotesi_inquadramento IS 'Ipotesi descrittive del caso; non un algoritmo di assoggettamento.';

COMMENT ON COLUMN azienda_versione.stato_nis_dichiarato IS 'importante | essenziale | da_verificare.';

COMMENT ON COLUMN azienda_versione.fonte_inquadramento IS 'Riferimento della dichiarazione di inquadramento.';

COMMENT ON COLUMN azienda_versione.modello_servizi IS 'Edizione selezionata dall’azienda; metadati immutabili conservati nel repository.';

-- asset: identità stabile, separata dai dati che cambiano.

CREATE TABLE asset (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_asset integer NOT NULL CHECK (id_asset>0),
  codice text NOT NULL CHECK (btrim(codice)<>''),
  PRIMARY KEY (id_azienda, id_asset),
  UNIQUE (id_azienda, codice)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON asset FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN asset.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN asset.id_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN asset.codice IS 'Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo.';

-- asset_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE asset_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_asset integer NOT NULL CHECK (id_asset>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  nome text NOT NULL CHECK (btrim(nome)<>''),
  descrizione text NOT NULL CHECK (btrim(descrizione)<>''),
  tipo text NOT NULL CHECK (btrim(tipo)<>'') CHECK (tipo IN ('dispositivo', 'software', 'dataset', 'risorsa_tecnica')),
  stato_operativo text NOT NULL CHECK (btrim(stato_operativo)<>'') CHECK (stato_operativo IN ('bozza', 'in_esercizio', 'sospeso')),
  regime_utilizzo text NOT NULL CHECK (btrim(regime_utilizzo)<>'') CHECK (regime_utilizzo IN ('proprio', 'noleggio', 'servizio_terzi', 'altro', 'da_verificare')),
  nota_titolarita text CHECK (btrim(nota_titolarita)<>''),
  c smallint CHECK (c BETWEEN 1 AND 4),
  i smallint CHECK (i BETWEEN 1 AND 4),
  a smallint CHECK (a BETWEEN 1 AND 4),
  scenario_impatto text CHECK (btrim(scenario_impatto)<>''),
  motivazione_ci text CHECK (btrim(motivazione_ci)<>''),
  data_valutazione date,
  riferimento_evidenza text CHECK (btrim(riferimento_evidenza)<>'') CHECK (riferimento_evidenza ~ '^sha256:[0-9a-f]{64}$'),
  PRIMARY KEY (id_azienda, id_asset, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON asset_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN asset_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN asset_versione.id_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN asset_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN asset_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN asset_versione.nome IS 'Nome descrittivo modificabile, non identificante.';

COMMENT ON COLUMN asset_versione.descrizione IS 'Descrizione funzionale del fatto; testo non vuoto.';

COMMENT ON COLUMN asset_versione.tipo IS 'dispositivo | software | dataset | risorsa_tecnica.';

COMMENT ON COLUMN asset_versione.stato_operativo IS 'bozza | in_esercizio | sospeso.';

COMMENT ON COLUMN asset_versione.regime_utilizzo IS 'proprio | noleggio | servizio_terzi | altro | da_verificare.';

COMMENT ON COLUMN asset_versione.nota_titolarita IS 'Nota descrittiva facoltativa sulla titolarità.';

COMMENT ON COLUMN asset_versione.c IS 'Intero 1..4, riservatezza; NULL=non valutato.';

COMMENT ON COLUMN asset_versione.i IS 'Intero 1..4, integrità; NULL=non valutato.';

COMMENT ON COLUMN asset_versione.a IS 'Intero 1..4, disponibilità; NULL=non valutato.';

COMMENT ON COLUMN asset_versione.scenario_impatto IS 'Scenario alimentare su cui si fondano le valutazioni, inclusi gli utilizzi condivisi.';

COMMENT ON COLUMN asset_versione.motivazione_ci IS 'Motivazione del giudizio interno CI-1.';

COMMENT ON COLUMN asset_versione.data_valutazione IS 'Data della valutazione dichiarata; non determina la decorrenza dello storico.';

COMMENT ON COLUMN asset_versione.riferimento_evidenza IS 'Riferimento atomico a dossier immutabile e identificabile per versione/impronta, non lista di evidenze.';

-- servizio: identità stabile, separata dai dati che cambiano.

CREATE TABLE servizio (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_servizio integer NOT NULL CHECK (id_servizio>0),
  codice text NOT NULL CHECK (btrim(codice)<>''),
  PRIMARY KEY (id_azienda, id_servizio),
  UNIQUE (id_azienda, codice)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON servizio FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN servizio.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN servizio.id_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN servizio.codice IS 'Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo.';

-- servizio_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE servizio_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_servizio integer NOT NULL CHECK (id_servizio>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  nome text NOT NULL CHECK (btrim(nome)<>''),
  descrizione text NOT NULL CHECK (btrim(descrizione)<>''),
  natura text NOT NULL CHECK (btrim(natura)<>'') CHECK (natura IN ('attivita', 'servizio')),
  destinatari text NOT NULL CHECK (btrim(destinatari)<>'') CHECK (destinatari IN ('interni', 'esterni', 'entrambi')),
  stato_operativo text NOT NULL CHECK (btrim(stato_operativo)<>'') CHECK (stato_operativo IN ('bozza', 'in_esercizio', 'sospeso')),
  id_macroarea integer CHECK (id_macroarea>0),
  categoria_assegnata text CHECK (btrim(categoria_assegnata)<>'') CHECK (categoria_assegnata IN ('minimo', 'basso', 'medio', 'alto')),
  data_valutazione date,
  motivazione_categoria text CHECK (btrim(motivazione_categoria)<>''),
  riferimento_evidenza text CHECK (btrim(riferimento_evidenza)<>'') CHECK (riferimento_evidenza ~ '^sha256:[0-9a-f]{64}$'),
  PRIMARY KEY (id_azienda, id_servizio, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON servizio_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN servizio_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN servizio_versione.id_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN servizio_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN servizio_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN servizio_versione.nome IS 'Nome descrittivo modificabile, non identificante.';

COMMENT ON COLUMN servizio_versione.descrizione IS 'Descrizione funzionale del fatto; testo non vuoto.';

COMMENT ON COLUMN servizio_versione.natura IS 'attivita | servizio.';

COMMENT ON COLUMN servizio_versione.destinatari IS 'interni | esterni | entrambi.';

COMMENT ON COLUMN servizio_versione.stato_operativo IS 'bozza | in_esercizio | sospeso.';

COMMENT ON COLUMN servizio_versione.id_macroarea IS 'Identificatore tecnico globale del catalogo; chiave alternativa (edizione_modello,codice_macroarea).';

COMMENT ON COLUMN servizio_versione.categoria_assegnata IS 'minimo | basso | medio | alto; assenza significa non classificato.';

COMMENT ON COLUMN servizio_versione.data_valutazione IS 'Data della valutazione dichiarata; non determina la decorrenza dello storico.';

COMMENT ON COLUMN servizio_versione.motivazione_categoria IS 'Motivazione della categoria assegnata e dell’eventuale scostamento.';

COMMENT ON COLUMN servizio_versione.riferimento_evidenza IS 'Riferimento atomico a dossier immutabile e identificabile per versione/impronta, non lista di evidenze.';

-- fornitore: identità stabile, separata dai dati che cambiano.

CREATE TABLE fornitore (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_fornitore integer NOT NULL CHECK (id_fornitore>0),
  codice text NOT NULL CHECK (btrim(codice)<>''),
  PRIMARY KEY (id_azienda, id_fornitore),
  UNIQUE (id_azienda, codice)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON fornitore FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN fornitore.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN fornitore.id_fornitore IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN fornitore.codice IS 'Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo.';

-- fornitore_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE fornitore_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_fornitore integer NOT NULL CHECK (id_fornitore>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  denominazione text NOT NULL CHECK (btrim(denominazione)<>''),
  paese text NOT NULL CHECK (btrim(paese)<>'') CHECK (paese ~ '^[A-Z]{2}$'),
  identificativo_fiscale text CHECK (btrim(identificativo_fiscale)<>''),
  stato_fiscale text NOT NULL CHECK (btrim(stato_fiscale)<>'') CHECK (stato_fiscale IN ('noto', 'da_acquisire', 'non_applicabile')),
  motivo_assenza text CHECK (btrim(motivo_assenza)<>''),
  criterio_ict text NOT NULL CHECK (btrim(criterio_ict)<>'') CHECK (criterio_ict IN ('si', 'no', 'da_valutare')),
  criterio_impatto text NOT NULL CHECK (btrim(criterio_impatto)<>'') CHECK (criterio_impatto IN ('si', 'no', 'da_valutare')),
  motivazione_ict text CHECK (btrim(motivazione_ict)<>''),
  motivazione_impatto text CHECK (btrim(motivazione_impatto)<>''),
  data_esame date,
  riferimento_evidenza text CHECK (btrim(riferimento_evidenza)<>'') CHECK (riferimento_evidenza ~ '^sha256:[0-9a-f]{64}$'),
  stato_esame text NOT NULL CHECK (btrim(stato_esame)<>'') CHECK (stato_esame IN ('da_valutare', 'esaminato', 'da_riesaminare')),
  contesto_modificato_in integer NOT NULL CHECK (contesto_modificato_in>0),
  PRIMARY KEY (id_azienda, id_fornitore, numero_revisione),
  CHECK ((stato_fiscale='noto') = (identificativo_fiscale IS NOT NULL)),
  CHECK (stato_fiscale<>'non_applicabile' OR motivo_assenza IS NOT NULL),
  CHECK (contesto_modificato_in<=numero_revisione),
  CHECK (criterio_ict='da_valutare' OR motivazione_ict IS NOT NULL),
  CHECK (criterio_impatto='da_valutare' OR motivazione_impatto IS NOT NULL),
  CHECK (stato_esame<>'esaminato' OR (criterio_ict<>'da_valutare' AND criterio_impatto<>'da_valutare' AND data_esame IS NOT NULL AND riferimento_evidenza IS NOT NULL))
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON fornitore_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN fornitore_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN fornitore_versione.id_fornitore IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN fornitore_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN fornitore_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN fornitore_versione.denominazione IS 'Denominazione registrata, modificabile e non identificante.';

COMMENT ON COLUMN fornitore_versione.paese IS 'Codice territoriale; nessuna descrizione geografica duplicata.';

COMMENT ON COLUMN fornitore_versione.identificativo_fiscale IS 'Testo; presente se e solo se stato_fiscale=noto. Mai identificativi reali nel campione.';

COMMENT ON COLUMN fornitore_versione.stato_fiscale IS 'noto | da_acquisire | non_applicabile.';

COMMENT ON COLUMN fornitore_versione.motivo_assenza IS 'Motivazione; obbligatoria se non_applicabile.';

COMMENT ON COLUMN fornitore_versione.criterio_ict IS 'si | no | da_valutare; distinto dal criterio di impatto.';

COMMENT ON COLUMN fornitore_versione.criterio_impatto IS 'si | no | da_valutare; il mero numero dei fornitori non determina il valore.';

COMMENT ON COLUMN fornitore_versione.motivazione_ict IS 'Motivo obbligatorio per un criterio ICT espresso.';

COMMENT ON COLUMN fornitore_versione.motivazione_impatto IS 'Motivo obbligatorio per un criterio di impatto espresso.';

COMMENT ON COLUMN fornitore_versione.data_esame IS 'Data dichiarata dell’esame; non sostituisce la revisione del dossier.';

COMMENT ON COLUMN fornitore_versione.riferimento_evidenza IS 'Riferimento atomico a dossier immutabile e identificabile per versione/impronta, non lista di evidenze.';

COMMENT ON COLUMN fornitore_versione.stato_esame IS 'da_valutare | esaminato | da_riesaminare.';

COMMENT ON COLUMN fornitore_versione.contesto_modificato_in IS 'Numero della revisione della stessa azienda dell’ultima variazione pertinente V09; non decresce.';

-- persona: identità stabile, separata dai dati che cambiano.

CREATE TABLE persona (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_persona integer NOT NULL CHECK (id_persona>0),
  codice text NOT NULL CHECK (btrim(codice)<>''),
  PRIMARY KEY (id_azienda, id_persona),
  UNIQUE (id_azienda, codice)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON persona FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN persona.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN persona.id_persona IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN persona.codice IS 'Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo.';

-- persona_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE persona_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_persona integer NOT NULL CHECK (id_persona>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  nome_visualizzato text NOT NULL CHECK (btrim(nome_visualizzato)<>''),
  email_professionale text CHECK (btrim(email_professionale)<>''),
  telefono_professionale text CHECK (btrim(telefono_professionale)<>''),
  id_fornitore_affiliazione integer CHECK (id_fornitore_affiliazione>0),
  PRIMARY KEY (id_azienda, id_persona, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON persona_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN persona_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN persona_versione.id_persona IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN persona_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN persona_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN persona_versione.nome_visualizzato IS 'Nome della persona nel registro; non è una credenziale.';

COMMENT ON COLUMN persona_versione.email_professionale IS 'Recapito professionale essenziale; formato e utilizzabilità da controllare.';

COMMENT ON COLUMN persona_versione.telefono_professionale IS 'Un solo recapito telefonico facoltativo.';

COMMENT ON COLUMN persona_versione.id_fornitore_affiliazione IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

-- fornitura: identità stabile, separata dai dati che cambiano.

CREATE TABLE fornitura (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_fornitura integer NOT NULL CHECK (id_fornitura>0),
  codice text NOT NULL CHECK (btrim(codice)<>''),
  id_fornitore integer NOT NULL CHECK (id_fornitore>0),
  PRIMARY KEY (id_azienda, id_fornitura),
  UNIQUE (id_azienda, codice)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON fornitura FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN fornitura.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN fornitura.id_fornitura IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN fornitura.codice IS 'Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo.';

COMMENT ON COLUMN fornitura.id_fornitore IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

-- fornitura_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE fornitura_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_fornitura integer NOT NULL CHECK (id_fornitura>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  oggetto text NOT NULL CHECK (btrim(oggetto)<>''),
  descrizione text NOT NULL CHECK (btrim(descrizione)<>''),
  natura text NOT NULL CHECK (btrim(natura)<>'') CHECK (natura IN ('prodotto', 'servizio', 'misto')),
  stato_operativo text NOT NULL CHECK (btrim(stato_operativo)<>'') CHECK (stato_operativo IN ('bozza', 'in_essere')),
  riferimento_accordo text CHECK (btrim(riferimento_accordo)<>''),
  stato_cpv text NOT NULL CHECK (btrim(stato_cpv)<>'') CHECK (stato_cpv IN ('classificato', 'da_acquisire', 'non_applicabile')),
  motivo_cpv text CHECK (btrim(motivo_cpv)<>''),
  id_persona_referente integer CHECK (id_persona_referente>0),
  PRIMARY KEY (id_azienda, id_fornitura, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON fornitura_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN fornitura_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN fornitura_versione.id_fornitura IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN fornitura_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN fornitura_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN fornitura_versione.oggetto IS 'Oggetto concreto della fornitura.';

COMMENT ON COLUMN fornitura_versione.descrizione IS 'Descrizione funzionale del fatto; testo non vuoto.';

COMMENT ON COLUMN fornitura_versione.natura IS 'prodotto | servizio | misto.';

COMMENT ON COLUMN fornitura_versione.stato_operativo IS 'bozza | in_essere.';

COMMENT ON COLUMN fornitura_versione.riferimento_accordo IS 'Riferimento facoltativo all’accordo; nessuna contabilità del contratto.';

COMMENT ON COLUMN fornitura_versione.stato_cpv IS 'classificato | da_acquisire | non_applicabile.';

COMMENT ON COLUMN fornitura_versione.motivo_cpv IS 'Obbligatorio se stato_cpv=non_applicabile.';

COMMENT ON COLUMN fornitura_versione.id_persona_referente IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

-- supporto: identità stabile, separata dai dati che cambiano.

CREATE TABLE supporto (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_supporto integer NOT NULL CHECK (id_supporto>0),
  id_servizio integer NOT NULL CHECK (id_servizio>0),
  id_asset integer NOT NULL CHECK (id_asset>0),
  PRIMARY KEY (id_azienda, id_supporto)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON supporto FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN supporto.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN supporto.id_supporto IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN supporto.id_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN supporto.id_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

-- supporto_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE supporto_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_supporto integer NOT NULL CHECK (id_supporto>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  funzione text NOT NULL CHECK (btrim(funzione)<>''),
  modalita text NOT NULL CHECK (btrim(modalita)<>'') CHECK (modalita IN ('necessario', 'sostituibile', 'ausiliario')),
  PRIMARY KEY (id_azienda, id_supporto, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON supporto_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN supporto_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN supporto_versione.id_supporto IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN supporto_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN supporto_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN supporto_versione.funzione IS 'Funzione svolta dal supporto o dalla copertura.';

COMMENT ON COLUMN supporto_versione.modalita IS 'necessario | sostituibile | ausiliario.';

-- dipendenza_asset: identità stabile, separata dai dati che cambiano.

CREATE TABLE dipendenza_asset (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_dipendenza_asset integer NOT NULL CHECK (id_dipendenza_asset>0),
  id_dipendente integer NOT NULL CHECK (id_dipendente>0),
  id_necessario integer NOT NULL CHECK (id_necessario>0),
  PRIMARY KEY (id_azienda, id_dipendenza_asset),
  CHECK (id_dipendente <> id_necessario)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON dipendenza_asset FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN dipendenza_asset.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN dipendenza_asset.id_dipendenza_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN dipendenza_asset.id_dipendente IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN dipendenza_asset.id_necessario IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

-- dipendenza_asset_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE dipendenza_asset_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_dipendenza_asset integer NOT NULL CHECK (id_dipendenza_asset>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  natura text NOT NULL CHECK (btrim(natura)<>'') CHECK (natura IN ('esecuzione', 'dati', 'rete', 'alimentazione', 'altro')),
  descrizione text NOT NULL CHECK (btrim(descrizione)<>''),
  condizione text CHECK (btrim(condizione)<>''),
  PRIMARY KEY (id_azienda, id_dipendenza_asset, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON dipendenza_asset_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN dipendenza_asset_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN dipendenza_asset_versione.id_dipendenza_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN dipendenza_asset_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN dipendenza_asset_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN dipendenza_asset_versione.natura IS 'esecuzione | dati | rete | alimentazione | altro.';

COMMENT ON COLUMN dipendenza_asset_versione.descrizione IS 'Descrizione funzionale del fatto; testo non vuoto.';

COMMENT ON COLUMN dipendenza_asset_versione.condizione IS 'Condizione della dipendenza, se pertinente.';

-- dipendenza_servizio: identità stabile, separata dai dati che cambiano.

CREATE TABLE dipendenza_servizio (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_dipendenza_servizio integer NOT NULL CHECK (id_dipendenza_servizio>0),
  id_dipendente integer NOT NULL CHECK (id_dipendente>0),
  id_necessario integer NOT NULL CHECK (id_necessario>0),
  PRIMARY KEY (id_azienda, id_dipendenza_servizio),
  CHECK (id_dipendente <> id_necessario)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON dipendenza_servizio FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN dipendenza_servizio.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN dipendenza_servizio.id_dipendenza_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN dipendenza_servizio.id_dipendente IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN dipendenza_servizio.id_necessario IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

-- dipendenza_servizio_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE dipendenza_servizio_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_dipendenza_servizio integer NOT NULL CHECK (id_dipendenza_servizio>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  natura text NOT NULL CHECK (btrim(natura)<>'') CHECK (natura IN ('processo', 'informazione', 'continuita', 'altro')),
  descrizione text NOT NULL CHECK (btrim(descrizione)<>''),
  condizione text CHECK (btrim(condizione)<>''),
  PRIMARY KEY (id_azienda, id_dipendenza_servizio, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON dipendenza_servizio_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN dipendenza_servizio_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN dipendenza_servizio_versione.id_dipendenza_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN dipendenza_servizio_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN dipendenza_servizio_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN dipendenza_servizio_versione.natura IS 'processo | informazione | continuita | altro.';

COMMENT ON COLUMN dipendenza_servizio_versione.descrizione IS 'Descrizione funzionale del fatto; testo non vuoto.';

COMMENT ON COLUMN dipendenza_servizio_versione.condizione IS 'Condizione della dipendenza, se pertinente.';

-- copertura_asset: identità stabile, separata dai dati che cambiano.

CREATE TABLE copertura_asset (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_copertura_asset integer NOT NULL CHECK (id_copertura_asset>0),
  id_fornitura integer NOT NULL CHECK (id_fornitura>0),
  id_asset integer NOT NULL CHECK (id_asset>0),
  PRIMARY KEY (id_azienda, id_copertura_asset)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON copertura_asset FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN copertura_asset.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN copertura_asset.id_copertura_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN copertura_asset.id_fornitura IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN copertura_asset.id_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

-- copertura_asset_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE copertura_asset_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_copertura_asset integer NOT NULL CHECK (id_copertura_asset>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  funzione text NOT NULL CHECK (btrim(funzione)<>''),
  condizioni text CHECK (btrim(condizioni)<>''),
  PRIMARY KEY (id_azienda, id_copertura_asset, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON copertura_asset_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN copertura_asset_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN copertura_asset_versione.id_copertura_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN copertura_asset_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN copertura_asset_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN copertura_asset_versione.funzione IS 'Funzione svolta dal supporto o dalla copertura.';

COMMENT ON COLUMN copertura_asset_versione.condizioni IS 'Condizioni della copertura; non possono occultare la copertura del singolo utilizzo esclusa.';

-- copertura_servizio: identità stabile, separata dai dati che cambiano.

CREATE TABLE copertura_servizio (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_copertura_servizio integer NOT NULL CHECK (id_copertura_servizio>0),
  id_fornitura integer NOT NULL CHECK (id_fornitura>0),
  id_servizio integer NOT NULL CHECK (id_servizio>0),
  PRIMARY KEY (id_azienda, id_copertura_servizio)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON copertura_servizio FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN copertura_servizio.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN copertura_servizio.id_copertura_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN copertura_servizio.id_fornitura IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN copertura_servizio.id_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

-- copertura_servizio_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE copertura_servizio_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_copertura_servizio integer NOT NULL CHECK (id_copertura_servizio>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  funzione text NOT NULL CHECK (btrim(funzione)<>''),
  condizioni text CHECK (btrim(condizioni)<>''),
  PRIMARY KEY (id_azienda, id_copertura_servizio, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON copertura_servizio_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN copertura_servizio_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN copertura_servizio_versione.id_copertura_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN copertura_servizio_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN copertura_servizio_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN copertura_servizio_versione.funzione IS 'Funzione svolta dal supporto o dalla copertura.';

COMMENT ON COLUMN copertura_servizio_versione.condizioni IS 'Condizioni della copertura; non possono occultare la copertura del singolo utilizzo esclusa.';

-- fornitura_cpv: identità stabile, separata dai dati che cambiano.

CREATE TABLE fornitura_cpv (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_fornitura_cpv integer NOT NULL CHECK (id_fornitura_cpv>0),
  id_fornitura integer NOT NULL CHECK (id_fornitura>0),
  edizione_cpv text NOT NULL CHECK (btrim(edizione_cpv)<>''),
  codice_completo text NOT NULL CHECK (btrim(codice_completo)<>'') CHECK (codice_completo ~ '^[0-9]{8}-[0-9]$'),
  PRIMARY KEY (id_azienda, id_fornitura_cpv)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON fornitura_cpv FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN fornitura_cpv.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN fornitura_cpv.id_fornitura_cpv IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN fornitura_cpv.id_fornitura IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN fornitura_cpv.edizione_cpv IS 'Identificatore dell’edizione immutabile del vocabolario; fonte nel repository.';

COMMENT ON COLUMN fornitura_cpv.codice_completo IS 'Codice CPV completo di cifra di controllo, conservato come testo.';

-- fornitura_cpv_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE fornitura_cpv_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_fornitura_cpv integer NOT NULL CHECK (id_fornitura_cpv>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  motivazione_pertinenza text NOT NULL CHECK (btrim(motivazione_pertinenza)<>''),
  PRIMARY KEY (id_azienda, id_fornitura_cpv, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON fornitura_cpv_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN fornitura_cpv_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN fornitura_cpv_versione.id_fornitura_cpv IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN fornitura_cpv_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN fornitura_cpv_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN fornitura_cpv_versione.motivazione_pertinenza IS 'Perché il codice CPV è pertinente alla fornitura.';

-- incarico_asset: identità stabile, separata dai dati che cambiano.

CREATE TABLE incarico_asset (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_incarico_asset integer NOT NULL CHECK (id_incarico_asset>0),
  id_asset integer NOT NULL CHECK (id_asset>0),
  id_persona integer NOT NULL CHECK (id_persona>0),
  ruolo text NOT NULL CHECK (btrim(ruolo)<>'') CHECK (ruolo IN ('responsabile_principale', 'custode_tecnico')),
  PRIMARY KEY (id_azienda, id_incarico_asset)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON incarico_asset FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN incarico_asset.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN incarico_asset.id_incarico_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_asset.id_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_asset.id_persona IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_asset.ruolo IS 'responsabile_principale | custode_tecnico; immutabile per identità.';

-- incarico_asset_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE incarico_asset_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_incarico_asset integer NOT NULL CHECK (id_incarico_asset>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  descrizione_mandato text NOT NULL CHECK (btrim(descrizione_mandato)<>''),
  riferimento_designazione text CHECK (btrim(riferimento_designazione)<>''),
  PRIMARY KEY (id_azienda, id_incarico_asset, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON incarico_asset_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN incarico_asset_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN incarico_asset_versione.id_incarico_asset IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_asset_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN incarico_asset_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN incarico_asset_versione.descrizione_mandato IS 'Descrizione del mandato dell’incarico.';

COMMENT ON COLUMN incarico_asset_versione.riferimento_designazione IS 'Riferimento documentale della designazione, se disponibile.';

-- incarico_servizio: identità stabile, separata dai dati che cambiano.

CREATE TABLE incarico_servizio (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_incarico_servizio integer NOT NULL CHECK (id_incarico_servizio>0),
  id_servizio integer NOT NULL CHECK (id_servizio>0),
  id_persona integer NOT NULL CHECK (id_persona>0),
  PRIMARY KEY (id_azienda, id_incarico_servizio)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON incarico_servizio FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN incarico_servizio.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN incarico_servizio.id_incarico_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_servizio.id_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_servizio.id_persona IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

-- incarico_servizio_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE incarico_servizio_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_incarico_servizio integer NOT NULL CHECK (id_incarico_servizio>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  descrizione_mandato text NOT NULL CHECK (btrim(descrizione_mandato)<>''),
  riferimento_designazione text CHECK (btrim(riferimento_designazione)<>''),
  PRIMARY KEY (id_azienda, id_incarico_servizio, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON incarico_servizio_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN incarico_servizio_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN incarico_servizio_versione.id_incarico_servizio IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_servizio_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN incarico_servizio_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN incarico_servizio_versione.descrizione_mandato IS 'Descrizione del mandato dell’incarico.';

COMMENT ON COLUMN incarico_servizio_versione.riferimento_designazione IS 'Riferimento documentale della designazione, se disponibile.';

-- incarico_azienda: identità stabile, separata dai dati che cambiano.

CREATE TABLE incarico_azienda (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_incarico_azienda integer NOT NULL CHECK (id_incarico_azienda>0),
  id_persona integer NOT NULL CHECK (id_persona>0),
  ruolo text NOT NULL CHECK (btrim(ruolo)<>'') CHECK (ruolo IN ('responsabile_principale', 'punto_contatto_NIS', 'sostituto_punto_contatto', 'referente_CSIRT', 'sostituto_CSIRT')),
  PRIMARY KEY (id_azienda, id_incarico_azienda)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON incarico_azienda FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN incarico_azienda.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN incarico_azienda.id_incarico_azienda IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_azienda.id_persona IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_azienda.ruolo IS 'responsabile_principale | punto_contatto_NIS | sostituto_punto_contatto | referente_CSIRT | sostituto_CSIRT; immutabile per identità.';

-- incarico_azienda_versione: versioni successive; le righe precedenti si conservano.

CREATE TABLE incarico_azienda_versione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  id_incarico_azienda integer NOT NULL CHECK (id_incarico_azienda>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  stato_record text NOT NULL CHECK (btrim(stato_record)<>'') CHECK (stato_record IN ('attivo', 'ritirato')),
  descrizione_mandato text NOT NULL CHECK (btrim(descrizione_mandato)<>''),
  riferimento_designazione text CHECK (btrim(riferimento_designazione)<>''),
  PRIMARY KEY (id_azienda, id_incarico_azienda, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON incarico_azienda_versione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN incarico_azienda_versione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN incarico_azienda_versione.id_incarico_azienda IS 'Identificatore locale del relativo estremo; stesso perimetro aziendale.';

COMMENT ON COLUMN incarico_azienda_versione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN incarico_azienda_versione.stato_record IS 'attivo | ritirato; attivo comprende anche le bozze.';

COMMENT ON COLUMN incarico_azienda_versione.descrizione_mandato IS 'Descrizione del mandato dell’incarico.';

COMMENT ON COLUMN incarico_azienda_versione.riferimento_designazione IS 'Riferimento documentale della designazione, se disponibile.';

-- macroarea: catalogo o registro condiviso dalle letture del modello.

CREATE TABLE macroarea (
  id_macroarea integer NOT NULL CHECK (id_macroarea>0),
  edizione_modello text NOT NULL CHECK (btrim(edizione_modello)<>''),
  codice_macroarea text NOT NULL CHECK (btrim(codice_macroarea)<>''),
  denominazione text NOT NULL CHECK (btrim(denominazione)<>''),
  categoria_preassegnata text NOT NULL CHECK (btrim(categoria_preassegnata)<>'') CHECK (categoria_preassegnata IN ('minimo', 'basso', 'medio', 'alto')),
  PRIMARY KEY (id_macroarea),
  UNIQUE (edizione_modello, codice_macroarea)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON macroarea FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN macroarea.id_macroarea IS 'Identificatore tecnico globale del catalogo; chiave alternativa (edizione_modello,codice_macroarea).';

COMMENT ON COLUMN macroarea.edizione_modello IS 'Identificatore dell’edizione immutabile delle macroaree; fonte nel repository.';

COMMENT ON COLUMN macroarea.codice_macroarea IS 'Codice interno dichiarato tale, unico nell’edizione.';

COMMENT ON COLUMN macroarea.denominazione IS 'Denominazione registrata, modificabile e non identificante.';

COMMENT ON COLUMN macroarea.categoria_preassegnata IS 'minimo | basso | medio | alto; proprietà del catalogo, non del servizio.';

-- codice_cpv: catalogo o registro condiviso dalle letture del modello.

CREATE TABLE codice_cpv (
  edizione_cpv text NOT NULL CHECK (btrim(edizione_cpv)<>''),
  codice_completo text NOT NULL CHECK (btrim(codice_completo)<>'') CHECK (codice_completo ~ '^[0-9]{8}-[0-9]$'),
  denominazione text NOT NULL CHECK (btrim(denominazione)<>''),
  PRIMARY KEY (edizione_cpv, codice_completo)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON codice_cpv FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN codice_cpv.edizione_cpv IS 'Identificatore dell’edizione immutabile del vocabolario; fonte nel repository.';

COMMENT ON COLUMN codice_cpv.codice_completo IS 'Codice CPV completo di cifra di controllo, conservato come testo.';

COMMENT ON COLUMN codice_cpv.denominazione IS 'Denominazione registrata, modificabile e non identificante.';

-- revisione: catalogo o registro condiviso dalle letture del modello.

CREATE TABLE revisione (
  id_azienda integer NOT NULL CHECK (id_azienda>0),
  numero_revisione integer NOT NULL CHECK (numero_revisione>0),
  registrata_il timestamptz NOT NULL,
  autore_tecnico text NOT NULL CHECK (btrim(autore_tecnico)<>''),
  motivo text NOT NULL CHECK (btrim(motivo)<>''),
  PRIMARY KEY (id_azienda, numero_revisione)
);

CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON revisione FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();

COMMENT ON COLUMN revisione.id_azienda IS 'Identificatore del perimetro aziendale; non un identificativo ACN.';

COMMENT ON COLUMN revisione.numero_revisione IS 'Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita.';

COMMENT ON COLUMN revisione.registrata_il IS 'Istante UTC ordinato coerentemente con le revisioni impegnate; non una chiave unica.';

COMMENT ON COLUMN revisione.autore_tecnico IS 'Identificativo testuale del curatore tecnico; non Persona né validatore di business.';

COMMENT ON COLUMN revisione.motivo IS 'Motivo del cambiamento atomico registrato.';

ALTER TABLE azienda_versione ADD CONSTRAINT fk_azienda_versione_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE azienda_versione ADD CONSTRAINT fk_azienda_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE asset ADD CONSTRAINT fk_asset_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE asset_versione ADD CONSTRAINT fk_asset_versione_1 FOREIGN KEY (id_azienda, id_asset) REFERENCES asset (id_azienda, id_asset) MATCH SIMPLE;

ALTER TABLE asset_versione ADD CONSTRAINT fk_asset_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE servizio ADD CONSTRAINT fk_servizio_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE servizio_versione ADD CONSTRAINT fk_servizio_versione_1 FOREIGN KEY (id_azienda, id_servizio) REFERENCES servizio (id_azienda, id_servizio) MATCH SIMPLE;

ALTER TABLE servizio_versione ADD CONSTRAINT fk_servizio_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE servizio_versione ADD CONSTRAINT fk_servizio_versione_3 FOREIGN KEY (id_macroarea) REFERENCES macroarea (id_macroarea) MATCH SIMPLE;

ALTER TABLE fornitore ADD CONSTRAINT fk_fornitore_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE fornitore_versione ADD CONSTRAINT fk_fornitore_versione_1 FOREIGN KEY (id_azienda, id_fornitore) REFERENCES fornitore (id_azienda, id_fornitore) MATCH SIMPLE;

ALTER TABLE fornitore_versione ADD CONSTRAINT fk_fornitore_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE fornitore_versione ADD CONSTRAINT fk_fornitore_versione_3 FOREIGN KEY (id_azienda, contesto_modificato_in) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE persona ADD CONSTRAINT fk_persona_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE persona_versione ADD CONSTRAINT fk_persona_versione_1 FOREIGN KEY (id_azienda, id_persona) REFERENCES persona (id_azienda, id_persona) MATCH SIMPLE;

ALTER TABLE persona_versione ADD CONSTRAINT fk_persona_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE persona_versione ADD CONSTRAINT fk_persona_versione_3 FOREIGN KEY (id_azienda, id_fornitore_affiliazione) REFERENCES fornitore (id_azienda, id_fornitore) MATCH SIMPLE;

ALTER TABLE fornitura ADD CONSTRAINT fk_fornitura_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE fornitura ADD CONSTRAINT fk_fornitura_2 FOREIGN KEY (id_azienda, id_fornitore) REFERENCES fornitore (id_azienda, id_fornitore) MATCH SIMPLE;

ALTER TABLE fornitura_versione ADD CONSTRAINT fk_fornitura_versione_1 FOREIGN KEY (id_azienda, id_fornitura) REFERENCES fornitura (id_azienda, id_fornitura) MATCH SIMPLE;

ALTER TABLE fornitura_versione ADD CONSTRAINT fk_fornitura_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE fornitura_versione ADD CONSTRAINT fk_fornitura_versione_3 FOREIGN KEY (id_azienda, id_persona_referente) REFERENCES persona (id_azienda, id_persona) MATCH SIMPLE;

ALTER TABLE supporto ADD CONSTRAINT fk_supporto_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE supporto ADD CONSTRAINT fk_supporto_2 FOREIGN KEY (id_azienda, id_servizio) REFERENCES servizio (id_azienda, id_servizio) MATCH SIMPLE;

ALTER TABLE supporto ADD CONSTRAINT fk_supporto_3 FOREIGN KEY (id_azienda, id_asset) REFERENCES asset (id_azienda, id_asset) MATCH SIMPLE;

ALTER TABLE supporto_versione ADD CONSTRAINT fk_supporto_versione_1 FOREIGN KEY (id_azienda, id_supporto) REFERENCES supporto (id_azienda, id_supporto) MATCH SIMPLE;

ALTER TABLE supporto_versione ADD CONSTRAINT fk_supporto_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE dipendenza_asset ADD CONSTRAINT fk_dipendenza_asset_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE dipendenza_asset ADD CONSTRAINT fk_dipendenza_asset_2 FOREIGN KEY (id_azienda, id_dipendente) REFERENCES asset (id_azienda, id_asset) MATCH SIMPLE;

ALTER TABLE dipendenza_asset ADD CONSTRAINT fk_dipendenza_asset_3 FOREIGN KEY (id_azienda, id_necessario) REFERENCES asset (id_azienda, id_asset) MATCH SIMPLE;

ALTER TABLE dipendenza_asset_versione ADD CONSTRAINT fk_dipendenza_asset_versione_1 FOREIGN KEY (id_azienda, id_dipendenza_asset) REFERENCES dipendenza_asset (id_azienda, id_dipendenza_asset) MATCH SIMPLE;

ALTER TABLE dipendenza_asset_versione ADD CONSTRAINT fk_dipendenza_asset_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE dipendenza_servizio ADD CONSTRAINT fk_dipendenza_servizio_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE dipendenza_servizio ADD CONSTRAINT fk_dipendenza_servizio_2 FOREIGN KEY (id_azienda, id_dipendente) REFERENCES servizio (id_azienda, id_servizio) MATCH SIMPLE;

ALTER TABLE dipendenza_servizio ADD CONSTRAINT fk_dipendenza_servizio_3 FOREIGN KEY (id_azienda, id_necessario) REFERENCES servizio (id_azienda, id_servizio) MATCH SIMPLE;

ALTER TABLE dipendenza_servizio_versione ADD CONSTRAINT fk_dipendenza_servizio_versione_1 FOREIGN KEY (id_azienda, id_dipendenza_servizio) REFERENCES dipendenza_servizio (id_azienda, id_dipendenza_servizio) MATCH SIMPLE;

ALTER TABLE dipendenza_servizio_versione ADD CONSTRAINT fk_dipendenza_servizio_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE copertura_asset ADD CONSTRAINT fk_copertura_asset_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE copertura_asset ADD CONSTRAINT fk_copertura_asset_2 FOREIGN KEY (id_azienda, id_fornitura) REFERENCES fornitura (id_azienda, id_fornitura) MATCH SIMPLE;

ALTER TABLE copertura_asset ADD CONSTRAINT fk_copertura_asset_3 FOREIGN KEY (id_azienda, id_asset) REFERENCES asset (id_azienda, id_asset) MATCH SIMPLE;

ALTER TABLE copertura_asset_versione ADD CONSTRAINT fk_copertura_asset_versione_1 FOREIGN KEY (id_azienda, id_copertura_asset) REFERENCES copertura_asset (id_azienda, id_copertura_asset) MATCH SIMPLE;

ALTER TABLE copertura_asset_versione ADD CONSTRAINT fk_copertura_asset_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE copertura_servizio ADD CONSTRAINT fk_copertura_servizio_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE copertura_servizio ADD CONSTRAINT fk_copertura_servizio_2 FOREIGN KEY (id_azienda, id_fornitura) REFERENCES fornitura (id_azienda, id_fornitura) MATCH SIMPLE;

ALTER TABLE copertura_servizio ADD CONSTRAINT fk_copertura_servizio_3 FOREIGN KEY (id_azienda, id_servizio) REFERENCES servizio (id_azienda, id_servizio) MATCH SIMPLE;

ALTER TABLE copertura_servizio_versione ADD CONSTRAINT fk_copertura_servizio_versione_1 FOREIGN KEY (id_azienda, id_copertura_servizio) REFERENCES copertura_servizio (id_azienda, id_copertura_servizio) MATCH SIMPLE;

ALTER TABLE copertura_servizio_versione ADD CONSTRAINT fk_copertura_servizio_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE fornitura_cpv ADD CONSTRAINT fk_fornitura_cpv_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE fornitura_cpv ADD CONSTRAINT fk_fornitura_cpv_2 FOREIGN KEY (id_azienda, id_fornitura) REFERENCES fornitura (id_azienda, id_fornitura) MATCH SIMPLE;

ALTER TABLE fornitura_cpv ADD CONSTRAINT fk_fornitura_cpv_3 FOREIGN KEY (edizione_cpv, codice_completo) REFERENCES codice_cpv (edizione_cpv, codice_completo) MATCH SIMPLE;

ALTER TABLE fornitura_cpv_versione ADD CONSTRAINT fk_fornitura_cpv_versione_1 FOREIGN KEY (id_azienda, id_fornitura_cpv) REFERENCES fornitura_cpv (id_azienda, id_fornitura_cpv) MATCH SIMPLE;

ALTER TABLE fornitura_cpv_versione ADD CONSTRAINT fk_fornitura_cpv_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE incarico_asset ADD CONSTRAINT fk_incarico_asset_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE incarico_asset ADD CONSTRAINT fk_incarico_asset_2 FOREIGN KEY (id_azienda, id_persona) REFERENCES persona (id_azienda, id_persona) MATCH SIMPLE;

ALTER TABLE incarico_asset ADD CONSTRAINT fk_incarico_asset_3 FOREIGN KEY (id_azienda, id_asset) REFERENCES asset (id_azienda, id_asset) MATCH SIMPLE;

ALTER TABLE incarico_asset_versione ADD CONSTRAINT fk_incarico_asset_versione_1 FOREIGN KEY (id_azienda, id_incarico_asset) REFERENCES incarico_asset (id_azienda, id_incarico_asset) MATCH SIMPLE;

ALTER TABLE incarico_asset_versione ADD CONSTRAINT fk_incarico_asset_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE incarico_servizio ADD CONSTRAINT fk_incarico_servizio_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE incarico_servizio ADD CONSTRAINT fk_incarico_servizio_2 FOREIGN KEY (id_azienda, id_persona) REFERENCES persona (id_azienda, id_persona) MATCH SIMPLE;

ALTER TABLE incarico_servizio ADD CONSTRAINT fk_incarico_servizio_3 FOREIGN KEY (id_azienda, id_servizio) REFERENCES servizio (id_azienda, id_servizio) MATCH SIMPLE;

ALTER TABLE incarico_servizio_versione ADD CONSTRAINT fk_incarico_servizio_versione_1 FOREIGN KEY (id_azienda, id_incarico_servizio) REFERENCES incarico_servizio (id_azienda, id_incarico_servizio) MATCH SIMPLE;

ALTER TABLE incarico_servizio_versione ADD CONSTRAINT fk_incarico_servizio_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE incarico_azienda ADD CONSTRAINT fk_incarico_azienda_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

ALTER TABLE incarico_azienda ADD CONSTRAINT fk_incarico_azienda_2 FOREIGN KEY (id_azienda, id_persona) REFERENCES persona (id_azienda, id_persona) MATCH SIMPLE;

ALTER TABLE incarico_azienda_versione ADD CONSTRAINT fk_incarico_azienda_versione_1 FOREIGN KEY (id_azienda, id_incarico_azienda) REFERENCES incarico_azienda (id_azienda, id_incarico_azienda) MATCH SIMPLE;

ALTER TABLE incarico_azienda_versione ADD CONSTRAINT fk_incarico_azienda_versione_2 FOREIGN KEY (id_azienda, numero_revisione) REFERENCES revisione (id_azienda, numero_revisione) MATCH SIMPLE;

ALTER TABLE revisione ADD CONSTRAINT fk_revisione_1 FOREIGN KEY (id_azienda) REFERENCES azienda (id_azienda) MATCH SIMPLE;

CREATE INDEX asset_versione_revisione_idx ON asset_versione (id_azienda,numero_revisione);

CREATE INDEX servizio_versione_revisione_idx ON servizio_versione (id_azienda,numero_revisione);

CREATE INDEX fornitore_versione_revisione_idx ON fornitore_versione (id_azienda,numero_revisione);

CREATE INDEX persona_versione_revisione_idx ON persona_versione (id_azienda,numero_revisione);

CREATE INDEX fornitura_versione_revisione_idx ON fornitura_versione (id_azienda,numero_revisione);

CREATE INDEX supporto_versione_revisione_idx ON supporto_versione (id_azienda,numero_revisione);

CREATE INDEX dipendenza_asset_versione_revisione_idx ON dipendenza_asset_versione (id_azienda,numero_revisione);

CREATE INDEX dipendenza_servizio_versione_revisione_idx ON dipendenza_servizio_versione (id_azienda,numero_revisione);

CREATE INDEX copertura_asset_versione_revisione_idx ON copertura_asset_versione (id_azienda,numero_revisione);

CREATE INDEX copertura_servizio_versione_revisione_idx ON copertura_servizio_versione (id_azienda,numero_revisione);

CREATE INDEX fornitura_cpv_versione_revisione_idx ON fornitura_cpv_versione (id_azienda,numero_revisione);

CREATE INDEX incarico_asset_versione_revisione_idx ON incarico_asset_versione (id_azienda,numero_revisione);

CREATE INDEX incarico_servizio_versione_revisione_idx ON incarico_servizio_versione (id_azienda,numero_revisione);

CREATE INDEX incarico_azienda_versione_revisione_idx ON incarico_azienda_versione (id_azienda,numero_revisione);

CREATE FUNCTION _require_revision(a integer,r integer) RETURNS boolean LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN IF NOT EXISTS (SELECT FROM pw19.revisione WHERE id_azienda=a AND numero_revisione=r) THEN RAISE EXCEPTION 'PW_REV revisione inesistente' USING ERRCODE='22023'; END IF; RETURN true; END $$;

CREATE VIEW azienda_storia AS SELECT i.id_azienda, i.codice, v.numero_revisione, v.stato_record, v.denominazione, v.paese, v.identificativo_fiscale, v.stato_fiscale, v.motivo_assenza, v.settore, v.ipotesi_inquadramento, v.stato_nis_dichiarato, v.fonte_inquadramento, v.modello_servizi FROM azienda i JOIN azienda_versione v USING (id_azienda);

-- azienda_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION azienda_a(a integer,r integer) RETURNS SETOF azienda_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda) * FROM pw19.azienda_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda,numero_revisione DESC; END $$;

CREATE VIEW azienda_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL azienda_a(a.id_azienda,a.r) s;

CREATE VIEW asset_storia AS SELECT i.id_azienda, i.id_asset, i.codice, v.numero_revisione, v.stato_record, v.nome, v.descrizione, v.tipo, v.stato_operativo, v.regime_utilizzo, v.nota_titolarita, v.c, v.i, v.a, v.scenario_impatto, v.motivazione_ci, v.data_valutazione, v.riferimento_evidenza FROM asset i JOIN asset_versione v USING (id_azienda, id_asset);

-- asset_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION asset_a(a integer,r integer) RETURNS SETOF asset_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_asset) * FROM pw19.asset_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_asset,numero_revisione DESC; END $$;

CREATE VIEW asset_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL asset_a(a.id_azienda,a.r) s;

CREATE VIEW servizio_storia AS SELECT i.id_azienda, i.id_servizio, i.codice, v.numero_revisione, v.stato_record, v.nome, v.descrizione, v.natura, v.destinatari, v.stato_operativo, v.id_macroarea, v.categoria_assegnata, v.data_valutazione, v.motivazione_categoria, v.riferimento_evidenza FROM servizio i JOIN servizio_versione v USING (id_azienda, id_servizio);

-- servizio_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION servizio_a(a integer,r integer) RETURNS SETOF servizio_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_servizio) * FROM pw19.servizio_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_servizio,numero_revisione DESC; END $$;

CREATE VIEW servizio_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL servizio_a(a.id_azienda,a.r) s;

CREATE VIEW fornitore_storia AS SELECT i.id_azienda, i.id_fornitore, i.codice, v.numero_revisione, v.stato_record, v.denominazione, v.paese, v.identificativo_fiscale, v.stato_fiscale, v.motivo_assenza, v.criterio_ict, v.criterio_impatto, v.motivazione_ict, v.motivazione_impatto, v.data_esame, v.riferimento_evidenza, v.stato_esame, v.contesto_modificato_in FROM fornitore i JOIN fornitore_versione v USING (id_azienda, id_fornitore);

-- fornitore_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION fornitore_a(a integer,r integer) RETURNS SETOF fornitore_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_fornitore) * FROM pw19.fornitore_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_fornitore,numero_revisione DESC; END $$;

CREATE VIEW fornitore_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL fornitore_a(a.id_azienda,a.r) s;

CREATE VIEW persona_storia AS SELECT i.id_azienda, i.id_persona, i.codice, v.numero_revisione, v.stato_record, v.nome_visualizzato, v.email_professionale, v.telefono_professionale, v.id_fornitore_affiliazione FROM persona i JOIN persona_versione v USING (id_azienda, id_persona);

-- persona_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION persona_a(a integer,r integer) RETURNS SETOF persona_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_persona) * FROM pw19.persona_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_persona,numero_revisione DESC; END $$;

CREATE VIEW persona_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL persona_a(a.id_azienda,a.r) s;

CREATE VIEW fornitura_storia AS SELECT i.id_azienda, i.id_fornitura, i.codice, i.id_fornitore, v.numero_revisione, v.stato_record, v.oggetto, v.descrizione, v.natura, v.stato_operativo, v.riferimento_accordo, v.stato_cpv, v.motivo_cpv, v.id_persona_referente FROM fornitura i JOIN fornitura_versione v USING (id_azienda, id_fornitura);

-- fornitura_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION fornitura_a(a integer,r integer) RETURNS SETOF fornitura_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_fornitura) * FROM pw19.fornitura_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_fornitura,numero_revisione DESC; END $$;

CREATE VIEW fornitura_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL fornitura_a(a.id_azienda,a.r) s;

CREATE VIEW supporto_storia AS SELECT i.id_azienda, i.id_supporto, i.id_servizio, i.id_asset, v.numero_revisione, v.stato_record, v.funzione, v.modalita FROM supporto i JOIN supporto_versione v USING (id_azienda, id_supporto);

-- supporto_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION supporto_a(a integer,r integer) RETURNS SETOF supporto_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_supporto) * FROM pw19.supporto_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_supporto,numero_revisione DESC; END $$;

CREATE VIEW supporto_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL supporto_a(a.id_azienda,a.r) s;

CREATE VIEW dipendenza_asset_storia AS SELECT i.id_azienda, i.id_dipendenza_asset, i.id_dipendente, i.id_necessario, v.numero_revisione, v.stato_record, v.natura, v.descrizione, v.condizione FROM dipendenza_asset i JOIN dipendenza_asset_versione v USING (id_azienda, id_dipendenza_asset);

-- dipendenza_asset_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION dipendenza_asset_a(a integer,r integer) RETURNS SETOF dipendenza_asset_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_dipendenza_asset) * FROM pw19.dipendenza_asset_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_dipendenza_asset,numero_revisione DESC; END $$;

CREATE VIEW dipendenza_asset_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL dipendenza_asset_a(a.id_azienda,a.r) s;

CREATE VIEW dipendenza_servizio_storia AS SELECT i.id_azienda, i.id_dipendenza_servizio, i.id_dipendente, i.id_necessario, v.numero_revisione, v.stato_record, v.natura, v.descrizione, v.condizione FROM dipendenza_servizio i JOIN dipendenza_servizio_versione v USING (id_azienda, id_dipendenza_servizio);

-- dipendenza_servizio_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION dipendenza_servizio_a(a integer,r integer) RETURNS SETOF dipendenza_servizio_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_dipendenza_servizio) * FROM pw19.dipendenza_servizio_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_dipendenza_servizio,numero_revisione DESC; END $$;

CREATE VIEW dipendenza_servizio_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL dipendenza_servizio_a(a.id_azienda,a.r) s;

CREATE VIEW copertura_asset_storia AS SELECT i.id_azienda, i.id_copertura_asset, i.id_fornitura, i.id_asset, v.numero_revisione, v.stato_record, v.funzione, v.condizioni FROM copertura_asset i JOIN copertura_asset_versione v USING (id_azienda, id_copertura_asset);

-- copertura_asset_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION copertura_asset_a(a integer,r integer) RETURNS SETOF copertura_asset_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_copertura_asset) * FROM pw19.copertura_asset_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_copertura_asset,numero_revisione DESC; END $$;

CREATE VIEW copertura_asset_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL copertura_asset_a(a.id_azienda,a.r) s;

CREATE VIEW copertura_servizio_storia AS SELECT i.id_azienda, i.id_copertura_servizio, i.id_fornitura, i.id_servizio, v.numero_revisione, v.stato_record, v.funzione, v.condizioni FROM copertura_servizio i JOIN copertura_servizio_versione v USING (id_azienda, id_copertura_servizio);

-- copertura_servizio_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION copertura_servizio_a(a integer,r integer) RETURNS SETOF copertura_servizio_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_copertura_servizio) * FROM pw19.copertura_servizio_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_copertura_servizio,numero_revisione DESC; END $$;

CREATE VIEW copertura_servizio_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL copertura_servizio_a(a.id_azienda,a.r) s;

CREATE VIEW fornitura_cpv_storia AS SELECT i.id_azienda, i.id_fornitura_cpv, i.id_fornitura, i.edizione_cpv, i.codice_completo, v.numero_revisione, v.stato_record, v.motivazione_pertinenza FROM fornitura_cpv i JOIN fornitura_cpv_versione v USING (id_azienda, id_fornitura_cpv);

-- fornitura_cpv_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION fornitura_cpv_a(a integer,r integer) RETURNS SETOF fornitura_cpv_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_fornitura_cpv) * FROM pw19.fornitura_cpv_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_fornitura_cpv,numero_revisione DESC; END $$;

CREATE VIEW fornitura_cpv_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL fornitura_cpv_a(a.id_azienda,a.r) s;

CREATE VIEW incarico_asset_storia AS SELECT i.id_azienda, i.id_incarico_asset, i.id_asset, i.id_persona, i.ruolo, v.numero_revisione, v.stato_record, v.descrizione_mandato, v.riferimento_designazione FROM incarico_asset i JOIN incarico_asset_versione v USING (id_azienda, id_incarico_asset);

-- incarico_asset_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION incarico_asset_a(a integer,r integer) RETURNS SETOF incarico_asset_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_incarico_asset) * FROM pw19.incarico_asset_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_incarico_asset,numero_revisione DESC; END $$;

CREATE VIEW incarico_asset_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL incarico_asset_a(a.id_azienda,a.r) s;

CREATE VIEW incarico_servizio_storia AS SELECT i.id_azienda, i.id_incarico_servizio, i.id_servizio, i.id_persona, v.numero_revisione, v.stato_record, v.descrizione_mandato, v.riferimento_designazione FROM incarico_servizio i JOIN incarico_servizio_versione v USING (id_azienda, id_incarico_servizio);

-- incarico_servizio_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION incarico_servizio_a(a integer,r integer) RETURNS SETOF incarico_servizio_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_incarico_servizio) * FROM pw19.incarico_servizio_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_incarico_servizio,numero_revisione DESC; END $$;

CREATE VIEW incarico_servizio_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL incarico_servizio_a(a.id_azienda,a.r) s;

CREATE VIEW incarico_azienda_storia AS SELECT i.id_azienda, i.id_incarico_azienda, i.id_persona, i.ruolo, v.numero_revisione, v.stato_record, v.descrizione_mandato, v.riferimento_designazione FROM incarico_azienda i JOIN incarico_azienda_versione v USING (id_azienda, id_incarico_azienda);

-- incarico_azienda_a: ultima versione di ciascuna identità non successiva a r.

-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.

CREATE FUNCTION incarico_azienda_a(a integer,r integer) RETURNS SETOF incarico_azienda_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON (id_azienda, id_incarico_azienda) * FROM pw19.incarico_azienda_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY id_azienda, id_incarico_azienda,numero_revisione DESC; END $$;

CREATE VIEW incarico_azienda_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL incarico_azienda_a(a.id_azienda,a.r) s;

CREATE FUNCTION _meta() RETURNS jsonb LANGUAGE sql IMMUTABLE AS $$ SELECT '{"azienda": {"id": "id_azienda", "identity": ["id_azienda", "codice"], "version": ["id_azienda", "numero_revisione", "stato_record", "denominazione", "paese", "identificativo_fiscale", "stato_fiscale", "motivo_assenza", "settore", "ipotesi_inquadramento", "stato_nis_dichiarato", "fonte_inquadramento", "modello_servizi"], "columns": ["id_azienda", "codice", "numero_revisione", "stato_record", "denominazione", "paese", "identificativo_fiscale", "stato_fiscale", "motivo_assenza", "settore", "ipotesi_inquadramento", "stato_nis_dichiarato", "fonte_inquadramento", "modello_servizi"], "references": []}, "asset": {"id": "id_asset", "identity": ["id_azienda", "id_asset", "codice"], "version": ["id_azienda", "id_asset", "numero_revisione", "stato_record", "nome", "descrizione", "tipo", "stato_operativo", "regime_utilizzo", "nota_titolarita", "c", "i", "a", "scenario_impatto", "motivazione_ci", "data_valutazione", "riferimento_evidenza"], "columns": ["id_azienda", "id_asset", "codice", "numero_revisione", "stato_record", "nome", "descrizione", "tipo", "stato_operativo", "regime_utilizzo", "nota_titolarita", "c", "i", "a", "scenario_impatto", "motivazione_ci", "data_valutazione", "riferimento_evidenza"], "references": []}, "servizio": {"id": "id_servizio", "identity": ["id_azienda", "id_servizio", "codice"], "version": ["id_azienda", "id_servizio", "numero_revisione", "stato_record", "nome", "descrizione", "natura", "destinatari", "stato_operativo", "id_macroarea", "categoria_assegnata", "data_valutazione", "motivazione_categoria", "riferimento_evidenza"], "columns": ["id_azienda", "id_servizio", "codice", "numero_revisione", "stato_record", "nome", "descrizione", "natura", "destinatari", "stato_operativo", "id_macroarea", "categoria_assegnata", "data_valutazione", "motivazione_categoria", "riferimento_evidenza"], "references": []}, "fornitore": {"id": "id_fornitore", "identity": ["id_azienda", "id_fornitore", "codice"], "version": ["id_azienda", "id_fornitore", "numero_revisione", "stato_record", "denominazione", "paese", "identificativo_fiscale", "stato_fiscale", "motivo_assenza", "criterio_ict", "criterio_impatto", "motivazione_ict", "motivazione_impatto", "data_esame", "riferimento_evidenza", "stato_esame", "contesto_modificato_in"], "columns": ["id_azienda", "id_fornitore", "codice", "numero_revisione", "stato_record", "denominazione", "paese", "identificativo_fiscale", "stato_fiscale", "motivo_assenza", "criterio_ict", "criterio_impatto", "motivazione_ict", "motivazione_impatto", "data_esame", "riferimento_evidenza", "stato_esame", "contesto_modificato_in"], "references": []}, "persona": {"id": "id_persona", "identity": ["id_azienda", "id_persona", "codice"], "version": ["id_azienda", "id_persona", "numero_revisione", "stato_record", "nome_visualizzato", "email_professionale", "telefono_professionale", "id_fornitore_affiliazione"], "columns": ["id_azienda", "id_persona", "codice", "numero_revisione", "stato_record", "nome_visualizzato", "email_professionale", "telefono_professionale", "id_fornitore_affiliazione"], "references": []}, "fornitura": {"id": "id_fornitura", "identity": ["id_azienda", "id_fornitura", "codice", "id_fornitore"], "version": ["id_azienda", "id_fornitura", "numero_revisione", "stato_record", "oggetto", "descrizione", "natura", "stato_operativo", "riferimento_accordo", "stato_cpv", "motivo_cpv", "id_persona_referente"], "columns": ["id_azienda", "id_fornitura", "codice", "id_fornitore", "numero_revisione", "stato_record", "oggetto", "descrizione", "natura", "stato_operativo", "riferimento_accordo", "stato_cpv", "motivo_cpv", "id_persona_referente"], "references": [{"column": "id_fornitore", "target": "fornitore"}]}, "supporto": {"id": "id_supporto", "identity": ["id_azienda", "id_supporto", "id_servizio", "id_asset"], "version": ["id_azienda", "id_supporto", "numero_revisione", "stato_record", "funzione", "modalita"], "columns": ["id_azienda", "id_supporto", "id_servizio", "id_asset", "numero_revisione", "stato_record", "funzione", "modalita"], "references": [{"column": "id_servizio", "target": "servizio"}, {"column": "id_asset", "target": "asset"}]}, "dipendenza_asset": {"id": "id_dipendenza_asset", "identity": ["id_azienda", "id_dipendenza_asset", "id_dipendente", "id_necessario"], "version": ["id_azienda", "id_dipendenza_asset", "numero_revisione", "stato_record", "natura", "descrizione", "condizione"], "columns": ["id_azienda", "id_dipendenza_asset", "id_dipendente", "id_necessario", "numero_revisione", "stato_record", "natura", "descrizione", "condizione"], "references": [{"column": "id_dipendente", "target": "asset"}, {"column": "id_necessario", "target": "asset"}]}, "dipendenza_servizio": {"id": "id_dipendenza_servizio", "identity": ["id_azienda", "id_dipendenza_servizio", "id_dipendente", "id_necessario"], "version": ["id_azienda", "id_dipendenza_servizio", "numero_revisione", "stato_record", "natura", "descrizione", "condizione"], "columns": ["id_azienda", "id_dipendenza_servizio", "id_dipendente", "id_necessario", "numero_revisione", "stato_record", "natura", "descrizione", "condizione"], "references": [{"column": "id_dipendente", "target": "servizio"}, {"column": "id_necessario", "target": "servizio"}]}, "copertura_asset": {"id": "id_copertura_asset", "identity": ["id_azienda", "id_copertura_asset", "id_fornitura", "id_asset"], "version": ["id_azienda", "id_copertura_asset", "numero_revisione", "stato_record", "funzione", "condizioni"], "columns": ["id_azienda", "id_copertura_asset", "id_fornitura", "id_asset", "numero_revisione", "stato_record", "funzione", "condizioni"], "references": [{"column": "id_fornitura", "target": "fornitura"}, {"column": "id_asset", "target": "asset"}]}, "copertura_servizio": {"id": "id_copertura_servizio", "identity": ["id_azienda", "id_copertura_servizio", "id_fornitura", "id_servizio"], "version": ["id_azienda", "id_copertura_servizio", "numero_revisione", "stato_record", "funzione", "condizioni"], "columns": ["id_azienda", "id_copertura_servizio", "id_fornitura", "id_servizio", "numero_revisione", "stato_record", "funzione", "condizioni"], "references": [{"column": "id_fornitura", "target": "fornitura"}, {"column": "id_servizio", "target": "servizio"}]}, "fornitura_cpv": {"id": "id_fornitura_cpv", "identity": ["id_azienda", "id_fornitura_cpv", "id_fornitura", "edizione_cpv", "codice_completo"], "version": ["id_azienda", "id_fornitura_cpv", "numero_revisione", "stato_record", "motivazione_pertinenza"], "columns": ["id_azienda", "id_fornitura_cpv", "id_fornitura", "edizione_cpv", "codice_completo", "numero_revisione", "stato_record", "motivazione_pertinenza"], "references": [{"column": "id_fornitura", "target": "fornitura"}, {"column": "codice_completo", "target": "codice_cpv"}]}, "incarico_asset": {"id": "id_incarico_asset", "identity": ["id_azienda", "id_incarico_asset", "id_asset", "id_persona", "ruolo"], "version": ["id_azienda", "id_incarico_asset", "numero_revisione", "stato_record", "descrizione_mandato", "riferimento_designazione"], "columns": ["id_azienda", "id_incarico_asset", "id_asset", "id_persona", "ruolo", "numero_revisione", "stato_record", "descrizione_mandato", "riferimento_designazione"], "references": [{"column": "id_persona", "target": "persona"}, {"column": "id_asset", "target": "asset"}]}, "incarico_servizio": {"id": "id_incarico_servizio", "identity": ["id_azienda", "id_incarico_servizio", "id_servizio", "id_persona"], "version": ["id_azienda", "id_incarico_servizio", "numero_revisione", "stato_record", "descrizione_mandato", "riferimento_designazione"], "columns": ["id_azienda", "id_incarico_servizio", "id_servizio", "id_persona", "numero_revisione", "stato_record", "descrizione_mandato", "riferimento_designazione"], "references": [{"column": "id_persona", "target": "persona"}, {"column": "id_servizio", "target": "servizio"}]}, "incarico_azienda": {"id": "id_incarico_azienda", "identity": ["id_azienda", "id_incarico_azienda", "id_persona", "ruolo"], "version": ["id_azienda", "id_incarico_azienda", "numero_revisione", "stato_record", "descrizione_mandato", "riferimento_designazione"], "columns": ["id_azienda", "id_incarico_azienda", "id_persona", "ruolo", "numero_revisione", "stato_record", "descrizione_mandato", "riferimento_designazione"], "references": [{"column": "id_persona", "target": "persona"}]}}'::jsonb $$;

CREATE FUNCTION _uniqueness() RETURNS jsonb LANGUAGE sql IMMUTABLE AS $$ SELECT '[{"id": "U01", "table": "supporto", "columns": ["id_azienda", "id_servizio", "id_asset"], "predicate": "Ultima versione a r attiva"}, {"id": "U02", "table": "dipendenza_asset", "columns": ["id_azienda", "id_dipendente", "id_necessario"], "predicate": "Ultima versione a r attiva"}, {"id": "U03", "table": "dipendenza_servizio", "columns": ["id_azienda", "id_dipendente", "id_necessario"], "predicate": "Ultima versione a r attiva"}, {"id": "U04", "table": "copertura_asset", "columns": ["id_azienda", "id_fornitura", "id_asset"], "predicate": "Ultima versione a r attiva"}, {"id": "U05", "table": "copertura_servizio", "columns": ["id_azienda", "id_fornitura", "id_servizio"], "predicate": "Ultima versione a r attiva"}, {"id": "U06", "table": "fornitura_cpv", "columns": ["id_azienda", "id_fornitura", "edizione_cpv", "codice_completo"], "predicate": "Ultima versione a r attiva"}, {"id": "U07", "table": "incarico_asset", "columns": ["id_azienda", "id_asset", "id_persona", "ruolo"], "predicate": "Ultima versione a r attiva"}, {"id": "U08", "table": "incarico_servizio", "columns": ["id_azienda", "id_servizio", "id_persona"], "predicate": "Ultima versione a r attiva"}, {"id": "U09", "table": "incarico_azienda", "columns": ["id_azienda", "id_persona", "ruolo"], "predicate": "Ultima versione a r attiva"}]'::jsonb $$;
