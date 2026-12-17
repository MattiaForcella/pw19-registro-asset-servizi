#!/usr/bin/env python3
"""Esegue i blocchi della guida in due cluster nuovi e controlla gli esiti reali."""
import argparse
import csv
import hashlib
import json
import os
import platform
import re
import shlex
import subprocess
import sys
import tempfile
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT=Path(__file__).resolve().parents[1]
GUIDE=ROOT/'README.md'
sys.path.insert(0,str(ROOT/'scripts'))
from esporta import verify_package


def sql(query,restore=False,user='pw19_demo_reader',check=True):
    root=Path(os.environ['PW19_LAB'])
    host=root/'ripristino/socket' if restore else root/'socket'
    db='pw19_ripristinato' if restore else os.environ['PW19_DB']
    cmd=[str(Path(os.environ['PW19_PGBIN'])/'psql'),'-X','-qAt','-v','ON_ERROR_STOP=1',
         '-h',str(host),'-p',os.environ['PW19_PORT'],'-d',db]
    if user:cmd+=['-U',user]
    p=subprocess.run(cmd,input=query,text=True,capture_output=True,timeout=30)
    if check and p.returncode:raise AssertionError(p.stderr)
    return p


def value(q,**kwargs):return sql(q,**kwargs).stdout.strip()


def snapshots(restore=False):
    return json.loads(value("SELECT jsonb_agg(jsonb_build_object('azienda',id_azienda,'r',numero_revisione,'fotografia',pw19.fotografia(id_azienda,numero_revisione)) ORDER BY id_azienda,numero_revisione) FROM pw19.revisione",restore=restore))


# Dopo ogni blocco della guida verifica un risultato osservabile. Non basta
# che i comandi terminino: si confrontano dati, permessi, file e fotografie.
def phase(name):
    root=Path(os.environ['PW19_LAB']); detail='Comandi della guida eseguiti senza errori'
    if name=='ambiente':
        # Il DB demo non esiste ancora.
        cmd=[str(Path(os.environ['PW19_PGBIN'])/'psql'),'-X','-qAt','-h',str(root/'socket'),'-p',os.environ['PW19_PORT'],'-d','postgres','-c','SHOW server_version']
        version=subprocess.check_output(cmd,text=True).strip();assert version=='18.7',version
        detail='Cluster nuovo PostgreSQL '+version
    elif name=='installazione':
        assert value("SELECT count(*) FROM pg_tables WHERE schemaname='pw19'",user=None)=='33'
        assert value("SELECT count(*) FROM pg_roles WHERE rolname IN ('pw19_owner','pw19_reader','pw19_writer') AND NOT rolcanlogin AND NOT rolsuper",user=None)=='3'
        detail='33 tabelle; 3 gruppi NOLOGIN; LOGIN reader/writer creati'
    elif name=='base':
        assert value('SELECT count(*) FROM pw19.revisione')=='4'
        assert value('SELECT count(*) FROM pw19.diagnostica(1,2)')=='3'
        assert value('SELECT pw19.verifica_completezza(2,2)')=='t'
        (root/'fotografie-base.json').write_text(json.dumps(snapshots()))
        detail='ALFA/BETA r2, 3 lacune ALFA, BETA completa'
    elif name=='completa':
        base=json.loads((root/'fotografie-base.json').read_text())
        assert [x for x in snapshots() if x['r']<=2]==base
        assert value('SELECT max(numero_revisione) FROM pw19.revisione WHERE id_azienda=1')=='4'
        assert value("SELECT count(*) FROM pw19.diagnostica(1,3) WHERE regola='V09_ESAME'")=='2'
        assert value('SELECT count(*) FROM pw19.diagnostica(1,4)')=='0'
        assert value('SELECT pw19.verifica_completezza(1,4)')=='t'
        assert value('SELECT count(*) FROM pw19.x05_cpv_forniture(1,4)')=='3'
        refs=json.loads(value("SELECT jsonb_agg(ref) FROM (SELECT riferimento_evidenza ref FROM pw19.asset_versione UNION SELECT riferimento_evidenza FROM pw19.servizio_versione UNION SELECT riferimento_evidenza FROM pw19.fornitore_versione) q WHERE ref IS NOT NULL"))
        known={'sha256:'+hashlib.sha256(p.read_bytes()).hexdigest() for p in (ROOT/'sql/seed/demo/dossier').glob('*.json')}
        assert set(refs)<=known
        before=snapshots();p=sql((ROOT/'sql/seed/demo/002_alfa_completa.sql').read_text(),user='pw19_demo_writer',check=False)
        assert p.returncode and 'PW_CONFLICT' in p.stderr,p.stderr
        assert snapshots()==before
        detail='r2 intatta; r3 due riesami; r4 completa, 3 CPV; dossier risolti; replay respinto senza modifiche'
    elif name=='lettura':
        assert value('SELECT count(*) FROM pw19.impatto_fornitore(1,4,1)')=='7'
        assert value("SELECT esito_ci FROM pw19.x12_asset(1,4) WHERE id_asset=5")=='non_critico'
        assert value("SELECT esito_ci FROM pw19.x12_asset(1,2) WHERE id_asset=5")=='ignoto'
        for company,expected in [(1,'S-QUAL,S-TRAC'),(2,'')]:
            assert value(f"SELECT count(*) FROM pw19.x12_asset({company},2) WHERE id_azienda={company} AND codice='A-LOTTI'")=='1'
            assert value(f"SELECT count(*) FROM pw19.x02_servizi({company},2) WHERE id_azienda={company} AND codice='S-TRAC'")=='1'
            services=value(f'''SELECT string_agg(s.codice, ',' ORDER BY s.codice COLLATE "C")
                FROM pw19.x07_supporti({company},2) u
                JOIN pw19.x02_servizi({company},2) s USING (id_azienda,revisione,id_servizio)
                JOIN pw19.x12_asset({company},2) a USING (id_azienda,revisione,id_asset)
                WHERE a.codice='A-LOTTI' ''')
            assert services==expected,(company,services)
        detail='Lotti usati da tracciabilità e controllo qualità in ALFA, nessun servizio collegato in BETA. 7 oggetti impattati; marketing ignoto a r2 e non critico a r4'
    elif name=='scrittura':
        assert value('SELECT email_professionale FROM pw19.persona_a(1,4) WHERE id_persona=2')=='luca@example.test'
        assert value('SELECT email_professionale FROM pw19.persona_a(1,5) WHERE id_persona=2')=='luca.nuovo@example.test'
        assert value('SELECT pw19.verifica_completezza(1,5)')=='t'
        assert not value("SELECT has_table_privilege(current_user,'pw19.asset_versione','INSERT')")=='t'
        detail='r5 con email nuova; r4 conserva email vecchia; reader senza DML'
    elif name=='export':
        for folder in ['alfa-r2','alfa-r4','beta-r2']:
            manifest,rows=verify_package(root/'exports'/folder)
            assert len(manifest['file'])==16
        m,rows=verify_package(root/'exports/alfa-r4')
        assert m['esito']=='controllata' and len(rows['x05_cpv_forniture.csv'])==3 and rows['x11_anomalie.csv']==[]
        for example in ['x03_fornitori.csv','x04_forniture.csv','x05_cpv_forniture.csv']:
            assert (ROOT/'esempi'/example).read_bytes()==(root/'exports/alfa-r4'/example).read_bytes(),example
        reference=ROOT/'esempi/alfa-r4'
        example_manifest,_=verify_package(reference)
        assert example_manifest['file']==m['file']
        for entry in m['file']:
            file=entry['file']
            assert (reference/file).read_bytes()==(root/'exports/alfa-r4'/file).read_bytes(),file
        with (root/'fornitori.csv').open(encoding='utf-8',newline='') as stream:
            profile=list(csv.DictReader(stream))
        assert [(r['id_fornitore'],r['codice_completo'],r['criterio_ict'],r['criterio_impatto'])
                for r in profile]==[('1','72300000-8','si','no'),('1','72400000-4','si','no'),('2','60100000-9','no','si')]
        assert all(r['id_azienda']=='1' and r['revisione']=='4' and r['paese']=='IT'
                   and r['identificativo_fiscale']=='SIMULATO-FORNITORE-'+r['id_fornitore'] for r in profile)
        assert value('SELECT count(*) FROM pw19.profilo_acn_fornitori(2,2)')=='0'
        blocked=sql('SELECT * FROM pw19.profilo_acn_fornitori(1,2)',check=False)
        assert blocked.returncode and 'PW13' in blocked.stderr
        assert value('SELECT count(DISTINCT scenario_impatto) FROM pw19.asset_a(1,4)')=='5'
        detail='16 CSV ALFA r4 e tre esempi identici. Profilo fornitori con tre CPV, vuoto per BETA r2 e bloccato per ALFA r2.'
    elif name=='blocco':
        m,rows=verify_package(root/'exports/alfa-r2-bloccata')
        assert m['esito']=='bloccato' and len(m['file'])==1 and len(rows['x11_anomalie.csv'])==3
        detail='Richiesta controllata r2: exit 2, soltanto X11 e manifest'
    elif name=='verifiche':
        for report,n in [('nucleo',87),('export',29),('piani',3)]:
            r=json.loads((root/f'reports/{report}.json').read_text());assert r['totale']==r['superati']==n
        detail='87/87 database, 29/29 esportazioni e 3/3 aggiornamento e piani'
    elif name=='backup':
        assert (root/'backup/pw19_demo.dump').stat().st_size>0
        assert 'asset_versione' in (root/'backup/contenuto.txt').read_text()
        (root/'fotografie-backup.json').write_text(json.dumps(snapshots()))
        detail='Dump custom non vuoto, indice leggibile e fotografie salvate per confronto'
    elif name=='ripristino':
        original=json.loads((root/'fotografie-backup.json').read_text())
        assert snapshots(restore=True)==original==snapshots()
        assert len(original)==7  # ALFA r1..5, BETA r1..2
        for table in ['macroarea','codice_cpv','revisione']:
            q=f'SELECT jsonb_agg(to_jsonb(t) ORDER BY to_jsonb(t)::text) FROM pw19.{table} t'
            assert value(q)==value(q,restore=True)
        assert value("SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='pw19' AND pg_get_userbyid(p.proowner)<>'pw19_owner'",restore=True,user=None)=='0'
        assert value("SELECT has_function_privilege(current_user,'pw19.scrivi_revisione(integer,integer,text,jsonb,jsonb,boolean)','EXECUTE')",restore=True)=='f'
        denied=sql("UPDATE pw19.asset_versione SET nome='vietato'",restore=True,user='pw19_demo_writer',check=False)
        assert denied.returncode and 'permission denied' in denied.stderr
        assert value("SELECT pw19.scrivi_revisione(1,5,'Verifica dopo ripristino','{\"persona\":[{\"id_persona\":2,\"email_professionale\":\"ripristino@example.test\"}]}'::jsonb)",restore=True,user='pw19_demo_writer')=='6'
        assert [x for x in snapshots(True) if x['r']<=5]==original
        assert snapshots()==original
        # Un secondo restore nello schema popolato deve fallire atomicamente.
        before=snapshots(True)
        cmd=[str(Path(os.environ['PW19_PGBIN'])/'pg_restore'),'-h',str(root/'ripristino/socket'),'-p',os.environ['PW19_PORT'],'-d','pw19_ripristinato','--exit-on-error','--single-transaction',str(root/'backup/pw19_demo.dump')]
        replay=subprocess.run(cmd,text=True,capture_output=True,timeout=30)
        assert replay.returncode and snapshots(True)==before
        detail='7 fotografie e cataloghi/revisioni uguali; 16 CSV identici; owner/permessi conservati; API operativa; nuovo restore respinto atomicamente'
    elif name=='arresto':
        for d in [root,root/'ripristino']:
            assert not (d/'data/postmaster.pid').exists()
        detail='Entrambi i server arrestati'
    else:raise AssertionError('Fase sconosciuta '+name)
    with Path(os.environ['PW19_CHECK_LOG']).open('a') as f:
        f.write(json.dumps({'test':name,'esito':'superato','effettivo':detail},ensure_ascii=False)+'\n')
    print('PASS guida:',name,flush=True)


def read_blocks(markdown):
    phases = [
        ('ambiente', 3), ('installazione', 4), ('base', 1), ('completa', 1),
        ('lettura', 8), ('scrittura', 2), ('export', 4), ('blocco', 1),
        ('verifiche', 3), ('backup', 1), ('ripristino', 3), ('arresto', 2),
    ]
    pattern = r'^<!-- pw19-check: ([a-z]+) -->\n\n```sh\n(.*?)\n```$'
    commands = re.findall(pattern, markdown, re.M | re.S)
    expected = [name for name, count in phases for _ in range(count)]
    if [name for name, _ in commands] != expected:
        raise ValueError('Comandi del README mancanti o riordinati: controllare i marcatori pw19-check')
    return [(name, '\n'.join(code for phase, code in commands if phase == name))
            for name, _ in phases]


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--pg-bin');parser.add_argument('--report',default='.tmp/test_riproduzione.json')
    parser.add_argument('--fase');args=parser.parse_args()
    if args.fase:phase(args.fase);return 0
    if not args.pg_bin:parser.error('--pg-bin richiesto')
    pg_bin=Path(args.pg_bin).resolve();lab=Path(tempfile.mkdtemp(prefix='pw19-guida-',dir='/tmp')).resolve()
    env=dict(os.environ,PW19_LAB=str(lab),PW19_PGBIN=str(pg_bin),PW19_CHECK_LOG=str(lab/'checks.jsonl'))
    # I marcatori HTML lasciano copiabili i comandi anche in zsh interattiva.
    # Ogni fase può contenere più blocchi, da eseguire prima del controllo.
    blocks = read_blocks(GUIDE.read_text())
    expected = [name for name, _ in blocks]
    script='set -eu\n'+''.join(c+'\n'+shlex.quote(sys.executable)+' '+shlex.quote(str(Path(__file__).resolve()))+' --fase '+n+'\n' for n,c in blocks)
    ok=False
    try:
        with (lab/'esecuzione.log').open('w') as log:
            p=subprocess.run(['sh','-c',script],cwd=ROOT,env=env,stdout=log,stderr=subprocess.STDOUT,timeout=600)
        ok=p.returncode==0
    finally:
        stopped=True
        for root in [lab/'ripristino',lab]:
            if (root/'data/postmaster.pid').exists():
                p=subprocess.run([str(pg_bin/'pg_ctl'),'-D',str(root/'data'),'-m','fast','stop'],capture_output=True,text=True,timeout=30)
                stopped=stopped and p.returncode==0
        checks=[json.loads(line) for line in (lab/'checks.jsonl').read_text().splitlines()] if (lab/'checks.jsonl').exists() else []
        report={'data_registrazione':datetime.now(ZoneInfo('Europe/Rome')).date().isoformat(),
                'natura':'Esecuzione dei comandi della guida su due cluster nuovi; verifiche tecniche, non conformita normativa',
                'ambiente':{'os':platform.platform(),'postgres':subprocess.check_output([str(pg_bin/'postgres'),'--version'],text=True).strip()},
                'totale':len(expected),'superati':len(checks),'esito':'superato' if ok and stopped else 'fallito','test':checks,
                'cluster_arrestati':stopped,'cronologia_git_presente':(ROOT/'.git').exists(),
                'sha256':{str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for p in [GUIDE,ROOT/'docs/estrazioni/tracciato.json',ROOT/'docs/schema-relazionale/schema.json',*sorted((ROOT/'esempi').rglob('*.*'))]+[p for folder in ['sql','scripts','tests'] for p in (ROOT/folder).rglob('*') if p.is_file() and p.suffix in ('.sql','.py','.json') and '__pycache__' not in p.parts]}}
        dest=ROOT/args.report;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
        # Copie indipendenti: non sovrascrivere i rapporti storici delle fasi precedenti.
        for name in ['nucleo','export','piani']:
            source=lab/f'reports/{name}.json'
            if source.exists():(dest.parent/f'regressione-{name}.json').write_bytes(source.read_bytes())
        print(f"Guida: {len(checks)}/{len(expected)}; {report['esito']}; report {dest}")
        print('Log e ambiente temporaneo (esclusi da Git):',lab)
        if not ok:
            print((lab/'esecuzione.log').read_text()[-6000:])
    return 0 if ok and stopped else 1


if __name__=='__main__':sys.exit(main())
