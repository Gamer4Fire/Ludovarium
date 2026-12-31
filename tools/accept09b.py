"""09B advancement acceptance. Run only in private review copies."""
import os,sys,json,subprocess,tempfile,zipfile,hashlib
os.environ['LUDO_M09B']='1'
import accept09a as prior
from accept08a import measured,load
from accept04 import run,head,exe,out,root,check,summary,save
names=('scribe','signal')
def migration():
    known=json.loads((root/'results/m09a/build.json').read_text())
    archive=next(p/'Ludovarium-09A.zip' for p in [root/'Archive',root/'Releases'] if (p/'Ludovarium-09A.zip').is_file())
    check(hashlib.sha256(archive.read_bytes()).hexdigest()==known['zip'],'09A archive')
    reports=[known['zip']]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        from pathlib import Path
        p=Path(folder)
        (p/'bin').mkdir()
        with zipfile.ZipFile(archive) as z:
            for f in [p/'Ludovarium.pck',p/'bin/world.dll']:
                data=z.read(f.name)
                check(hashlib.sha256(data).hexdigest()==known['current'][f.name],f)
                f.write_bytes(data)
        with zipfile.ZipFile(p/'sources.zip','w') as z:
            for f in (root/'game/private').iterdir():
                if f.is_file() and f.suffix in ['.glb','.import','.png']: z.write(f,'private/'+f.name)
        for name in prior.names:
            states=[]
            for phase,cmd in [('write',head[:2]+['--path',p,'--main-pack',p/'Ludovarium.pck']),('read',head)]:
                log=run('archived-'+name+phase,cmd+['--script',root/'tools/migrate09b.gd','--',name,phase,p/name,p/'sources.zip'],'09A MIGRATION PASS')
                states.append(next(l for l in log.splitlines() if l.startswith('BANK ')))
                reports.append(log)
            check(states[0]==states[1],name+' migration drift')
    (out/'migrate09a.txt').write_text('\n'.join(reports))



def studio():
    log=run("advancement-kit",[head[0],"--path","game","--editor","--resolution","1480x900","--quit-after","3200","--","growth-studio"],"GROWTH KIT ok=true")
    for n in names:
        child=(out/(n+'-child.log')).read_text()
        check('GROWTH '+n+' failures=0' in child and "ERROR:" not in child,n)
        log+=child
    (out/'growth-kit.txt').write_text(log)

def adversary():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        logs=[]
        for mode in ('write','read'):
            logs.append(run('advancement-'+mode,head+['--script',root/'tools/cases09b.gd','--',folder,mode],'ADVANCEMENT failures=0'))
        (out/'growth-cases.txt').write_text('\n'.join(logs),encoding='utf8')

def exported():
    results={}
    for name in names:
        log,process=measured(name+'-play',[exe,'--resolution','1280x720','--disable-vsync','--max-fps','60','--quit-after','1500','--','location='+name,'location-test'],'GROWTH '+name+' failures=0')
        check('780M' in log,name)
        results[name]=process
    save('growth-process.json',results)

def audit():
    lines=[]
    for n in names:
        draft,play=[load(n+'-'+tag+'-growth.json') for tag in ['draft','play']]
        check(draft.pop('pid')!=play.pop('pid') and draft==play and not play['errors'],n+' draft/export mismatch')
        check('FINAL '+n+' '+play['end'] in (out/'growth-cases.txt').read_text(encoding='utf8'),'fresh restore drift')
        steps=play['steps']
        check([n+':exam' in s['choices'] for s in steps]==[False]*(len(steps)-1)+[True],n)
        check(steps[-1]['quest']['stage']==n+':trusted',n+' ending')
        if n=='scribe':
            check([s['sheet']['stats']['Script'] for s in steps]==[1,1,2,3,3],'practice')
            check([s['sheet']['current']['Focus'] for s in steps]==[11,10,9,9,9],'resource')
            check([s['wallet'] for s in steps]==[2,2,2,0,0] and all(s['wallet']+s['trainer']==8 for s in steps),'coins')
            check(all(s['readout']['values'][play['names'].index('ink:Focus')]==10+s['sheet']['stats']['Script'] for s in steps),'maximum')
        else:
            check([s['readout']['points'] for s in steps]==[3,2,0,0],'spending')
            check(all(s['readout']['xp']==300 and s['readout']['values'][play['names'].index('relay:clearance')]==4 for s in steps),'curve')
            check([s['sheet']['stats']['Lore'] for s in steps]==[3,4,5,5],'stacking')
        lines.append(n+' '+play['end'])
    (out/'growth-audit.txt').write_text('\n'.join(lines)+'\n')
    print('GROWTH AUDIT PASS')

if __name__=='__main__':
    for phase in sys.argv[1:] or ['migration','studio','adversary','exported','audit']:
        if phase not in ['migration','studio','adversary','exported','audit']: raise ValueError(phase)
        globals()[phase]()
