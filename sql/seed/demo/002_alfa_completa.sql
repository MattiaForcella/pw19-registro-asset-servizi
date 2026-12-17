\set ON_ERROR_STOP on
-- Generato da scripts/genera_completamento.py. Richiede ALFA alla revisione 2.
-- Con l’autocommit attivo, ogni chiamata a scrivi_revisione viene eseguita in una transazione separata.
-- Una riesecuzione non riparte automaticamente.
SET ROLE pw19_writer;
SELECT pw19.scrivi_revisione(1,2,'Completamento didattico CI e CPV','{
  "asset": [
    {
      "id_asset": 5,
      "a": 2,
      "scenario_impatto": "Postazione marketing isolata: ritardo materiale promozionale nel turno di 8 ore",
      "motivazione_ci": "Bozze interne ricostruibili; alterazioni verificabili prima della pubblicazione; nessun servizio produttivo censito dipendente",
      "data_valutazione": "2026-12-06",
      "riferimento_evidenza": "sha256:5385b457e1944ad665a1117f58c3db566542c71595cc589a6a73a83c04f851c0"
    }
  ],
  "fornitura": [
    {
      "id_fornitura": 1,
      "stato_cpv": "classificato"
    },
    {
      "id_fornitura": 2,
      "stato_cpv": "classificato",
      "oggetto": "Trasporto stradale refrigerato di prodotti alimentari",
      "descrizione": "Prestazione simulata: trasporto su strada; esclusi deposito e noleggio veicoli"
    }
  ],
  "fornitura_cpv": [
    {
      "id_fornitura_cpv": 1,
      "id_fornitura": 1,
      "edizione_cpv": "CELEX-02002R2195-20220710",
      "codice_completo": "72300000-8",
      "stato_record": "attivo",
      "motivazione_pertinenza": "Componente servizi dati esplicita nella fornitura"
    },
    {
      "id_fornitura_cpv": 2,
      "id_fornitura": 1,
      "edizione_cpv": "CELEX-02002R2195-20220710",
      "codice_completo": "72400000-4",
      "stato_record": "attivo",
      "motivazione_pertinenza": "Componente accesso Internet esplicita nella fornitura"
    },
    {
      "id_fornitura_cpv": 3,
      "id_fornitura": 2,
      "edizione_cpv": "CELEX-02002R2195-20220710",
      "codice_completo": "60100000-9",
      "stato_record": "attivo",
      "motivazione_pertinenza": "Trasporto di merci su strada; non deposito o noleggio"
    }
  ]
}'::jsonb,'[]'::jsonb,false);
SELECT pw19.scrivi_revisione(1,3,'Riesame simulato dei fornitori sul contesto r3','{}'::jsonb,'[
  {
    "id_fornitore": 1,
    "revisione_esaminata": 3,
    "forniture": [
      1
    ],
    "criterio_ict": "si",
    "criterio_impatto": "no",
    "motivazione_ict": "Servizi dati e Internet ICT",
    "motivazione_impatto": "Alternativa disponibile nel caso simulato",
    "data_esame": "2026-12-06",
    "riferimento_evidenza": "sha256:903338701d54c0a32765945f4dc8862fd598d336bc44b68f2c0f521888376ec4"
  },
  {
    "id_fornitore": 2,
    "revisione_esaminata": 3,
    "forniture": [
      2
    ],
    "criterio_ict": "no",
    "criterio_impatto": "si",
    "motivazione_ict": "Trasporto stradale: nessuna componente ICT acquistata nel caso",
    "motivazione_impatto": "Interruzione del trasporto refrigerato compromette le consegne del turno simulato",
    "data_esame": "2026-12-06",
    "riferimento_evidenza": "sha256:8425e6ef7b90a08c1b4d5e58506e20c427b55b32c0da039ea0106803283fa011"
  }
]'::jsonb,false);
RESET ROLE;
