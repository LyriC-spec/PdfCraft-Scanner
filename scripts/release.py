"""Strict release-request parsing and immutable publication after the Windows verification job."""
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

root=Path(__file__).resolve().parent.parent

def plan():
    request=json.loads((root/'releases/publish.json').read_text(encoding='utf-8'))
    if set(request)!={'version','run_id','source_commit'}: raise SystemExit('Unexpected release-request fields')
    version=request['version']
    if not isinstance(version,str) or not re.fullmatch(r'(0|[1-9][0-9]{0,4})(\.(0|[1-9][0-9]{0,4})){3}',version) or any(int(p)>65535 for p in version.split('.')):
        raise SystemExit('Invalid Scanner version')
    if type(request['run_id']) is not int or request['run_id']<=0: raise SystemExit('Invalid build run ID')
    if not isinstance(request['source_commit'],str) or not re.fullmatch('[0-9a-f]{40}',request['source_commit']): raise SystemExit('Invalid source commit')
    signed=root/'releases'/f'{version}.json'
    raw=signed.read_bytes()
    if len(raw)>32768: raise SystemExit('Signed offer too large')
    envelope=json.loads(raw)
    manifest=json.loads(base64.b64decode(envelope['payload'],validate=True))
    if manifest['version']!=version: raise SystemExit('Request/envelope version mismatch')
    return request,signed,manifest

def gh(*args):
    return subprocess.check_output(['gh',*args],text=True,encoding='utf-8')

def check_run(request):
    repository=os.environ['GITHUB_REPOSITORY']
    run=json.loads(gh('api',f"repos/{repository}/actions/runs/{request['run_id']}"))
    if (run['conclusion']!='success' or run['head_sha']!=request['source_commit'] or run['head_branch']!='main'
        or run['event'] not in ('push','workflow_dispatch') or run['path']!='.github/workflows/build.yml'
        or run['repository']['full_name']!=repository):
        raise SystemExit('The approval does not point to a successful trusted main-branch Scanner build')
    return run

def verify_bytes(directory,manifest):
    setup=directory/f"PdfCraft-Scanner-{manifest['version']}-Setup.exe"
    if setup.stat().st_size!=manifest['size'] or hashlib.sha256(setup.read_bytes()).hexdigest()!=manifest['sha256']:
        raise SystemExit('Downloaded package does not match the approved bytes')
    return setup

def approval_commit(request):
    repository=os.environ['GITHUB_REPOSITORY']
    commit=os.environ['GITHUB_SHA']
    if os.environ.get('GITHUB_REF')!='refs/heads/main' or not re.fullmatch('[0-9a-f]{40}',commit):
        raise SystemExit('Publication requires the current main-branch approval commit')
    head=json.loads(gh('api',f'repos/{repository}/git/ref/heads/main'))
    if head['object']['sha']!=commit: raise SystemExit('Main advanced; publish from its current reviewed approval')
    comparison=json.loads(gh('api',f"repos/{repository}/compare/{request['source_commit']}...{commit}"))
    files=comparison.get('files',[])
    if comparison.get('status') not in ('ahead','identical') or comparison.get('behind_by')!=0 or not 0<=comparison.get('total_commits',1000)<=10 or len(files)>=300:
        raise SystemExit('Approval is not a bounded descendant of the verified product source')
    allowed={'.github/workflows/release.yml','scripts/release.py','scripts/test-release-policy.py','scripts/test-install-update.ps1','README.md'}
    for file in files:
        for field in ('filename','previous_filename'):
            name=file.get(field)
            if name is not None and name not in allowed and not name.startswith(('releases/','docs/')):
                raise SystemExit('Product/build inputs changed after the verified build: '+name)
    return commit

def publish():
    request,signed,manifest=plan()
    check_run(request)
    approval=approval_commit(request)
    if os.environ.get('VERIFIED_SHA256')!=manifest['sha256']: raise SystemExit('Missing successful signature/Windows-job binding')
    setup=verify_bytes(root/'artifact/dist',manifest)
    repository=os.environ['GITHUB_REPOSITORY']
    tag='scanner-v'+request['version']
    result=subprocess.run(['gh','release','view',tag,'--repo',repository,'--json','isDraft'],capture_output=True,text=True)
    if result.returncode==0:
        if not json.loads(result.stdout)['isDraft']: raise SystemExit('Published versions are immutable; use a new version')
    else:
        with tempfile.TemporaryDirectory() as name:
            notes=Path(name)/'notes.md'
            notes.write_text(manifest['notes']+'\n\nCompiled product source: '+request['source_commit']+'\nApproval/tag commit: '+approval+'\n\nProduct inputs are unchanged between these commits. Automated Windows installer/handoff acceptance passed. Physical scanner qualification remains as documented.\n',encoding='utf-8')
            subprocess.run(['gh','release','create',tag,'--repo',repository,'--target',approval,
                            '--draft','--title','PdfCraft Scanner '+request['version'],'--notes-file',str(notes)],check=True)
    # Upload everything while still a draft. The last operation makes this complete release latest.
    public=root/'artifact/latest.json'
    public.write_bytes(signed.read_bytes())
    subprocess.run(['gh','release','upload',tag,str(setup),str(public),'--repo',repository,'--clobber'],check=True)
    subprocess.run(['gh','release','edit',tag,'--repo',repository,'--draft=false','--latest'],check=True)
    print(f'https://github.com/{repository}/releases/tag/{tag}')

if __name__=='__main__':
    action=sys.argv[1]
    if action=='plan':
        request,_,_=plan()
        with open(os.environ['GITHUB_OUTPUT'],'a') as output:
            output.write('version='+request['version']+'\nrun_id='+str(request['run_id'])+'\n')
    elif action=='check-run':
        check_run(plan()[0])
    elif action=='check-package':
        verify_bytes(root/'artifact/dist',plan()[2])
        print('Downloaded installer location, size and SHA-256 match the approved manifest; signature verification still required.')
    elif action=='publish': publish()
    else: raise SystemExit('Unknown release operation')
