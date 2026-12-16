#!/usr/bin/env python3
"""Proiezioni PW19-R1: definizioni autorevoli; genera SQL, grant e tracciato."""
import json
from genera_sql import ROOT, REL, datatype

# Un’unica descrizione alimenta query SQL, permessi e tracciato CSV.
# Le chiavi servono all’esportatore per ordinare stabilmente le righe.
PROJECTIONS=[]
def add(name,family,fields,extra=(),joins='',where="x.stato_record='attivo'",keys=None):
    types={c['name']:datatype(c) for t in (family,family+'_versione') if t in REL for c in REL[t]['columns']}
    cols=[('id_azienda','integer','$1'),('revisione','integer','$2')]
    cols += [(c,types[c],'x.'+c) for c in fields.split()]
    cols += list(extra)
    PROJECTIONS.append(dict(name=name,columns=cols,keys=keys or [fields.split()[0]],query=f"SELECT {', '.join(e+' AS '+n for n,t,e in cols)} FROM pw19.{family}_a($1,$2) x {joins} WHERE {where}"))

ci="pw19._ci_completo(to_jsonb(x))"
add('x01_asset_critici','asset','id_asset codice nome tipo c i a scenario_impatto motivazione_ci data_valutazione riferimento_evidenza',[
 ('metodo_ci','text',"'CI-1/v1'::text"),('criticita','smallint','greatest(x.c,x.i,x.a)'),('id_responsabile_principale','integer','ia.id_persona')],
 "LEFT JOIN pw19.incarico_asset_a($1,$2) ia ON ia.id_asset=x.id_asset AND ia.stato_record='attivo' AND ia.ruolo='responsabile_principale'",
 f"x.stato_record='attivo' AND x.stato_operativo='in_esercizio' AND {ci} AND greatest(x.c,x.i,x.a)>=3")
add('x02_servizi','servizio','id_servizio codice nome descrizione natura destinatari stato_operativo id_macroarea categoria_assegnata data_valutazione motivazione_categoria riferimento_evidenza',[
 ('edizione_modello','text','m.edizione_modello'),('codice_macroarea','text','m.codice_macroarea'),('macroarea','text','m.denominazione'),('categoria_preassegnata','text','m.categoria_preassegnata')],
 'LEFT JOIN pw19.macroarea m ON m.id_macroarea=x.id_macroarea')
add('x03_fornitori','fornitore','id_fornitore codice denominazione paese identificativo_fiscale stato_fiscale motivo_assenza criterio_ict criterio_impatto motivazione_ict motivazione_impatto data_esame riferimento_evidenza stato_esame contesto_modificato_in',[
 ('esito_derivato','text','pw19._rilevanza(to_jsonb(x))'),('esito_aggiornato','text',"CASE WHEN x.stato_esame='esaminato' THEN pw19._rilevanza(to_jsonb(x)) ELSE 'ignoto' END")])
add('x04_forniture','fornitura','id_fornitura codice id_fornitore oggetto descrizione natura stato_operativo riferimento_accordo stato_cpv motivo_cpv id_persona_referente')
add('x05_cpv_forniture','fornitura_cpv','id_fornitura_cpv id_fornitura edizione_cpv codice_completo motivazione_pertinenza',[
 ('denominazione_cpv','text','c.denominazione')],
 'JOIN pw19.codice_cpv c ON c.edizione_cpv=x.edizione_cpv AND c.codice_completo=x.codice_completo')
for kind in ['asset','servizio']:
    plural='asset' if kind=='asset' else 'servizi'
    add('x06_coperture_'+plural,'copertura_'+kind,f'id_copertura_{kind} id_fornitura id_{kind} funzione condizioni')
add('x07_supporti','supporto','id_supporto id_servizio id_asset funzione modalita')
for kind in ['asset','servizio']:
    plural='asset' if kind=='asset' else 'servizi'
    add('x08_dipendenze_'+plural,'dipendenza_'+kind,f'id_dipendenza_{kind} id_dipendente id_necessario natura descrizione condizione')
for kind in ['asset','servizio','azienda']:
    plural='servizi' if kind=='servizio' else kind
    fields=f'id_incarico_{kind} '+(f'id_{kind} ' if kind!='azienda' else '')+'id_persona '+('ruolo ' if kind!='servizio' else '')+'descrizione_mandato riferimento_designazione'
    add('x09_incarichi_'+plural,'incarico_'+kind,fields,[('ruolo','text',"'responsabile_principale'::text")] if kind=='servizio' else [])
# I contatti comprendono soltanto persone richiamate da incarichi o forniture attive.
# UNION elimina gli ID ripetuti senza confondere persone che condividono la stessa email.
contacts=" UNION ".join(f"SELECT q.id_persona FROM pw19.incarico_{k}_a($1,$2) q WHERE q.stato_record='attivo'" for k in ['asset','servizio','azienda'])
contacts+=" UNION SELECT q.id_persona_referente FROM pw19.fornitura_a($1,$2) q WHERE q.stato_record='attivo'"
add('x10_contatti','persona','id_persona codice nome_visualizzato email_professionale telefono_professionale id_fornitore_affiliazione',where=f"x.stato_record='attivo' AND x.id_persona IN ({contacts})")
PROJECTIONS.append(dict(name='x11_anomalie',columns=[('id_azienda','integer','$1'),('revisione','integer','$2')]+[(n,t,'x.'+n) for n,t in [('regola','text'),('tipo','text'),('id','integer'),('gravita','text'),('messaggio','text')]],keys=['regola','tipo','id','gravita','messaggio'],query='SELECT $1,$2,x.regola,x.tipo,x.id,x.gravita,x.messaggio FROM pw19.diagnostica($1,$2) x'))
add('x12_asset','asset','id_asset codice nome descrizione tipo stato_operativo regime_utilizzo nota_titolarita c i a scenario_impatto motivazione_ci data_valutazione riferimento_evidenza',[
 ('metodo_ci','text',"'CI-1/v1'::text"),('criticita','smallint',f'CASE WHEN {ci} THEN greatest(x.c,x.i,x.a) END'),
 ('esito_ci','text',f"CASE WHEN NOT {ci} THEN 'ignoto' WHEN greatest(x.c,x.i,x.a)>=3 THEN 'critico' ELSE 'non_critico' END")])

def generate():
    sql=['-- Generato da scripts/genera_estrazioni.py. Nessuna tabella aggiunta.','SET search_path=pw19,pg_catalog;']
    grants=[];contract=[]
    for p in PROJECTIONS:
        name=p['name'];cols=p['columns']
        sql.append(f'-- {name}: una riga per la chiave ' + ', '.join(p['keys']) + '.\n-- Legge la revisione richiesta; l’ordinamento finale è applicato dall’esportatore.')
        sql.append(f"CREATE FUNCTION {name}(azienda integer,r integer) RETURNS TABLE({', '.join(n+' '+t for n,t,e in cols)})\nLANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$\nBEGIN\n PERFORM pw19._require_revision($1,$2);\n RETURN QUERY {p['query']};\nEND $$;")
        grants.append(f'GRANT EXECUTE ON FUNCTION pw19.{name}(integer,integer) TO pw19_reader;')
        contract.append(dict(funzione=name,file=name+'.csv',chiave=p['keys'],colonne=[dict(nome=n,tipo=t) for n,t,e in cols]))
    sql.append('''CREATE FUNCTION fornitori_rilevanti(azienda integer,r integer)
RETURNS SETOF record LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,pw19,pg_temp AS $$
BEGIN
 PERFORM pw19._require_revision($1,$2);
 RETURN QUERY SELECT * FROM pw19.x03_fornitori($1,$2) x WHERE x.esito_aggiornato='si';
END $$;'''.replace('RETURNS SETOF record','RETURNS TABLE('+', '.join(n+' '+t for n,t,e in PROJECTIONS[2]['columns'])+')'))
    grants.append('GRANT EXECUTE ON FUNCTION pw19.fornitori_rilevanti(integer,integer) TO pw19_reader;')
    (ROOT/'sql/migrations/004_estrazioni.sql').write_text('\n\n'.join(sql)+'\n')
    (ROOT/'sql/grants_export.sql').write_text('\n'.join(grants)+'\nGRANT EXECUTE ON FUNCTION pw19.impatto_fornitore(integer,integer,integer) TO pw19_reader;\n')
    target=ROOT/'docs/estrazioni';target.mkdir(exist_ok=True)
    (target/'tracciato.json').write_text(json.dumps(dict(versione='PW19-R1',encoding='UTF-8',bom=False,separatore=',',terminatore_record='LF',null='campo vuoto non quotato',valori_non_nulli='tutti quotati; doppi apici raddoppiati',proiezioni=contract),ensure_ascii=False,indent=2)+'\n')

if __name__=='__main__':generate()
