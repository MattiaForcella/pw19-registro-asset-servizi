#!/usr/bin/env python3
"""Sorgente del campione minimo; emette SQL e dossier simulati identificati da SHA-256."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATE = '2026-12-04'  # data dichiarata del CASO SIMULATO, non istante del commit DB


# L’impronta è calcolata sui byte effettivi del JSON: il riferimento nel DB
# permette di riconoscere il dossier conservato. write=False evita scritture nei test.
def dossier(name, data, write=False):
    raw=(json.dumps({'simulato': True, **data}, ensure_ascii=False, indent=2)+'\n').encode()
    if write:
        path=ROOT/'sql/seed/demo/dossier'/name
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(raw)
    return 'sha256:'+hashlib.sha256(raw).hexdigest()


# Costruisce schede ed esami separati: prima si registra il censimento r1,
# poi a r2 si applicano esami riferiti a quella fotografia. Gli ID sono deterministici.
def demo(company=1, beta=False, write=False):
    prefix='BETA' if beta else 'ALFA'
    # Nome, descrizione, scenario del turno di otto ore e motivazione CI.
    assets = {
        'A-LOTTI': ('Archivio dei lotti', 'Associa le materie prime ai lotti di prodotto finito.',
                    'Un collegamento errato compromette la ricostruzione dei lotti da richiamare.',
                    'Un errore può sfuggire ai controlli di rilascio. Un fermo ritarda le verifiche del turno.'),
        'A-MES': ('Applicativo di produzione', 'Registra i consumi di materie prime sulle linee.',
                  'Un fermo interrompe la registrazione automatica dei consumi.',
                  'Le schede di linea consentono il recupero dei dati, con riconciliazione a fine turno.'),
        'A-DB': ('Motore della banca dati', 'Gestisce le transazioni del MES e dell’archivio lotti.',
                 'Una scrittura incoerente altera i legami tra consumi e prodotti finiti.',
                 'La corruzione si propaga a più registrazioni. Il ripristino sospende le verifiche del turno.'),
        'A-HOST': ('Server di produzione', 'Ospita il motore della banca dati.',
                   'Un guasto al server rende indisponibile la banca dati durante la produzione.',
                   'Il riavvio su una risorsa sostitutiva richiede tempo e una verifica di integrità.'),
        'A-MKT': ('Postazione marketing', 'Consente di preparare bozze di materiale promozionale.', None, None),
    }
    if beta:
        assets['A-LOTTI'] = ('Archivio locale BETA', 'Conserva i riferimenti dei lotti di BETA.',
                             'Un lotto errato compromette il rilascio della merce di BETA.',
                             'Il controllo manuale rallenta il turno e può lasciare inosservati errori di associazione.')
    services = {
        'S-TRAC': ('Tracciabilità', 'Ricostruisce la provenienza delle materie prime e la destinazione dei lotti.'),
        'S-QUAL': ('Controllo qualità', 'Verifica i riferimenti dei lotti prima del rilascio.'),
        'S-MAG': ('Gestione del magazzino', 'Prepara le spedizioni in base ai lotti autorizzati.'),
    }
    ev=dossier(prefix.lower()+'-classificazioni.json',{
      'azienda': prefix, 'metodo': 'CI-1/v1', 'data_dichiarata': DATE,
      'asset': {'A-LOTTI': [2,4,3]} if beta else {'A-LOTTI': [2,4,3], 'A-MES': [2,3,3], 'A-DB': [2,4,3], 'A-HOST': [2,3,3]},
      'turno_ore': 8,
      'scenari': {k: v[2] for k,v in assets.items() if v[2] and (not beta or k=='A-LOTTI')},
      'servizi': {'S-TRAC': 'alto'} if beta else {'S-TRAC': 'alto', 'S-QUAL': 'alto', 'S-MAG': 'basso'},
      'limite': 'Dossier didattico, nessuna approvazione umana o valutazione aziendale reale.'},write)
    d={
      'azienda':[dict(id_azienda=company,codice=prefix if company in (1,2) else f'TEST-{company}',stato_record='attivo',denominazione=prefix+' Alimenti simulata',paese='IT',identificativo_fiscale='SIMULATO-'+prefix,stato_fiscale='noto',settore='produzione e distribuzione alimentare',ipotesi_inquadramento='Caso simulato: media impresa autonoma, 120 ULA, fatturato 30 milioni, bilancio 20 milioni',stato_nis_dichiarato='importante',fonte_inquadramento='Ipotesi didattica da verificare rispetto alla normativa applicabile',modello_servizi='ACN-155238-2026-all1')],
      'asset':[], 'servizio':[], 'fornitore':[], 'persona':[], 'fornitura':[], 'supporto':[], 'dipendenza_asset':[], 'dipendenza_servizio':[], 'copertura_asset':[], 'copertura_servizio':[], 'incarico_asset':[], 'incarico_servizio':[]}
    for i,code,typ,scores in [(1,'A-LOTTI','dataset',(2,4,3)),(2,'A-MES','software',(2,3,3)),(3,'A-DB','software',(2,4,3)),(4,'A-HOST','risorsa_tecnica',(2,3,3)),(5,'A-MKT','dispositivo',(2,2,None))]:
        name, description, scenario, motivation = assets[code]
        d['asset'].append(dict(id_asset=i,codice=code,stato_record='attivo',nome=name,descrizione=description,tipo=typ,stato_operativo='in_esercizio',regime_utilizzo='proprio',c=scores[0],i=scores[1],a=scores[2],scenario_impatto=scenario,motivazione_ci=motivation,data_valutazione=DATE if i<5 else None,riferimento_evidenza=ev if i<5 else None))
    for i,code in [(1,'S-TRAC'),(2,'S-QUAL'),(3,'S-MAG')]:
        d['servizio'].append(dict(id_servizio=i,codice=code,stato_record='attivo',nome=services[code][0],descrizione=services[code][1],natura='servizio',destinatari='interni',stato_operativo='in_esercizio',id_macroarea=1 if i<3 else 2,categoria_assegnata='alto' if i<3 else 'basso',data_valutazione=DATE,motivazione_categoria='Categoria del sottoinsieme di catalogo documentato',riferimento_evidenza=ev))
    for i,code in [(1,'V-CLOUD-A'),(2,'V-LOG')]:
        d['fornitore'].append(dict(id_fornitore=i,codice=code,stato_record='attivo',denominazione=code+' simulato',paese='IT',stato_fiscale='noto',identificativo_fiscale='SIMULATO-FORNITORE-'+str(i),criterio_ict='da_valutare',criterio_impatto='da_valutare',stato_esame='da_valutare'))
    for i,name,aff in [(1,'Anna',None),(2,'Luca',None),(3,'Cloud',1),(4,'Log',2)]:
        d['persona'].append(dict(id_persona=i,codice='P-'+name.upper(),stato_record='attivo',nome_visualizzato=name+' Simulato',email_professionale=name.lower()+'@example.test',id_fornitore_affiliazione=aff))
    for i,code in [(1,'F-CLOUD-A'),(2,'F-LOG')]:
        d['fornitura'].append(dict(id_fornitura=i,codice=code,id_fornitore=i,stato_record='attivo',oggetto='Servizi dati e accesso Internet' if i==1 else 'Logistica refrigerata',descrizione='Servizi dati e connettività Internet per il server di produzione' if i==1 else 'Trasporto a temperatura controllata dei prodotti finiti',natura='servizio',stato_operativo='in_essere',stato_cpv='da_acquisire',id_persona_referente=i+2))
    for i,sv,asset in [(1,1,1),(2,1,2),(3,2,1)]:
        d['supporto'].append(dict(id_supporto=i,id_servizio=sv,id_asset=asset,stato_record='attivo',funzione=('Ricerca dei lotti','Registrazione dei consumi','Verifica prima del rilascio')[i-1],modalita='necessario'))
    for i,src,dst in [(1,2,3),(2,1,3),(3,3,4)]:
        d['dipendenza_asset'].append(dict(id_dipendenza_asset=i,id_dipendente=src,id_necessario=dst,stato_record='attivo',natura='dati',descrizione=('Persistenza dei consumi','Consultazione dei legami tra lotti','Esecuzione del motore sul server')[i-1]))
    d['dipendenza_servizio']=[dict(id_dipendenza_servizio=1,id_dipendente=3,id_necessario=1,stato_record='attivo',natura='informazione',descrizione='Magazzino richiede tracciabilita')]
    d['copertura_asset']=[dict(id_copertura_asset=1,id_fornitura=1,id_asset=4,stato_record='attivo',funzione='Servizi dati e accesso Internet')]
    d['copertura_servizio']=[dict(id_copertura_servizio=1,id_fornitura=2,id_servizio=3,stato_record='attivo',funzione='Logistica refrigerata')]
    for i in range(1,5):
        d['incarico_asset'].append(dict(id_incarico_asset=i,id_asset=i,id_persona=1,ruolo='responsabile_principale',stato_record='attivo',descrizione_mandato='Responsabilita di business simulata'))
    d['incarico_asset'].append(dict(id_incarico_asset=5,id_asset=3,id_persona=2,ruolo='custode_tecnico',stato_record='attivo',descrizione_mandato='Custodia tecnica simulata'))
    for i in range(1,4):
        d['incarico_servizio'].append(dict(id_incarico_servizio=i,id_servizio=i,id_persona=1,stato_record='attivo',descrizione_mandato='Responsabilita del servizio simulata'))
    # BETA riusa gli ID locali ma riduce il perimetro: verifica che le aziende
    # restino separate e fornisce un caso completo senza forniture.
    if beta:
        for t in d:
            if t not in ('azienda','asset','servizio','fornitore','persona','incarico_asset','incarico_servizio'):
                d[t]=[]
            else:d[t]=d[t][:1]
    reviews=[]
    for fid in ([1] if beta else [1,2]):
        items=[] if beta else [fid]
        evidence=dossier(prefix.lower()+f'-esame-{fid}-r1.json',{'azienda':prefix,'revisione_esaminata':1,'fornitore':fid,'forniture':items,'criterio_ict':'no' if beta or fid==2 else 'si','criterio_impatto':'si' if not beta and fid==2 else 'no','motivazione':'Valutazione simulata dei servizi censiti, inclusione di tutte le forniture non ritirate','limite':'Nessuna attestazione di conformita o approvazione reale'},write)
        reviews.append(dict(id_fornitore=fid,revisione_esaminata=1,forniture=items,criterio_ict='no' if beta or fid==2 else 'si',criterio_impatto='si' if not beta and fid==2 else 'no',motivazione_ict='Esame didattico del contenuto della fornitura',motivazione_impatto='Esame didattico delle alternative e conseguenze',data_esame=DATE,riferimento_evidenza=evidence))
    return d,reviews


# Compone una chiamata SQL alla sola API pubblica; r è la revisione attesa.
# Non esegue SQL. Il chiamante sceglie la transazione in cui inviare il testo.
def call(a,r,changes,reviews=None,reason='Scenario simulato',general=False,pretty=False):
    def lit(x):return "'"+json.dumps(x,ensure_ascii=False,indent=2 if pretty else None).replace("'","''")+"'::jsonb"
    return f"SELECT pw19.scrivi_revisione({a},{r},'{reason.replace(chr(39),chr(39)*2)}',{lit(changes)},{lit(reviews or [])},{str(general).lower()});"


if __name__=='__main__':
    sql=['\\set ON_ERROR_STOP on','-- Generato da scripts/genera_demo.py. Nessun dato reale.','-- Con l’autocommit attivo, ogni chiamata a scrivi_revisione viene eseguita in una transazione separata.','SET ROLE pw19_writer;']
    for a,beta in [(1,False),(2,True)]:
        data,reviews=demo(a,beta,True)
        sql += [call(a,0,data,pretty=True,reason='Censimento simulato ALFA/BETA'),call(a,1,{},reviews,pretty=True,reason='Esami simulati sullo snapshot numerico 1')]
    sql+=['RESET ROLE;']
    (ROOT/'sql/seed/demo/001_alfa_beta.sql').write_text('\n\n'.join(sql)+'\n')
