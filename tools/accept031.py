"""Run on the review workstation with the Godot editor closed."""
import os, subprocess as sp, json, sys, shutil
from pathlib import Path
from revise import root, promote, validate, normalized, target
os.chdir(root)
out=root/'results/m031'
build=root/'m031-build'
for folder in [out,build]: folder.mkdir(exist_ok=True,parents=True)
editor=os.getenv('GODOT03',r'C:\Games\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe')
head=[editor,'--headless','--path','game']
def run(command,name,marker='',render=False):
    log=out/(name+'.log')
    opts={}
    if render:
        info=sp.STARTUPINFO()
        info.dwFlags |= sp.STARTF_USESHOWWINDOW
        opts['startupinfo']=info
        command[1:1]=['--log-file',str(log)]
        log.write_text('')
    with open(os.devnull if render else log,'wb') as f:
        sp.run(command,stdout=f,stderr=sp.STDOUT,timeout=120,check=True,**opts)
    data=log.read_text(encoding='utf8',errors='replace')
    if marker not in data or any(x in data for x in ['SCRIPT ERROR','ERROR:','FAIL ']):
        raise RuntimeError('Inspect '+str(log))
    print(name,marker,flush=True)
    return [l for l in data.splitlines() if l.startswith(('FOUNDATION ','SWITCH '))]
if '--hardware' not in sys.argv:
    try: validate(normalized(target).replace(b'f 1 5 2',b'f 1 5 99'))
    except ValueError: pass
    else: raise ValueError('Invalid source accepted')
    revisions=[]
    for n,version in enumerate([0,1,0,1]):
        entry=promote(version)
        run(head+['--import'],'import'+str(n))
        entry['probe']=run(head+['--fixed-fps','60','--quit-after','900','res://town.tscn','--','m03-test','foundation','world=salt']+([] if version else ['original']),'probe'+str(n),'incompatible=6 failures=0')
        revisions.append(entry)
    if len({str(r['protected']) for r in revisions})!=1: raise ValueError('Changed wrapper, pack or import settings')
    (out/'revision.json').write_text(json.dumps(revisions,indent=2)+'\n')
    os.environ.update(LUDO_BUILD=str(build),LUDO_RECEIPTS=str(out))
    sp.run([sys.executable,'tools/accept03.py','--export'],check=True)
exe=build/'Ludovarium.exe'
report=run([exe,'--headless','--fixed-fps','60','--quit-after','900','--','m03-test','foundation','world=salt'],'release','incompatible=6 failures=0',True)
report+=run([exe,'--headless','--fixed-fps','60','--quit-after','1500','--','m03-test','foundation','cycle','world=salt'],'cycle','failures=0',True)
(out/'release.txt').write_text('\n'.join(report)+'\n')
for name in ['alder','glass','salt']:
    shot=build/'market.png'
    shot.unlink(missing_ok=True)
    run([exe,'--quit-after','240','--','town-capture','world='+name],name,render=True)
    shutil.copy(shot,out/(name+'.png'))
if '--walk' in sys.argv:
    os.environ.update(LUDO_BUILD=str(build),LUDO_RECEIPTS=str(out))
    sp.run([sys.executable,'tools/accept03.py','--hardware'],check=True)
