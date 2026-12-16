# Installazione, uso e manutenzione

Percorso completo del laboratorio: database vuoto → campione → storico/query/CSV → backup → ripristino in un secondo cluster vuoto. Eseguire i blocchi nell'ordine, dalla **radice del repository**, nella stessa shell. I commenti `pw19-check` consentono alla prova automatica di eseguire gli stessi blocchi, senza mantenere una seconda ricetta. Per eseguire il percorso in automatico, seguire il [README](../../README.md).

## Prerequisiti e ambiente

- PostgreSQL **18.7**, server e client della stessa versione: `postgres`, `initdb`, `pg_ctl`, `psql`, `createdb`, `pg_dump`, `pg_restore`.
- Python **3.9 o successivo** con `zoneinfo`, sola libreria standard; shell POSIX. Git identifica il commit nei manifest; le prove di aggiornamento usano i file in `tests/fixtures/`. Senza Git il manifest conserva gli hash ma non un commit.
- Procedura verificata su macOS arm64; altri sistemi richiedono un collaudo distinto. La build locale richiede compilatore C, Make, curl, tar e gli strumenti di sviluppo di macOS. Una distribuzione PostgreSQL già installata evita la compilazione.
- Usare un utente ordinario del sistema, non root. Nessun servizio PostgreSQL preesistente è necessario per questa ricetta.

Se i binari non sono disponibili, costruirli una volta (download sorgente ufficiale con SHA-256 verificato, log in `/tmp/pw19-build/build.log`):

```sh
python3 scripts/postgres_locale.py build --root /tmp/pw19-build
```

Se si riusa una distribuzione 18.7, prima impostare `export PW19_PGBIN="/percorso/assoluto/bin"`.

Per partire da zero serve una cartella di laboratorio nuova. Se `/tmp/pw19-locale` contiene già una prova, oppure `PW19_LAB` punta a un laboratorio già usato, eseguire questo comando **prima del blocco con `init`**.

```sh
PW19_LAB="$(mktemp -d /tmp/pw19-lab.XXXXXX)" && export PW19_LAB
```

`mktemp` crea una cartella vuota con un nome univoco. Se il comando riesce, proseguire nella stessa finestra del Terminale. Il blocco seguente usa la cartella appena creata e conserva il laboratorio precedente. Se si parte da una finestra nuova e `/tmp/pw19-locale` è libero, si può eseguire direttamente il blocco seguente. Usare soltanto dati dimostrativi.

```sh
# pw19-check: ambiente
export PW19_LAB="${PW19_LAB:-/tmp/pw19-locale}"
export PW19_PGBIN="${PW19_PGBIN:-/tmp/pw19-build/install/bin}"
export PW19_DB=pw19_demo
export PW19_PORT=55439
python3 scripts/postgres_locale.py init --root "$PW19_LAB" --pg-bin "$PW19_PGBIN"
python3 scripts/postgres_locale.py start --root "$PW19_LAB" --pg-bin "$PW19_PGBIN" --port "$PW19_PORT"
python3 scripts/postgres_locale.py status --root "$PW19_LAB" --pg-bin "$PW19_PGBIN"
```

Il cluster usa UTF-8/locale C, socket privato 0700, autenticazione trust locale e **nessun listener TCP**. È un laboratorio del solo utente locale, non una configurazione di produzione. `init` rifiuta dati già esistenti; `start` non crea servizi permanenti. L'utente OS che esegue `initdb` è l'amministratore del cluster. `/tmp` è transitorio; non è una destinazione di conservazione dei dati.

## Installazione e dati dimostrativi

```sh
# pw19-check: installazione
"$PW19_PGBIN/createdb" -h "$PW19_LAB/socket" -p "$PW19_PORT" "$PW19_DB"
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 -h "$PW19_LAB/socket" -p "$PW19_PORT" -d "$PW19_DB" -f sql/install.sql
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 -h "$PW19_LAB/socket" -p "$PW19_PORT" -d "$PW19_DB" <<'SQL'
CREATE ROLE pw19_demo_reader LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE ROLE pw19_demo_writer LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
GRANT pw19_reader TO pw19_demo_reader;
GRANT pw19_writer TO pw19_demo_writer;
SQL
```

`install.sql` esegue in una transazione `ruoli.sql`, schema, migrazioni 001–005, cataloghi e grant. Non eseguire a mano i frammenti in un ordine diverso. Crea 33 tabelle; i tre ruoli di gruppo `pw19_owner`, `pw19_reader`, `pw19_writer` sono NOLOGIN. I due LOGIN dimostrativi usano il socket privato del laboratorio e non hanno password. Per un server condiviso occorre una configurazione di autenticazione distinta; non copiare credenziali nel repository. Non assegnare `pw19_owner` ai LOGIN applicativi.

```sh
# pw19-check: base
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_writer -d "$PW19_DB" -f sql/seed/demo/001_alfa_beta.sql
```

Nel Terminale compare `SET`, seguito da quattro risultati nella colonna `scrivi_revisione`, nell’ordine **`1, 2, 1, 2`**. I primi due riguardano ALFA, gli altri BETA. Per ciascuna azienda, la revisione 1 registra il censimento e la revisione 2 registra gli esami dei fornitori. Il messaggio finale `RESET` indica che la sessione è tornata al ruolo iniziale.

Dopo il caricamento entrambe le aziende sono alla revisione **2**. ALFA ha 5 asset, 3 servizi, 2 fornitori e 2 forniture; diagnostica con tre lacune: valutazione di criticità (CI) della risorsa marketing (A-MKT) e classificazione di due forniture secondo il vocabolario comune per gli appalti (CPV). BETA è un campione minimo completo, senza forniture. ID fiscali ed email sono simulati. [Cataloghi, dossier e significato dei dati](cataloghi.md).

Per proseguire con le interrogazioni alla revisione 4 eseguire anche il secondo caricamento.

```sh
# pw19-check: completa
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_writer -d "$PW19_DB" -f sql/seed/demo/002_alfa_completa.sql
```

Tra `SET` e `RESET`, la colonna `scrivi_revisione` restituisce **`3, 4`** per ALFA. A **r3** si completano la valutazione di criticità e i codici CPV e diventa necessario riesaminare i fornitori. A **r4** si applicano i dossier basati su r3 e il controllo di completezza è superato. La fotografia diagnostica r2 resta consultabile. BETA rimane a r2. Gli script di seed non sono idempotenti: la revisione attesa impedisce una seconda applicazione. Ogni chiamata costituisce una transazione; un errore successivo non annulla le chiamate già impegnate. Non rilanciare alla cieca un seed interrotto: controllare le revisioni e, per riprodurre questo esempio, usare un database nuovo.

## Query, storico e scrittura controllata

```sh
# pw19-check: lettura
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_reader -d "$PW19_DB" <<'SQL'
SELECT id_azienda,max(numero_revisione) FROM pw19.revisione GROUP BY id_azienda ORDER BY id_azienda;
SELECT id_asset,nome,a,data_valutazione FROM pw19.asset_a(1,2) ORDER BY id_asset;
SELECT * FROM pw19.diagnostica(1,2) ORDER BY regola,tipo,id;
SELECT pw19.verifica_completezza(1,4);
-- Stesso codice dei lotti per le due aziende. Solo ALFA ha servizi collegati.
SELECT a.id_azienda, a.codice AS asset, s.codice AS servizio
FROM (VALUES (1), (2)) AS azienda(id)
CROSS JOIN LATERAL pw19.x12_asset(azienda.id,2) a
LEFT JOIN LATERAL pw19.x07_supporti(azienda.id,2) u
  ON (u.id_azienda,u.revisione,u.id_asset)=(a.id_azienda,a.revisione,a.id_asset)
LEFT JOIN LATERAL pw19.x02_servizi(azienda.id,2) s
  ON (s.id_azienda,s.revisione,s.id_servizio)=(u.id_azienda,u.revisione,u.id_servizio)
WHERE a.codice='A-LOTTI' ORDER BY a.id_azienda,s.codice;
SELECT * FROM pw19.x05_cpv_forniture(1,4) ORDER BY id_fornitura_cpv;
SELECT * FROM pw19.impatto_fornitore(1,4,1) ORDER BY tipo_oggetto COLLATE "C",id_oggetto;
SQL
```

Per il dataset dei lotti (`A-LOTTI`) si leggono due righe per ALFA, controllo qualità (`S-QUAL`) e tracciabilità (`S-TRAC`), e una riga per BETA con servizio nullo.

Altri risultati attesi: completezza `t`, tre associazioni CPV, impatto cloud su quattro asset e tre servizi. Per ogni insieme di query fissare azienda e revisione numerica impegnata. `tipo_a(azienda,r)` restituisce l'ultima versione ≤r, poi si filtra `stato_record`; le viste `tipo_corrente` usano la massima revisione dell'azienda visibile nella query. `tipo_storia` contiene tutte le versioni. Non convertire il timestamp di revisione in un presunto istante esatto del COMMIT.

```sh
# pw19-check: scrittura
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 -h "$PW19_LAB/socket" -p "$PW19_PORT" -U pw19_demo_writer -d "$PW19_DB" <<'SQL'
SELECT pw19.scrivi_revisione(1,4,'Aggiornamento recapito simulato',
 '{"persona":[{"id_persona":2,"email_professionale":"luca.nuovo@example.test"}]}'::jsonb);
SELECT email_professionale FROM pw19.persona_a(1,4) WHERE id_persona=2;
SELECT email_professionale FROM pw19.persona_a(1,5) WHERE id_persona=2;
SQL
```

Attesi: nuova revisione **5**, email precedente `luca@example.test` a r4 e nuova a r5. Il cambiamento del recapito non invalida gli esami. Tutte le scritture passano per `scrivi_revisione`; il LOGIN non può modificare direttamente le tabelle.

## Esportazione CSV

```sh
# pw19-check: export
mkdir "$PW19_LAB/exports"
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --user pw19_demo_reader --database "$PW19_DB" --azienda 1 --revisione 2 --modalita diagnostica --output "$PW19_LAB/exports/alfa-r2"
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --user pw19_demo_reader --database "$PW19_DB" --azienda 1 --revisione 4 --modalita controllata --output "$PW19_LAB/exports/alfa-r4"
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --user pw19_demo_reader --database "$PW19_DB" --azienda 2 --revisione 2 --modalita controllata --output "$PW19_LAB/exports/beta-r2"
python3 scripts/verifica_pacchetto.py "$PW19_LAB/exports/alfa-r4"
```

Ogni pacchetto contiene 16 CSV e manifest; ALFA r4 ha X05 con tre righe e X11 vuoto. La destinazione deve essere nuova, il genitore deve esistere. I file dati della stessa fotografia sono deterministici; gli istanti di produzione del manifest cambiano. Il controllo è tecnico, non certifica conformità o importabilità ACN. [Nomi dei file, colonne e tipi dei dati](../estrazioni/tracciato.json).

Una richiesta controllata sulla fotografia incompleta r2 deve terminare con codice **2**, conservando soltanto X11 e manifest. Il blocco seguente gestisce esplicitamente l'esito atteso:

```sh
# pw19-check: blocco
PW19_EXIT=0
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --user pw19_demo_reader --database "$PW19_DB" --azienda 1 --revisione 2 --modalita controllata --output "$PW19_LAB/exports/alfa-r2-bloccata" || PW19_EXIT=$?
test "$PW19_EXIT" -eq 2
python3 scripts/verifica_pacchetto.py "$PW19_LAB/exports/alfa-r2-bloccata"
```

## Verifiche

```sh
# pw19-check: verifiche
mkdir "$PW19_LAB/reports"
python3 tests/test_database.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --report "$PW19_LAB/reports/nucleo.json"
python3 tests/test_export.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --report "$PW19_LAB/reports/export.json"
python3 tests/verifica_piani.py --pg-bin "$PW19_PGBIN" --host "$PW19_LAB/socket" --port "$PW19_PORT" --report "$PW19_LAB/reports/piani.json"
```

I tre rapporti nella cartella `reports` del laboratorio devono indicare **87/87** prove del database, **29/29** delle esportazioni e **3/3** per aggiornamento del catalogo, carico sintetico e piani di esecuzione. Le prove usano l’amministratore del laboratorio per creare e rimuovere i propri database e utenti temporanei. Conservano il database dimostrativo.

## Backup e ripristino

`pg_dump` conserva un singolo database, ma non i ruoli globali. Conservare anche il commit dei sorgenti, cataloghi, dossier e istruzioni; il dump non incorpora i dossier esterni. Qui si prova un archivio custom senza compressione, compatibile con la build minimale. Non usare `--no-owner` o `--no-acl`: proprietari, SECURITY DEFINER e privilegi fanno parte del comportamento verificato. [Documentazione PostgreSQL: pg_dump](https://www.postgresql.org/docs/18/app-pgdump.html).

```sh
# pw19-check: backup
mkdir "$PW19_LAB/backup"
"$PW19_PGBIN/pg_dump" -h "$PW19_LAB/socket" -p "$PW19_PORT" -d "$PW19_DB" --format=custom --compress=none --file="$PW19_LAB/backup/pw19_demo.dump"
"$PW19_PGBIN/pg_restore" --list "$PW19_LAB/backup/pw19_demo.dump" > "$PW19_LAB/backup/contenuto.txt"
```

Ripristino in **un secondo cluster nuovo**, mantenendo l'originale. I due socket distinti permettono la stessa porta senza TCP. Il nuovo database deve essere vuoto: **non eseguire `install.sql` prima di `pg_restore`**, perché il dump contiene lo schema. `ruoli.sql` è invece il bootstrap dei soli gruppi globali. [Ripristino in una transazione](https://www.postgresql.org/docs/18/app-pgrestore.html).

```sh
# pw19-check: ripristino
export PW19_RESTORE="$PW19_LAB/ripristino"
python3 scripts/postgres_locale.py init --root "$PW19_RESTORE" --pg-bin "$PW19_PGBIN"
python3 scripts/postgres_locale.py start --root "$PW19_RESTORE" --pg-bin "$PW19_PGBIN" --port "$PW19_PORT"
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 -h "$PW19_RESTORE/socket" -p "$PW19_PORT" -d postgres --single-transaction -f sql/ruoli.sql
"$PW19_PGBIN/createdb" -h "$PW19_RESTORE/socket" -p "$PW19_PORT" pw19_ripristinato
"$PW19_PGBIN/pg_restore" -h "$PW19_RESTORE/socket" -p "$PW19_PORT" -d pw19_ripristinato --exit-on-error --single-transaction "$PW19_LAB/backup/pw19_demo.dump"
"$PW19_PGBIN/psql" -X -v ON_ERROR_STOP=1 -h "$PW19_RESTORE/socket" -p "$PW19_PORT" -d postgres <<'SQL'
CREATE ROLE pw19_demo_reader LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE ROLE pw19_demo_writer LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
GRANT pw19_reader TO pw19_demo_reader;
GRANT pw19_writer TO pw19_demo_writer;
SQL
python3 scripts/esporta.py --pg-bin "$PW19_PGBIN" --host "$PW19_RESTORE/socket" --port "$PW19_PORT" --user pw19_demo_reader --database pw19_ripristinato --azienda 1 --revisione 4 --modalita controllata --output "$PW19_LAB/exports/alfa-r4-ripristinata"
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

Il ripristino logico non è un piano completo di disaster recovery: non sono collaudati PITR/WAL, cifratura, rotazione, copia su altro dispositivo o recupero dopo guasti hardware. Il dump locale è temporaneo e non viene inserito nel repository. Conservare un backup reale richiede una destinazione indipendente e verifiche periodiche.

## Ricreare il demo e arrestare

Per ripetere da zero scegliere un nuovo `PW19_LAB` e ripartire dall'inizio. Nessun comando di questa guida cancella il demo originale. In alternativa, **solo se si vuole deliberatamente cancellare tutti i dati e lo storico del database dimostrativo**, arrestare le altre connessioni e usare il seguente comando distruttivo; poi ripetere `createdb`, `install.sql` e i seed, saltando la creazione dei LOGIN già presenti nel cluster:

```sh
# DISTRUTTIVO: elimina il database pw19_demo del laboratorio selezionato.
"$PW19_PGBIN/dropdb" -h "$PW19_LAB/socket" -p "$PW19_PORT" pw19_demo
```

Non rimuovere i ruoli di gruppo se sono usati da altri database. Per interrompere il laboratorio senza cancellare i dati:

```sh
# pw19-check: arresto
python3 scripts/postgres_locale.py stop --root "$PW19_RESTORE" --pg-bin "$PW19_PGBIN"
python3 scripts/postgres_locale.py stop --root "$PW19_LAB" --pg-bin "$PW19_PGBIN"
```

## Aggiornamenti

Le nuove installazioni contengono già le estrazioni e il catalogo con tre CPV. Gli script di aggiornamento sono destinati a installazioni precedenti e vengono provati su copie temporanee. `sql/upgrade_export.sql` aggiunge le funzioni di esportazione e di impatto al solo nucleo iniziale. `sql/upgrade_catalogo_trasporto.sql` aggiunge una sola volta il codice del trasporto. I file in `tests/fixtures/` ricreano le condizioni iniziali delle due prove.

## Contratto dell'API di scrittura

Parametri: azienda, revisione attesa, motivo non vuoto, oggetto dei cambiamenti; opzionali `esami` (array) e `contesto_generale` (boolean, default false). Su record esistente sono patch dei soli campi mutabili; su creazione servono tutti i campi obbligatori dell'identità e della versione. Nessun campo sconosciuto o `numero_revisione/contesto_modificato_in` fornito dal client è accettato. Per ritirare usare una nuova versione `stato_record=ritirato` e includere i ritiri collegati nella stessa chiamata. Modificare estremo o ruolo richiede nuova identità. Due input della stessa identità sono respinti: fornire un'unica immagine finale.

Non concatenare due revisioni della stessa azienda in una transazione, neanche attraverso SAVEPOINT. Usare READ COMMITTED; la funzione mantiene il lock fino al commit/rollback e rifiuta il rientro se il chiamante lo detiene già. Lo spazio advisory `(191900,azienda)` è riservato alla funzione: non acquisirlo manualmente. Preferire una sola azienda per transazione; operazioni su più aziende devono acquisirle in ordine concordato per evitare deadlock. `40001/PW_CONFLICT` indica snapshot atteso obsoleto; `40001/PW09` indica dossier non più applicabile: rileggere e riconciliare. Un'eccezione annulla l'intera chiamata, comprese identità e invalidazioni. `autore_tecnico` è `session_user`, non un campo liberamente scritto dal client e non il validatore di business.

L'array `esami` contiene `id_fornitore`, `revisione_esaminata`, `forniture` (ID ordinabili, senza duplicati), `criterio_ict`, `criterio_impatto`, entrambe le motivazioni, `data_esame`, `riferimento_evidenza`. Esempi completi e hash risolvibili nel seed generato. Conservare il dossier esterno prima dell'applicazione; il server conserva il riferimento e la prova automatica confronta le impronte con i file disponibili. `contesto_generale=true` registra variazioni generali non rilevate autonomamente dal DB e richiede un motivo.
