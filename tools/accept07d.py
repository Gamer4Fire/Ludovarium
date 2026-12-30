"""Windows 07D review. Run with a private copy of the pinned dependencies."""
import os, sys, json, hashlib, zipfile, tempfile, subprocess
from pathlib import Path
os.environ['LUDO_M07D']='1'
import accept07c as previous
from audit07d import audit
from accept07c import out,root,head,exe,parse,check,measured,save,run,load

towns=('fairwater','ridgeway')
driver=head+['--script',root/'tools/season07d.gd','--']

def attacks():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        reports=[]
        for name in ['bellford','fairwater']:
            reports.append(run('attack-'+name,driver+[name,Path(folder)/name,'86400'],' failures=0'))
        (out/'authority.txt').write_text('\n'.join(reports))

def migration():
    known=json.loads((root/'results/m07c/build.json').read_text())
    archive=next(p/'Ludovarium-07C.zip' for p in [root/'Archive',root/'Releases'] if (p/'Ludovarium-07C.zip').is_file())
    check(hashlib.sha256(archive.read_bytes()).hexdigest()==known['zip'],'07C zip')
    reports=[known['zip']]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        p=Path(folder)
        (p/'bin').mkdir()
        with zipfile.ZipFile(archive) as z:
            for f in [p/'Ludovarium.pck',p/'bin/world.dll']:
                data=z.read(f.name)
                check(hashlib.sha256(data).hexdigest()==known['current'][f.name],f)
                f.write_bytes(data)
        for name in previous.worlds:
            states=[]
            for mode,cmd in [('write',head[:2]+['--path',p,'--main-pack',p/'Ludovarium.pck']),('read',head)]:
                log=run('legacy-'+name+mode,cmd+['--script',root/'tools/migrate07d.gd','--',mode,name,p/name],'ok=true')
                states.append([line for line in log.splitlines() if line.startswith(('MID ','END '))])
                reports.append(log)
            check(len(states[0])==2 and states[0]==states[1],'legacy drift')
    (out/'migrate07c.txt').write_text('\n'.join(reports))

def season():
    for name in towns:
        for stride in [86400,137]:
            result=[]
            with tempfile.TemporaryDirectory(dir=out) as folder:
                for first in [0,30,60]:
                    key=f'{name}-{stride}-{first}'
                    text,cost=measured(key,[driver[0].replace('_console.exe','.exe'),*driver[1:],name,Path(folder)/name,str(stride),str(first),str(first+30)],' failures=0')
                    data=parse(text,'DAYS ')
                    check(len(data['rows'])==30 and (not first or f"RESTORED {first} "+result[-1]['restart'] in text),'restart')
                    data['process']=cost
                    data['restored']=next((l for l in text.splitlines() if l.startswith('RESTORED ')),None)
                    result.append(data)
            save(f'{name}-{stride}.json',result)

def observe(binary,name,mode,label=''):
    log=run(label+name+mode,[binary,'--headless','--fixed-fps','60','--quit-after','2400','--','world='+name,'road-probe',mode],'SEASON failures=0')
    return parse(log,'SEASON ')

def exported():
    for name in towns:
        for mode in ('late','intercept'):
            save(name+'-'+mode+'.json',observe(exe,name,mode))

def traversal():
    previous.traversal(towns,'persistent-traversal.json')

def regression():
    subprocess.run([sys.executable,'-B','tools/accept07c.py'],check=True)

if __name__=='__main__':
    for phase in sys.argv[1:] or ['regression','migration','attacks','season','exported','audit','traversal']:
        if phase not in ('regression','migration','attacks','season','exported','audit','traversal'): raise ValueError(phase)
        globals()[phase]()
