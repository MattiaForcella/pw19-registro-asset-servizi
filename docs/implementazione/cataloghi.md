# Cataloghi e dati simulati

Gli script Python generano sempre gli stessi due file SQL di esempio e gli stessi otto dossier JSON. Le date delle valutazioni fanno parte della simulazione. PostgreSQL registra invece l’istante di ogni scrittura durante il caricamento.

## Come leggere i dati

Il primo [caricamento](../../sql/seed/demo/001_alfa_beta.sql) censisce le risorse e i servizi alla revisione 1 e registra gli esami dei fornitori alla revisione 2. ALFA ha cinque asset, tre servizi, due fornitori, due forniture e quattro persone. BETA ha un asset, un servizio, un fornitore e una persona. In BETA manca volutamente il collegamento tra il servizio e l’asset. Gli identificativi hanno significato all’interno dell’azienda. Gli identificativi fiscali hanno prefisso `SIMULATO` e gli indirizzi usano il dominio `example.test`.

Il [secondo caricamento](../../sql/seed/demo/002_alfa_completa.sql) completa la valutazione di criticità della risorsa marketing e le classificazioni delle forniture di ALFA. Alla revisione 3 occorre riesaminare entrambi i fornitori. Alla revisione 4 vengono registrati gli esami basati sulla revisione 3. Restano consultabili sia le valutazioni precedenti sia le informazioni che mancavano alla revisione 2.

I [dossier](../../sql/seed/demo/dossier/) descrivono le valutazioni simulate. Il database conserva la loro impronta SHA-256. Per conservare la storia occorre mantenere i file originari anche quando una valutazione viene aggiornata. Una nuova valutazione richiede un nuovo documento.

## Da dove provengono i codici

Il [catalogo di esempio](../../sql/seed/reference/cataloghi.sql) comprende due macroaree riprese dall’allegato 1 della determinazione ACN 155238/2026. Le sigle interne `MA-MON` e `MA-LOG` indicano rispettivamente Monitoraggio e controllo (alto) e Logistica (basso).

I codici CPV sono tratti dal [vocabolario principale degli appalti, testo consolidato al 10 luglio 2022](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX%3A02002R2195-20220710). La scelta dipende dall’oggetto della singola fornitura simulata.

| Fornitura | Componente acquistata | Codice CPV |
| --- | --- | --- |
| F-CLOUD-A | Servizi dati | 72300000-8 |
| F-CLOUD-A | Accesso a Internet | 72400000-4 |
| F-LOG | Trasporto stradale di prodotti alimentari | 60100000-9 |

Il codice del trasporto riguarda il servizio su strada. La refrigerazione è indicata nella descrizione della fornitura. I tre codici e le due macroaree coprono il caso di esempio.
