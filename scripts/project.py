import argparse,json,re,shutil,subprocess,sys
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('action',choices=['new','lift','inspect'])
p.add_argument('name')
a=p.parse_args()
if not re.fullmatch('[a-zA-Z0-9_-]+',a.name): p.error('invalid name')
root=Path(__file__).resolve().parents[1]
folder=root/'projects'/a.name
if a.action=='new':
    shutil.copytree(root/'templates',folder)
    print(folder)
else:
    cfg=json.loads((folder/'project.json').read_text())
    out=root/'build'/'projects'/a.name
    out.mkdir(parents=True,exist_ok=True)
    if a.action=='inspect':
        with (out/'metadata.json').open('w') as f:
            subprocess.run([sys.executable,root/'scripts/xex.py',folder/'input.xex'],stdout=f,check=True)
    else:
        if cfg['format']!='raw-ppc-be': p.error('unsupported format')
        subprocess.run([sys.executable,root/'recompiler/lift.py',folder/cfg['text'],'--base',cfg['base'],'--output',out],check=True)
