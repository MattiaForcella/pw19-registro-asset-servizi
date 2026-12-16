# Dizionario delle tabelle PostgreSQL

Il dizionario riporta il tipo SQL, la nullabilità e le chiavi delle 205 colonne delle 33 tabelle del registro PW19. I vincoli e gli indici sono definiti in `sql/migrations/001_schema.sql`.

## azienda

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| codice | text | no |  |

UNIQUE: `codice`.

## azienda_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| denominazione | text | no |  |
| paese | text | no |  |
| identificativo_fiscale | text | sì |  |
| stato_fiscale | text | no |  |
| motivo_assenza | text | sì |  |
| settore | text | no |  |
| ipotesi_inquadramento | text | no |  |
| stato_nis_dichiarato | text | no |  |
| fonte_inquadramento | text | sì |  |
| modello_servizi | text | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## asset

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_asset | integer | no | sì |
| codice | text | no |  |

UNIQUE: `id_azienda, codice`.

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

## asset_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_asset | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| nome | text | no |  |
| descrizione | text | no |  |
| tipo | text | no |  |
| stato_operativo | text | no |  |
| regime_utilizzo | text | no |  |
| nota_titolarita | text | sì |  |
| c | smallint | sì |  |
| i | smallint | sì |  |
| a | smallint | sì |  |
| scenario_impatto | text | sì |  |
| motivazione_ci | text | sì |  |
| data_valutazione | date | sì |  |
| riferimento_evidenza | text | sì |  |

FK: `id_azienda, id_asset` → `asset(id_azienda, id_asset)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## servizio

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_servizio | integer | no | sì |
| codice | text | no |  |

UNIQUE: `id_azienda, codice`.

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

## servizio_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_servizio | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| nome | text | no |  |
| descrizione | text | no |  |
| natura | text | no |  |
| destinatari | text | no |  |
| stato_operativo | text | no |  |
| id_macroarea | integer | sì |  |
| categoria_assegnata | text | sì |  |
| data_valutazione | date | sì |  |
| motivazione_categoria | text | sì |  |
| riferimento_evidenza | text | sì |  |

FK: `id_azienda, id_servizio` → `servizio(id_azienda, id_servizio)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

FK: `id_macroarea` → `macroarea(id_macroarea)`, MATCH SIMPLE, NO ACTION.

## fornitore

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_fornitore | integer | no | sì |
| codice | text | no |  |

UNIQUE: `id_azienda, codice`.

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

## fornitore_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_fornitore | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| denominazione | text | no |  |
| paese | text | no |  |
| identificativo_fiscale | text | sì |  |
| stato_fiscale | text | no |  |
| motivo_assenza | text | sì |  |
| criterio_ict | text | no |  |
| criterio_impatto | text | no |  |
| motivazione_ict | text | sì |  |
| motivazione_impatto | text | sì |  |
| data_esame | date | sì |  |
| riferimento_evidenza | text | sì |  |
| stato_esame | text | no |  |
| contesto_modificato_in | integer | no |  |

FK: `id_azienda, id_fornitore` → `fornitore(id_azienda, id_fornitore)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, contesto_modificato_in` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## persona

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_persona | integer | no | sì |
| codice | text | no |  |

UNIQUE: `id_azienda, codice`.

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

## persona_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_persona | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| nome_visualizzato | text | no |  |
| email_professionale | text | sì |  |
| telefono_professionale | text | sì |  |
| id_fornitore_affiliazione | integer | sì |  |

FK: `id_azienda, id_persona` → `persona(id_azienda, id_persona)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_fornitore_affiliazione` → `fornitore(id_azienda, id_fornitore)`, MATCH SIMPLE, NO ACTION.

## fornitura

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_fornitura | integer | no | sì |
| codice | text | no |  |
| id_fornitore | integer | no |  |

UNIQUE: `id_azienda, codice`.

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_fornitore` → `fornitore(id_azienda, id_fornitore)`, MATCH SIMPLE, NO ACTION.

## fornitura_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_fornitura | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| oggetto | text | no |  |
| descrizione | text | no |  |
| natura | text | no |  |
| stato_operativo | text | no |  |
| riferimento_accordo | text | sì |  |
| stato_cpv | text | no |  |
| motivo_cpv | text | sì |  |
| id_persona_referente | integer | sì |  |

FK: `id_azienda, id_fornitura` → `fornitura(id_azienda, id_fornitura)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_persona_referente` → `persona(id_azienda, id_persona)`, MATCH SIMPLE, NO ACTION.

## supporto

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_supporto | integer | no | sì |
| id_servizio | integer | no |  |
| id_asset | integer | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_servizio` → `servizio(id_azienda, id_servizio)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_asset` → `asset(id_azienda, id_asset)`, MATCH SIMPLE, NO ACTION.

## supporto_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_supporto | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| funzione | text | no |  |
| modalita | text | no |  |

FK: `id_azienda, id_supporto` → `supporto(id_azienda, id_supporto)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## dipendenza_asset

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_dipendenza_asset | integer | no | sì |
| id_dipendente | integer | no |  |
| id_necessario | integer | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_dipendente` → `asset(id_azienda, id_asset)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_necessario` → `asset(id_azienda, id_asset)`, MATCH SIMPLE, NO ACTION.

## dipendenza_asset_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_dipendenza_asset | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| natura | text | no |  |
| descrizione | text | no |  |
| condizione | text | sì |  |

FK: `id_azienda, id_dipendenza_asset` → `dipendenza_asset(id_azienda, id_dipendenza_asset)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## dipendenza_servizio

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_dipendenza_servizio | integer | no | sì |
| id_dipendente | integer | no |  |
| id_necessario | integer | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_dipendente` → `servizio(id_azienda, id_servizio)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_necessario` → `servizio(id_azienda, id_servizio)`, MATCH SIMPLE, NO ACTION.

## dipendenza_servizio_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_dipendenza_servizio | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| natura | text | no |  |
| descrizione | text | no |  |
| condizione | text | sì |  |

FK: `id_azienda, id_dipendenza_servizio` → `dipendenza_servizio(id_azienda, id_dipendenza_servizio)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## copertura_asset

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_copertura_asset | integer | no | sì |
| id_fornitura | integer | no |  |
| id_asset | integer | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_fornitura` → `fornitura(id_azienda, id_fornitura)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_asset` → `asset(id_azienda, id_asset)`, MATCH SIMPLE, NO ACTION.

## copertura_asset_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_copertura_asset | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| funzione | text | no |  |
| condizioni | text | sì |  |

FK: `id_azienda, id_copertura_asset` → `copertura_asset(id_azienda, id_copertura_asset)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## copertura_servizio

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_copertura_servizio | integer | no | sì |
| id_fornitura | integer | no |  |
| id_servizio | integer | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_fornitura` → `fornitura(id_azienda, id_fornitura)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_servizio` → `servizio(id_azienda, id_servizio)`, MATCH SIMPLE, NO ACTION.

## copertura_servizio_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_copertura_servizio | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| funzione | text | no |  |
| condizioni | text | sì |  |

FK: `id_azienda, id_copertura_servizio` → `copertura_servizio(id_azienda, id_copertura_servizio)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## fornitura_cpv

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_fornitura_cpv | integer | no | sì |
| id_fornitura | integer | no |  |
| edizione_cpv | text | no |  |
| codice_completo | text | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_fornitura` → `fornitura(id_azienda, id_fornitura)`, MATCH SIMPLE, NO ACTION.

FK: `edizione_cpv, codice_completo` → `codice_cpv(edizione_cpv, codice_completo)`, MATCH SIMPLE, NO ACTION.

## fornitura_cpv_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_fornitura_cpv | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| motivazione_pertinenza | text | no |  |

FK: `id_azienda, id_fornitura_cpv` → `fornitura_cpv(id_azienda, id_fornitura_cpv)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## incarico_asset

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_incarico_asset | integer | no | sì |
| id_asset | integer | no |  |
| id_persona | integer | no |  |
| ruolo | text | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_persona` → `persona(id_azienda, id_persona)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_asset` → `asset(id_azienda, id_asset)`, MATCH SIMPLE, NO ACTION.

## incarico_asset_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_incarico_asset | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| descrizione_mandato | text | no |  |
| riferimento_designazione | text | sì |  |

FK: `id_azienda, id_incarico_asset` → `incarico_asset(id_azienda, id_incarico_asset)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## incarico_servizio

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_incarico_servizio | integer | no | sì |
| id_servizio | integer | no |  |
| id_persona | integer | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_persona` → `persona(id_azienda, id_persona)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_servizio` → `servizio(id_azienda, id_servizio)`, MATCH SIMPLE, NO ACTION.

## incarico_servizio_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_incarico_servizio | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| descrizione_mandato | text | no |  |
| riferimento_designazione | text | sì |  |

FK: `id_azienda, id_incarico_servizio` → `incarico_servizio(id_azienda, id_incarico_servizio)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## incarico_azienda

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_incarico_azienda | integer | no | sì |
| id_persona | integer | no |  |
| ruolo | text | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, id_persona` → `persona(id_azienda, id_persona)`, MATCH SIMPLE, NO ACTION.

## incarico_azienda_versione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| id_incarico_azienda | integer | no | sì |
| numero_revisione | integer | no | sì |
| stato_record | text | no |  |
| descrizione_mandato | text | no |  |
| riferimento_designazione | text | sì |  |

FK: `id_azienda, id_incarico_azienda` → `incarico_azienda(id_azienda, id_incarico_azienda)`, MATCH SIMPLE, NO ACTION.

FK: `id_azienda, numero_revisione` → `revisione(id_azienda, numero_revisione)`, MATCH SIMPLE, NO ACTION.

## macroarea

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_macroarea | integer | no | sì |
| edizione_modello | text | no |  |
| codice_macroarea | text | no |  |
| denominazione | text | no |  |
| categoria_preassegnata | text | no |  |

UNIQUE: `edizione_modello, codice_macroarea`.

## codice_cpv

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| edizione_cpv | text | no | sì |
| codice_completo | text | no | sì |
| denominazione | text | no |  |

## revisione

| Colonna | Tipo SQL | NULL | PK |
| --- | --- | --- | --- |
| id_azienda | integer | no | sì |
| numero_revisione | integer | no | sì |
| registrata_il | timestamptz | no |  |
| autore_tecnico | text | no |  |
| motivo | text | no |  |

FK: `id_azienda` → `azienda(id_azienda)`, MATCH SIMPLE, NO ACTION.
