-- Esempi indipendenti di sola lettura dopo il caricamento completo di ALFA.

-- Q01. Quali asset sono critici?
SELECT codice, nome, criticita, scenario_impatto
FROM pw19.x01_asset_critici(1,4) ORDER BY criticita DESC, codice;

-- Q02. Come sono classificati i servizi?
SELECT codice, nome, categoria_assegnata
FROM pw19.x02_servizi(1,4) ORDER BY codice;

-- Q03. Quali fornitori sono rilevanti e per quale criterio?
SELECT codice, denominazione, criterio_ict, criterio_impatto
FROM pw19.fornitori_rilevanti(1,4) ORDER BY codice;

-- Q04. Quali CPV sono associati a ciascun fornitore rilevante?
SELECT * FROM pw19.profilo_acn_fornitori(1,4)
ORDER BY id_fornitore, edizione_cpv, codice_completo;

-- Q05. Quali asset e servizi dipendono direttamente dalle forniture?
WITH coperture AS (
    SELECT id_azienda, revisione, id_fornitura, 'asset' AS tipo, a.codice
    FROM pw19.x06_coperture_asset(1,4)
    JOIN pw19.x12_asset(1,4) a USING (id_azienda, revisione, id_asset)
    UNION ALL
    SELECT id_azienda, revisione, id_fornitura, 'servizio', s.codice
    FROM pw19.x06_coperture_servizi(1,4)
    JOIN pw19.x02_servizi(1,4) s USING (id_azienda, revisione, id_servizio)
)
SELECT f.codice AS fornitore, p.codice AS fornitura, c.tipo, c.codice AS risorsa
FROM coperture c
JOIN pw19.x04_forniture(1,4) p USING (id_azienda, revisione, id_fornitura)
JOIN pw19.x03_fornitori(1,4) f USING (id_azienda, revisione, id_fornitore)
ORDER BY fornitore, fornitura, tipo, risorsa;

-- Q06. Chi contattare per ciascun asset?
SELECT a.codice, i.ruolo, p.nome_visualizzato, p.email_professionale
FROM pw19.x09_incarichi_asset(1,4) i
JOIN pw19.x12_asset(1,4) a USING (id_azienda, revisione, id_asset)
JOIN pw19.x10_contatti(1,4) p USING (id_azienda, revisione, id_persona)
ORDER BY a.codice, i.ruolo, p.id_persona;

-- Q07. Come cambia la valutazione della postazione marketing?
SELECT a.revisione, a.codice, a.esito_ci, a.criticita
FROM (VALUES (2), (4)) r(numero)
CROSS JOIN LATERAL pw19.x12_asset(1,r.numero) a
WHERE a.codice = 'A-MKT' ORDER BY a.revisione;

-- Q08. Quali oggetti sono raggiungibili dal fornitore cloud?
SELECT * FROM pw19.impatto_fornitore(1,4,1)
ORDER BY tipo_oggetto COLLATE "C", id_oggetto;

-- Q09. Quali lacune bloccavano ALFA prima del completamento?
SELECT * FROM pw19.diagnostica(1,2) ORDER BY regola, tipo, id;
