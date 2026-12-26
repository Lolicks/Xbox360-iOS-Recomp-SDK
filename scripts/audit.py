import ast,json,re,subprocess,struct
from pathlib import Path
from xex import parse
files=subprocess.check_output(['git','ls-files','-z']).decode().split('\0')[:-1]
lock=json.loads(Path('third_party/lock.json').read_text())
assert len(lock)>=14
for dep in lock.values():
    assert re.fullmatch('[0-9a-f]{40}',dep['commit'])
for f in files:
    assert not f.lower().endswith(('.xex','.ipa','.p12','.mobileprovision','.pem','.iso')),f
    if f.endswith('.py'): ast.parse(Path(f).read_text())
    if f.endswith('.sh'): subprocess.run(['bash','-n',f],check=True)
    if f.startswith('.github/workflows/'):
        for ref in re.findall(r'uses: (\S+)',Path(f).read_text()):
            assert ref.startswith('./') or re.fullmatch(r'actions/[\w-]+@[0-9a-f]{40}',ref),ref
sample=struct.pack('>4s7I',b'XEX2',0,32,0,0,1,0x10100,0x20000)
assert parse(sample)['entry']==0x20000
for invalid in [sample[:-1],bytes(32)]:
    try: parse(invalid)
    except ValueError: continue
    raise AssertionError('malformed XEX2')
print('Reviewed',len(files),'paths and',len(lock),'source pins')
