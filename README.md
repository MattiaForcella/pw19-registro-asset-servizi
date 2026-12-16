# Project Work 19 — Registro di asset, servizi e responsabilità

Quali servizi usano l’archivio dei lotti? Chi ne risponde? Quali attività potrebbero risentire dell’indisponibilità di un fornitore? Questo progetto usa PostgreSQL per rispondere a queste domande e per estrarre informazioni utili nel contesto dell’Agenzia per la cybersicurezza nazionale (ACN) e della direttiva NIS2.

Il caso di studio è **ALFA**, un’impresa alimentare simulata. Il registro descrive l’archivio dei lotti, i servizi che lo utilizzano e i collegamenti con le altre risorse. I dati dei singoli lotti restano nei sistemi aziendali. Ogni modifica crea una revisione numerata per l’azienda e consente di ricostruire la situazione precedente.

- Per esaminare il modello, aprire gli schemi [EER](docs/EER.png) ed [ER](docs/ER.png) ad alta risoluzione. Il [dizionario relazionale](docs/Dizionario-relazionale.md) spiega il significato dei campi. Il [dizionario PostgreSQL](docs/Dizionario-PostgreSQL.md) riporta i tipi e le chiavi delle 33 tabelle.
- Per consultare i risultati senza installare nulla, partire dai [tre CSV di esempio](#come-leggere-i-csv) e dai [rapporti delle prove](#risultati-del-collaudo).
- Per creare il database e interrogarlo da terminale, seguire la [guida operativa](docs/implementazione/operazioni.md). Il [collaudo automatico](#come-ripetere-il-collaudo) esegue l’intero percorso con un comando.

## Come ripetere il collaudo

### Passaggio 1 — Scaricare il progetto e aprirlo nel Terminale

Se hai già il progetto sul Mac, puoi partire dal punto 3. Se sei già nella cartella del progetto nel Terminale, passa direttamente alla verifica con `ls`.

1. Nella pagina del progetto su GitHub, fai clic su **Code** e scegli **Download ZIP**.
2. Nel Finder apri **Download** e fai doppio clic sul file ZIP per estrarlo. Se il browser ha già estratto l’archivio, usa la cartella che trovi in Download.
3. Nel Finder individua la cartella che contiene `README.md`, `scripts` e `sql`. Il nome della cartella può includere quello del branch, per esempio `-main`.
4. Premi **⌘ + Spazio**, scrivi **Terminale** e premi **Invio**.
5. Nel Terminale scrivi `cd` seguito da uno spazio. Trascina dal Finder la cartella del progetto nella finestra del Terminale e premi **Invio**. Il Mac inserisce il percorso completo della cartella.

Per verificare di essere nella cartella giusta, digita il comando seguente e premi **Invio**.

```sh
ls
```

Dovresti vedere queste voci, anche se disposte su più righe.

```text
README.md  docs  esempi  risultati  scripts  sql  tests
```

Se manca qualche voce, controlla di aver trascinato la cartella che contiene direttamente questi file e ripeti il punto 5. Esegui i comandi successivi nella stessa finestra del Terminale.

### Passaggio 2 — Preparare PostgreSQL

Occorrono Python 3.9 o successivo con la libreria standard, una shell POSIX e i programmi server e client di PostgreSQL **18.7**. L’ambiente verificato è macOS su Apple Silicon. Usa un account ordinario, senza `sudo`.

Se PostgreSQL è già installato, usare `export PW19_PGBIN="/percorso/assoluto/bin"` indicando la cartella che contiene `postgres`, `pg_ctl` e `psql`. In alternativa, per compilare la versione usata nelle prove servono gli strumenti di sviluppo di macOS, Make, curl, tar e una connessione Internet.

```sh
python3 scripts/postgres_locale.py build --root /tmp/pw19-build
export PW19_PGBIN=/tmp/pw19-build/install/bin
```

### Passaggio 3 — Avviare il collaudo automatico

Dopo aver impostato `PW19_PGBIN`, esegui il comando seguente.

```sh
python3 tests/test_riproduzione.py --pg-bin "$PW19_PGBIN" --report .tmp/risultati/riproduzione.json
```

Il programma esegue i 12 blocchi contrassegnati nella guida. Crea due ambienti PostgreSQL temporanei con socket locali, installa il database, carica i dati, esegue le prove e ripristina una copia nel secondo ambiente. Al termine arresta entrambi i server e indica dove trovare i file temporanei. Il risultato atteso è **12/12**. I nuovi rapporti sono in `.tmp/risultati/`. Il comando di cancellazione facoltativo della guida è escluso dal collaudo.

Per eseguire le prove una alla volta, seguire la guida fino alle [verifiche](docs/implementazione/operazioni.md#verifiche). I comandi usano le variabili impostate all’avvio del laboratorio.

## Percorso dimostrativo

La sigla **r2** indica la seconda revisione dell’azienda. Gli identificativi numerici di ALFA e dell’azienda di prova **BETA** sono rispettivamente 1 e 2. Ogni interrogazione deve specificare l’azienda e la revisione.

| Passaggio | Risultato da osservare |
| --- | --- |
| [Installare e caricare i dati](docs/implementazione/operazioni.md#installazione-e-dati-dimostrativi) | Il caricamento di base restituisce `1, 2, 1, 2` nella colonna `scrivi_revisione`. Sono le revisioni 1 e 2 di ALFA e poi di BETA. ALFA a r2 ha cinque asset, tre servizi, due fornitori e due forniture. Mancano la valutazione di criticità della risorsa marketing e le classificazioni di due forniture. |
| Completare ALFA e riesaminare i fornitori | Il secondo caricamento restituisce `3, 4` per ALFA. A r3 si completano le informazioni mancanti. A r4 i due fornitori sono stati riesaminati e il controllo di completezza è superato. BETA rimane a r2. |
| [Confrontare le aziende](docs/implementazione/operazioni.md#query-storico-e-scrittura-controllata) | Entrambe hanno il dataset dei lotti (`A-LOTTI`) e il servizio di tracciabilità (`S-TRAC`). In ALFA il dataset serve la tracciabilità e il controllo qualità (`S-QUAL`). In BETA non è registrato alcun collegamento. |
| Verificare l’impatto del fornitore cloud | La funzione individua quattro asset e tre servizi potenzialmente coinvolti. |
| Cambiare il recapito di Luca | La scrittura crea r5. La lettura a r4 restituisce ancora il recapito precedente. |
| [Esportare ALFA a r2](docs/implementazione/operazioni.md#esportazione-csv) | La modalità diagnostica produce 16 CSV. La modalità controllata rileva le tre lacune e lascia solo il file delle anomalie (X11) e il manifest con l’esito e le impronte dei file. Il codice di uscita previsto è 2. |
| Esportare ALFA a r4 in modalità controllata | Si ottengono 16 CSV e il manifest. X11 contiene soltanto l’intestazione. |
| [Ripristinare la copia](docs/implementazione/operazioni.md#backup-e-ripristino) | Le sette revisioni complessive e i 16 CSV di ALFA a r4 coincidono con gli originali. |

## Come leggere i CSV

Le estrazioni sono numerate da X01 a X12. Alcune producono più file perché distinguono, per esempio, le dipendenze tra asset da quelle tra servizi. L’estrazione delle attività e dei servizi (X02) si può collegare a quella degli utilizzi (X07) e all’inventario degli asset (X12) per ripetere il confronto sui lotti.

I tre esempi seguenti appartengono ad ALFA a r4. Per collegare righe di file diversi occorre mantenere uguali `id_azienda` e `revisione`.

1. In [X03, fornitori](esempi/x03_fornitori.csv), il fornitore cloud (`V-CLOUD-A`) ha `id_fornitore` pari a 1.
2. In [X04, forniture](esempi/x04_forniture.csv), lo stesso identificativo porta alla fornitura di servizi dati e accesso a Internet (`F-CLOUD-A`), con `id_fornitura` pari a 1.
3. In [X05, codici CPV delle forniture](esempi/x05_cpv_forniture.csv), due righe hanno `id_fornitura` pari a 1. Il vocabolario comune per gli appalti (CPV) distingue i servizi dati dall’accesso a Internet. La terza riga riguarda il trasporto stradale.

La prova automatica confronta questi tre file byte per byte con quelli prodotti dal database. Sono disponibili anche la [descrizione dei dati simulati e dei cataloghi](docs/implementazione/cataloghi.md) e il [tracciato dei 16 file](docs/estrazioni/tracciato.json).

## Risultati del collaudo

Le prove del 16 dicembre 2026 sono state eseguite su una copia dei materiali senza cronologia Git. Le tre serie di verifiche tecniche sono incluse nel percorso della guida. L’impronta della guida nel rapporto si riferisce al testo usato nella prova. I chiarimenti sulla cartella di laboratorio e sui messaggi dei caricamenti sono stati aggiunti in seguito.

| Rapporto | Esito | Che cosa verifica |
| --- | ---: | --- |
| [Guida e ripristino](risultati/riproduzione.json) | 12/12 | Dall’ambiente vuoto all’arresto dei due server, compreso il confronto dei dati ripristinati |
| [Database](risultati/regressione-nucleo.json) | 87/87 | Vincoli, storico, permessi, aggiornamenti concorrenti e risultati delle interrogazioni |
| [Esportazioni](risultati/regressione-export.json) | 29/29 | Contenuti, anomalie, ripetibilità dei CSV e impatto delle dipendenze |
| [Catalogo e piani di esecuzione](risultati/regressione-piani.json) | 3/3 | Aggiornamento del catalogo, carico sintetico di 200 asset e letture su 11 revisioni |

## Come orientarsi nel codice

[install.sql](sql/install.sql) stabilisce l’ordine di creazione di [tabelle e viste](sql/migrations/001_schema.sql), [funzioni di scrittura](sql/migrations/002_api.sql), [diagnostica](sql/migrations/003_diagnostica.sql), [estrazioni](sql/migrations/004_estrazioni.sql) e [analisi di impatto](sql/migrations/005_impatto.sql). Lo script [esporta.py](scripts/esporta.py) produce i CSV. [verifica_pacchetto.py](scripts/verifica_pacchetto.py) ne controlla struttura e impronte.

I file SQL sono già pronti. Per rigenerarli, lavorare in una copia perché i comandi seguenti riscrivono i file generati. Il primo legge la [specifica dello schema](docs/schema-relazionale/schema.json), il secondo produce anche il tracciato CSV e gli ultimi due ricreano i dati e i dossier simulati.

```sh
python3 scripts/genera_sql.py
python3 scripts/genera_estrazioni.py
python3 scripts/genera_demo.py
python3 scripts/genera_completamento.py
```

## Limiti

Il registro ricostruisce quanto era registrato a ciascuna revisione. Non gestisce validità retroattive o future. Il confronto con BETA verifica la selezione dei dati per azienda, senza dimostrare la segregazione degli accessi. L’analisi di impatto individua collegamenti e non stima tempi di fermo o probabilità.

I dati sono simulati. I controlli riguardano il prototipo e non certificano la conformità alla NIS2. L’importazione dei CSV nel portale ACN non è stata verificata.
