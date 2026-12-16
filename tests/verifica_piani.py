#!/usr/bin/env python3
"""Controllo circoscritto dei piani su carico sintetico e upgrade del catalogo."""
import argparse
import json
import subprocess
from pathlib import Path
from test_database import Suite,ROOT
from genera_demo import demo,call


class PlanSuite(Suite):
    def tests(self):
        self.plans=[]
        self.check('catalogo_upgrade','Aggiunta CPV al catalogo precedente senza modificare fotografie; replay atomico',self.upgrade)
        self.check('carico_sintetico','200 asset e 11 revisioni: 2200 versioni, lettura passata e isolamento corretti',self.populate)
        self.check('piani_osservati','EXPLAIN ANALYZE di letture reali; nessuna soglia temporale o piano forzato',self.explain)
    def upgrade(self):
        db=self.db+'_catalogo';self.run(f'CREATE DATABASE {db}',role='admin',db='postgres')
        try:
            # Un vero schema corrente con il catalogo CPV della fase precedente.
            catalog=(ROOT/'tests/fixtures/cataloghi_pre_trasporto.sql').read_text()
            def expand(path):
                lines=[]
                for line in path.read_text().splitlines():
                    if line.startswith('\\ir '):
                        p=(path.parent/line[4:]).resolve()
                        lines.append(catalog if p.name=='cataloghi.sql' else expand(p))
                    else:lines.append(line)
                return '\n'.join(lines)
            self.run(expand(ROOT/'sql/install.sql'),role='admin',db=db)
            self.run((ROOT/'sql/seed/demo/001_alfa_beta.sql').read_text(),role='admin',db=db)
            before=self.run('SELECT pw19.fotografia(1,2)',role='admin',db=db).stdout
            query=(ROOT/'sql/upgrade_catalogo_trasporto.sql').read_text()
            self.run(query,role='admin',db=db)
            assert self.run('SELECT count(*) FROM pw19.codice_cpv',role='admin',db=db).stdout.strip()=='3'
            assert self.run('SELECT pw19.fotografia(1,2)',role='admin',db=db).stdout==before
            p=self.run(query,role='admin',db=db,check=False);assert p.returncode and '23505' in p.stderr
            assert self.run('SELECT count(*) FROM pw19.codice_cpv',role='admin',db=db).stdout.strip()=='3'
            assert self.run('SELECT pw19.fotografia(1,2)',role='admin',db=db).stdout==before
            self.run((ROOT/'sql/seed/demo/002_alfa_completa.sql').read_text(),role='admin',db=db)
            assert self.run('SELECT pw19.verifica_completezza(1,4)',role='admin',db=db).stdout.strip()=='t'
            return '2 -> 3 CPV, fotografie invariate, replay 23505 e ALFA r4 completa'
        finally:self.run(f'DROP DATABASE {db} WITH (FORCE)',role='admin',db='postgres')
    # Carico separato dal demo: serve a osservare letture e indici, senza
    # presentare i dati sintetici come un censimento aziendale completo.
    def populate(self):
        data,_=demo(300,beta=True)
        template=data['asset'][0]
        data['asset']=[{**template,'id_asset':i,'codice':f'A-SYN-{i:04d}','nome':f'Sintetico {i} r1',
                        'c':2,'i':2,'a':2,'scenario_impatto':'Dato sintetico per letture storiche',
                        'motivazione_ci':'Non è un censimento aziendale','data_valutazione':None,'riferimento_evidenza':None} for i in range(1,201)]
        self.run(call(300,0,data))
        for r in range(2,12):
            self.run(call(300,r-1,{'asset':[{'id_asset':i,'nome':f'Sintetico {i} r{r}'} for i in range(1,201)]}))
        self.eq('SELECT count(*) FROM pw19.asset_versione WHERE id_azienda=300',2200)
        self.eq('SELECT count(*) FROM pw19.x12_asset(300,11)',200)
        self.eq("SELECT nome FROM pw19.asset_a(300,5) WHERE id_asset=42",'Sintetico 42 r5')
        self.eq('SELECT count(*) FROM pw19.asset_a(2,2)',1)
        self.run('ANALYZE',role='admin')
        return '200 asset, 2200 versioni tramite API; passato r5 corretto; BETA isolata; ANALYZE eseguito'
    def explain(self):
        queries=[
            ('x12_seed','SELECT * FROM pw19.x12_asset(1,2)',5),
            ('x12_sintetico','SELECT * FROM pw19.x12_asset(300,11)',200),
            ('lettura_storica','SELECT DISTINCT ON (id_azienda,id_asset) * FROM pw19.asset_storia WHERE id_azienda=300 AND numero_revisione<=5 ORDER BY id_azienda,id_asset,numero_revisione DESC',200),
            ('versione_singola','SELECT * FROM pw19.asset_versione WHERE id_azienda=300 AND id_asset=42 AND numero_revisione<=5 ORDER BY numero_revisione DESC LIMIT 1',1),
            ('revisione_puntuale','SELECT * FROM pw19.asset_versione WHERE id_azienda=300 AND numero_revisione=5',200),
            ('impatto_seed','SELECT * FROM pw19.impatto_fornitore(1,2,1)',7)]
        for name,query,count in queries:
            # Una lettura preliminare più tre misure; cache calda, nessuna statistica inferenziale.
            assert len(self.value(query).splitlines())==count
            plans=[]
            for _ in range(3):
                p=json.loads(self.value('EXPLAIN (ANALYZE,BUFFERS,FORMAT JSON) '+query))[0]
                assert p['Plan']['Actual Rows']==count
                plans.append(p)
            self.plans.append({'nome':name,'sql':query,'righe_attese':count,'misure':plans})
        indexes=self.value("SELECT indexname||': '||indexdef FROM pg_indexes WHERE schemaname='pw19' AND tablename='asset_versione' ORDER BY indexname")
        self.indexes=indexes.splitlines()
        return '6 query, 3 misure ciascuna dopo riscaldamento; righe attese rispettate'
    def finish(self):
        ok=super().finish();path=ROOT/self.args.report;report=json.loads(path.read_text())
        report.update(natura='Verifica limitata piani e upgrade; nessun benchmark di produzione o soglia prestazionale',
                      carico={'asset':200,'revisioni':11,'versioni_asset':2200,'origine':'API pubblica, dati sintetici'},
                      indici_asset=getattr(self,'indexes',[]),piani=self.plans)
        path.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n');return ok


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--pg-bin',required=True);p.add_argument('--host',required=True);p.add_argument('--port',type=int,default=55439);p.add_argument('--report',default='.tmp/verifica_piani.json');args=p.parse_args();s=PlanSuite(args)
    try:s.setup();s.tests();ok=s.finish()
    finally:s.cleanup()
    return 0 if ok else 1

if __name__=='__main__':raise SystemExit(main())
