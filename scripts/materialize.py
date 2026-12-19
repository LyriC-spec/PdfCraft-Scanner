"""Recreate the reviewed application source from immutable upstream inputs and public patches."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

root = Path(__file__).resolve().parent.parent
config = json.loads((root/'upstream.json').read_text(encoding='utf-8'))

def command(*args, cwd=None):
    subprocess.run(args,cwd=cwd,check=True)

def checkout(repository, commit, directory):
    if repository not in ('storytold/pdfcraft','storytold/craft-i18n','storytold/craft-fonts') or not re.fullmatch('[0-9a-f]{40}',commit):
        raise SystemExit('Build input is not an immutable approved upstream commit')
    if directory.exists():
        raise SystemExit(f'Refusing to overwrite an existing checkout: {directory}')
    command('git','init','--quiet',str(directory))
    command('git','config','core.autocrlf','false',cwd=directory)
    command('git','remote','add','origin',f'https://github.com/{repository}.git',cwd=directory)
    command('git','fetch','--depth','1','origin',commit,cwd=directory)
    command('git','checkout','--detach','FETCH_HEAD',cwd=directory)
    actual=subprocess.check_output(['git','rev-parse','HEAD'],cwd=directory,text=True).strip()
    if actual!=commit: raise SystemExit('Upstream commit mismatch')

source=root/'source'
i18n=root/'craft-i18n'
checkout(config['repository'],config['commit'],source)
checkout(config['i18n_repository'],config['i18n_commit'],i18n)
fonts=root/'craft-fonts'
checkout(config['fonts_repository'],config['fonts_commit'],fonts)
for manifest in ['fonts/manifest.txt','fonts/simplified-chinese-manifest.txt']:
    for line in (fonts/manifest).read_text(encoding='utf-8').splitlines():
        if not line.strip() or line.lstrip().startswith('#'): continue
        fields=[field.strip() for field in line.split(' | ')]
        if len(fields)!=8 or fields[4]!='OFL-1.1': raise SystemExit('Unexpected font manifest entry')
        for relative in [fields[2],fields[5]]:
            path=Path(relative)
            if path.is_absolute() or '..' in path.parts or path.parts[0]!='fonts': raise SystemExit('Unexpected font path')
            if not (fonts/path).is_file() or (fonts/path).is_symlink(): raise SystemExit('Missing font input')
        if hashlib.sha256((fonts/fields[2]).read_bytes()).hexdigest()!=fields[6]: raise SystemExit('Font checksum mismatch')
        if 'SIL OPEN FONT LICENSE Version 1.1' not in (fonts/fields[5]).read_text(encoding='utf-8'): raise SystemExit('Missing font licence')
for name,directory in [('scanner.patch',source),('de-scanner.patch',i18n)]:
    patch=root/'patches'/name
    expected=config['patches'][name]
    if hashlib.sha256(patch.read_bytes()).hexdigest()!=expected: raise SystemExit('Patch digest mismatch')
    command('git','apply','--check',str(patch),cwd=directory)
    command('git','apply',str(patch),cwd=directory)
# Paths only: no trademark asset bytes are distributed in our deletion patch.
for relative in config['removed_brand_assets']:
    path=Path(relative)
    if path.parent!=Path('docs/brand') or path.suffix not in ('.png','.svg'):
        raise SystemExit('Unexpected asset-removal path')
    (source/path).unlink()
print('Materialized pinned source with reviewed Scanner/GitHub update patches.')

