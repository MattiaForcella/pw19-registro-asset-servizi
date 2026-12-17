#!/usr/bin/env python3
"""Prove reali con psql, senza driver aggiuntivi. DB temporaneo separato, mai reset del demo."""
import argparse
import hashlib
import json
import os
import platform
import subprocess
import sys
import time
import uuid
from datetime import datetime
from zoneinfo import ZoneInfo
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'scripts'))
from genera_demo import demo,call,DATE


class Suite:
    def __init__(self,args):
        self.args=args; self.results=[]; self.case_id=100
        suffix=uuid.uuid4().hex[:10]
        self.db='pw19_test_'+suffix; self.client='pw19_test_client_'+suffix
        self.bin=Path(args.pg_bin); self.env=dict(os.environ,PGHOST=args.host,PGPORT=str(args.port),PGCONNECT_TIMEOUT='5')

    def run(self,sql,role='writer',db=None,check=True):
        cmd=[str(self.bin/'psql'),'-X','-qAt','-v','ON_ERROR_STOP=1','-v','VERBOSITY=verbose','-d',db or self.db]
        if role=='writer':cmd+=['-U',self.client]
        p=subprocess.run(cmd,input=sql,text=True,capture_output=True,env=self.env,timeout=30)
        if check and p.returncode:raise AssertionError(p.stderr)
        return p

    def value(self,sql):
        return self.run(sql).stdout.strip()

    def check(self,name,expected,fn):
        try:
            actual=fn()
            self.results.append(dict(test=name,atteso=expected,esito='superato',effettivo=actual or 'verificato mediante asserzioni'))
            print('PASS',name,flush=True)
        except Exception as e:
            self.results.append(dict(test=name,atteso=expected,esito='fallito',effettivo=str(e)))
            print('FAIL',name,str(e),flush=True)

    def eq(self,sql,want):
        got=self.value(sql)
        assert got==str(want),f'{got!r} != {want!r}'
        return got

    # Una prova negativa passa soltanto se PostgreSQL rifiuta l’operazione
    # con lo stato SQL atteso; la transazione impedisce di conservare dati di prova.
    def negative(self,sql,state,marker=None,role='writer'):
        p=self.run('BEGIN;\n'+sql.rstrip(';')+';\nROLLBACK;',role,check=False)
        assert p.returncode and state in p.stderr,p.stdout+p.stderr
        if marker:assert marker in p.stderr,p.stderr
        return 'Rifiutato '+state+((' '+marker) if marker else '')

    # Prova una modifica, legge lo stato risultante e annulla tutto.
    # I casi indipendenti possono così partire dalla stessa revisione ALFA r2.
    def rollback_eq(self,changes,query,want,esami=None):
        p=self.run('BEGIN;\n'+call(1,2,changes,esami)+'\n'+query.rstrip(';')+';\nROLLBACK;')
        got=p.stdout.strip().splitlines()[-1]
        assert got==str(want),(got,want)
        return got

    def fresh(self):
        self.case_id+=1
        a=self.case_id; d,rv=demo(a)
        self.run(call(a,0,d)+'\n'+call(a,1,{},rv))
        return a

    def setup(self):
        self.run(f'CREATE DATABASE {self.db};',role='admin',db='postgres')
        self.run(f'CREATE ROLE {self.client} LOGIN NOSUPERUSER;',role='admin',db='postgres')
        p=subprocess.run([str(self.bin/'psql'),'-X','-q','-v','ON_ERROR_STOP=1','-d',self.db,'-f',str(ROOT/'sql/install.sql')],env=self.env,text=True,capture_output=True,timeout=30)
        assert not p.returncode,p.stderr
        self.run(f'GRANT pw19_writer TO {self.client};',role='admin',db='postgres')
        p=subprocess.run([str(self.bin/'psql'),'-X','-q','-v','ON_ERROR_STOP=1','-d',self.db,'-f',str(ROOT/'sql/seed/demo/001_alfa_beta.sql')],env=self.env,text=True,capture_output=True,timeout=30)
        assert not p.returncode,p.stderr

    # Catalogo delle prove: nome, risultato atteso e funzione che lo verifica.
    # Gli scenari negativi sono errori intenzionali, non guasti della suite.
    def tests(self):
        q=lambda s:self.eq(s,'t')
        self.check('R03_installazione','33 tabelle e 205 colonne, stessa nullabilità logica',self.schema)
        self.check('R03_riesecuzione','Installazione e seed ripetuti rifiutati, fotografie invariate',self.reinstall)
        self.check('S01_supporti','Il dataset dei lotti (A-LOTTI) serve la tracciabilità (S-TRAC) e il controllo qualità (S-QUAL)',lambda:self.eq("SELECT string_agg(id_servizio::text,',' ORDER BY id_servizio) FROM pw19.supporto_a(1,2) WHERE id_asset=1 AND stato_record='attivo'",'1,2'))
        self.check('S05_lacune','Tre lacune del seed: CI marketing e due CPV',lambda:self.eq('SELECT count(*) FROM pw19.diagnostica(1,2)',3))
        self.check('S05_controllato','Completezza rifiutata sul seed diagnostico',lambda:self.negative('SELECT pw19.verifica_completezza(1,2);','23514','PW13'))
        self.check('L_S02_isolamento','Stessi ID/codici validi in ALFA/BETA, esiti diversi',lambda:q("SELECT (SELECT criterio_ict FROM pw19.fornitore_a(1,2) WHERE id_fornitore=1)='si' AND (SELECT criterio_ict FROM pw19.fornitore_a(2,2) WHERE id_fornitore=1)='no' AND (SELECT count(*) FROM pw19.asset_a(2,2))=1"))
        neg=[
         ('S08_azienda_estranea',{'asset':[{'id_asset':1,'id_azienda':2,'nome':'errato'}]},'23514','PW01'),
         ('V01_codice_duplicato',{'asset':[{**demo()[0]['asset'][0],'id_asset':40}]},'23505',None),
         ('V01_estremo_assente',{'supporto':[dict(id_supporto=80,id_servizio=1,id_asset=999,stato_record='attivo',funzione='inesistente',modalita='necessario')]},'23514','PW03'),
         ('S09_autoriferimento',{'dipendenza_asset':[dict(id_dipendenza_asset=80,id_dipendente=3,id_necessario=3,stato_record='attivo',natura='dati',descrizione='errore')]},'23514',None),
         ('L_S05_estremo_immutabile',{'fornitura':[dict(id_fornitura=1,id_fornitore=2)]},'55000','PW10'),
         ('V10_codice_immutabile',{'asset':[dict(id_asset=1,codice='CAMBIATO')]},'55000','PW10'),
         ('V10_ruolo_immutabile',{'incarico_asset':[dict(id_incarico_asset=5,ruolo='responsabile_principale')]},'55000','PW10'),
         ('L_S06_una_immagine',{'asset':[dict(id_asset=1,nome='uno'),dict(id_asset=1,nome='due')]},'23505','PW05'),
         ('S10_ritiro_isolato',{'asset':[dict(id_asset=1,stato_record='ritirato')]},'23514','PW03'),
         ('V03_azienda_ritirata',{'azienda':[dict(stato_record='ritirato')]},'P0001','PW03'),
         ('V04_due_principali',{'incarico_asset':[dict(id_incarico_asset=80,id_asset=1,id_persona=2,ruolo='responsabile_principale',stato_record='attivo',descrizione_mandato='Secondo principale')]},'23505','PW04'),
         ('V04_affiliazione',{'persona':[dict(id_persona=1,id_fornitore_affiliazione=1)]},'23514','PW04'),
         ('V04_referente_estraneo',{'fornitura':[dict(id_fornitura=1,id_persona_referente=4)]},'23514','PW04'),
         ('U01_duplicato_attivo',{'supporto':[dict(id_supporto=80,id_servizio=1,id_asset=1,stato_record='attivo',funzione='Duplice',modalita='ausiliario')]},'23505','PW02'),
         ('U10_fiscale_duplicato',{'fornitore':[dict(id_fornitore=2,identificativo_fiscale='SIMULATO-FORNITORE-1')]},'23505','U10'),
         ('V09_contesto_non_scrivibile',{'fornitore':[dict(id_fornitore=1,contesto_modificato_in=1)]},'22023','PW_INPUT'),
         ('V09_esame_senza_protocollo',{'fornitore':[dict(id_fornitore=1,criterio_ict='no')]},'23514','PW09'),
         ('V12_ambito_non_previsto',{'copertura_supporto':[dict(id_supporto=1)]},'22023','PW_INPUT'),
         ('V12_campo_non_previsto',{'copertura_asset':[dict(id_copertura_asset=1,id_supporto=1)]},'22023','PW_INPUT'),
         ('R03_null_obbligatorio',{'asset':[dict(id_asset=1,descrizione=None)]},'23502',None),
         ('R03_dominio_tipo',{'asset':[dict(id_asset=1,tipo='universale')]},'23514',None),
         ('R03_catalogo_assente',{'servizio':[dict(id_servizio=1,id_macroarea=999)]},'23503',None),
         ('V07_dossier_non_identificabile',{'asset':[dict(id_asset=1,riferimento_evidenza='documento-modificabile')]},'23514',None),
        ]
        for name,change,state,marker in neg:
            self.check(name,'Operazione rifiutata integralmente',lambda c=change,s=state,m=marker:self.negative(call(1,2,c),s,m))
        for dim in ['c','i','a']:
            for val in [0,5]:
                self.check(f'S05a_{dim}_{val}','Fuori scala rifiutato',lambda d=dim,v=val:self.negative(call(1,2,{'asset':[{'id_asset':5,d:v}]}),'23514'))
            for val in [1,4,None]:
                self.check(f'S05a_{dim}_{val}','Valore ammesso; NULL rimane ignoto',lambda d=dim,v=val:self.rollback_eq({'asset':[{'id_asset':1,d:v}]},f"SELECT coalesce({d}::text,'NULL') FROM pw19.asset_a(1,3) WHERE id_asset=1",str(v) if v is not None else 'NULL'))
        self.check('S05a_soglia','Massimo 2 e 3 distinti, NULL ignoto anche con 4',self.threshold)
        self.check('S02_cambio_responsabile','Anna nel passato, Luca nel nuovo stato',self.responsibility)
        self.check('V04_due_custodi','Pluralità custodi ammessa',lambda:self.rollback_eq({'incarico_asset':[dict(id_incarico_asset=80,id_asset=3,id_persona=1,ruolo='custode_tecnico',stato_record='attivo',descrizione_mandato='Custode aggiuntivo')]},"SELECT count(*) FROM pw19.incarico_asset_a(1,3) WHERE id_asset=3 AND ruolo='custode_tecnico' AND stato_record='attivo'",2))
        self.check('V04_incarichi_azienda','Ruoli istituzionali plurimi ammessi, principale esclusivo',self.company_assignments)
        self.check('V04_incarico_servizio','Secondo principale del servizio respinto',lambda:self.negative(call(1,2,{'incarico_servizio':[dict(id_incarico_servizio=90,id_servizio=1,id_persona=2,stato_record='attivo',descrizione_mandato='Doppio principale')]}),'23505','PW04'))
        self.check('U10_fiscale_ritirato','Fiscale noto riservato anche sulla scheda ritirata',self.retired_tax)
        self.check('L_S09_unicita_snapshot','Due identità stessa coppia, una ritirata, ammesse',lambda:self.rollback_eq({'supporto':[dict(id_supporto=1,stato_record='ritirato'),dict(id_supporto=80,id_servizio=1,id_asset=1,stato_record='attivo',funzione='Rimpiazzo',modalita='necessario')]},"SELECT count(*) FROM pw19.supporto_a(1,3) WHERE id_asset=1 AND id_servizio=1 AND stato_record='attivo'",1))
        self.check('L_S11_atomicita','Errore dopo identità nuove: nessun residuo o revisione',self.atomicity)
        self.check('S07_storico','Vecchi contatti/nome e creazione futura corretti',self.history)
        self.check('L_S04_L_S12_ritiro_riattivazione','Nessuna resurrezione prima della nuova versione attiva',self.retirement)
        self.check('S10_ritiro_correlato','Ritiro atomico di asset e relazioni, passato integro',self.coordinated_retirement)
        self.check('S03a_email_nome','Email e nome non invalidano fornitori',lambda:self.rollback_eq({'persona':[dict(id_persona=2,email_professionale='luca.nuovo@example.test')],'fornitore':[dict(id_fornitore=1,denominazione='Nome nuovo')]},"SELECT bool_and(stato_esame='esaminato' AND contesto_modificato_in=1) FROM pw19.fornitore_a(1,3)",'t'))
        self.check('S03b_componente_isolata','CI marketing non invalida fornitori',lambda:self.rollback_eq({'asset':[dict(id_asset=5,a=2)]},"SELECT bool_and(stato_esame='esaminato' AND contesto_modificato_in=1) FROM pw19.fornitore_a(1,3)",'t'))
        self.check('S03c_componente_collegata','Scenario DB invalida entrambi; BETA intatta',self.connected)
        self.check('S03d_arco_rimosso','Entrambi i fornitori selezionati prima/dopo',lambda:self.rollback_eq({'dipendenza_servizio':[dict(id_dipendenza_servizio=1,stato_record='ritirato')]},"SELECT count(*) FROM pw19.fornitore_a(1,3) WHERE stato_esame='da_riesaminare' AND contesto_modificato_in=3",2))
        self.check('S03e_fornitura_alternativa','Nuovo titolare e fornitori esistenti invalidati',self.alternative)
        self.check('S03_sostituzione_fornitore','Percorso vecchio e nuovo separati, tre contesti avanzati',self.supplier_replacement)
        self.check('S03f_dossier_obsoleto','Modifica poi annullamento non rende applicabile un vecchio dossier',self.stale_review)
        self.check('V09_dossier_email','Dossier precedente ammesso dopo soli recapiti',self.review_after_email)
        self.check('V09_elenco_completo','Dossier con lista incompleta rifiutato',lambda:self.negative(call(1,2,{},[{**demo()[1][0],'forniture':[]}]),'P0001','PW09'))
        self.check('V09_dossier_futuro','Revisione futura rifiutata',lambda:self.negative(call(1,2,{},[{**demo()[1][0],'revisione_esaminata':99}]),'40001','PW09'))
        self.check('V09_contesto_generale','Tutti i fornitori invalidati con segnalazione generale',lambda:self.rollback_general())
        self.check('V07_supporti_incompletezza','Variazione supporto cancella data/evidenza CI e categoria, non il passato',self.support_invalidation)
        self.check('V08_edizione','Cambio edizione rende categoria incompleta',lambda:self.rollback_eq({'azienda':[dict(modello_servizi='NUOVA-EDIZIONE')]},"SELECT count(*) FROM pw19.diagnostica(1,3) WHERE regola='V08_CATEGORIA'",3))
        self.check('S06_scostamento','Scostamento senza dossier salvato ma bloccante',lambda:self.rollback_eq({'servizio':[dict(id_servizio=3,categoria_assegnata='medio',riferimento_evidenza=None)]},"SELECT count(*) FROM pw19.diagnostica(1,3) WHERE regola='V08_CATEGORIA' AND id=3",1))
        self.check('S11_due_cpv_due_coperture','2 CPV, 2 coperture distinti; nessun prodotto cartesiano memorizzato',self.cpv)
        self.check('V11_non_applicabile','CPV non applicabile con codici o senza motivo rimane diagnostico',self.cpv_na)
        self.check('V06_recapito','Email mancante visibile e blocca completezza',lambda:self.rollback_eq({'persona':[dict(id_persona=1,email_professionale=None)]},"SELECT count(*)>0 FROM pw19.diagnostica(1,3) WHERE regola='V06_RESPONSABILE'",'t'))
        self.check('V13_bozze','Le bozze non spariscono dal perimetro',lambda:self.rollback_eq({'asset':[dict(id_asset=5,stato_operativo='bozza')]},"SELECT count(*) FROM pw19.diagnostica(1,3) WHERE regola='V13_BOZZA'",1))
        self.check('S09b_diamante','Diamante senza falsi cicli',self.diamond)
        self.check('S09c_ciclo_separato','Ciclo di componente separata segnalato; visita termina',self.cycle)
        self.check('V02_ciclo_servizi','Cicli del grafo servizi diagnosticati separatamente',lambda:self.rollback_eq({'dipendenza_servizio':[dict(id_dipendenza_servizio=90,id_dipendente=1,id_necessario=3,stato_record='attivo',natura='processo',descrizione='Ciclo servizi')]},"SELECT count(*) FROM pw19.diagnostica(1,3) WHERE regola='V02_CICLO' AND tipo='dipendenza_servizio'",2))
        self.check('S09d_revisioni','Nessun percorso costruito mescolando archi vecchi e nuovi',self.graph_history)
        self.check('V10_permessi','Ruolo ordinario non modifica archivio né helper',self.permissions)
        self.check('V10_trigger','UPDATE DELETE TRUNCATE rifiutati anche al proprietario ordinario',self.immutable)
        self.check('V05_revisione_attesa','Revisione attesa obsoleta rifiutata',lambda:self.negative(call(1,1,{'asset':[dict(id_asset=1,nome='vecchio')]}),'40001','PW_CONFLICT'))
        self.check('V05_isolamento','REPEATABLE READ esplicitamente rifiutato',lambda:self.negative('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;'+call(1,2,{}),'25001','PW_ISO'))
        self.check('V05_una_revisione','Seconda revisione stessa azienda/transazione rifiutata',lambda:self.negative(call(1,2,{})+call(1,3,{}),'25001','PW_TX'))
        self.check('V05_savepoint','Il rilascio del SAVEPOINT non consente una seconda revisione',lambda:self.negative('SAVEPOINT prova;'+call(1,2,{})+'RELEASE SAVEPOINT prova;'+call(1,3,{}),'25001','PW_TX'))
        self.check('S12_concorrenza','Scritture stessa azienda serializzate; lettore vede solo stato impegnato; altra azienda procede',self.concurrency)
        self.check('V13_completezza_positiva','Un perimetro completo supera il gate; controllo non è export',self.complete)
        self.check('V14_dossier_seed','Ogni hash delle evidenze seed risolve a un dossier conservato',self.dossiers)
        self.check('R04_revisione_inesistente','Anche lettura tipizzata vuota rifiuta revisione inesistente',lambda:self.negative('SELECT * FROM pw19.asset_a(999,1);','22023','PW_REV'))

    def schema(self):
        spec=json.loads((ROOT/'docs/schema-relazionale/schema.json').read_text())
        rows=json.loads(self.value("SELECT json_agg(x) FROM (SELECT table_name,column_name,is_nullable FROM information_schema.columns WHERE table_schema='pw19' AND table_name IN (SELECT tablename FROM pg_tables WHERE schemaname='pw19')) x"))
        actual={(r['table_name'],r['column_name']):r['is_nullable']=='YES' for r in rows}
        expected={(r['name'],c['name']):c['nullable'] for r in spec['relations'] for c in r['columns']}
        assert actual==expected,(set(actual)^set(expected))
        return f'{len(spec["relations"])} tabelle, {len(rows)} colonne coerenti'

    def reinstall(self):
        before=self.value('SELECT pw19.fotografia(1,2)')
        p=subprocess.run([str(self.bin/'psql'),'-X','-q','-v','ON_ERROR_STOP=1','-d',self.db,'-f',str(ROOT/'sql/install.sql')],env=self.env,text=True,capture_output=True,timeout=30)
        assert p.returncode and 'already exists' in p.stderr,p.stderr
        self.negative(call(1,0,demo()[0]),'40001','PW_CONFLICT')
        assert before==self.value('SELECT pw19.fotografia(1,2)')

    def threshold(self):
        for score,want in [(2,'2'),(3,'3')]:
            self.rollback_eq({'asset':[dict(id_asset=1,c=2,i=2,a=score)]},"SELECT greatest(c,i,a) FROM pw19.asset_a(1,3) WHERE id_asset=1",want)
        self.rollback_eq({'asset':[dict(id_asset=1,c=4,a=None)]},"SELECT count(*) FROM pw19.diagnostica(1,3) WHERE id=1 AND regola='V07_CI'",1)

    def responsibility(self):
        self.rollback_eq({'incarico_asset':[dict(id_incarico_asset=1,stato_record='ritirato'),dict(id_incarico_asset=90,id_asset=1,id_persona=2,ruolo='responsabile_principale',stato_record='attivo',descrizione_mandato='Passaggio a Luca')]},"SELECT (SELECT id_persona FROM pw19.incarico_asset_a(1,2) WHERE id_asset=1 AND ruolo='responsabile_principale' AND stato_record='attivo')=1 AND (SELECT id_persona FROM pw19.incarico_asset_a(1,3) WHERE id_asset=1 AND ruolo='responsabile_principale' AND stato_record='attivo')=2",'t')

    def atomicity(self):
        before=self.value('SELECT pw19.fotografia(1,2)')
        new={**demo()[0]['asset'][0],'id_asset':70,'codice':'A-NUOVO','c':0}
        self.negative(call(1,2,{'asset':[new]}),'23514')
        self.eq('SELECT count(*) FROM pw19.asset WHERE id_azienda=1 AND id_asset=70',0)
        self.eq('SELECT max(numero_revisione) FROM pw19.revisione WHERE id_azienda=1',2)
        assert before==self.value('SELECT pw19.fotografia(1,2)')

    def company_assignments(self):
        def assignment(i,person,role):
            return dict(id_incarico_azienda=i,id_persona=person,ruolo=role,stato_record='attivo',descrizione_mandato='Mandato simulato')
        self.rollback_eq({'incarico_azienda':[assignment(1,1,'referente_CSIRT'),assignment(2,2,'referente_CSIRT'),assignment(3,1,'responsabile_principale')]},'SELECT count(*) FROM pw19.incarico_azienda_a(1,3)',3)
        self.negative(call(1,2,{'incarico_azienda':[assignment(1,1,'responsabile_principale'),assignment(2,2,'responsabile_principale')]}),'23505','PW04')

    def retired_tax(self):
        retired={**demo()[0]['fornitore'][0],'id_fornitore':70,'codice':'V-RITIRATO','stato_record':'ritirato'}
        self.negative(call(1,2,{'fornitore':[retired]}),'23505','U10')

    def history(self):
        a=self.fresh(); self.run(call(a,2,{'persona':[dict(id_persona=2,email_professionale='luca.nuovo@example.test')],'asset':[{**demo()[0]['asset'][0],'id_asset':70,'codice':'A-FUTURO'},dict(id_asset=1,nome='Nome nuovo')]}))
        self.eq(f"SELECT email_professionale FROM pw19.persona_a({a},2) WHERE id_persona=2",'luca@example.test')
        self.eq(f"SELECT nome FROM pw19.asset_a({a},2) WHERE id_asset=1",'Archivio dei lotti')
        self.eq(f'SELECT count(*) FROM pw19.asset_a({a},2) WHERE id_asset=70',0)
        self.eq(f'SELECT count(*) FROM pw19.asset_a({a},3) WHERE id_asset=70',1)

    def retirement(self):
        a=self.fresh(); self.run(call(a,2,{'supporto':[dict(id_supporto=3,stato_record='ritirato')]}))
        self.run(call(a,3,{'supporto':[dict(id_supporto=3,stato_record='attivo')]}))
        for r,state in [(2,'attivo'),(3,'ritirato'),(4,'attivo')]:self.eq(f'SELECT stato_record FROM pw19.supporto_a({a},{r}) WHERE id_supporto=3',state)

    def coordinated_retirement(self):
        self.rollback_eq({'asset':[dict(id_asset=1,stato_record='ritirato')],'supporto':[dict(id_supporto=1,stato_record='ritirato'),dict(id_supporto=3,stato_record='ritirato')],'dipendenza_asset':[dict(id_dipendenza_asset=2,stato_record='ritirato')],'incarico_asset':[dict(id_incarico_asset=1,stato_record='ritirato')]},"SELECT (SELECT stato_record FROM pw19.asset_a(1,2) WHERE id_asset=1)='attivo' AND (SELECT stato_record FROM pw19.asset_a(1,3) WHERE id_asset=1)='ritirato'",'t')

    def connected(self):
        self.rollback_eq({'asset':[dict(id_asset=3,scenario_impatto='Scenario modificato')]},"SELECT (SELECT count(*) FROM pw19.fornitore_a(1,3) WHERE stato_esame='da_riesaminare' AND contesto_modificato_in=3)=2 AND (SELECT stato_esame FROM pw19.fornitore_a(2,2) WHERE id_fornitore=1)='esaminato'",'t')

    def alternative(self):
        supplier={**demo()[0]['fornitore'][0],'id_fornitore':3,'codice':'V-CLOUD-B','identificativo_fiscale':'SIMULATO-3'}
        supply={**demo()[0]['fornitura'][0],'id_fornitura':3,'codice':'F-CLOUD-B','id_fornitore':3,'id_persona_referente':2}
        self.rollback_eq({'fornitore':[supplier],'fornitura':[supply],'copertura_asset':[dict(id_copertura_asset=3,id_fornitura=3,id_asset=4,stato_record='attivo',funzione='Alternativa simulata')]},"SELECT count(*) FROM pw19.fornitore_a(1,3) WHERE contesto_modificato_in=3",3)

    def stale_review(self):
        a=self.fresh(); original=demo()[0]['asset'][2]['scenario_impatto']
        self.run(call(a,2,{'asset':[dict(id_asset=3,scenario_impatto='Mutazione')]}))
        self.run(call(a,3,{'asset':[dict(id_asset=3,scenario_impatto=original)]}))
        self.negative(call(a,4,{},demo(a)[1]),'40001','PW09')
        self.eq(f'SELECT min(contesto_modificato_in) FROM pw19.fornitore_a({a},4)',4)

    def supplier_replacement(self):
        a=self.fresh()
        supplier={**demo()[0]['fornitore'][0],'id_fornitore':3,'codice':'V-CLOUD-B','identificativo_fiscale':'SIMULATO-3'}
        supply={**demo()[0]['fornitura'][0],'id_fornitura':3,'codice':'F-CLOUD-B','id_fornitore':3,'id_persona_referente':2}
        self.run(call(a,2,{'fornitore':[supplier],'fornitura':[dict(id_fornitura=1,stato_record='ritirato'),supply],'copertura_asset':[dict(id_copertura_asset=1,stato_record='ritirato'),dict(id_copertura_asset=3,id_fornitura=3,id_asset=4,stato_record='attivo',funzione='Nuova fornitura')]}))
        for r,expected in [(2,'V-CLOUD-A'),(3,'V-CLOUD-B')]:
            self.eq(f"SELECT v.codice FROM pw19.copertura_asset_a({a},{r}) c JOIN pw19.fornitura_a({a},{r}) f USING(id_azienda,id_fornitura) JOIN pw19.fornitore_a({a},{r}) v USING(id_azienda,id_fornitore) WHERE c.id_asset=4 AND c.stato_record='attivo' AND f.stato_record='attivo'",expected)
        self.eq(f'SELECT count(*) FROM pw19.fornitore_a({a},3) WHERE contesto_modificato_in=3',3)

    def review_after_email(self):
        a=self.fresh();self.run(call(a,2,{'persona':[dict(id_persona=2,email_professionale='nuova@example.test')]}));self.run(call(a,3,{},demo(a)[1]))
        self.eq(f"SELECT bool_and(stato_esame='esaminato' AND contesto_modificato_in=1) FROM pw19.fornitore_a({a},4)",'t')

    def rollback_general(self):
        p=self.run('BEGIN;'+call(1,2,{},general=True)+"SELECT count(*) FROM pw19.fornitore_a(1,3) WHERE contesto_modificato_in=3 AND stato_esame='da_riesaminare';ROLLBACK;")
        assert p.stdout.strip().splitlines()[-1]=='2',p.stdout

    def support_invalidation(self):
        self.rollback_eq({'supporto':[dict(id_supporto=1,funzione='Uso cambiato')]},"SELECT (SELECT data_valutazione IS NULL AND riferimento_evidenza IS NULL FROM pw19.asset_a(1,3) WHERE id_asset=1) AND (SELECT data_valutazione IS NOT NULL FROM pw19.asset_a(1,2) WHERE id_asset=1) AND (SELECT data_valutazione IS NULL FROM pw19.servizio_a(1,3) WHERE id_servizio=1)",'t')

    def cpv_rows(self):
        return [dict(id_fornitura_cpv=i,id_fornitura=1,edizione_cpv='CELEX-02002R2195-20220710',codice_completo=code,stato_record='attivo',motivazione_pertinenza='Il contratto simulato comprende '+label) for i,code,label in [(1,'72300000-8','servizi dati'),(2,'72400000-4','servizi Internet')]]

    def cpv(self):
        self.rollback_eq({'fornitura_cpv':self.cpv_rows(),'fornitura':[dict(id_fornitura=1,stato_cpv='classificato')],'copertura_asset':[dict(id_copertura_asset=2,id_fornitura=1,id_asset=3,stato_record='attivo',funzione='Gestione dati')]},"SELECT (SELECT count(*) FROM pw19.fornitura_cpv_a(1,3))=2 AND (SELECT count(*) FROM pw19.copertura_asset_a(1,3))=2",'t')

    def cpv_na(self):
        for change in [{'fornitura':[dict(id_fornitura=1,stato_cpv='non_applicabile',motivo_cpv=None)]},{'fornitura':[dict(id_fornitura=1,stato_cpv='non_applicabile',motivo_cpv='Motivo simulato')],'fornitura_cpv':self.cpv_rows()}]:
            self.rollback_eq(change,"SELECT count(*) FROM pw19.diagnostica(1,3) WHERE regola='V11_CPV' AND id=1",1)

    def diamond(self):
        # 2→1, 2→3, 1→4, 3→4; sostituzione atomica dei due archi non compatibili.
        change={'dipendenza_asset':[dict(id_dipendenza_asset=2,stato_record='ritirato'),dict(id_dipendenza_asset=4,id_dipendente=2,id_necessario=1,stato_record='attivo',natura='dati',descrizione='Diamante'),dict(id_dipendenza_asset=5,id_dipendente=1,id_necessario=4,stato_record='attivo',natura='dati',descrizione='Diamante')]}
        self.rollback_eq(change,"SELECT count(*) FROM pw19.diagnostica(1,3) WHERE regola='V02_CICLO'",0)

    def cycle(self):
        data=demo()[0]['asset'][0]
        change={'asset':[{**data,'id_asset':8,'codice':'A-X'},{**data,'id_asset':9,'codice':'A-Y'}],'dipendenza_asset':[dict(id_dipendenza_asset=8,id_dipendente=8,id_necessario=9,stato_record='attivo',natura='dati',descrizione='Ciclo separato'),dict(id_dipendenza_asset=9,id_dipendente=9,id_necessario=8,stato_record='attivo',natura='dati',descrizione='Ciclo separato')]}
        self.rollback_eq(change,"SELECT string_agg(id::text,',' ORDER BY id) FROM pw19.diagnostica(1,3) WHERE regola='V02_CICLO'",'8,9')

    def graph_history(self):
        a=self.fresh();self.run(call(a,2,{'dipendenza_asset':[dict(id_dipendenza_asset=1,stato_record='ritirato'),dict(id_dipendenza_asset=4,id_dipendente=3,id_necessario=5,stato_record='attivo',natura='dati',descrizione='Solo nuova revisione')]}))
        for r in [2,3]:
            self.eq(f"WITH RECURSIVE e AS (SELECT * FROM pw19.dipendenza_asset_a({a},{r}) WHERE stato_record='attivo'), w(n) AS (SELECT 2 UNION SELECT id_necessario FROM e JOIN w ON id_dipendente=n) SELECT count(*) FROM w WHERE n=5",0)

    def permissions(self):
        for sql in ["UPDATE pw19.asset SET codice='X' WHERE id_azienda=1",'DELETE FROM pw19.persona','TRUNCATE pw19.revisione',"INSERT INTO pw19.azienda VALUES(999,'NO')",'SELECT pw19._validate(\'{}\',1)','SET ROLE pw19_owner']:
            self.negative(sql,'42501')
        # Oggetti temporanei omonimi non mascherano lo schema fidato.
        self.eq("CREATE TEMP TABLE revisione(id_azienda int,numero_revisione int); SELECT count(*) FROM pw19.asset_a(1,2)",5)

    def immutable(self):
        for sql in ["UPDATE pw19.macroarea SET denominazione='X'",'DELETE FROM pw19.asset_versione','TRUNCATE pw19.revisione CASCADE']:
            self.negative('SET ROLE pw19_owner;'+sql,'55000','PW10',role='admin')

    # Due connessioni scrivono sulla stessa azienda: la seconda attende e poi
    # riceve un conflitto. Nel frattempo un’altra azienda deve poter procedere.
    def concurrency(self):
        a=self.fresh(); b=self.fresh()
        cmd=[str(self.bin/'psql'),'-X','-qAt','-v','ON_ERROR_STOP=1','-v','VERBOSITY=verbose','-U',self.client,'-d',self.db]
        first=subprocess.Popen(cmd,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,env={**self.env,'PGAPPNAME':'pw19-concurrency-a'})
        competing={'incarico_asset':[dict(id_incarico_asset=1,stato_record='ritirato'),dict(id_incarico_asset=90,id_asset=1,id_persona=2,ruolo='responsabile_principale',stato_record='attivo',descrizione_mandato='Cambio concorrente')]}
        first.stdin.write('BEGIN;'+call(a,2,competing));first.stdin.write('\n');first.stdin.flush()
        # Attende un fatto osservabile, non una durata presunta.
        deadline=time.monotonic()+10
        while time.monotonic()<deadline:
            if self.run("SELECT count(*) FROM pg_stat_activity WHERE application_name='pw19-concurrency-a' AND state='idle in transaction'",role='admin').stdout.strip()=='1':break
            time.sleep(.05)
        else:raise AssertionError('prima sessione non pronta')
        try:
            self.eq(f'SELECT max(numero_revisione) FROM pw19.revisione WHERE id_azienda={a}',2)
            self.run("SET statement_timeout='1000ms';"+call(b,2,{'persona':[dict(id_persona=2,email_professionale='altra@example.test')]}))
            second=subprocess.Popen(cmd,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,env={**self.env,'PGAPPNAME':'pw19-concurrency-b'})
            second.stdin.write(call(a,2,competing));second.stdin.write('\n');second.stdin.flush()
            deadline=time.monotonic()+5
            while time.monotonic()<deadline:
                if self.run("SELECT count(*) FROM pg_stat_activity WHERE application_name='pw19-concurrency-b' AND wait_event_type='Lock'",role='admin').stdout.strip()=='1':break
                time.sleep(.05)
            else:raise AssertionError('seconda sessione non bloccata dal lock')
            first.stdin.write('COMMIT;\n');first.stdin.close();first.wait(timeout=10)
            assert first.returncode==0,first.stderr.read()
            second.stdin.close();second.wait(timeout=10);err=second.stderr.read()
            assert second.returncode and '40001' in err and 'PW_CONFLICT' in err,err
            self.eq(f"SELECT id_persona FROM pw19.incarico_asset_a({a},3) WHERE id_asset=1 AND ruolo='responsabile_principale' AND stato_record='attivo'",2)
        finally:
            if first.poll() is None:first.kill();first.wait()
            if 'second' in locals() and second.poll() is None:second.kill();second.wait()

    def complete(self):
        # Il piccolo perimetro BETA ha nessuna fornitura e tutti gli altri requisiti di completezza.
        self.eq('SELECT pw19.verifica_completezza(2,2)','t')

    def dossiers(self):
        known={'sha256:'+hashlib.sha256(p.read_bytes()).hexdigest() for p in (ROOT/'sql/seed/demo/dossier').glob('*.json')}
        rows=json.loads(self.value("SELECT json_agg(ref) FROM (SELECT riferimento_evidenza ref FROM pw19.asset_versione WHERE id_azienda IN (1,2) UNION SELECT riferimento_evidenza FROM pw19.servizio_versione WHERE id_azienda IN (1,2) UNION SELECT riferimento_evidenza FROM pw19.fornitore_versione WHERE id_azienda IN (1,2)) x WHERE ref IS NOT NULL"))
        assert set(rows)<=known,set(rows)-known
        return f'{len(set(rows))} riferimenti risolti'

    def finish(self):
        report={'data_registrazione':datetime.now(ZoneInfo('Europe/Rome')).date().isoformat(),'natura':'test reali PostgreSQL; non test CSV o conformita normativa','ambiente':{'os':platform.platform(),'postgres':self.run('SELECT version()',role='admin').stdout.strip()},'totale':len(self.results),'superati':sum(x['esito']=='superato' for x in self.results),'test':self.results,'sha256':{str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for folder in ['sql','scripts','tests'] for p in (ROOT/folder).rglob('*') if p.is_file() and p.suffix in ('.sql','.py','.json') and '__pycache__' not in p.parts}}
        path=ROOT/self.args.report;path.parent.mkdir(parents=True,exist_ok=True);path.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
        print(f"{report['superati']}/{report['totale']} superati; rapporto {path}")
        return report['superati']==report['totale']

    # Elimina soltanto DB e LOGIN con il suffisso casuale creato da questa suite.
    def cleanup(self):
        self.run(f'DROP DATABASE IF EXISTS {self.db} WITH (FORCE);',role='admin',db='postgres',check=False)
        self.run(f'DROP ROLE IF EXISTS {self.client};',role='admin',db='postgres',check=False)


def main():
    p=argparse.ArgumentParser();p.add_argument('--pg-bin',required=True);p.add_argument('--host',required=True);p.add_argument('--port',type=int,default=5432);p.add_argument('--report',default='.tmp/test_database.json');args=p.parse_args()
    s=Suite(args)
    try:s.setup();s.tests();ok=s.finish()
    finally:s.cleanup()
    return 0 if ok else 1


if __name__=='__main__':sys.exit(main())
