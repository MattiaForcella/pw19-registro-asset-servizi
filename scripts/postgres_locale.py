#!/usr/bin/env python3
"""Ambiente PostgreSQL locale riproducibile, privo di TCP; nessun avvio al login."""
import argparse
import hashlib
import os
import subprocess
import sys
from pathlib import Path

VERSION='18.7'
SHA256='441dfae4280cae3e0425e5f876f80559fb0731c140f1aae22b3e5a54d0411bfd'
URL=f'https://ftp.postgresql.org/pub/source/v{VERSION}/postgresql-{VERSION}.tar.bz2'


def run(cmd,**kwargs):
    print('Esecuzione:',cmd[0],flush=True)
    subprocess.run([str(x) for x in cmd],check=True,**kwargs)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('azione',choices=['build','init','start','stop','status'])
    p.add_argument('--root',default=str(Path(__file__).resolve().parents[1]/'.tmp/postgresql'))
    p.add_argument('--pg-bin',help='Binari già disponibili, in alternativa alla build locale')
    p.add_argument('--port',type=int,default=55439)
    args=p.parse_args();root=Path(args.root).resolve()
    root.mkdir(parents=True,exist_ok=True,mode=0o700)
    binary=Path(args.pg_bin).resolve() if args.pg_bin else root/'install/bin'
    data=root/'data';socket=root/'socket'
    if len(str(socket).encode())>85:
        raise SystemExit('Percorso socket troppo lungo: scegliere --root /tmp/pw19-locale')
    # La versione e l’impronta sono fissate per riprodurre l’ambiente verificato.
    # La build scrive solo nella directory indicata e richiede compilatore e rete.
    if args.azione=='build':
        archive=root/f'postgresql-{VERSION}.tar.bz2'
        if not archive.exists():run(['curl','--fail','--location','--max-time','120',URL,'-o',archive])
        actual=hashlib.sha256(archive.read_bytes()).hexdigest()
        if actual!=SHA256:raise SystemExit('SHA256 sorgente diverso da quello verificato; nessuna estrazione')
        source=root/f'postgresql-{VERSION}'
        if not source.exists():run(['tar','-xjf',archive,'-C',root])
        with (root/'build.log').open('w') as log:
            run([source/'configure',f'--prefix={root / "install"}','--without-icu','--without-readline','--without-zlib'],cwd=source,stdout=log,stderr=subprocess.STDOUT)
            run(['make','-j4'],cwd=source,stdout=log,stderr=subprocess.STDOUT)
            run(['make','install'],cwd=source,stdout=log,stderr=subprocess.STDOUT)
        run([binary/'postgres','--version'])
    # trust è limitato al laboratorio locale: socket privato e nessun listener TCP.
    # Una directory dati già esistente viene rifiutata, mai inizializzata di nuovo.
    elif args.azione=='init':
        if data.exists():raise SystemExit('Directory dati già presente: nessun reset automatico')
        socket.mkdir(mode=0o700,exist_ok=True);socket.chmod(0o700)
        run([binary/'initdb','-D',data,'-A','trust','--encoding=UTF8','--locale=C'])
    elif args.azione=='start':
        run([binary/'pg_ctl','-D',data,'-l',root/'server.log','-o',f'-k "{socket}" -p {args.port} -h ""','start'])
    elif args.azione=='stop':run([binary/'pg_ctl','-D',data,'-m','fast','stop'])
    else:run([binary/'pg_ctl','-D',data,'status'])


if __name__=='__main__':
    try:main()
    except subprocess.CalledProcessError as e:sys.exit(e.returncode)
