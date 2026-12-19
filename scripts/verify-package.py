"""Independently extract the actual setup and compare every payload member."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

archiver=shutil.which('7z')
if not archiver: raise SystemExit('7-Zip is required to verify the NSIS payload')
archiver=str(Path(archiver).resolve())
directory=Path(sys.argv[1]).resolve()
manifest=json.loads((directory/'payload-manifest.json').read_text(encoding='utf-8'))
offer=json.loads((directory/'manifest.json').read_text(encoding='utf-8'))
setup=directory/f"PdfCraft-Scanner-{offer['version']}-Setup.exe"
if setup.stat().st_size!=offer['size'] or hashlib.sha256(setup.read_bytes()).hexdigest()!=offer['sha256']:
    raise SystemExit('Setup differs from the release manifest')
subprocess.run([archiver,'t','-tNsis',str(setup)],check=True,stdout=subprocess.DEVNULL)
with tempfile.TemporaryDirectory(prefix='scanner-archive-') as name:
    target=Path(name)
    subprocess.run([archiver,'x','-tNsis','-y',f'-o{target}',str(setup)],check=True,stdout=subprocess.DEVNULL)
    files={p.relative_to(target).as_posix() for p in target.rglob('*') if p.is_file()
           and '$PLUGINSDIR' not in p.parts and p.name!='Uninstall.exe'}
    if files!=set(manifest): raise SystemExit('Unexpected or missing installer member')
    for relative,expected in manifest.items():
        data=(target/relative).read_bytes()
        if len(data)!=expected['bytes'] or hashlib.sha256(data).hexdigest()!=expected['sha256']:
            raise SystemExit('Extracted file mismatch: '+relative)
    if not (target/'Uninstall.exe').is_file(): raise SystemExit('Missing uninstaller')
    if any('PdfCraftData' in p or 'Recovery' in p or p.endswith(('.pem','.pfx','.ron')) for p in files):
        raise SystemExit('Private state entered the package')
result={'archive_integrity':True,'all_payload_hashes_match':True,'payload_files':len(manifest),
        'private_state_absent':True,'sha256':offer['sha256'],'version':offer['version']}
(directory/'archive-checks.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result))
