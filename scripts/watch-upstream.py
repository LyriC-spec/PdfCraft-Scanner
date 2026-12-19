"""Report new official releases without silently changing the tested source pin."""
import json
from pathlib import Path
import os
import subprocess
import tempfile

def gh(*args):
    return subprocess.check_output(['gh',*args],text=True)

config=json.loads(Path('upstream.json').read_text())
latest=json.loads(gh('api','repos/storytold/pdfcraft/releases/latest'))
if latest['draft'] or latest['prerelease'] or latest['tag_name']=='v'+config['version']:
    raise SystemExit(0)
title='Upstream '+latest['tag_name']+': Scanner integration review'
repository=os.environ['GITHUB_REPOSITORY']
issues=json.loads(gh('issue','list','--repo',repository,'--state','all','--limit','100','--json','title'))
if any(issue['title']==title for issue in issues):
    raise SystemExit(0)
body=f"Official release: {latest['html_url']}\n\nCurrent reviewed baseline: {config['version']}.\n\nIntegrate scanner/updater changes on a branch, resolve conflicts and run targeted builds/tests and appropriate driver checks. A newly detected manufacturer release is not an approved Scanner update. Keep the existing stable package until a checked artifact has been signed.\n"
with tempfile.TemporaryDirectory() as name:
    path=Path(name)/'body.md';path.write_text(body)
    subprocess.run(['gh','issue','create','--repo',repository,'--title',title,'--body-file',str(path)],check=True)
