#!/usr/bin/env python3
"""Verifica bytes, quoting/null, conteggi, intestazioni e azienda/revisione PW19-R1."""
import argparse
from esporta import verify_package
# Uso: python3 scripts/verifica_pacchetto.py DIRECTORY. Non modifica il pacchetto;
# un errore termina il comando con esito non zero, mostrando la causa.
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('directory');a=p.parse_args()
    m,_=verify_package(a.directory);print('Verificati',len(m['file']),'file;',m['esito'])
