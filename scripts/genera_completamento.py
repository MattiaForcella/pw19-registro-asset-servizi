#!/usr/bin/env python3
"""Prosecuzione facoltativa ALFA r2 -> r4; conserva il campione diagnostico storico."""
from genera_demo import ROOT, call, dossier

DATE = '2026-12-06'  # data dichiarata del caso simulato, non durata di lavoro
EDITION = 'CELEX-02002R2195-20220710'


# r3 completa le lacune e rende necessari nuovi esami. r4 applica i dossier
# riferiti a r3: inserirli nella stessa revisione del cambiamento sarebbe prematuro.
def completion(write=False):
    evidence = dossier('alfa-completamento-ci-cpv-r3.json', {
        'azienda': 'ALFA', 'data_dichiarata': DATE, 'metodo': 'CI-1/v1',
        'asset': {'A-MKT': [2, 2, 2]},
        'scenario': 'Postazione marketing isolata dai servizi produttivi censiti; indisponibilita nel turno di 8 ore ritarda soltanto materiale promozionale.',
        'motivazione': 'Contenuti promozionali ricostruibili da copia; nessun dato riservato oltre le bozze interne; alterazioni rilevabili prima della pubblicazione.',
        'cpv': {'F-CLOUD-A': ['72300000-8', '72400000-4'], 'F-LOG': ['60100000-9']},
        'oggetto_F_LOG': 'Trasporto stradale refrigerato di prodotti alimentari; esclusi deposito e noleggio veicoli.',
        'fonte_cpv': 'https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX%3A02002R2195-20220710',
        'limite': 'Scelte didattiche per il caso dichiarato; nessuna valutazione aziendale o approvazione umana reale.'}, write)
    changes = {
        'asset': [dict(id_asset=5, a=2,
            scenario_impatto='Postazione marketing isolata: ritardo materiale promozionale nel turno di 8 ore',
            motivazione_ci='Bozze interne ricostruibili; alterazioni verificabili prima della pubblicazione; nessun servizio produttivo censito dipendente',
            data_valutazione=DATE, riferimento_evidenza=evidence)],
        'fornitura': [dict(id_fornitura=1, stato_cpv='classificato'),
            dict(id_fornitura=2, stato_cpv='classificato',
                 oggetto='Trasporto stradale refrigerato di prodotti alimentari',
                 descrizione='Prestazione simulata: trasporto su strada; esclusi deposito e noleggio veicoli')],
        'fornitura_cpv': [dict(id_fornitura_cpv=i, id_fornitura=f, edizione_cpv=EDITION,
            codice_completo=c, stato_record='attivo', motivazione_pertinenza=m)
            for i,f,c,m in [(1,1,'72300000-8','Componente servizi dati esplicita nella fornitura'),
                           (2,1,'72400000-4','Componente accesso Internet esplicita nella fornitura'),
                           (3,2,'60100000-9','Trasporto di merci su strada; non deposito o noleggio')]]}
    reviews = []
    for fid,ict,impact in [(1,'si','no'),(2,'no','si')]:
        ev = dossier(f'alfa-esame-{fid}-r3.json', {
            'azienda':'ALFA','revisione_esaminata':3,'fornitore':fid,'forniture':[fid],
            'criterio_ict':ict,'criterio_impatto':impact,
            'motivazione':'Riesame del contesto r3, incluse classificazioni CPV e precisazione del trasporto stradale; criteri del caso simulato confermati.',
            'limite':'Nessuna attestazione di conformita o approvazione reale'},write)
        reviews.append(dict(id_fornitore=fid,revisione_esaminata=3,forniture=[fid],
            criterio_ict=ict,criterio_impatto=impact,
            motivazione_ict='Servizi dati e Internet ICT' if fid==1 else 'Trasporto stradale: nessuna componente ICT acquistata nel caso',
            motivazione_impatto='Alternativa disponibile nel caso simulato' if fid==1 else 'Interruzione del trasporto refrigerato compromette le consegne del turno simulato',
            data_esame=DATE,riferimento_evidenza=ev))
    return changes,reviews


if __name__ == '__main__':
    changes,reviews=completion(True)
    sql=['\\set ON_ERROR_STOP on',
         '-- Generato da scripts/genera_completamento.py. Richiede ALFA alla revisione 2.',
         '-- Con l’autocommit attivo, ogni chiamata a scrivi_revisione viene eseguita in una transazione separata.',
         '-- Una riesecuzione non riparte automaticamente.',
         'SET ROLE pw19_writer;',
         call(1,2,changes,pretty=True,reason='Completamento didattico CI e CPV'),
         call(1,3,{},reviews,pretty=True,reason='Riesame simulato dei fornitori sul contesto r3'),
         'RESET ROLE;']
    (ROOT/'sql/seed/demo/002_alfa_completa.sql').write_text('\n'.join(sql)+'\n')
