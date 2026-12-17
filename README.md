# Project Work 19 — Registro di asset, servizi e responsabilità

**Per provare il progetto a mano**, parti dai [prerequisiti](#4-prerequisiti) e segui le sezioni da 4 a 13. Le istruzioni sono per macOS su Apple Silicon. Il percorso mostra come passare da un database vuoto ai CSV e come recuperare i dati da una copia.

**Per eseguire tutto in automatico**, prepara i programmi nella sezione 4 e vai al [collaudo automatico](#collaudo-automatico). Lo script crea i propri ambienti e li arresta al termine.

**Per esaminare i risultati senza installare nulla**, apri il [modello](#3-modello-dei-dati), i [CSV di esempio](#come-leggere-i-csv) o i [rapporti delle prove](#risultati-del-collaudo).

### Indice

[1. Presentazione](#1-presentazione) · [2. Struttura del repository](#2-struttura-del-repository) · [3. Modello dei dati](#3-modello-dei-dati) · [4. Prerequisiti](#4-prerequisiti) · [5. Preparazione del laboratorio](#5-preparazione-del-laboratorio)

[6. Creazione del database](#6-creazione-del-database) · [7. Popolamento](#7-popolamento) · [8. Interrogazioni](#8-interrogazioni) · [9. Storico](#9-storico) · [10. Esportazione CSV](#10-esportazione-csv)

[11. Test automatici](#11-test-automatici) · [12. Backup e ripristino](#12-backup-e-ripristino) · [13. Arresto](#13-arresto) · [14. Manutenzione](#14-manutenzione) · [15. Limiti](#15-limiti)

## 1. Presentazione

Quali servizi usano l’archivio dei lotti? Chi ne risponde? Quali attività potrebbero risentire dell’indisponibilità di un fornitore? Questo progetto usa PostgreSQL per rispondere a queste domande e per estrarre informazioni utili nel contesto dell’Agenzia per la cybersicurezza nazionale (ACN) e della direttiva NIS2.

Il caso di studio è **ALFA**, un’impresa alimentare simulata. Il registro descrive l’archivio dei lotti, i servizi che lo utilizzano e i collegamenti con le altre risorse. I dati dei singoli lotti restano nei sistemi aziendali. Ogni modifica crea una revisione numerata per l’azienda e consente di ricostruire la situazione precedente.

## 2. Struttura del repository

| Cartella | Dove cercare |
| --- | --- |
| [sql](sql/) | Installazione, funzioni, cataloghi e dati simulati |
| [scripts](scripts/) | Preparazione dell’ambiente, generazione dei dati, produzione e verifica dei CSV |
| [docs](docs/) | Tavole, dizionari, specifiche e descrizione dei cataloghi |
| [tests](tests/) | Prove automatiche e dati per verificare gli aggiornamenti |
| [esempi](esempi/) | Pacchetto ALFA r4 con 16 CSV e manifest, più i tre esempi sui fornitori |
| [risultati](risultati/) | Rapporti del collaudo di riferimento |

## 3. Modello dei dati

Per esaminare il modello, aprire gli schemi [EER](docs/EER.png) ed [ER](docs/ER.png) ad alta risoluzione. Il [dizionario relazionale](docs/Dizionario-relazionale.md) spiega il significato dei campi. Il [dizionario PostgreSQL](docs/Dizionario-PostgreSQL.md) riporta i tipi e le chiavi delle 33 tabelle.

Le 18 entità comprendono due cataloghi e il registro delle revisioni. Per le altre 15, una tabella identifica l’oggetto o il legame e una conserva le sue versioni. Per esempio, quando cambia un recapito, basta aggiungere la versione della persona. Gli incarichi continuano a riferirsi alla stessa identità. Per leggere lo stato a una certa revisione occorre quindi cercare l’ultima versione disponibile per ciascuna identità.

## 4. Prerequisiti

### 4.1 Aprire il progetto nel Terminale

Scegli una sola opzione. Se hai già il progetto sul Mac, puoi partire dal punto 3 dell’opzione A. Se sei già nella cartella del progetto nel Terminale, passa direttamente alla verifica con `ls`.

**Opzione A — Scaricare lo ZIP**

1. Nella pagina del progetto su GitHub, fai clic su **Code** e scegli **Download ZIP**.
2. Nel Finder apri **Download** e fai doppio clic sul file ZIP per estrarlo. Se il browser ha già estratto l’archivio, usa la cartella che trovi in Download.
3. Nel Finder individua la cartella che contiene `README.md`, `scripts` e `sql`. Il nome della cartella può includere quello del branch, per esempio `-main`.
4. Premi **⌘ + Spazio**, scrivi **Terminale** e premi **Invio**.
5. Nel Terminale scrivi `cd` seguito da uno spazio. Trascina dal Finder la cartella del progetto nella finestra del Terminale e premi **Invio**. Il Mac inserisce il percorso completo della cartella.

**Opzione B — Clonare con Git**

Se hai Git, puoi saltare i cinque passaggi precedenti. Apri il Terminale nella cartella in cui vuoi scaricare il progetto ed esegui il blocco seguente.

```sh
git clone https://github.com/MattiaForcella/pw19-registro-asset-servizi.git
cd pw19-registro-asset-servizi
```

**Verifica comune alle due opzioni**

Per verificare di essere nella cartella giusta, digita il comando seguente e premi **Invio**.

```sh
ls
```

Dovresti vedere queste voci, anche se disposte su più righe.

```text
README.md  docs  esempi  risultati  scripts  sql  tests
```

Se manca qualche voce, controlla di aver trascinato la cartella che contiene direttamente questi file e ripeti il punto 5. Esegui i comandi successivi nella stessa finestra del Terminale.

### 4.2 Verificare Python e PostgreSQL

Usa un account ordinario e una shell come zsh o sh. I programmi Python richiedono la versione 3.9 o successiva con la libreria standard e il modulo `zoneinfo`. Git permette di registrare il commit nei manifest. Con lo ZIP restano disponibili le impronte dei file.

Controlla la versione di Python e cerca i programmi di PostgreSQL nel percorso di sistema.

```sh
python3 --version
python3 -c "import zoneinfo"
command -v pg_config
```

Se manca il percorso di `pg_config`, puoi scegliere l’opzione B. Se Python è assente o troppo vecchio, installa Python 3.9 o successivo prima di procedere. Se l’importazione riesce, il Terminale torna al prompt senza messaggi.

Scegli **una sola** delle due opzioni seguenti. Entrambe impostano `PW19_PGBIN`, la cartella dei programmi PostgreSQL.

**A. PostgreSQL 18.7 già disponibile.** Se `pg_config` è stato trovato e corrisponde alla versione desiderata, esegui il blocco seguente. Se conosci già la cartella dei binari, puoi impostarla direttamente con `export PW19_PGBIN="/percorso/assoluto/bin"` sostituendo il percorso di esempio.

```sh
export PW19_PGBIN="$(pg_config --bindir)"
```

**B. Compilazione locale.** Se ti mancano i programmi, occorrono gli strumenti di sviluppo di macOS, Make, curl, tar e una connessione Internet. Controlla che i comandi seguenti restituiscano un percorso per ciascuno strumento. Su macOS puoi installare gli strumenti di sviluppo con `xcode-select --install`.

```sh
command -v cc make curl tar
```

Lo script scarica il sorgente ufficiale di PostgreSQL 18.7, ne controlla l’impronta SHA-256 e lo compila. La compilazione richiede qualche minuto. Il log è in `/tmp/pw19-build/build.log`.

```sh
python3 scripts/postgres_locale.py build --root /tmp/pw19-build
export PW19_PGBIN=/tmp/pw19-build/install/bin
```

**Verifica comune alle due opzioni.** Controlla la presenza dei programmi server e client.

```sh
for programma in postgres initdb pg_ctl psql createdb pg_dump pg_restore; do
  "$PW19_PGBIN/$programma" --version
done
```

Ciascuna delle sette righe deve indicare **18.7**. In caso di programmi mancanti o versioni diverse, correggi il percorso o usa l’opzione B.

**Percorso manuale** — prosegui dalla [sezione 5](#5-preparazione-del-laboratorio). Salta il comando automatico qui sotto.

### Collaudo automatico

Per verificare il progetto in un’unica esecuzione, lancia il comando seguente dalla cartella del progetto.

```sh
python3 tests/test_riproduzione.py --pg-bin "$PW19_PGBIN" --report .tmp/risultati/riproduzione.json
```

Il programma esegue i comandi di questo README in 12 fasi su due ambienti temporanei nuovi. Verifica anche le autorizzazioni e le sette revisioni prima e dopo il ripristino. Al termine arresta i server e indica il percorso dei log.

**Esito atteso** — `Guida: 12/12; superato`. I quattro rapporti della tua esecuzione sono in `.tmp/risultati/`. Se la prova si interrompe, controlla l’ultima fase completata e il file `esecuzione.log` nella cartella indicata.

**Fine del percorso automatico.** Puoi confrontare gli esiti con i [risultati del collaudo](#risultati-del-collaudo). Le sezioni da 5 a 13 descrivono come ripetere a mano le stesse operazioni.

## 5. Preparazione del laboratorio

Da qui in poi copia un blocco alla volta nella **stessa finestra del Terminale** e attendi il risultato. Se un comando segnala un errore imprevisto, fermati prima del blocco successivo. Nei blocchi che contengono `<<'SQL'` o `<<'PY'` includi anche la riga finale `SQL` o `PY`, da sola e senza spazi.

### 5.1 Scegliere una cartella vuota

Esegui questo blocco **una volta per ogni nuovo laboratorio**. `mktemp` crea una cartella con un nome univoco anche se esiste già una prova in `/tmp/pw19-locale`. Annota il percorso stampato, per esempio `/tmp/pw19-lab.ABC123`. Se hai già un laboratorio attivo e stai continuando la stessa prova, riprendi dal passaggio raggiunto.

```sh
PW19_LAB="$(mktemp -d /tmp/pw19-lab.XXXXXX)" && export PW19_LAB && echo "$PW19_LAB"
```

### 5.2 Inizializzare PostgreSQL

Il laboratorio usa un socket privato nella cartella appena creata e l’autenticazione locale `trust`, senza connessioni TCP. Usa soltanto dati simulati. L’utente che inizializza il laboratorio ne diventa amministratore. I file in `/tmp` sono temporanei.

<!-- pw19-check: ambiente -->

```sh
export PW19_DB=pw19_demo
export PW19_PORT=55439
export PSQL_PAGER=""
python3 scripts/postgres_locale.py init --root "$PW19_LAB" --pg-bin "$PW19_PGBIN"
```

Attendi `Success`. Se compare `Directory dati già presente`, la cartella contiene già un cluster. Per una nuova prova riparti dal punto 5.1.

### 5.3 Avviare il server

<!-- pw19-check: ambiente -->

```sh
python3 scripts/postgres_locale.py start --root "$PW19_LAB" --pg-bin "$PW19_PGBIN" --port "$PW19_PORT"
```

Attendi `server started`. Controlla quindi lo stato del server.

<!-- pw19-check: ambiente -->

```sh
python3 scripts/postgres_locale.py status --root "$PW19_LAB" --pg-bin "$PW19_PGBIN"
```

Cerca `server is running` e verifica che la cartella dei dati corrisponda al laboratorio del punto 5.1. Il numero di processo (PID) cambia a ogni avvio.

## 6. Creazione del database

### 6.1 Creare il database vuoto

Il comando usa il socket del laboratorio per creare `pw19_demo`.

<!-- pw19-check: installazione -->

```sh
"$PW19_PGBIN/createdb" -h "$PW19_LAB/socket" -p "$PW19_PORT" "$PW19_DB"
```

Se il Terminale torna al prompt senza messaggi, la creazione è riuscita.

### 6.2 Installare lo schema

[install.sql](sql/install.sql) crea i gruppi, applica le migrazioni da 001 a 006, carica i cataloghi e assegna i permessi in una sola transazione.

<!-- pw19-check: installazione -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -d "$PW19_DB" -f sql/install.sql
```

Cerca `COMMIT` alla fine dell’elenco delle operazioni. Verifica poi il numero di tabelle create.

<!-- pw19-check: installazione -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -d "$PW19_DB" -c "SELECT count(*) FROM pg_tables WHERE schemaname = 'pw19';"
```

Il risultato atteso è **33**.

### 6.3 Creare gli utenti di prova

Il lettore `pw19_demo_reader` consulta i dati. Lo scrittore `pw19_demo_writer` può anche registrare revisioni attraverso la funzione di scrittura. Il gruppo proprietario `pw19_owner` resta riservato alla gestione dello schema.

<!-- pw19-check: installazione -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -d "$PW19_DB" <<'SQL'
CREATE ROLE pw19_demo_reader LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE ROLE pw19_demo_writer LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
GRANT pw19_reader TO pw19_demo_reader;
GRANT pw19_writer TO pw19_demo_writer;
SQL
```

Il Terminale mostra due conferme `CREATE ROLE` e due `GRANT ROLE`. Il database è pronto per il caricamento.

## 7. Popolamento

I due script contengono le schede simulate in formato JSON. Ogni chiamata a [scrivi_revisione](sql/migrations/002_api.sql#L121) controlla la revisione di partenza ed esegue gli [INSERT](sql/migrations/002_api.sql#L269) per registrare la nuova revisione, le identità nuove e le versioni modificate. Il numero restituito è la revisione dell’azienda, non il numero di righe inserite.

### 7.1 Caricare ALFA e BETA

ALFA (azienda 1) rappresenta l’impresa alimentare. BETA (azienda 2) serve a verificare che le interrogazioni distinguano le aziende anche quando usano gli stessi codici. La sigla **r2** indica la seconda revisione di una singola azienda.

<!-- pw19-check: base -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_writer -d "$PW19_DB" -f sql/seed/demo/001_alfa_beta.sql
```

Nel Terminale compare `SET`, seguito da quattro risultati nella colonna `scrivi_revisione`, nell’ordine **`1, 2, 1, 2`**. I primi due riguardano ALFA, gli altri BETA. Per ciascuna azienda, la revisione 1 registra il censimento e la revisione 2 registra gli esami dei fornitori. Il messaggio finale `RESET` indica che la sessione è tornata al ruolo iniziale.

Dopo il caricamento entrambe le aziende sono alla revisione **2**. ALFA ha 5 asset, 3 servizi, 2 fornitori e 2 forniture. La diagnostica evidenzierà tre lacune relative alla valutazione di criticità (CI) della risorsa marketing (A-MKT) e alla classificazione di due forniture secondo il vocabolario comune per gli appalti (CPV). BETA è un campione minimo completo, senza forniture. ID fiscali ed email sono simulati. [Cataloghi, dossier e significato dei dati](docs/implementazione/cataloghi.md).

### 7.2 Completare ALFA

Il secondo caricamento completa i dati mancanti e registra il riesame dei fornitori.

<!-- pw19-check: completa -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_writer -d "$PW19_DB" -f sql/seed/demo/002_alfa_completa.sql
```

Tra `SET` e `RESET`, la colonna `scrivi_revisione` restituisce **`3, 4`** per ALFA. A **r3** si completano la valutazione di criticità e i codici CPV e diventa necessario riesaminare i fornitori. A **r4** si applicano i dossier basati su r3 e il controllo di completezza è superato. La fotografia diagnostica r2 resta consultabile. BETA rimane a r2.

**Fine del popolamento.** Esegui ciascun caricamento una sola volta. Ogni chiamata registra una revisione distinta. Se lo script si interrompe, controlla le revisioni con il punto 8.1 prima di proseguire. Ripetere una chiamata già riuscita provoca un conflitto sulla revisione attesa.

## 8. Interrogazioni

Le prime sette interrogazioni leggono i dati con il ruolo di lettore. Puoi ripeterle. I risultati indicati si riferiscono alla situazione appena dopo il caricamento.

### 8.1 A quale revisione è arrivata ciascuna azienda?

<!-- pw19-check: lettura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" <<'SQL'
SELECT id_azienda,max(numero_revisione) FROM pw19.revisione GROUP BY id_azienda ORDER BY id_azienda;
SQL
```

**Risultato atteso** — Due righe. ALFA (`1`) è alla revisione **4**, BETA (`2`) alla **2**.

### 8.2 Quali asset aveva ALFA alla revisione 2?

<!-- pw19-check: lettura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" <<'SQL'
SELECT id_asset,nome,a,data_valutazione FROM pw19.asset_a(1,2) ORDER BY id_asset;
SQL
```

**Risultato atteso** — Cinque righe. Per la postazione marketing `A-MKT` manca il punteggio di disponibilità (colonna `a`).

### 8.3 Perché la revisione 2 è incompleta?

<!-- pw19-check: lettura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" <<'SQL'
SELECT * FROM pw19.diagnostica(1,2) ORDER BY regola,tipo,id;
SQL
```

**Risultato atteso** — Tre anomalie bloccanti. Una riguarda la valutazione di `A-MKT` e due i codici CPV delle forniture.

### 8.4 La revisione 4 supera il controllo?

<!-- pw19-check: lettura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" <<'SQL'
SELECT pw19.verifica_completezza(1,4);
SQL
```

**Risultato atteso** — Il valore `t` significa vero. Le tre lacune della revisione 2 sono state risolte.

### 8.5 Quali servizi usano l’archivio dei lotti?

<!-- pw19-check: lettura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" <<'SQL'
SELECT a.id_azienda, a.codice AS asset, s.codice AS servizio
FROM (VALUES (1), (2)) AS azienda(id)
CROSS JOIN LATERAL pw19.x12_asset(azienda.id,2) a
LEFT JOIN LATERAL pw19.x07_supporti(azienda.id,2) u
  ON (u.id_azienda,u.revisione,u.id_asset)=(a.id_azienda,a.revisione,a.id_asset)
LEFT JOIN LATERAL pw19.x02_servizi(azienda.id,2) s
  ON (s.id_azienda,s.revisione,s.id_servizio)=(u.id_azienda,u.revisione,u.id_servizio)
WHERE a.codice='A-LOTTI' ORDER BY a.id_azienda,s.codice;
SQL
```

**Risultato atteso** — Per il dataset dei lotti (`A-LOTTI`) compaiono due servizi in ALFA, controllo qualità (`S-QUAL`) e tracciabilità (`S-TRAC`). Per BETA compare una riga con il servizio vuoto. La query collega inventario (X12), utilizzi (X07) e servizi (X02) alla revisione 2.

### 8.6 Quali codici CPV descrivono le forniture?

<!-- pw19-check: lettura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" <<'SQL'
SELECT * FROM pw19.x05_cpv_forniture(1,4) ORDER BY id_fornitura_cpv;
SQL
```

**Risultato atteso** — L’estrazione X05 restituisce tre righe. Due riguardano i servizi dati e l’accesso a Internet della prima fornitura, una il trasporto stradale della seconda.

### 8.7 Quali risorse dipendono dal fornitore cloud?

<!-- pw19-check: lettura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" <<'SQL'
SELECT * FROM pw19.impatto_fornitore(1,4,1) ORDER BY tipo_oggetto COLLATE "C",id_oggetto;
SQL
```

**Risultato atteso** — Sette righe distinte, quattro asset e tre servizi. Il fornitore 1 copre l’infrastruttura tecnica. Le dipendenze portano al database, al software di produzione e all’archivio dei lotti, poi ai servizi che li utilizzano.

### 8.8 Come eseguire gli esempi SQL raccolti in un file?

Il file [esempi.sql](sql/queries/esempi.sql) raccoglie nove interrogazioni indipendenti. Q01–Q04 mostrano asset critici, servizi, fornitori rilevanti e CPV. Q05–Q06 collegano le forniture alle risorse e gli incarichi ai contatti. Q07–Q09 confrontano le revisioni della postazione marketing, ricostruiscono l’impatto del fornitore cloud e mostrano le anomalie di r2.

<!-- pw19-check: lettura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" \
  -f sql/queries/esempi.sql
```

**Risultato atteso** — Nove tabelle. In Q07 la valutazione passa da `ignoto` a `non_critico`. Q08 restituisce sette righe e Q09 tre anomalie.

## 9. Storico

### 9.1 Aggiornare il recapito di Luca

Passa allo scrittore. La funzione riceve la revisione di partenza 4 e registra il nuovo indirizzo di Luca (persona 2). Esegui la modifica una sola volta.

<!-- pw19-check: scrittura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_writer -d "$PW19_DB" <<'SQL'
SELECT pw19.scrivi_revisione(1,4,'Aggiornamento recapito simulato',
 '{"persona":[{"id_persona":2,"email_professionale":"luca.nuovo@example.test"}]}'::jsonb);
SQL
```

Il risultato di `scrivi_revisione` è **5**. Il cambio di recapito conserva la validità degli esami dei fornitori.

### 9.2 Confrontare le due revisioni

<!-- pw19-check: scrittura -->

```sh
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" <<'SQL'
SELECT email_professionale FROM pw19.persona_a(1,4) WHERE id_persona=2;
SELECT email_professionale FROM pw19.persona_a(1,5) WHERE id_persona=2;
SQL
```

La prima lettura restituisce `luca@example.test` a r4 e la seconda `luca.nuovo@example.test` a r5. Per ogni identità, le funzioni con suffisso `_a` ricostruiscono l’ultima versione registrata entro la revisione scelta. Le viste `_corrente` mostrano lo stato più recente e quelle con suffisso `_storia` raccolgono tutte le versioni.

## 10. Esportazione CSV

Le esportazioni usano una revisione precisa. Anche dopo aver aggiornato il recapito di Luca puoi produrre i file di ALFA a r2 e r4. Ogni pacchetto contiene un `manifest.json` con azienda, revisione, esito, conteggi e impronte SHA-256. Usa una cartella di destinazione nuova per ogni esportazione.

### 10.1 Esaminare ALFA a r2 in modalità diagnostica

<!-- pw19-check: export -->

```sh
mkdir "$PW19_LAB/exports"
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" \
  --user pw19_demo_reader --database "$PW19_DB" --azienda 1 --revisione 2 \
  --modalita diagnostica --output "$PW19_LAB/exports/alfa-r2"
```

Il risultato indica `diagnostica` e 16 file CSV. Il file delle anomalie (X11) contiene le tre lacune viste al punto 8.3.

### 10.2 Esportare e verificare ALFA a r4

<!-- pw19-check: export -->

```sh
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" \
  --user pw19_demo_reader --database "$PW19_DB" --azienda 1 --revisione 4 \
  --modalita controllata --output "$PW19_LAB/exports/alfa-r4"
python3 scripts/verifica_pacchetto.py "$PW19_LAB/exports/alfa-r4"
```

Il verificatore conferma 16 file in modalità controllata. X05 contiene tre associazioni CPV. X11 contiene soltanto l’intestazione. Puoi confrontare i file appena generati con i [16 CSV di riferimento di ALFA alla revisione 4](esempi/alfa-r4/), già disponibili nel repository con il loro manifest.

### 10.3 Esportare BETA a r2

<!-- pw19-check: export -->

```sh
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" \
  --user pw19_demo_reader --database "$PW19_DB" --azienda 2 --revisione 2 \
  --modalita controllata --output "$PW19_LAB/exports/beta-r2"
```

Anche BETA produce 16 file in modalità controllata. I file relativi alle forniture hanno solo l’intestazione.

### 10.4 Preparare i dati per il foglio fornitori

La funzione [profilo_acn_fornitori](sql/migrations/006_profilo_fornitori.sql) controlla la completezza e collega X03, X04 e X05. Restituisce una riga per fornitore rilevante e codice CPV distinto nella relativa edizione. I criteri ICT e di impatto riguardano il fornitore e si ripetono per ciascun codice. Le forniture senza un CPV applicabile restano fuori da questo elenco. Per risalire alle singole forniture usa X04 e X05.

Lo [script SQL](sql/queries/esportazione_csv.sql) invia il CSV al Terminale con `COPY TO STDOUT`. Il comando salva il risultato fuori dal pacchetto dei 16 file e lo rinomina solo se l’esportazione riesce.

<!-- pw19-check: export -->

```sh
"$PW19_PGBIN/psql" -X -q -v ON_ERROR_STOP=1 \
  -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" \
  -v azienda=1 -v revisione=4 -f sql/queries/esportazione_csv.sql \
  > "$PW19_LAB/fornitori.csv.tmp" &&
  mv "$PW19_LAB/fornitori.csv.tmp" "$PW19_LAB/fornitori.csv" &&
  cat "$PW19_LAB/fornitori.csv"
```

**Risultato atteso** — Intestazione e tre righe, due per il fornitore cloud e una per il trasportatore. Il CSV serve a preparare i dati per il foglio ODS. La prova non verifica l’importazione nel portale ACN.

### 10.5 Verificare il blocco di ALFA a r2

Qui il risultato atteso è un **blocco**. Il comando intercetta il codice di uscita 2 e controlla i file disponibili.

<!-- pw19-check: blocco -->

```sh
PW19_EXIT=0
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" \
  --user pw19_demo_reader --database "$PW19_DB" --azienda 1 --revisione 2 \
  --modalita controllata --output "$PW19_LAB/exports/alfa-r2-bloccata" || PW19_EXIT=$?
echo "Codice di uscita: $PW19_EXIT"
test "$PW19_EXIT" -eq 2
python3 scripts/verifica_pacchetto.py "$PW19_LAB/exports/alfa-r2-bloccata"
```

Controlla che il codice sia `2` e l’esito `bloccato`. Nella cartella `alfa-r2-bloccata` restano un solo CSV (`x11_anomalie.csv`) e il manifest. Puoi aprire i pacchetti nel Finder premendo **⌘ + Maiusc + G** e inserendo il percorso mostrato dal comando di esportazione.

### Come leggere i CSV

Le estrazioni sono numerate da X01 a X12. Alcune producono più file perché distinguono, per esempio, le dipendenze tra asset da quelle tra servizi. L’estrazione delle attività e dei servizi (X02) si può collegare a quella degli utilizzi (X07) e all’inventario degli asset (X12) per ripetere il confronto sui lotti.

I tre esempi seguenti appartengono ad ALFA a r4. Per collegare righe di file diversi occorre mantenere uguali `id_azienda` e `revisione`.

1. In [X03, fornitori](esempi/x03_fornitori.csv), il fornitore cloud (`V-CLOUD-A`) ha `id_fornitore` pari a 1.
2. In [X04, forniture](esempi/x04_forniture.csv), lo stesso identificativo porta alla fornitura di servizi dati e accesso a Internet (`F-CLOUD-A`), con `id_fornitura` pari a 1.
3. In [X05, codici CPV delle forniture](esempi/x05_cpv_forniture.csv), due righe hanno `id_fornitura` pari a 1. Il vocabolario comune per gli appalti (CPV) distingue i servizi dati dall’accesso a Internet. La terza riga riguarda il trasporto stradale.

Puoi consultare il [pacchetto completo ALFA r4](esempi/alfa-r4/) e controllarlo dalla cartella del progetto con `python3 scripts/verifica_pacchetto.py esempi/alfa-r4`. La prova automatica confronta tutti i 16 CSV e i tre esempi qui sopra byte per byte con quelli prodotti dal database. Il manifest registra anche la data della singola esecuzione. Sono disponibili anche la [descrizione dei dati simulati e dei cataloghi](docs/implementazione/cataloghi.md) e il [tracciato dei 16 file](docs/estrazioni/tracciato.json).

## 11. Test automatici

Dopo le verifiche manuali esegui le tre serie di prove automatiche. Usano l’amministratore del laboratorio per creare e rimuovere i propri database e utenti temporanei. Al termine ritroverai ALFA a r5 e BETA a r2 nel database dimostrativo.

### 11.1 Database

<!-- pw19-check: verifiche -->

```sh
mkdir "$PW19_LAB/reports"
python3 tests/test_database.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --report "$PW19_LAB/reports/nucleo.json"
```

Attendi **87/87 superati**. Il rapporto è in `$PW19_LAB/reports/nucleo.json`.

### 11.2 Esportazioni

<!-- pw19-check: verifiche -->

```sh
python3 tests/test_export.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --report "$PW19_LAB/reports/export.json"
```

Attendi **29/29 superati**. Il rapporto è in `$PW19_LAB/reports/export.json`.

### 11.3 Catalogo e piani di esecuzione

<!-- pw19-check: verifiche -->

```sh
python3 tests/verifica_piani.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --report "$PW19_LAB/reports/piani.json"
```

Attendi **3/3 superati**. Il rapporto è in `$PW19_LAB/reports/piani.json`.

### Risultati del collaudo

Le tre serie di prove sono comprese nelle 12 fasi del collaudo automatico. I rapporti di riferimento provengono da una copia del progetto senza cronologia Git, eseguita il 17 dicembre 2026 su macOS con PostgreSQL 18.7.

| Rapporto | Esito | Che cosa verifica |
| --- | ---: | --- |
| [Guida e ripristino](risultati/riproduzione.json) | 12/12 | Dall’ambiente vuoto all’arresto dei due server, compreso il confronto dei dati ripristinati |
| [Database](risultati/regressione-nucleo.json) | 87/87 | Vincoli, storico, permessi, aggiornamenti concorrenti e risultati delle interrogazioni |
| [Esportazioni](risultati/regressione-export.json) | 29/29 | Contenuti, anomalie, ripetibilità dei CSV e impatto delle dipendenze |
| [Catalogo e piani di esecuzione](risultati/regressione-piani.json) | 3/3 | Aggiornamento del catalogo, carico sintetico di 200 asset e letture su 11 revisioni |

## 12. Backup e ripristino

### 12.1 Salvare il database

[pg_dump](https://www.postgresql.org/docs/18/app-pgdump.html) salva lo schema e i dati in formato personalizzato. Conserva separatamente sorgenti, cataloghi, istruzioni e [dossier](sql/seed/demo/dossier/). I ruoli globali vengono ricreati al punto successivo.

<!-- pw19-check: backup -->

```sh
mkdir "$PW19_LAB/backup"
"$PW19_PGBIN/pg_dump" -h "$PW19_LAB/socket" -p "$PW19_PORT" -d "$PW19_DB" --format=custom --compress=none --file="$PW19_LAB/backup/pw19_demo.dump"
"$PW19_PGBIN/pg_restore" --list "$PW19_LAB/backup/pw19_demo.dump" > "$PW19_LAB/backup/contenuto.txt"
ls -lh "$PW19_LAB/backup"
```

Verifica che `pw19_demo.dump` e `contenuto.txt` abbiano dimensione maggiore di zero.

### 12.2 Preparare un secondo ambiente

Il secondo server usa un socket distinto. Il database di destinazione deve essere vuoto perché il backup comprende già lo schema. Qui serve soltanto `ruoli.sql` per ricreare i gruppi.

<!-- pw19-check: ripristino -->

```sh
export PW19_RESTORE="$PW19_LAB/ripristino"
python3 scripts/postgres_locale.py init --root "$PW19_RESTORE" --pg-bin "$PW19_PGBIN"
python3 scripts/postgres_locale.py start --root "$PW19_RESTORE" --pg-bin "$PW19_PGBIN" --port "$PW19_PORT"
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_RESTORE/socket" -p "$PW19_PORT" -d postgres --single-transaction -f sql/ruoli.sql
"$PW19_PGBIN/createdb" -h "$PW19_RESTORE/socket" -p "$PW19_PORT" pw19_ripristinato
```

Attendi la conferma di avvio e il ritorno al prompt dopo la creazione di `pw19_ripristinato`.

### 12.3 Ripristinare la copia e ricreare gli utenti

[pg_restore](https://www.postgresql.org/docs/18/app-pgrestore.html) ripristina gli oggetti in una transazione, conservando proprietari e permessi.

<!-- pw19-check: ripristino -->

```sh
"$PW19_PGBIN/pg_restore" -h "$PW19_RESTORE/socket" -p "$PW19_PORT" -d pw19_ripristinato --exit-on-error --single-transaction "$PW19_LAB/backup/pw19_demo.dump"
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 \
  -h "$PW19_RESTORE/socket" -p "$PW19_PORT" -d postgres <<'SQL'
CREATE ROLE pw19_demo_reader LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE ROLE pw19_demo_writer LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
GRANT pw19_reader TO pw19_demo_reader;
GRANT pw19_writer TO pw19_demo_writer;
SQL
```

Dopo il ripristino il Terminale mostra di nuovo due `CREATE ROLE` e due `GRANT ROLE`.

### 12.4 Confrontare i CSV prima e dopo il ripristino

Esporta ALFA a r4 dal secondo server. Il confronto verifica il contenuto di ogni CSV. I manifest riportano orari di produzione diversi.

<!-- pw19-check: ripristino -->

```sh
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_RESTORE/socket" --port "$PW19_PORT" \
  --user pw19_demo_reader --database pw19_ripristinato --azienda 1 --revisione 4 \
  --modalita controllata --output "$PW19_LAB/exports/alfa-r4-ripristinata"
python3 scripts/verifica_pacchetto.py "$PW19_LAB/exports/alfa-r4-ripristinata"
python3 - <<'PY'
import os
from pathlib import Path
root=Path(os.environ['PW19_LAB'])/'exports'
files=list((root/'alfa-r4').glob('*.csv'))
assert len(files)==16
for p in files:
    assert p.read_bytes()==(root/'alfa-r4-ripristinata'/p.name).read_bytes(),p.name
print('16 CSV uguali prima e dopo il ripristino')
PY
```

Attendi il messaggio **16 CSV uguali prima e dopo il ripristino**. La prova riguarda il ripristino logico locale. Per conservare una copia durevole occorre una destinazione indipendente da `/tmp`.

## 13. Arresto

Arresta prima il server del ripristino, poi quello del laboratorio iniziale. Se ti sei fermato prima del ripristino, esegui solo il secondo blocco.

<!-- pw19-check: arresto -->

```sh
python3 scripts/postgres_locale.py stop --root "$PW19_RESTORE" --pg-bin "$PW19_PGBIN"
```

<!-- pw19-check: arresto -->

```sh
python3 scripts/postgres_locale.py stop --root "$PW19_LAB" --pg-bin "$PW19_PGBIN"
```

Per ciascun server attendi `server stopped`. **Il percorso manuale è concluso.** Le cartelle restano disponibili finché il sistema conserva i file temporanei.

## 14. Manutenzione

### Ripetere la prova

Dopo l’arresto, torna alla [sezione 5](#5-preparazione-del-laboratorio) per creare una nuova cartella. Se hai cambiato finestra del Terminale, riapri la cartella del progetto e imposta nuovamente `PW19_PGBIN` come indicato nella sezione 4.

### Aggiornare una versione precedente

Le nuove installazioni contengono già le estrazioni e il catalogo con tre CPV. Gli script di aggiornamento sono destinati a installazioni precedenti e vengono provati su copie temporanee. `sql/upgrade_export.sql` aggiunge le funzioni di esportazione, impatto e profilo fornitori al solo nucleo iniziale. Se sono già presenti le migrazioni da 001 a 005 e manca solo il profilo, esegui una sola volta [upgrade_profilo.sql](sql/upgrade_profilo.sql) con `psql -f sql/upgrade_profilo.sql` come amministratore connesso al database interessato. `sql/upgrade_catalogo_trasporto.sql` aggiunge una sola volta il codice del trasporto. I file in `tests/fixtures/` ricreano le condizioni iniziali delle due prove.

### Scritture e revisioni

Parametri: azienda, revisione attesa, motivo non vuoto, oggetto dei cambiamenti; opzionali `esami` (array) e `contesto_generale` (boolean, default false). Su record esistente sono patch dei soli campi mutabili; su creazione servono tutti i campi obbligatori dell'identità e della versione. Nessun campo sconosciuto o `numero_revisione/contesto_modificato_in` fornito dal client è accettato. Per ritirare usare una nuova versione `stato_record=ritirato` e includere i ritiri collegati nella stessa chiamata. Modificare estremo o ruolo richiede nuova identità. Due input della stessa identità sono respinti: fornire un'unica immagine finale.

Non concatenare due revisioni della stessa azienda in una transazione, neanche attraverso SAVEPOINT. Usare READ COMMITTED; la funzione mantiene il lock fino al commit/rollback e rifiuta il rientro se il chiamante lo detiene già. Lo spazio advisory `(191900,azienda)` è riservato alla funzione: non acquisirlo manualmente. Preferire una sola azienda per transazione; operazioni su più aziende devono acquisirle in ordine concordato per evitare deadlock. `40001/PW_CONFLICT` indica snapshot atteso obsoleto; `40001/PW09` indica dossier non più applicabile: rileggere e riconciliare. Un'eccezione annulla l'intera chiamata, comprese identità e invalidazioni. `autore_tecnico` è `session_user`, non un campo liberamente scritto dal client e non il validatore di business.

L'array `esami` contiene `id_fornitore`, `revisione_esaminata`, `forniture` (ID ordinabili, senza duplicati), `criterio_ict`, `criterio_impatto`, entrambe le motivazioni, `data_esame`, `riferimento_evidenza`. Esempi completi e hash risolvibili nel seed generato. Conservare il dossier esterno prima dell'applicazione; il server conserva il riferimento e la prova automatica confronta le impronte con i file disponibili. `contesto_generale=true` registra variazioni generali non rilevate autonomamente dal DB e richiede un motivo.

### Sorgenti e rigenerazione facoltativa

[install.sql](sql/install.sql) stabilisce l’ordine di creazione di [tabelle e viste](sql/migrations/001_schema.sql), [funzioni di scrittura](sql/migrations/002_api.sql), [diagnostica](sql/migrations/003_diagnostica.sql), [estrazioni](sql/migrations/004_estrazioni.sql), [analisi di impatto](sql/migrations/005_impatto.sql) e [profilo fornitori](sql/migrations/006_profilo_fornitori.sql). Lo script [esporta.py](scripts/esporta.py) produce i CSV. [verifica_pacchetto.py](scripts/verifica_pacchetto.py) ne controlla struttura e impronte.

I file SQL sono già pronti. Per rigenerarli, lavorare in una copia perché i comandi seguenti riscrivono i file generati. Il primo legge la [specifica dello schema](docs/schema-relazionale/schema.json), il secondo produce anche il tracciato CSV e gli ultimi due ricreano i dati e i dossier simulati.

```sh
python3 scripts/genera_sql.py
python3 scripts/genera_estrazioni.py
python3 scripts/genera_demo.py
python3 scripts/genera_completamento.py
```

## 15. Limiti

Il registro ricostruisce quanto era registrato a ciascuna revisione. Non gestisce validità retroattive o future. Il confronto con BETA verifica la selezione dei dati per azienda, senza dimostrare la segregazione degli accessi. L’analisi di impatto individua collegamenti e non stima tempi di fermo o probabilità.

I dati sono simulati. I controlli riguardano il prototipo e non certificano la conformità alla NIS2. L’importazione dei CSV nel portale ACN non è stata verificata.
