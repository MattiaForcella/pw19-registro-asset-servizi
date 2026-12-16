#!/usr/bin/env python3
"""Esporta PW19-R1 da una sola fotografia; libreria standard e client psql."""
import argparse
import hashlib
import json
import os
import subprocess
import sys
from datetime import datetime,timezone
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
CONTRACT=ROOT/'docs/estrazioni/tracciato.json'

def sha(data):return hashlib.sha256(data).hexdigest()
def canonical(value):return (json.dumps(value,ensure_ascii=False,sort_keys=True,separators=(',',':'))+'\n').encode('utf-8')

def scalar(value):
    if value is None:return None
    if isinstance(value,bool):return 'true' if value else 'false'
    if isinstance(value,(str,int)):return str(value)
    raise ValueError('Tipo non ammesso nel tracciato: '+type(value).__name__)

# Tutti i valori presenti sono quotati. NULL resta un campo non quotato:
# così non viene confuso con la stringa vuota "".
def encode_csv(rows):
    def field(v):
        x=scalar(v)
        return '' if x is None else '"'+x.replace('"','""')+'"'
    return ''.join(','.join(field(v) for v in row)+'\n' for row in rows).encode('utf-8')

def decode_csv(raw):
    """Parser del contratto stretto: NULL non quotato distinto da stringa vuota."""
    s=raw.decode('utf-8');rows=[];row=[];i=0
    if s.startswith('\ufeff'):raise ValueError('BOM non ammesso')
    while i<len(s):
        if s[i]=='"':
            i+=1;out=[]
            while True:
                if i>=len(s):raise ValueError('Campo quotato non terminato')
                c=s[i];i+=1
                if c=='"':
                    if i<len(s) and s[i]=='"':out.append('"');i+=1
                    else:break
                else:out.append(c)
            value=''.join(out)
        else:value=None
        row.append(value)
        if i>=len(s):raise ValueError('Terminatore LF mancante')
        c=s[i];i+=1
        if c=='\n':rows.append(row);row=[]
        elif c!=',':raise ValueError('Separatore o quoting non conforme')
    if row:raise ValueError('Record incompleto')
    return rows

# Registra commit e impronte dei sorgenti locali. Non cambia la cronologia Git
# e non dimostra, da solo, che il database sia stato installato con gli stessi file.
def code_provenance():
    names=['scripts/esporta.py','scripts/genera_estrazioni.py','scripts/genera_sql.py','scripts/genera_demo.py','scripts/genera_completamento.py','docs/estrazioni/tracciato.json','docs/schema-relazionale/schema.json']
    names+=sorted(str(p.relative_to(ROOT)) for p in (ROOT/'sql').rglob('*') if p.is_file())
    files={n:sha((ROOT/n).read_bytes()) for n in names}
    try:
        commit=subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT,text=True,stderr=subprocess.DEVNULL).strip()
        dirty=subprocess.check_output(['git','status','--porcelain','--',*names],cwd=ROOT,text=True,stderr=subprocess.DEVNULL).strip()
    except (OSError,subprocess.CalledProcessError):commit=None;dirty='Git non disponibile'
    return dict(commit=commit,stato='working_tree' if dirty else 'commit',sha256=files)

# Una transazione di sola lettura raccoglie dati, fotografia e definizioni SQL.
# REPEATABLE READ mantiene una vista coerente mentre altre sessioni scrivono.
# I nomi di funzioni/colonne vengono dal tracciato locale; gli ID devono essere interi positivi.
def snapshot_sql(company,revision,contract):
    if type(company) is not int or company<=0 or type(revision) is not int or revision<=0:raise ValueError('Azienda e revisione devono essere interi positivi')
    parts=[]
    for p in contract['proiezioni']:
        types={c['nome']:c['tipo'] for c in p['colonne']}
        order=', '.join('z.'+k+(' COLLATE "C"' if types[k]=='text' else '') for k in p['chiave'])
        parts += ["'"+p['file']+"'",f"(SELECT coalesce(jsonb_agg(to_jsonb(z) ORDER BY {order}),'[]'::jsonb) FROM pw19.{p['funzione']}({company},{revision}) z)"]
    return f'''BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL timezone='UTC'; SET LOCAL datestyle='ISO, YMD';
SELECT jsonb_build_object(
 'azienda',(SELECT to_jsonb(x) FROM pw19.azienda_a({company},{revision}) x),
 'fotografia',pw19.fotografia({company},{revision}),
 'funzioni',(SELECT jsonb_agg(pg_get_functiondef(p.oid) ORDER BY p.proname COLLATE "C",pg_get_function_identity_arguments(p.oid) COLLATE "C") FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='pw19'),
 'dati',jsonb_build_object({', '.join(parts)}));
COMMIT;
'''

def collect(args,contract):
    env=dict(os.environ,PGCLIENTENCODING='UTF8',PGCONNECT_TIMEOUT='5')
    cmd=[str(Path(args.pg_bin)/'psql'),'-X','-qAt','-v','ON_ERROR_STOP=1','-h',args.host,'-p',str(args.port),'-d',args.database]
    if args.user:cmd+=['-U',args.user]
    p=subprocess.run(cmd,input=snapshot_sql(args.azienda,args.revisione,contract),text=True,encoding='utf-8',capture_output=True,env=env,timeout=120)
    if p.returncode:raise RuntimeError('Lettura PostgreSQL fallita: '+p.stderr.strip())
    return json.loads(p.stdout)

# In modalità controllata una lacuna bloccante produce soltanto anomalie e manifest.
# In modalità diagnostica vengono conservati tutti i CSV, anche quelli incompleti.
def publish(payload,args,contract):
    anomalies=payload['dati']['x11_anomalie.csv']
    blocked=args.modalita=='controllata' and any(x['gravita']=='bloccante' for x in anomalies)
    selected=[p for p in contract['proiezioni'] if not blocked or p['file']=='x11_anomalie.csv']
    blobs={};entries=[]
    for p in selected:
        columns=[c['nome'] for c in p['colonne']];rows=payload['dati'][p['file']]
        if any(set(row)!=set(columns) for row in rows):raise ValueError('Colonne DB diverse dal tracciato: '+p['file'])
        raw=encode_csv([columns]+[[row[n] for n in columns] for row in rows]);blobs[p['file']]=raw
        entries.append(dict(file=p['file'],righe=len(rows),sha256=sha(raw)))
    manifest=dict(tracciato=contract['versione'],azienda=args.azienda,codice_azienda=payload['azienda']['codice'],revisione=args.revisione,
                  modalita_richiesta=args.modalita,esito='bloccato' if blocked else args.modalita,
                  prodotto_il=datetime.now(timezone.utc).isoformat(timespec='microseconds').replace('+00:00','Z'),
                  provenienza_codice=code_provenance(),fotografia_sha256=sha(canonical(payload['fotografia'])),
                  funzioni_db_sha256=sha(canonical(payload['funzioni'])),file=entries,
                  limite='Pacchetto didattico; controllo tecnico di completezza, nessuna attestazione di conformità o importabilità ACN.')
    dest=Path(args.output).resolve()
    # mkdir esclusivo: nessun percorso preesistente viene modificato. Manifest scritto per ultimo.
    dest.mkdir(parents=False,exist_ok=False)
    written=[]
    try:
        for name,raw in [*blobs.items(),('manifest.json',(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n').encode('utf-8'))]:
            path=dest/name
            with path.open('xb') as f:f.write(raw)
            written.append(path)
        verify_package(dest,contract)
    except BaseException:
        for p in reversed(written):p.unlink()
        try:dest.rmdir()
        except OSError:pass # Non eliminare file eventualmente creati da terzi.
        raise
    return manifest

# Verifica il pacchetto senza collegarsi al DB: impronte, struttura, conteggi
# e coerenza di azienda/revisione. Non autentica un autore e non rilegge i dati sorgente.
def verify_package(dest,contract=None):
    contract=contract or json.loads(CONTRACT.read_text());dest=Path(dest)
    manifest=json.loads((dest/'manifest.json').read_text())
    if manifest['tracciato']!=contract['versione']:raise ValueError('Versione tracciato diversa')
    if manifest['modalita_richiesta'] not in ('diagnostica','controllata') or manifest['esito'] not in ('diagnostica','controllata','bloccato'):raise ValueError('Modalità/esito non ammessi')
    if (manifest['modalita_richiesta']=='diagnostica') != (manifest['esito']=='diagnostica'):raise ValueError('Modalità ed esito incoerenti')
    expected={p['file']:p for p in contract['proiezioni'] if manifest['esito']!='bloccato' or p['file']=='x11_anomalie.csv'}
    if len(manifest['file'])!=len(expected) or {e['file'] for e in manifest['file']}!=set(expected):raise ValueError('Elenco file non conforme')
    if {p.name for p in dest.iterdir()}!=set(expected)|{'manifest.json'}:raise ValueError('File estranei o mancanti nel pacchetto')
    parsed={}
    for e in manifest['file']:
        p=expected[e['file']];raw=(dest/e['file']).read_bytes()
        if sha(raw)!=e['sha256']:raise ValueError('SHA-256 diverso: '+e['file'])
        rows=decode_csv(raw);header=[c['nome'] for c in p['colonne']]
        if not rows or rows[0]!=header or len(rows)-1!=e['righe']:raise ValueError('Intestazione/conteggio diversi: '+e['file'])
        if any(len(row)!=len(header) for row in rows[1:]):raise ValueError('Larghezza record diversa')
        parsed[e['file']]=[dict(zip(header,row)) for row in rows[1:]]
        for row in parsed[e['file']]:
            if row['id_azienda']!=str(manifest['azienda']) or row['revisione']!=str(manifest['revisione']):raise ValueError('Fotografie mescolate')
    blocking=any(row['gravita']=='bloccante' for row in parsed['x11_anomalie.csv'])
    if manifest['esito']=='controllata' and blocking or manifest['esito']=='bloccato' and not blocking:raise ValueError('Esito incoerente con la diagnostica')
    return manifest,parsed

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--pg-bin',default='/tmp/pw19-export-db/install/bin');p.add_argument('--host',default='/tmp/pw19-export-db/socket');p.add_argument('--port',type=int,default=55439)
    p.add_argument('--database',required=True);p.add_argument('--user')
    p.add_argument('--azienda',type=int,required=True);p.add_argument('--revisione',type=int,required=True)
    p.add_argument('--modalita',choices=['diagnostica','controllata'],default='diagnostica');p.add_argument('--output',required=True)
    args=p.parse_args();contract=json.loads(CONTRACT.read_text());payload=collect(args,contract);m=publish(payload,args,contract)
    print(json.dumps(dict(output=str(Path(args.output).resolve()),esito=m['esito'],file=len(m['file'])),ensure_ascii=False))
    return 2 if m['esito']=='bloccato' else 0

if __name__=='__main__':
    try:sys.exit(main())
    except (ValueError,RuntimeError,OSError,subprocess.TimeoutExpired) as e:print(str(e),file=sys.stderr);sys.exit(1)
