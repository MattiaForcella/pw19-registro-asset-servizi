# Dizionario dello schema relazionale

Il dizionario descrive il significato dei campi, le chiavi e i collegamenti delle 33 tabelle del registro PW19.

## azienda

**Famiglia:** identita. **PK:** `id_azienda`.

**Chiavi candidate:** (`id_azienda`); (`codice`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `codice` | no | Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo. |

**Riferimenti:**

Nessuna FK.

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda` → `codice`.
- `codice` → `id_azienda`.

## azienda_versione

**Famiglia:** versione. **PK:** `id_azienda`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `denominazione` | no | Denominazione registrata, modificabile e non identificante. |
| `paese` | no | Codice territoriale; nessuna descrizione geografica duplicata. |
| `identificativo_fiscale` | sì | Testo; presente se e solo se stato_fiscale=noto. Mai identificativi reali nel campione. |
| `stato_fiscale` | no | noto / da_acquisire / non_applicabile. |
| `motivo_assenza` | sì | Motivazione; obbligatoria se non_applicabile. |
| `settore` | no | Settore dichiarato nel caso simulato. |
| `ipotesi_inquadramento` | no | Ipotesi descrittive del caso; non un algoritmo di assoggettamento. |
| `stato_nis_dichiarato` | no | importante / essenziale / da_verificare. |
| `fonte_inquadramento` | sì | Riferimento della dichiarazione di inquadramento. |
| `modello_servizi` | no | Edizione selezionata dall’azienda; metadati immutabili conservati nel repository. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `numero_revisione` → `stato_record`, `denominazione`, `paese`, `identificativo_fiscale`, `stato_fiscale`, `motivo_assenza`, `settore`, `ipotesi_inquadramento`, `stato_nis_dichiarato`, `fonte_inquadramento`, `modello_servizi`.

## asset

**Famiglia:** identita. **PK:** `id_azienda`, `id_asset`.

**Chiavi candidate:** (`id_azienda`, `id_asset`); (`id_azienda`, `codice`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `codice` | no | Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_asset` → `codice`.
- `id_azienda`, `codice` → `id_asset`.

## asset_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_asset`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_asset`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `nome` | no | Nome descrittivo modificabile, non identificante. |
| `descrizione` | no | Descrizione funzionale del fatto; testo non vuoto. |
| `tipo` | no | dispositivo / software / dataset / risorsa_tecnica. |
| `stato_operativo` | no | bozza / in_esercizio / sospeso. |
| `regime_utilizzo` | no | proprio / noleggio / servizio_terzi / altro / da_verificare. |
| `nota_titolarita` | sì | Nota descrittiva facoltativa sulla titolarità. |
| `c` | sì | Intero 1..4, riservatezza; NULL=non valutato. |
| `i` | sì | Intero 1..4, integrità; NULL=non valutato. |
| `a` | sì | Intero 1..4, disponibilità; NULL=non valutato. |
| `scenario_impatto` | sì | Scenario alimentare su cui si fondano le valutazioni, inclusi gli utilizzi condivisi. |
| `motivazione_ci` | sì | Motivazione del giudizio interno CI-1. |
| `data_valutazione` | sì | Data della valutazione dichiarata; non determina la decorrenza dello storico. |
| `riferimento_evidenza` | sì | Riferimento atomico a dossier immutabile e identificabile per versione/impronta, non lista di evidenze. |

**Riferimenti:**

- (`id_azienda`, `id_asset`) → `asset` (`id_azienda`, `id_asset`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_asset`, `numero_revisione` → `stato_record`, `nome`, `descrizione`, `tipo`, `stato_operativo`, `regime_utilizzo`, `nota_titolarita`, `c`, `i`, `a`, `scenario_impatto`, `motivazione_ci`, `data_valutazione`, `riferimento_evidenza`.

## servizio

**Famiglia:** identita. **PK:** `id_azienda`, `id_servizio`.

**Chiavi candidate:** (`id_azienda`, `id_servizio`); (`id_azienda`, `codice`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `codice` | no | Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_servizio` → `codice`.
- `id_azienda`, `codice` → `id_servizio`.

## servizio_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_servizio`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_servizio`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `nome` | no | Nome descrittivo modificabile, non identificante. |
| `descrizione` | no | Descrizione funzionale del fatto; testo non vuoto. |
| `natura` | no | attivita / servizio. |
| `destinatari` | no | interni / esterni / entrambi. |
| `stato_operativo` | no | bozza / in_esercizio / sospeso. |
| `id_macroarea` | sì | Identificatore tecnico globale del catalogo; chiave alternativa (edizione_modello,codice_macroarea). |
| `categoria_assegnata` | sì | minimo / basso / medio / alto; assenza significa non classificato. |
| `data_valutazione` | sì | Data della valutazione dichiarata; non determina la decorrenza dello storico. |
| `motivazione_categoria` | sì | Motivazione della categoria assegnata e dell’eventuale scostamento. |
| `riferimento_evidenza` | sì | Riferimento atomico a dossier immutabile e identificabile per versione/impronta, non lista di evidenze. |

**Riferimenti:**

- (`id_azienda`, `id_servizio`) → `servizio` (`id_azienda`, `id_servizio`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).
- (`id_macroarea`) → `macroarea` (`id_macroarea`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_servizio`, `numero_revisione` → `stato_record`, `nome`, `descrizione`, `natura`, `destinatari`, `stato_operativo`, `id_macroarea`, `categoria_assegnata`, `data_valutazione`, `motivazione_categoria`, `riferimento_evidenza`.

## fornitore

**Famiglia:** identita. **PK:** `id_azienda`, `id_fornitore`.

**Chiavi candidate:** (`id_azienda`, `id_fornitore`); (`id_azienda`, `codice`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_fornitore` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `codice` | no | Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_fornitore` → `codice`.
- `id_azienda`, `codice` → `id_fornitore`.

## fornitore_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_fornitore`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_fornitore`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_fornitore` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `denominazione` | no | Denominazione registrata, modificabile e non identificante. |
| `paese` | no | Codice territoriale; nessuna descrizione geografica duplicata. |
| `identificativo_fiscale` | sì | Testo; presente se e solo se stato_fiscale=noto. Mai identificativi reali nel campione. |
| `stato_fiscale` | no | noto / da_acquisire / non_applicabile. |
| `motivo_assenza` | sì | Motivazione; obbligatoria se non_applicabile. |
| `criterio_ict` | no | si / no / da_valutare; distinto dal criterio di impatto. |
| `criterio_impatto` | no | si / no / da_valutare; il mero numero dei fornitori non determina il valore. |
| `motivazione_ict` | sì | Motivo obbligatorio per un criterio ICT espresso. |
| `motivazione_impatto` | sì | Motivo obbligatorio per un criterio di impatto espresso. |
| `data_esame` | sì | Data dichiarata dell’esame; non sostituisce la revisione del dossier. |
| `riferimento_evidenza` | sì | Riferimento atomico a dossier immutabile e identificabile per versione/impronta, non lista di evidenze. |
| `stato_esame` | no | da_valutare / esaminato / da_riesaminare. |
| `contesto_modificato_in` | no | Numero della revisione della stessa azienda dell’ultima variazione pertinente V09; non decresce. |

**Riferimenti:**

- (`id_azienda`, `id_fornitore`) → `fornitore` (`id_azienda`, `id_fornitore`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).
- (`id_azienda`, `contesto_modificato_in`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_fornitore`, `numero_revisione` → `stato_record`, `denominazione`, `paese`, `identificativo_fiscale`, `stato_fiscale`, `motivo_assenza`, `criterio_ict`, `criterio_impatto`, `motivazione_ict`, `motivazione_impatto`, `data_esame`, `riferimento_evidenza`, `stato_esame`, `contesto_modificato_in`.

## persona

**Famiglia:** identita. **PK:** `id_azienda`, `id_persona`.

**Chiavi candidate:** (`id_azienda`, `id_persona`); (`id_azienda`, `codice`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_persona` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `codice` | no | Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_persona` → `codice`.
- `id_azienda`, `codice` → `id_persona`.

## persona_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_persona`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_persona`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_persona` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `nome_visualizzato` | no | Nome della persona nel registro; non è una credenziale. |
| `email_professionale` | sì | Recapito professionale essenziale; formato e utilizzabilità da controllare. |
| `telefono_professionale` | sì | Un solo recapito telefonico facoltativo. |
| `id_fornitore_affiliazione` | sì | Identificatore locale del relativo estremo; stesso perimetro aziendale. |

**Riferimenti:**

- (`id_azienda`, `id_persona`) → `persona` (`id_azienda`, `id_persona`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).
- (`id_azienda`, `id_fornitore_affiliazione`) → `fornitore` (`id_azienda`, `id_fornitore`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_persona`, `numero_revisione` → `stato_record`, `nome_visualizzato`, `email_professionale`, `telefono_professionale`, `id_fornitore_affiliazione`.

## fornitura

**Famiglia:** identita. **PK:** `id_azienda`, `id_fornitura`.

**Chiavi candidate:** (`id_azienda`, `id_fornitura`); (`id_azienda`, `codice`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_fornitura` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `codice` | no | Codice leggibile immutabile e non riutilizzabile nel perimetro e tipo. |
| `id_fornitore` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_fornitore`) → `fornitore` (`id_azienda`, `id_fornitore`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_fornitura` → `codice`, `id_fornitore`.
- `id_azienda`, `codice` → `id_fornitura`, `id_fornitore`.

## fornitura_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_fornitura`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_fornitura`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_fornitura` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `oggetto` | no | Oggetto concreto della fornitura. |
| `descrizione` | no | Descrizione funzionale del fatto; testo non vuoto. |
| `natura` | no | prodotto / servizio / misto. |
| `stato_operativo` | no | bozza / in_essere. |
| `riferimento_accordo` | sì | Riferimento facoltativo all’accordo; nessuna contabilità del contratto. |
| `stato_cpv` | no | classificato / da_acquisire / non_applicabile. |
| `motivo_cpv` | sì | Obbligatorio se stato_cpv=non_applicabile. |
| `id_persona_referente` | sì | Identificatore locale del relativo estremo; stesso perimetro aziendale. |

**Riferimenti:**

- (`id_azienda`, `id_fornitura`) → `fornitura` (`id_azienda`, `id_fornitura`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).
- (`id_azienda`, `id_persona_referente`) → `persona` (`id_azienda`, `id_persona`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_fornitura`, `numero_revisione` → `stato_record`, `oggetto`, `descrizione`, `natura`, `stato_operativo`, `riferimento_accordo`, `stato_cpv`, `motivo_cpv`, `id_persona_referente`.

## supporto

**Famiglia:** identita. **PK:** `id_azienda`, `id_supporto`.

**Chiavi candidate:** (`id_azienda`, `id_supporto`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_supporto` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_servizio`) → `servizio` (`id_azienda`, `id_servizio`).
- (`id_azienda`, `id_asset`) → `asset` (`id_azienda`, `id_asset`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_supporto` → `id_servizio`, `id_asset`.

## supporto_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_supporto`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_supporto`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_supporto` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `funzione` | no | Funzione svolta dal supporto o dalla copertura. |
| `modalita` | no | necessario / sostituibile / ausiliario. |

**Riferimenti:**

- (`id_azienda`, `id_supporto`) → `supporto` (`id_azienda`, `id_supporto`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_supporto`, `numero_revisione` → `stato_record`, `funzione`, `modalita`.

## dipendenza_asset

**Famiglia:** identita. **PK:** `id_azienda`, `id_dipendenza_asset`.

**Chiavi candidate:** (`id_azienda`, `id_dipendenza_asset`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_dipendenza_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_dipendente` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_necessario` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_dipendente`) → `asset` (`id_azienda`, `id_asset`).
- (`id_azienda`, `id_necessario`) → `asset` (`id_azienda`, `id_asset`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_dipendenza_asset` → `id_dipendente`, `id_necessario`.

## dipendenza_asset_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_dipendenza_asset`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_dipendenza_asset`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_dipendenza_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `natura` | no | esecuzione / dati / rete / alimentazione / altro. |
| `descrizione` | no | Descrizione funzionale del fatto; testo non vuoto. |
| `condizione` | sì | Condizione della dipendenza, se pertinente. |

**Riferimenti:**

- (`id_azienda`, `id_dipendenza_asset`) → `dipendenza_asset` (`id_azienda`, `id_dipendenza_asset`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_dipendenza_asset`, `numero_revisione` → `stato_record`, `natura`, `descrizione`, `condizione`.

## dipendenza_servizio

**Famiglia:** identita. **PK:** `id_azienda`, `id_dipendenza_servizio`.

**Chiavi candidate:** (`id_azienda`, `id_dipendenza_servizio`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_dipendenza_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_dipendente` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_necessario` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_dipendente`) → `servizio` (`id_azienda`, `id_servizio`).
- (`id_azienda`, `id_necessario`) → `servizio` (`id_azienda`, `id_servizio`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_dipendenza_servizio` → `id_dipendente`, `id_necessario`.

## dipendenza_servizio_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_dipendenza_servizio`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_dipendenza_servizio`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_dipendenza_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `natura` | no | processo / informazione / continuita / altro. |
| `descrizione` | no | Descrizione funzionale del fatto; testo non vuoto. |
| `condizione` | sì | Condizione della dipendenza, se pertinente. |

**Riferimenti:**

- (`id_azienda`, `id_dipendenza_servizio`) → `dipendenza_servizio` (`id_azienda`, `id_dipendenza_servizio`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_dipendenza_servizio`, `numero_revisione` → `stato_record`, `natura`, `descrizione`, `condizione`.

## copertura_asset

**Famiglia:** identita. **PK:** `id_azienda`, `id_copertura_asset`.

**Chiavi candidate:** (`id_azienda`, `id_copertura_asset`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_copertura_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_fornitura` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_fornitura`) → `fornitura` (`id_azienda`, `id_fornitura`).
- (`id_azienda`, `id_asset`) → `asset` (`id_azienda`, `id_asset`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_copertura_asset` → `id_fornitura`, `id_asset`.

## copertura_asset_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_copertura_asset`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_copertura_asset`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_copertura_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `funzione` | no | Funzione svolta dal supporto o dalla copertura. |
| `condizioni` | sì | Condizioni della copertura; non possono occultare la copertura del singolo utilizzo esclusa. |

**Riferimenti:**

- (`id_azienda`, `id_copertura_asset`) → `copertura_asset` (`id_azienda`, `id_copertura_asset`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_copertura_asset`, `numero_revisione` → `stato_record`, `funzione`, `condizioni`.

## copertura_servizio

**Famiglia:** identita. **PK:** `id_azienda`, `id_copertura_servizio`.

**Chiavi candidate:** (`id_azienda`, `id_copertura_servizio`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_copertura_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_fornitura` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_fornitura`) → `fornitura` (`id_azienda`, `id_fornitura`).
- (`id_azienda`, `id_servizio`) → `servizio` (`id_azienda`, `id_servizio`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_copertura_servizio` → `id_fornitura`, `id_servizio`.

## copertura_servizio_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_copertura_servizio`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_copertura_servizio`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_copertura_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `funzione` | no | Funzione svolta dal supporto o dalla copertura. |
| `condizioni` | sì | Condizioni della copertura; non possono occultare la copertura del singolo utilizzo esclusa. |

**Riferimenti:**

- (`id_azienda`, `id_copertura_servizio`) → `copertura_servizio` (`id_azienda`, `id_copertura_servizio`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_copertura_servizio`, `numero_revisione` → `stato_record`, `funzione`, `condizioni`.

## fornitura_cpv

**Famiglia:** identita. **PK:** `id_azienda`, `id_fornitura_cpv`.

**Chiavi candidate:** (`id_azienda`, `id_fornitura_cpv`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_fornitura_cpv` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_fornitura` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `edizione_cpv` | no | Identificatore dell’edizione immutabile del vocabolario; fonte nel repository. |
| `codice_completo` | no | Codice CPV completo di cifra di controllo, conservato come testo. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_fornitura`) → `fornitura` (`id_azienda`, `id_fornitura`).
- (`edizione_cpv`, `codice_completo`) → `codice_cpv` (`edizione_cpv`, `codice_completo`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_fornitura_cpv` → `id_fornitura`, `edizione_cpv`, `codice_completo`.

## fornitura_cpv_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_fornitura_cpv`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_fornitura_cpv`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_fornitura_cpv` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `motivazione_pertinenza` | no | Perché il codice CPV è pertinente alla fornitura. |

**Riferimenti:**

- (`id_azienda`, `id_fornitura_cpv`) → `fornitura_cpv` (`id_azienda`, `id_fornitura_cpv`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_fornitura_cpv`, `numero_revisione` → `stato_record`, `motivazione_pertinenza`.

## incarico_asset

**Famiglia:** identita. **PK:** `id_azienda`, `id_incarico_asset`.

**Chiavi candidate:** (`id_azienda`, `id_incarico_asset`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_incarico_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_persona` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `ruolo` | no | responsabile_principale / custode_tecnico; immutabile per identità. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_persona`) → `persona` (`id_azienda`, `id_persona`).
- (`id_azienda`, `id_asset`) → `asset` (`id_azienda`, `id_asset`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_incarico_asset` → `id_asset`, `id_persona`, `ruolo`.

## incarico_asset_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_incarico_asset`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_incarico_asset`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_incarico_asset` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `descrizione_mandato` | no | Descrizione del mandato dell’incarico. |
| `riferimento_designazione` | sì | Riferimento documentale della designazione, se disponibile. |

**Riferimenti:**

- (`id_azienda`, `id_incarico_asset`) → `incarico_asset` (`id_azienda`, `id_incarico_asset`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_incarico_asset`, `numero_revisione` → `stato_record`, `descrizione_mandato`, `riferimento_designazione`.

## incarico_servizio

**Famiglia:** identita. **PK:** `id_azienda`, `id_incarico_servizio`.

**Chiavi candidate:** (`id_azienda`, `id_incarico_servizio`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_incarico_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_persona` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_persona`) → `persona` (`id_azienda`, `id_persona`).
- (`id_azienda`, `id_servizio`) → `servizio` (`id_azienda`, `id_servizio`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_incarico_servizio` → `id_servizio`, `id_persona`.

## incarico_servizio_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_incarico_servizio`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_incarico_servizio`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_incarico_servizio` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `descrizione_mandato` | no | Descrizione del mandato dell’incarico. |
| `riferimento_designazione` | sì | Riferimento documentale della designazione, se disponibile. |

**Riferimenti:**

- (`id_azienda`, `id_incarico_servizio`) → `incarico_servizio` (`id_azienda`, `id_incarico_servizio`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_incarico_servizio`, `numero_revisione` → `stato_record`, `descrizione_mandato`, `riferimento_designazione`.

## incarico_azienda

**Famiglia:** identita. **PK:** `id_azienda`, `id_incarico_azienda`.

**Chiavi candidate:** (`id_azienda`, `id_incarico_azienda`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_incarico_azienda` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `id_persona` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `ruolo` | no | responsabile_principale / punto_contatto_NIS / sostituto_punto_contatto / referente_CSIRT / sostituto_CSIRT; immutabile per identità. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).
- (`id_azienda`, `id_persona`) → `persona` (`id_azienda`, `id_persona`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_incarico_azienda` → `id_persona`, `ruolo`.

## incarico_azienda_versione

**Famiglia:** versione. **PK:** `id_azienda`, `id_incarico_azienda`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `id_incarico_azienda`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `id_incarico_azienda` | no | Identificatore locale del relativo estremo; stesso perimetro aziendale. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `stato_record` | no | attivo / ritirato; attivo comprende anche le bozze. |
| `descrizione_mandato` | no | Descrizione del mandato dell’incarico. |
| `riferimento_designazione` | sì | Riferimento documentale della designazione, se disponibile. |

**Riferimenti:**

- (`id_azienda`, `id_incarico_azienda`) → `incarico_azienda` (`id_azienda`, `id_incarico_azienda`).
- (`id_azienda`, `numero_revisione`) → `revisione` (`id_azienda`, `numero_revisione`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `id_incarico_azienda`, `numero_revisione` → `stato_record`, `descrizione_mandato`, `riferimento_designazione`.

## macroarea

**Famiglia:** catalogo. **PK:** `id_macroarea`.

**Chiavi candidate:** (`id_macroarea`); (`edizione_modello`, `codice_macroarea`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_macroarea` | no | Identificatore tecnico globale del catalogo; chiave alternativa (edizione_modello,codice_macroarea). |
| `edizione_modello` | no | Identificatore dell’edizione immutabile delle macroaree; fonte nel repository. |
| `codice_macroarea` | no | Codice interno dichiarato tale, unico nell’edizione. |
| `denominazione` | no | Denominazione della macroarea, fissa per l’edizione di riferimento. |
| `categoria_preassegnata` | no | minimo / basso / medio / alto; proprietà del catalogo, non del servizio. |

**Riferimenti:**

Nessuna FK.

**Copertura delle dipendenze funzionali strutturali:**

- `id_macroarea` → `edizione_modello`, `codice_macroarea`, `denominazione`, `categoria_preassegnata`.
- `edizione_modello`, `codice_macroarea` → `id_macroarea`, `denominazione`, `categoria_preassegnata`.

## codice_cpv

**Famiglia:** catalogo. **PK:** `edizione_cpv`, `codice_completo`.

**Chiavi candidate:** (`edizione_cpv`, `codice_completo`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `edizione_cpv` | no | Identificatore dell’edizione immutabile del vocabolario; fonte nel repository. |
| `codice_completo` | no | Codice CPV completo di cifra di controllo, conservato come testo. |
| `denominazione` | no | Denominazione della voce CPV, fissa per l’edizione del vocabolario. |

**Riferimenti:**

Nessuna FK.

**Copertura delle dipendenze funzionali strutturali:**

- `edizione_cpv`, `codice_completo` → `denominazione`.

## revisione

**Famiglia:** registro. **PK:** `id_azienda`, `numero_revisione`.

**Chiavi candidate:** (`id_azienda`, `numero_revisione`).

| Attributo | NULL ammesso | Dominio e significato |
| --- | --- | --- |
| `id_azienda` | no | Identificatore del perimetro aziendale; non un identificativo ACN. |
| `numero_revisione` | no | Intero positivo ordinato per azienda; può avere buchi, identifica solo una registrazione riuscita. |
| `registrata_il` | no | Istante UTC ordinato coerentemente con le revisioni impegnate; non una chiave unica. |
| `autore_tecnico` | no | Identificativo testuale del curatore tecnico; non Persona né validatore di business. |
| `motivo` | no | Motivo del cambiamento atomico registrato. |

**Riferimenti:**

- (`id_azienda`) → `azienda` (`id_azienda`).

**Copertura delle dipendenze funzionali strutturali:**

- `id_azienda`, `numero_revisione` → `registrata_il`, `autore_tecnico`, `motivo`.

## Regole di unicità nella revisione consultata

Alcune regole valgono per i dati attivi alla revisione selezionata. Per esempio, un servizio può avere un solo supporto attivo per lo stesso asset nella stessa azienda. Eventuali collegamenti ritirati restano nello storico.

| ID | Famiglia e campi | Ambito |
| --- | --- | --- |
| U01 | `supporto` (`id_azienda`, `id_servizio`, `id_asset`) | Ultima versione a r attiva |
| U02 | `dipendenza_asset` (`id_azienda`, `id_dipendente`, `id_necessario`) | Ultima versione a r attiva |
| U03 | `dipendenza_servizio` (`id_azienda`, `id_dipendente`, `id_necessario`) | Ultima versione a r attiva |
| U04 | `copertura_asset` (`id_azienda`, `id_fornitura`, `id_asset`) | Ultima versione a r attiva |
| U05 | `copertura_servizio` (`id_azienda`, `id_fornitura`, `id_servizio`) | Ultima versione a r attiva |
| U06 | `fornitura_cpv` (`id_azienda`, `id_fornitura`, `edizione_cpv`, `codice_completo`) | Ultima versione a r attiva |
| U07 | `incarico_asset` (`id_azienda`, `id_asset`, `id_persona`, `ruolo`) | Ultima versione a r attiva |
| U08 | `incarico_servizio` (`id_azienda`, `id_servizio`, `id_persona`) | Ultima versione a r attiva |
| U09 | `incarico_azienda` (`id_azienda`, `id_persona`, `ruolo`) | Ultima versione a r attiva |
| U10 | `fornitore_versione` (`id_azienda`, `paese`, `identificativo_fiscale`) | Ultima versione a r per tutte le identità censite, anche ritirate, con stato_fiscale=noto; non su tutte le versioni storiche |

La regola V04 limita a uno il responsabile principale attivo per ogni oggetto. La funzione di scrittura di revisione verifica le regole che dipendono dallo stato del registro.
