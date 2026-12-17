#!/usr/bin/env python3
"""Prove query/CSV su PostgreSQL reale; riusa il ciclo DB isolato del nucleo."""
import argparse
import copy
import json
import os
import select
import subprocess
import sys
import tempfile
from pathlib import Path
from test_database import Suite,ROOT
from genera_demo import call,demo,DATE
from esporta import collect,publish,encode_csv,decode_csv,verify_package

class ExportSuite(Suite):
    def setup(self):
        super().setup()
        self.reader=self.client+'_reader'
        self.run(f'CREATE ROLE {self.reader} LOGIN NOSUPERUSER; GRANT pw19_reader TO {self.reader};',role='admin',db='postgres')
        self.contract=json.loads((ROOT/'docs/estrazioni/tracciato.json').read_text())
        self.temp=tempfile.TemporaryDirectory(prefix='pw19-export-test-');self.dest=Path(self.temp.name);self.counter=0
    def args_for(self,company=1,revision=2,mode='diagnostica'):
        self.counter+=1
        return argparse.Namespace(pg_bin=self.args.pg_bin,host=self.args.host,port=self.args.port,database=self.db,user=self.reader,azienda=company,revisione=revision,modalita=mode,output=str(self.dest/str(self.counter)))
    def package(self,company=1,revision=2,mode='diagnostica'):
        args=self.args_for(company,revision,mode);payload=collect(args,self.contract);m=publish(payload,args,self.contract)
        checked,rows=verify_package(args.output,self.contract);assert m==checked
        return args,m,rows
    def query_json(self,query):
        return json.loads(self.value('SELECT coalesce(jsonb_agg(to_jsonb(z)),\'[]\'::jsonb) FROM ('+query+') z'))
    # Ogni voce dichiara lo scenario e l’esito atteso; package esegue anche
    # il verificatore sul risultato scritto, oltre alle interrogazioni PostgreSQL.
    def tests(self):
        checks=[
          ('X01_X12_proiezioni','16 proiezioni, conteggi attesi e fotografia unica',self.projections),
          ('S05_ignoto','Marketing ignoto in X12, assente in X01 e presente in X11',self.unknown),
          ('X03_rilevanza','Esiti per azienda; dossier obsoleto escluso dal sottoinsieme rilevanti',self.relevance),
          ('X09_azienda','Incarico aziendale esportato con ruolo e designazione; contatto incluso',self.company_assignment),
          ('X10_identita','Contatti unici per ID, stessa email non fonde persone, orfani esclusi',self.contacts),
          ('X03_X10_storico','Email e nomi della revisione richiesta, mai correnti',self.history_exports),
          ('S02_incarichi','Cambio responsabile esportato soltanto nella nuova revisione',self.assignment),
          ('S10_ritiri','Asset/collegamenti ritirati esclusi dal nuovo pacchetto, vecchio intatto',self.retire),
          ('V13_bozze','Bozze e sospesi rimangono nell’inventario e non eludono il gate',self.drafts),
          ('S11_granularita','Due CPV e due coperture restano due righe ciascuno',self.multiplicity),
          ('X_revisione_errata','Tutte le 16 funzioni rifiutano revisioni o aziende assenti',self.invalid_revision),
          ('R07_diagnostico','ALFA produce 16 file e tre anomalie',lambda:self.mode(1,'diagnostica',16,'diagnostica')),
          ('R07_controllato_bloccato','ALFA produce soltanto X11 e manifest bloccato',lambda:self.mode(1,'controllata',1,'bloccato')),
          ('R07_controllato','BETA produce 16 file, incluso vuoti con intestazione',lambda:self.mode(2,'controllata',16,'controllata')),
          ('S13_ripetibilita','File dati identici byte per byte e SHA-256 uguali',self.repeat),
          ('S13_caratteri','Accenti, virgole, virgolette, CR/LF e prefisso formula conservati dal DB al CSV',self.characters),
          ('S13_null_vuoto','NULL e stringa vuota realmente letti dal DB rimangono distinti',self.null_empty),
          ('S13_no_sovrascrittura','Destinazione esistente rifiutata, bytes precedenti intatti',self.no_overwrite),
          ('S13_corruzione','Verificatore rifiuta CSV alterato',self.corruption),
          ('R07_manifest_coerente','Etichetta controllata falsa rifiutata quando restano anomalie bloccanti',self.manifest_consistency),
          ('S13_parser','Parser rifiuta BOM, quoting malformato, terminatore e valori non quotati',self.parser_errors),
          ('R07_cli','CLI: esito 2 per gate bloccato e 1 per parametri/revisione errati',self.cli),
          ('R07_lettore','Export con LOGIN reader; scrittura negata',self.reader_permissions),
          ('S12_export_concorrente','Revisione non impegnata invisibile; r precedente stabile durante/dopo commit',self.concurrent),
          ('S04_impatto','Cloud raggiunge 4 asset e 3 servizi; logistica solo S-MAG',self.impact),
          ('S09_ciclo_diamante','Visita finita senza duplicati; percorso multiplo non moltiplica nodi',self.impact_graph),
          ('S09d_impatto_storico','Nessun percorso ottenuto mescolando archi vecchi e nuovi',self.impact_history),
          ('S08_impatto','Isolamento ALFA/BETA e rifiuto sorgenti inesistenti',self.impact_isolation),
          ('R03_upgrade','Upgrade del solo nucleo preserva dati e passato; riesecuzione rifiutata atomicamente',self.upgrade),
        ]
        for name,want,fn in checks:self.check(name,want,fn)
    def projections(self):
        _,m,rows=self.package()
        counts=[4,3,2,2,0,1,1,3,3,1,5,3,0,4,3,5]
        assert [len(rows[p['file']]) for p in self.contract['proiezioni']]==counts
        self.closure(rows)
        return '16 file, conteggi '+str(counts)
    # Gli ID esportati devono trovare la propria scheda nei CSV dello stesso
    # pacchetto: questo controllo intercetta riferimenti mancanti o mescolati.
    def closure(self,rows):
        assets={x['id_asset'] for x in rows['x12_asset.csv']};services={x['id_servizio'] for x in rows['x02_servizi.csv']}
        people={x['id_persona'] for x in rows['x10_contatti.csv']};suppliers={x['id_fornitore'] for x in rows['x03_fornitori.csv']};supplies={x['id_fornitura'] for x in rows['x04_forniture.csv']}
        for name,records in rows.items():
            if name=='x11_anomalie.csv':continue
            for row in records:
                for key,ids in [('id_asset',assets),('id_servizio',services),('id_persona',people),('id_persona_referente',people),('id_responsabile_principale',people),('id_fornitore',suppliers),('id_fornitore_affiliazione',suppliers),('id_fornitura',supplies)]:
                    if row.get(key) is not None:assert row[key] in ids,(name,key,row[key])
                if 'id_dipendente' in row:
                    ids=assets if name=='x08_dipendenze_asset.csv' else services
                    assert row['id_dipendente'] in ids and row['id_necessario'] in ids
    def unknown(self):
        _,_,r=self.package();mkt=next(x for x in r['x12_asset.csv'] if x['id_asset']=='5')
        assert mkt['esito_ci']=='ignoto' and mkt['criticita'] is None
        assert all(x['id_asset']!='5' for x in r['x01_asset_critici.csv'])
        assert any(x['tipo']=='asset' and x['id']=='5' and x['regola']=='V07_CI' for x in r['x11_anomalie.csv'])
    def relevance(self):
        self.eq('SELECT count(*) FROM pw19.fornitori_rilevanti(1,2)',2);self.eq('SELECT count(*) FROM pw19.fornitori_rilevanti(2,2)',0)
        a=self.fresh();self.run(call(a,2,{'asset':[dict(id_asset=3,scenario_impatto='Contesto diverso simulato')]}))
        self.eq(f'SELECT count(*) FROM pw19.fornitori_rilevanti({a},3)',0)
        self.eq(f"SELECT count(*) FROM pw19.x03_fornitori({a},3) WHERE esito_derivato='si' AND esito_aggiornato='ignoto'",2)
    def company_assignment(self):
        a=self.fresh();self.run(call(a,2,{'incarico_azienda':[dict(id_incarico_azienda=1,id_persona=2,ruolo='referente_CSIRT',stato_record='attivo',descrizione_mandato='Mandato simulato',riferimento_designazione='DESIGNAZIONE-SIMULATA')]}))
        _,_,r=self.package(a,3);row=r['x09_incarichi_azienda.csv'][0]
        assert row['ruolo']=='referente_CSIRT' and row['riferimento_designazione']=='DESIGNAZIONE-SIMULATA';self.closure(r)
    def contacts(self):
        a=self.fresh();d=demo()[0]
        self.run(call(a,2,{'persona':[dict(id_persona=2,email_professionale='anna@example.test'),{**d['persona'][0],'id_persona':9,'codice':'P-NON-USATA'}]}))
        _,_,r=self.package(a,3);assert len(r['x10_contatti.csv'])==4
        assert sum(x['email_professionale']=='anna@example.test' for x in r['x10_contatti.csv'])==2
    def history_exports(self):
        a=self.fresh();old=self.package(a,2)[2]
        self.run(call(a,2,{'persona':[dict(id_persona=2,email_professionale='nuova@example.test')],'fornitore':[dict(id_fornitore=1,denominazione='Nome nuovo')]}))
        assert self.package(a,2)[2]==old
        new=self.package(a,3)[2];assert new['x10_contatti.csv'][1]['email_professionale']=='nuova@example.test'
        assert new['x03_fornitori.csv'][0]['denominazione']=='Nome nuovo'
    def assignment(self):
        a=self.fresh();self.run(call(a,2,{'incarico_asset':[dict(id_incarico_asset=1,stato_record='ritirato'),dict(id_incarico_asset=90,id_asset=1,id_persona=2,ruolo='responsabile_principale',stato_record='attivo',descrizione_mandato='Cambio simulato')]}))
        self.eq(f'SELECT id_responsabile_principale FROM pw19.x01_asset_critici({a},2) WHERE id_asset=1',1)
        self.eq(f'SELECT id_responsabile_principale FROM pw19.x01_asset_critici({a},3) WHERE id_asset=1',2)
    def retire(self):
        a=self.fresh();old=self.package(a,2)[2]
        self.run(call(a,2,{'asset':[dict(id_asset=1,stato_record='ritirato')],'supporto':[dict(id_supporto=i,stato_record='ritirato') for i in [1,3]],'dipendenza_asset':[dict(id_dipendenza_asset=2,stato_record='ritirato')],'incarico_asset':[dict(id_incarico_asset=1,stato_record='ritirato')]}))
        _,_,r=self.package(a,3);assert len(r['x12_asset.csv'])==4;self.closure(r);assert self.package(a,2)[2]==old
    def drafts(self):
        a=self.fresh();self.run(call(a,2,{'asset':[dict(id_asset=5,stato_operativo='bozza')],'servizio':[dict(id_servizio=3,stato_operativo='sospeso')]}))
        _,_,r=self.package(a,3);assert len(r['x12_asset.csv'])==5 and len(r['x02_servizi.csv'])==3
        assert any(x['regola']=='V13_BOZZA' for x in r['x11_anomalie.csv']);self.closure(r)
        assert self.package(a,3,'controllata')[1]['esito']=='bloccato'
    def multiplicity(self):
        a=self.fresh();cpv=[dict(id_fornitura_cpv=i,id_fornitura=1,edizione_cpv='CELEX-02002R2195-20220710',codice_completo=c,stato_record='attivo',motivazione_pertinenza='Componente simulata dati/accesso Internet') for i,c in [(1,'72300000-8'),(2,'72400000-4')]]
        self.run(call(a,2,{'fornitura':[dict(id_fornitura=1,stato_cpv='classificato')],'fornitura_cpv':cpv,'copertura_asset':[dict(id_copertura_asset=90,id_fornitura=1,id_asset=3,stato_record='attivo',funzione='Copertura aggiuntiva simulata')]}))
        _,_,r=self.package(a,3);assert len(r['x04_forniture.csv'])==2 and len(r['x05_cpv_forniture.csv'])==2 and len(r['x06_coperture_asset.csv'])==2;self.closure(r)
    def invalid_revision(self):
        for p in self.contract['proiezioni']:
            for a,r in [(1,999),(99999,2)]:self.negative(f"SELECT * FROM pw19.{p['funzione']}({a},{r})",'22023','PW_REV')
    def mode(self,a,mode,count,result):
        _,m,rows=self.package(a,2,mode);assert m['esito']==result and len(m['file'])==count
        if count==16:self.closure(rows)
        if a==2:assert rows['x05_cpv_forniture.csv']==[] and rows['x11_anomalie.csv']==[]
    def repeat(self):
        a,m,_=self.package();b,n,_=self.package();assert m['fotografia_sha256']==n['fotografia_sha256']
        assert m['file']==n['file'] and m['prodotto_il']!=n['prodotto_il']
        for e in m['file']:assert (Path(a.output)/e['file']).read_bytes()==(Path(b.output)/e['file']).read_bytes()
    def characters(self):
        a=self.fresh();text='=SUM(1,2) qualità "lotto"\nseconda riga\rterza'
        self.run(call(a,2,{'persona':[dict(id_persona=1,nome_visualizzato=text)]}))
        _,_,rows=self.package(a,3);assert rows['x10_contatti.csv'][0]['nome_visualizzato']==text
    def null_empty(self):
        data=self.query_json("SELECT NULL::text AS nullo,''::text AS vuoto,'é,\"\n'::text AS testo")[0]
        rows=[[data['nullo'],data['vuoto'],data['testo']]];assert decode_csv(encode_csv(rows))==rows
        assert encode_csv([[None,'']])==b',""\n'
    def no_overwrite(self):
        args,m,_=self.package();before={p.name:p.read_bytes() for p in Path(args.output).iterdir()}
        try:publish(collect(args,self.contract),args,self.contract)
        except FileExistsError:pass
        else:raise AssertionError('Destinazione sovrascritta')
        assert before=={p.name:p.read_bytes() for p in Path(args.output).iterdir()}
    def corruption(self):
        args,_,_=self.package();p=Path(args.output)/'x12_asset.csv';p.write_bytes(p.read_bytes()+b'\n')
        try:verify_package(args.output)
        except ValueError as e:assert 'SHA-256' in str(e)
        else:raise AssertionError('Corruzione accettata')
    def manifest_consistency(self):
        args,_,_=self.package();p=Path(args.output)/'manifest.json';m=json.loads(p.read_text());m['esito']='controllata';m['modalita_richiesta']='controllata';p.write_text(json.dumps(m))
        try:verify_package(args.output)
        except ValueError as e:assert 'diagnostica' in str(e)
        else:raise AssertionError('Etichetta falsa accettata')
    def parser_errors(self):
        for raw in [b'"x',b'x\n',b'"x"\r\n',b'"x"',b'"a"junk\n',b'\xef\xbb\xbf"x"\n']:
            try:decode_csv(raw)
            except ValueError:pass
            else:raise AssertionError(repr(raw))
    def cli(self):
        args=self.args_for(mode='controllata')
        cmd=[sys.executable,str(ROOT/'scripts/esporta.py'),'--pg-bin',args.pg_bin,'--host',args.host,'--port',str(args.port),'--database',args.database,'--user',args.user,'--azienda','1','--revisione','2','--modalita','controllata','--output',args.output]
        p=subprocess.run(cmd,capture_output=True,text=True);assert p.returncode==2,p.stderr;verify_package(args.output)
        cmd[cmd.index('--revisione')+1]='999';cmd[-1]+='-errore'
        p=subprocess.run(cmd,capture_output=True,text=True);assert p.returncode==1 and not Path(cmd[-1]).exists()
    def reader_permissions(self):
        args=self.args_for();collect(args,self.contract)
        p=subprocess.run([str(self.bin/'psql'),'-X','-qAt','-v','ON_ERROR_STOP=1','-U',self.reader,'-d',self.db],input=call(1,2,{}),text=True,capture_output=True,env=self.env)
        assert p.returncode and 'permission denied' in p.stderr
    # Una revisione non ancora confermata non deve essere esportabile.
    # Dopo COMMIT cambia la nuova fotografia, mentre quella precedente resta identica.
    def concurrent(self):
        a=self.fresh();old=self.package(a,2)[2];cmd=[str(self.bin/'psql'),'-X','-qAt','-v','ON_ERROR_STOP=1','-U',self.client,'-d',self.db]
        child=subprocess.Popen(cmd,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,env=self.env)
        try:
            child.stdin.write('BEGIN;\n'+call(a,2,{'persona':[dict(id_persona=2,email_professionale='commit@example.test')]})+'\n');child.stdin.flush()
            assert select.select([child.stdout],[],[],10)[0],'Writer non pronto'
            assert child.stdout.readline().strip()=='3'
            assert self.package(a,2)[2]==old
            args=self.args_for(a,3)
            try:collect(args,self.contract)
            except RuntimeError as e:assert 'PW_REV' in str(e)
            else:raise AssertionError('Revisione non impegnata visibile')
            child.stdin.write('COMMIT;\n');child.stdin.close();child.wait(timeout=10);assert child.returncode==0,child.stderr.read()
            assert self.package(a,2)[2]==old;assert self.package(a,3)[2]['x10_contatti.csv'][1]['email_professionale']=='commit@example.test'
        finally:
            if child.poll() is None:child.kill();child.wait()
    def impact(self):
        rows=self.query_json('SELECT * FROM pw19.impatto_fornitore(1,2,1)');assert {(r['tipo_oggetto'],r['id_oggetto']) for r in rows}=={('asset',i) for i in range(1,5)}|{('servizio',i) for i in range(1,4)}
        rows=self.query_json('SELECT * FROM pw19.impatto_fornitore(1,2,2)');assert [(x['tipo_oggetto'],x['id_oggetto']) for x in rows]==[('servizio',3)]
    def impact_graph(self):
        a=self.fresh();self.run(call(a,2,{'dipendenza_asset':[dict(id_dipendenza_asset=90,id_dipendente=4,id_necessario=3,stato_record='attivo',natura='dati',descrizione='Ciclo'),dict(id_dipendenza_asset=91,id_dipendente=1,id_necessario=4,stato_record='attivo',natura='dati',descrizione='Percorso multiplo')]}))
        self.eq(f'SELECT count(*) FROM pw19.impatto_fornitore({a},3,1)',7)
        self.eq(f"SELECT count(*) FROM pw19.diagnostica({a},3) WHERE regola='V02_CICLO'",2)
    def impact_history(self):
        a=self.fresh();self.run(call(a,2,{'dipendenza_asset':[dict(id_dipendenza_asset=3,stato_record='ritirato')]}))
        self.eq(f'SELECT count(*) FROM pw19.impatto_fornitore({a},2,1)',7)
        self.eq(f'SELECT count(*) FROM pw19.impatto_fornitore({a},3,1)',1)
    def impact_isolation(self):
        self.eq('SELECT count(*) FROM pw19.impatto_fornitore(2,2,1)',0)
        self.negative('SELECT * FROM pw19.impatto_fornitore(1,2,999)','22023','PW_EXPORT')
    def upgrade(self):
        # Fixture dell'installatore storico: il test non richiede la cronologia Git.
        db=self.db+'_upgrade';self.run(f'CREATE DATABASE {db}',role='admin',db='postgres')
        try:
            install=(ROOT/'tests/fixtures/install_nucleo.sql').read_text()
            for line in install.splitlines():
                if line.startswith('\\ir '):install=install.replace(line,(ROOT/'sql'/line[4:]).read_text())
            self.run(install,role='admin',db=db)
            self.run((ROOT/'sql/seed/demo/001_alfa_beta.sql').read_text(),role='admin',db=db)
            before=self.run('SELECT pw19.fotografia(1,2)',role='admin',db=db).stdout
            cmd=[str(self.bin/'psql'),'-X','-q','-v','ON_ERROR_STOP=1','-d',db,'-f',str(ROOT/'sql/upgrade_export.sql')]
            p=subprocess.run(cmd,env=self.env,capture_output=True,text=True);assert p.returncode==0,p.stderr
            assert self.run('SELECT pw19.fotografia(1,2)',role='admin',db=db).stdout==before
            p=subprocess.run(cmd,env=self.env,capture_output=True,text=True);assert p.returncode!=0
            assert self.run('SELECT count(*) FROM pw19.x01_asset_critici(1,2)',role='admin',db=db).stdout.strip()=='4'
            # Riproduce lo stato precedente alla sola estensione 006.
            self.run('DROP FUNCTION pw19.profilo_acn_fornitori(integer,integer)',role='admin',db=db)
            cmd[-1]=str(ROOT/'sql/upgrade_profilo.sql')
            p=subprocess.run(cmd,env=self.env,capture_output=True,text=True);assert p.returncode==0,p.stderr
            assert self.run('SELECT pw19.fotografia(1,2)',role='admin',db=db).stdout==before
            assert self.run('SELECT count(*) FROM pw19.profilo_acn_fornitori(2,2)',role='admin',db=db).stdout.strip()=='0'
        finally:self.run(f'DROP DATABASE {db} WITH (FORCE)',role='admin',db='postgres')
    def finish(self):
        ok=super().finish();path=ROOT/self.args.report;report=json.loads(path.read_text());report['natura']='test reali PostgreSQL e CSV PW19-R1; nessuna verifica normativa';path.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n');return ok
    def cleanup(self):
        super().cleanup()
        if hasattr(self,'reader'):self.run(f'DROP ROLE IF EXISTS {self.reader}',role='admin',db='postgres',check=False)
        if hasattr(self,'temp'):self.temp.cleanup()

def main():
    p=argparse.ArgumentParser();p.add_argument('--pg-bin',required=True);p.add_argument('--host',required=True);p.add_argument('--port',type=int,default=55439);p.add_argument('--report',default='.tmp/test_export.json');args=p.parse_args();s=ExportSuite(args)
    try:s.setup();s.tests();ok=s.finish()
    finally:s.cleanup()
    return 0 if ok else 1
if __name__=='__main__':sys.exit(main())
