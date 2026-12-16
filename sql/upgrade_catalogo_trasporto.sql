\set ON_ERROR_STOP on
-- Estensione una tantum per DB già installati prima del completamento ALFA.
-- Nessun aggiornamento o cancellazione di cataloghi/storia esistenti.
BEGIN;
SET ROLE pw19_owner;
INSERT INTO pw19.codice_cpv VALUES
 ('CELEX-02002R2195-20220710','60100000-9','Road transport services');
RESET ROLE;
COMMIT;
