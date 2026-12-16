#!/usr/bin/env python3
"""Genera DDL, letture tipizzate e metadati API dalla specifica logica autorevole."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCHEMA = json.loads((ROOT / 'docs/schema-relazionale/schema.json').read_text())
REL = {r['name']: r for r in SCHEMA['relations']}
FAMILIES = [f['identity'] for f in SCHEMA['families']]


def literal(value):
    return "'" + value.replace("'", "''") + "'"


def datatype(c):
    n = c['name']
    if n.startswith('id_') or n in ('numero_revisione', 'contesto_modificato_in'):
        return 'integer'
    if n in ('c', 'i', 'a'):
        return 'smallint'
    if n.startswith('data_'):
        return 'date'
    if n == 'registrata_il':
        return 'timestamptz'
    return 'text'


# Traduce i domini della specifica in tipi e CHECK locali. I vincoli fra schede
# della stessa fotografia sono invece controllati dall’API in 002_api.sql.
def column_sql(c):
    n, typ, domain = c['name'], datatype(c), c['domain']
    checks = []
    if typ == 'integer':
        checks.append(f'{n}>0')
    if n in ('c', 'i', 'a'):
        checks.append(f'{n} BETWEEN 1 AND 4')
    if typ == 'text':
        checks.append(f"btrim({n})<>''")
    if ' | ' in domain:
        values = domain.split(';')[0].split('.')[0].split(' | ')
        checks.append(f'{n} IN ({", ".join(literal(x.strip()) for x in values)})')
    if n == 'paese':
        checks.append(f"{n} ~ '^[A-Z]{{2}}$'")
    if n == 'codice_completo':
        checks.append(f"{n} ~ '^[0-9]{{8}}-[0-9]$'")
    if n == 'riferimento_evidenza':
        checks.append(f"{n} ~ '^sha256:[0-9a-f]{{64}}$'")
    return f'{n} {typ}' + ('' if c['nullable'] else ' NOT NULL') + ''.join(f' CHECK ({x})' for x in checks)


def generate():
    out = ['-- Generato da scripts/genera_sql.py; modificare il generatore, non questo file.',
           'SET search_path = pw19, pg_catalog;',
           "CREATE FUNCTION _immutabile() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pw19, pg_temp AS $$ BEGIN RAISE EXCEPTION 'PW10 archivio immutabile' USING ERRCODE='55000'; END $$;"]
    for r in REL.values():
        n = r['name']
        fields = [column_sql(c) for c in r['columns']]
        fields += ['PRIMARY KEY (' + ', '.join(r['primary_key']) + ')']
        fields += ['UNIQUE (' + ', '.join(k) + ')' for k in r['candidate_keys'] if k != r['primary_key']]
        if n.startswith('dipendenza_') and r['kind'] == 'identita':
            fields += ['CHECK (id_dipendente <> id_necessario)']
        if n in ('azienda_versione', 'fornitore_versione'):
            fields += ["CHECK ((stato_fiscale='noto') = (identificativo_fiscale IS NOT NULL))",
                       "CHECK (stato_fiscale<>'non_applicabile' OR motivo_assenza IS NOT NULL)"]
        if n == 'fornitore_versione':
            fields += ['CHECK (contesto_modificato_in<=numero_revisione)',
                       "CHECK (criterio_ict='da_valutare' OR motivazione_ict IS NOT NULL)",
                       "CHECK (criterio_impatto='da_valutare' OR motivazione_impatto IS NOT NULL)",
                       "CHECK (stato_esame<>'esaminato' OR (criterio_ict<>'da_valutare' AND criterio_impatto<>'da_valutare' AND data_esame IS NOT NULL AND riferimento_evidenza IS NOT NULL))"]
        out += [f'-- {n}: ' + ('identità stabile, separata dai dati che cambiano.' if r['kind']=='identita' else 'versioni successive; le righe precedenti si conservano.' if n.endswith('_versione') else 'catalogo o registro condiviso dalle letture del modello.') ]
        out += [f'CREATE TABLE {n} (\n  ' + ',\n  '.join(fields) + '\n);',
                f'CREATE TRIGGER immutabile BEFORE UPDATE OR DELETE OR TRUNCATE ON {n} FOR EACH STATEMENT EXECUTE FUNCTION _immutabile();']
        for c in r['columns']:
            out += [f"COMMENT ON COLUMN {n}.{c['name']} IS {literal(c['domain'])};"]
    # Le FK si aggiungono dopo tutte le tabelle, così i riferimenti trovano già la destinazione.
    for r in REL.values():
        for i, fk in enumerate(r['foreign_keys'], 1):
            out += [f"ALTER TABLE {r['name']} ADD CONSTRAINT fk_{r['name']}_{i} FOREIGN KEY ({', '.join(fk['columns'])}) REFERENCES {fk['target']} ({', '.join(fk['target_columns'])}) MATCH SIMPLE;"]
    # La PK (azienda,identità,r) serve lookup e lettura backward; indice separato per tutte le versioni di r.
    for t in FAMILIES:
        if t != 'azienda':
            out += [f'CREATE INDEX {t}_versione_revisione_idx ON {t}_versione (id_azienda,numero_revisione);']
    out += ["CREATE FUNCTION _require_revision(a integer,r integer) RETURNS boolean LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN IF NOT EXISTS (SELECT FROM pw19.revisione WHERE id_azienda=a AND numero_revisione=r) THEN RAISE EXCEPTION 'PW_REV revisione inesistente' USING ERRCODE='22023'; END IF; RETURN true; END $$;"]
    # La stessa specifica alimenta letture e API: identità immutabili, campi versionati e riferimenti.
    meta = {}
    for t in FAMILIES:
        ident, version = REL[t], REL[t+'_versione']
        ic = [c['name'] for c in ident['columns']]
        vc = [c['name'] for c in version['columns']]
        pk = ident['primary_key']
        fields = [f'i.{c}' for c in ic] + [f'v.{c}' for c in vc if c not in pk]
        out += [f"CREATE VIEW {t}_storia AS SELECT {', '.join(fields)} FROM {t} i JOIN {t}_versione v USING ({', '.join(pk)});"]
        out += [f'-- {t}_a: ultima versione di ciascuna identità non successiva a r.',
                '-- Il filtro attivo/ritirato va applicato DOPO questa scelta, per non far riapparire versioni vecchie.']
        out += [f"CREATE FUNCTION {t}_a(a integer,r integer) RETURNS SETOF {t}_storia LANGUAGE plpgsql STABLE SET search_path = pg_catalog,pw19,pg_temp AS $$ BEGIN PERFORM pw19._require_revision($1,$2); RETURN QUERY SELECT DISTINCT ON ({', '.join(pk)}) * FROM pw19.{t}_storia WHERE id_azienda=$1 AND numero_revisione<=$2 ORDER BY {', '.join(pk)},numero_revisione DESC; END $$;"]
        out += [f"CREATE VIEW {t}_corrente AS SELECT s.* FROM (SELECT id_azienda,max(numero_revisione) r FROM revisione GROUP BY id_azienda) a CROSS JOIN LATERAL {t}_a(a.id_azienda,a.r) s;"]
        meta[t] = {'id': pk[-1], 'identity': ic, 'version': vc,
                   'columns': ic+[x for x in vc if x not in ic],
                   'references': [{'column': fk['columns'][-1], 'target': fk['target']} for fk in ident['foreign_keys'] if fk['target'] != 'azienda']}
    out += [f"CREATE FUNCTION _meta() RETURNS jsonb LANGUAGE sql IMMUTABLE AS $$ SELECT {literal(json.dumps(meta))}::jsonb $$;"]
    out += [f"CREATE FUNCTION _uniqueness() RETURNS jsonb LANGUAGE sql IMMUTABLE AS $$ SELECT {literal(json.dumps(SCHEMA['conditional_uniqueness'][:9]))}::jsonb $$;"]
    (ROOT/'sql/migrations/001_schema.sql').write_text('\n\n'.join(out)+'\n')


if __name__ == '__main__':
    generate()
