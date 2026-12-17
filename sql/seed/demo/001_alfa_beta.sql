\set ON_ERROR_STOP on

-- Generato da scripts/genera_demo.py. Nessun dato reale.

-- Con l’autocommit attivo, ogni chiamata a scrivi_revisione viene eseguita in una transazione separata.

SET ROLE pw19_writer;

SELECT pw19.scrivi_revisione(1,0,'Censimento simulato ALFA/BETA','{
  "azienda": [
    {
      "id_azienda": 1,
      "codice": "ALFA",
      "stato_record": "attivo",
      "denominazione": "ALFA Alimenti simulata",
      "paese": "IT",
      "identificativo_fiscale": "SIMULATO-ALFA",
      "stato_fiscale": "noto",
      "settore": "produzione e distribuzione alimentare",
      "ipotesi_inquadramento": "Caso simulato: media impresa autonoma, 120 ULA, fatturato 30 milioni, bilancio 20 milioni",
      "stato_nis_dichiarato": "importante",
      "fonte_inquadramento": "Ipotesi didattica da verificare rispetto alla normativa applicabile",
      "modello_servizi": "ACN-155238-2026-all1"
    }
  ],
  "asset": [
    {
      "id_asset": 1,
      "codice": "A-LOTTI",
      "stato_record": "attivo",
      "nome": "Archivio dei lotti",
      "descrizione": "Associa le materie prime ai lotti di prodotto finito.",
      "tipo": "dataset",
      "stato_operativo": "in_esercizio",
      "regime_utilizzo": "proprio",
      "c": 2,
      "i": 4,
      "a": 3,
      "scenario_impatto": "Un collegamento errato compromette la ricostruzione dei lotti da richiamare.",
      "motivazione_ci": "Un errore può sfuggire ai controlli di rilascio. Un fermo ritarda le verifiche del turno.",
      "data_valutazione": "2026-12-04",
      "riferimento_evidenza": "sha256:43880a130b1e12f18cc9462efaff8954c2dc7cfd2ead1432d89dafc766aeba8c"
    },
    {
      "id_asset": 2,
      "codice": "A-MES",
      "stato_record": "attivo",
      "nome": "Applicativo di produzione",
      "descrizione": "Registra i consumi di materie prime sulle linee.",
      "tipo": "software",
      "stato_operativo": "in_esercizio",
      "regime_utilizzo": "proprio",
      "c": 2,
      "i": 3,
      "a": 3,
      "scenario_impatto": "Un fermo interrompe la registrazione automatica dei consumi.",
      "motivazione_ci": "Le schede di linea consentono il recupero dei dati, con riconciliazione a fine turno.",
      "data_valutazione": "2026-12-04",
      "riferimento_evidenza": "sha256:43880a130b1e12f18cc9462efaff8954c2dc7cfd2ead1432d89dafc766aeba8c"
    },
    {
      "id_asset": 3,
      "codice": "A-DB",
      "stato_record": "attivo",
      "nome": "Motore della banca dati",
      "descrizione": "Gestisce le transazioni del MES e dell’archivio lotti.",
      "tipo": "software",
      "stato_operativo": "in_esercizio",
      "regime_utilizzo": "proprio",
      "c": 2,
      "i": 4,
      "a": 3,
      "scenario_impatto": "Una scrittura incoerente altera i legami tra consumi e prodotti finiti.",
      "motivazione_ci": "La corruzione si propaga a più registrazioni. Il ripristino sospende le verifiche del turno.",
      "data_valutazione": "2026-12-04",
      "riferimento_evidenza": "sha256:43880a130b1e12f18cc9462efaff8954c2dc7cfd2ead1432d89dafc766aeba8c"
    },
    {
      "id_asset": 4,
      "codice": "A-HOST",
      "stato_record": "attivo",
      "nome": "Server di produzione",
      "descrizione": "Ospita il motore della banca dati.",
      "tipo": "risorsa_tecnica",
      "stato_operativo": "in_esercizio",
      "regime_utilizzo": "proprio",
      "c": 2,
      "i": 3,
      "a": 3,
      "scenario_impatto": "Un guasto al server rende indisponibile la banca dati durante la produzione.",
      "motivazione_ci": "Il riavvio su una risorsa sostitutiva richiede tempo e una verifica di integrità.",
      "data_valutazione": "2026-12-04",
      "riferimento_evidenza": "sha256:43880a130b1e12f18cc9462efaff8954c2dc7cfd2ead1432d89dafc766aeba8c"
    },
    {
      "id_asset": 5,
      "codice": "A-MKT",
      "stato_record": "attivo",
      "nome": "Postazione marketing",
      "descrizione": "Consente di preparare bozze di materiale promozionale.",
      "tipo": "dispositivo",
      "stato_operativo": "in_esercizio",
      "regime_utilizzo": "proprio",
      "c": 2,
      "i": 2,
      "a": null,
      "scenario_impatto": null,
      "motivazione_ci": null,
      "data_valutazione": null,
      "riferimento_evidenza": null
    }
  ],
  "servizio": [
    {
      "id_servizio": 1,
      "codice": "S-TRAC",
      "stato_record": "attivo",
      "nome": "Tracciabilità",
      "descrizione": "Ricostruisce la provenienza delle materie prime e la destinazione dei lotti.",
      "natura": "servizio",
      "destinatari": "interni",
      "stato_operativo": "in_esercizio",
      "id_macroarea": 1,
      "categoria_assegnata": "alto",
      "data_valutazione": "2026-12-04",
      "motivazione_categoria": "Categoria del sottoinsieme di catalogo documentato",
      "riferimento_evidenza": "sha256:43880a130b1e12f18cc9462efaff8954c2dc7cfd2ead1432d89dafc766aeba8c"
    },
    {
      "id_servizio": 2,
      "codice": "S-QUAL",
      "stato_record": "attivo",
      "nome": "Controllo qualità",
      "descrizione": "Verifica i riferimenti dei lotti prima del rilascio.",
      "natura": "servizio",
      "destinatari": "interni",
      "stato_operativo": "in_esercizio",
      "id_macroarea": 1,
      "categoria_assegnata": "alto",
      "data_valutazione": "2026-12-04",
      "motivazione_categoria": "Categoria del sottoinsieme di catalogo documentato",
      "riferimento_evidenza": "sha256:43880a130b1e12f18cc9462efaff8954c2dc7cfd2ead1432d89dafc766aeba8c"
    },
    {
      "id_servizio": 3,
      "codice": "S-MAG",
      "stato_record": "attivo",
      "nome": "Gestione del magazzino",
      "descrizione": "Prepara le spedizioni in base ai lotti autorizzati.",
      "natura": "servizio",
      "destinatari": "interni",
      "stato_operativo": "in_esercizio",
      "id_macroarea": 2,
      "categoria_assegnata": "basso",
      "data_valutazione": "2026-12-04",
      "motivazione_categoria": "Categoria del sottoinsieme di catalogo documentato",
      "riferimento_evidenza": "sha256:43880a130b1e12f18cc9462efaff8954c2dc7cfd2ead1432d89dafc766aeba8c"
    }
  ],
  "fornitore": [
    {
      "id_fornitore": 1,
      "codice": "V-CLOUD-A",
      "stato_record": "attivo",
      "denominazione": "V-CLOUD-A simulato",
      "paese": "IT",
      "stato_fiscale": "noto",
      "identificativo_fiscale": "SIMULATO-FORNITORE-1",
      "criterio_ict": "da_valutare",
      "criterio_impatto": "da_valutare",
      "stato_esame": "da_valutare"
    },
    {
      "id_fornitore": 2,
      "codice": "V-LOG",
      "stato_record": "attivo",
      "denominazione": "V-LOG simulato",
      "paese": "IT",
      "stato_fiscale": "noto",
      "identificativo_fiscale": "SIMULATO-FORNITORE-2",
      "criterio_ict": "da_valutare",
      "criterio_impatto": "da_valutare",
      "stato_esame": "da_valutare"
    }
  ],
  "persona": [
    {
      "id_persona": 1,
      "codice": "P-ANNA",
      "stato_record": "attivo",
      "nome_visualizzato": "Anna Simulato",
      "email_professionale": "anna@example.test",
      "id_fornitore_affiliazione": null
    },
    {
      "id_persona": 2,
      "codice": "P-LUCA",
      "stato_record": "attivo",
      "nome_visualizzato": "Luca Simulato",
      "email_professionale": "luca@example.test",
      "id_fornitore_affiliazione": null
    },
    {
      "id_persona": 3,
      "codice": "P-CLOUD",
      "stato_record": "attivo",
      "nome_visualizzato": "Cloud Simulato",
      "email_professionale": "cloud@example.test",
      "id_fornitore_affiliazione": 1
    },
    {
      "id_persona": 4,
      "codice": "P-LOG",
      "stato_record": "attivo",
      "nome_visualizzato": "Log Simulato",
      "email_professionale": "log@example.test",
      "id_fornitore_affiliazione": 2
    }
  ],
  "fornitura": [
    {
      "id_fornitura": 1,
      "codice": "F-CLOUD-A",
      "id_fornitore": 1,
      "stato_record": "attivo",
      "oggetto": "Servizi dati e accesso Internet",
      "descrizione": "Servizi dati e connettività Internet per il server di produzione",
      "natura": "servizio",
      "stato_operativo": "in_essere",
      "stato_cpv": "da_acquisire",
      "id_persona_referente": 3
    },
    {
      "id_fornitura": 2,
      "codice": "F-LOG",
      "id_fornitore": 2,
      "stato_record": "attivo",
      "oggetto": "Logistica refrigerata",
      "descrizione": "Trasporto a temperatura controllata dei prodotti finiti",
      "natura": "servizio",
      "stato_operativo": "in_essere",
      "stato_cpv": "da_acquisire",
      "id_persona_referente": 4
    }
  ],
  "supporto": [
    {
      "id_supporto": 1,
      "id_servizio": 1,
      "id_asset": 1,
      "stato_record": "attivo",
      "funzione": "Ricerca dei lotti",
      "modalita": "necessario"
    },
    {
      "id_supporto": 2,
      "id_servizio": 1,
      "id_asset": 2,
      "stato_record": "attivo",
      "funzione": "Registrazione dei consumi",
      "modalita": "necessario"
    },
    {
      "id_supporto": 3,
      "id_servizio": 2,
      "id_asset": 1,
      "stato_record": "attivo",
      "funzione": "Verifica prima del rilascio",
      "modalita": "necessario"
    }
  ],
  "dipendenza_asset": [
    {
      "id_dipendenza_asset": 1,
      "id_dipendente": 2,
      "id_necessario": 3,
      "stato_record": "attivo",
      "natura": "dati",
      "descrizione": "Persistenza dei consumi"
    },
    {
      "id_dipendenza_asset": 2,
      "id_dipendente": 1,
      "id_necessario": 3,
      "stato_record": "attivo",
      "natura": "dati",
      "descrizione": "Consultazione dei legami tra lotti"
    },
    {
      "id_dipendenza_asset": 3,
      "id_dipendente": 3,
      "id_necessario": 4,
      "stato_record": "attivo",
      "natura": "dati",
      "descrizione": "Esecuzione del motore sul server"
    }
  ],
  "dipendenza_servizio": [
    {
      "id_dipendenza_servizio": 1,
      "id_dipendente": 3,
      "id_necessario": 1,
      "stato_record": "attivo",
      "natura": "informazione",
      "descrizione": "Magazzino richiede tracciabilita"
    }
  ],
  "copertura_asset": [
    {
      "id_copertura_asset": 1,
      "id_fornitura": 1,
      "id_asset": 4,
      "stato_record": "attivo",
      "funzione": "Servizi dati e accesso Internet"
    }
  ],
  "copertura_servizio": [
    {
      "id_copertura_servizio": 1,
      "id_fornitura": 2,
      "id_servizio": 3,
      "stato_record": "attivo",
      "funzione": "Logistica refrigerata"
    }
  ],
  "incarico_asset": [
    {
      "id_incarico_asset": 1,
      "id_asset": 1,
      "id_persona": 1,
      "ruolo": "responsabile_principale",
      "stato_record": "attivo",
      "descrizione_mandato": "Responsabilita di business simulata"
    },
    {
      "id_incarico_asset": 2,
      "id_asset": 2,
      "id_persona": 1,
      "ruolo": "responsabile_principale",
      "stato_record": "attivo",
      "descrizione_mandato": "Responsabilita di business simulata"
    },
    {
      "id_incarico_asset": 3,
      "id_asset": 3,
      "id_persona": 1,
      "ruolo": "responsabile_principale",
      "stato_record": "attivo",
      "descrizione_mandato": "Responsabilita di business simulata"
    },
    {
      "id_incarico_asset": 4,
      "id_asset": 4,
      "id_persona": 1,
      "ruolo": "responsabile_principale",
      "stato_record": "attivo",
      "descrizione_mandato": "Responsabilita di business simulata"
    },
    {
      "id_incarico_asset": 5,
      "id_asset": 3,
      "id_persona": 2,
      "ruolo": "custode_tecnico",
      "stato_record": "attivo",
      "descrizione_mandato": "Custodia tecnica simulata"
    }
  ],
  "incarico_servizio": [
    {
      "id_incarico_servizio": 1,
      "id_servizio": 1,
      "id_persona": 1,
      "stato_record": "attivo",
      "descrizione_mandato": "Responsabilita del servizio simulata"
    },
    {
      "id_incarico_servizio": 2,
      "id_servizio": 2,
      "id_persona": 1,
      "stato_record": "attivo",
      "descrizione_mandato": "Responsabilita del servizio simulata"
    },
    {
      "id_incarico_servizio": 3,
      "id_servizio": 3,
      "id_persona": 1,
      "stato_record": "attivo",
      "descrizione_mandato": "Responsabilita del servizio simulata"
    }
  ]
}'::jsonb,'[]'::jsonb,false);

SELECT pw19.scrivi_revisione(1,1,'Esami simulati sullo snapshot numerico 1','{}'::jsonb,'[
  {
    "id_fornitore": 1,
    "revisione_esaminata": 1,
    "forniture": [
      1
    ],
    "criterio_ict": "si",
    "criterio_impatto": "no",
    "motivazione_ict": "Esame didattico del contenuto della fornitura",
    "motivazione_impatto": "Esame didattico delle alternative e conseguenze",
    "data_esame": "2026-12-04",
    "riferimento_evidenza": "sha256:cba3acf39491077b71cdffab80498e7c1d3a421b9f27fcb7842bcb4386890c1b"
  },
  {
    "id_fornitore": 2,
    "revisione_esaminata": 1,
    "forniture": [
      2
    ],
    "criterio_ict": "no",
    "criterio_impatto": "si",
    "motivazione_ict": "Esame didattico del contenuto della fornitura",
    "motivazione_impatto": "Esame didattico delle alternative e conseguenze",
    "data_esame": "2026-12-04",
    "riferimento_evidenza": "sha256:de77db3d023fd18f440d61d7ec6fbf0ea3e605a01151dc7363beb61e6788e415"
  }
]'::jsonb,false);

SELECT pw19.scrivi_revisione(2,0,'Censimento simulato ALFA/BETA','{
  "azienda": [
    {
      "id_azienda": 2,
      "codice": "BETA",
      "stato_record": "attivo",
      "denominazione": "BETA Alimenti simulata",
      "paese": "IT",
      "identificativo_fiscale": "SIMULATO-BETA",
      "stato_fiscale": "noto",
      "settore": "produzione e distribuzione alimentare",
      "ipotesi_inquadramento": "Caso simulato: media impresa autonoma, 120 ULA, fatturato 30 milioni, bilancio 20 milioni",
      "stato_nis_dichiarato": "importante",
      "fonte_inquadramento": "Ipotesi didattica da verificare rispetto alla normativa applicabile",
      "modello_servizi": "ACN-155238-2026-all1"
    }
  ],
  "asset": [
    {
      "id_asset": 1,
      "codice": "A-LOTTI",
      "stato_record": "attivo",
      "nome": "Archivio locale BETA",
      "descrizione": "Conserva i riferimenti dei lotti di BETA.",
      "tipo": "dataset",
      "stato_operativo": "in_esercizio",
      "regime_utilizzo": "proprio",
      "c": 2,
      "i": 4,
      "a": 3,
      "scenario_impatto": "Un lotto errato compromette il rilascio della merce di BETA.",
      "motivazione_ci": "Il controllo manuale rallenta il turno e può lasciare inosservati errori di associazione.",
      "data_valutazione": "2026-12-04",
      "riferimento_evidenza": "sha256:160b77aa4f192380fabb8ef512616af8464b9a4c73403c77e44bf60fa24430c2"
    }
  ],
  "servizio": [
    {
      "id_servizio": 1,
      "codice": "S-TRAC",
      "stato_record": "attivo",
      "nome": "Tracciabilità",
      "descrizione": "Ricostruisce la provenienza delle materie prime e la destinazione dei lotti.",
      "natura": "servizio",
      "destinatari": "interni",
      "stato_operativo": "in_esercizio",
      "id_macroarea": 1,
      "categoria_assegnata": "alto",
      "data_valutazione": "2026-12-04",
      "motivazione_categoria": "Categoria del sottoinsieme di catalogo documentato",
      "riferimento_evidenza": "sha256:160b77aa4f192380fabb8ef512616af8464b9a4c73403c77e44bf60fa24430c2"
    }
  ],
  "fornitore": [
    {
      "id_fornitore": 1,
      "codice": "V-CLOUD-A",
      "stato_record": "attivo",
      "denominazione": "V-CLOUD-A simulato",
      "paese": "IT",
      "stato_fiscale": "noto",
      "identificativo_fiscale": "SIMULATO-FORNITORE-1",
      "criterio_ict": "da_valutare",
      "criterio_impatto": "da_valutare",
      "stato_esame": "da_valutare"
    }
  ],
  "persona": [
    {
      "id_persona": 1,
      "codice": "P-ANNA",
      "stato_record": "attivo",
      "nome_visualizzato": "Anna Simulato",
      "email_professionale": "anna@example.test",
      "id_fornitore_affiliazione": null
    }
  ],
  "fornitura": [],
  "supporto": [],
  "dipendenza_asset": [],
  "dipendenza_servizio": [],
  "copertura_asset": [],
  "copertura_servizio": [],
  "incarico_asset": [
    {
      "id_incarico_asset": 1,
      "id_asset": 1,
      "id_persona": 1,
      "ruolo": "responsabile_principale",
      "stato_record": "attivo",
      "descrizione_mandato": "Responsabilita di business simulata"
    }
  ],
  "incarico_servizio": [
    {
      "id_incarico_servizio": 1,
      "id_servizio": 1,
      "id_persona": 1,
      "stato_record": "attivo",
      "descrizione_mandato": "Responsabilita del servizio simulata"
    }
  ]
}'::jsonb,'[]'::jsonb,false);

SELECT pw19.scrivi_revisione(2,1,'Esami simulati sullo snapshot numerico 1','{}'::jsonb,'[
  {
    "id_fornitore": 1,
    "revisione_esaminata": 1,
    "forniture": [],
    "criterio_ict": "no",
    "criterio_impatto": "no",
    "motivazione_ict": "Esame didattico del contenuto della fornitura",
    "motivazione_impatto": "Esame didattico delle alternative e conseguenze",
    "data_esame": "2026-12-04",
    "riferimento_evidenza": "sha256:e19539190f7ab65449a22a311f95ff5bfe4e4740bdae62bf4f357733c4d9a65d"
  }
]'::jsonb,false);

RESET ROLE;
