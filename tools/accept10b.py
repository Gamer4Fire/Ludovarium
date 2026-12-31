"""10B effects acceptance. Run only in private review copies."""
import os,sys,json,subprocess,tempfile,zipfile,hashlib
os.environ['LUDO_M10A']='1'
os.environ['LUDO_M10B']='1'
import accept10a as prior
from accept08a import measured,load
from accept04 import run,head,exe,out,root,check,summary,save
names=('thorns','quarantine')
def archive_version(version,folder,reports):
    known=json.loads((root/('results/m'+version.lower()+'/build.json')).read_text())
    archive=next(p/('Ludovarium-'+version+'.zip') for p in [root/'Archive',root/'Releases'] if (p/('Ludovarium-'+version+'.zip')).is_file())
    check(hashlib.sha256(archive.read_bytes()).hexdigest()==known['zip'],'09B archive')
    reports.append(known['zip'])
    if folder:
        from pathlib import Path
        p=Path(folder)/version
        p.mkdir()
        (p/'bin').mkdir()
        with zipfile.ZipFile(archive) as z:
            for f in [p/'Ludovarium.pck',p/'bin/world.dll']:
                data=z.read(f.name)
                check(hashlib.sha256(data).hexdigest()==known['current'][f.name],f)
                f.write_bytes(data)
        with zipfile.ZipFile(p/'sources.zip','w') as z:
            for f in (root/'game/private').iterdir():
                if f.is_file() and f.suffix in ['.glb','.import','.png']: z.write(f,'private/'+f.name)
        return head[:2]+['--path',p,'--main-pack',p/'Ludovarium.pck'],p/'sources.zip'

def migration():
    from pathlib import Path
    reports=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        hashes=set()
        for phase in ('09B','10A','current'):
            cmd,source=archive_version(phase,folder,reports) if phase!='current' else (head,'unused')
            log=run('profile-'+phase,cmd+['--script',root/'tools/profile10b.gd','--',phase,Path(folder)/'bank',source],'PROFILE PASS')
            reports.append(log)
            hashes.update(l for l in log.splitlines() if l.startswith('STATE '))
        check(len(hashes)==1,hashes)
    (out/'profile.txt').write_text('\n'.join(reports))

def studio():
    log=run('effects-kit',[head[0],'--path','game','--editor','--resolution','1480x900','--quit-after','4500','--','effects-studio'],'EFFECT KIT ok=true')
    for n in names:
        child=(out/(n+'-child.log')).read_text()
        check('EFFECTS '+n+' failures=0' in child and 'ERROR:' not in child,n)
        log+=child
    (out/'effects-kit.txt').write_text(log,encoding='utf8')

def exported():
    results={}
    for n in names:
        for hz in (30,60,120):
            key=n+str(hz)
            log,process=measured(key,[exe,'--resolution','1280x720','--disable-vsync','--max-fps',str(hz),'--quit-after','1800','--','location='+n,'location-test','hz='+str(hz)],'EFFECTS '+n+' failures=0')
            check('780M' in log,n)
            results[key]=process
    save('effects-process.json',results)

def cases():
    from pathlib import Path
    logs=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        for mode in ('write','read'):
            logs.append(run('effects-'+mode,head+['--script',root/'tools/cases10b.gd','--',Path(folder),mode],'EFFECT CASES failures=0'))
    def states(log): return [l for l in log.splitlines() if l.startswith(('RESTORE ','FINAL '))]
    check(len(states(logs[0]))==4 and states(logs[0])==states(logs[1]),'restore drift')
    (out/'effects-cases.txt').write_text(''.join(logs),encoding='utf8')

def audit():
    evidence=[]
    check(load('carrying-ui.json')['states']==[True,False,True,False,True],'carrying')
    for n in names:
        report=[load(n+'-'+mode+'-fx.json') for mode in ('draft','30','60','120')]
        for x,hz in zip(report,(60,30,60,120)):
            windows=x.pop('timings')
            check(x.pop('cap')==hz and [w[1] for w in windows]==[hz,2*hz,2*hz],n+' rendered frames')
            observed=1e6*sum(w[1] for w in windows)/sum(w[2] for w in windows)
            evidence.append(f'{n} cap {hz} observed {observed:.2f} FPS')
            check(.85*hz<observed<1.15*hz,n+' observed cadence')
        check(len(set(x.pop('pid') for x in report))==4 and all(x==report[0] and not x['errors'] for x in report),n+' partition drift')
        rows=json.loads((root/'game/locations'/(n+'.json')).read_text())['design']['effects']['rows']
        heal,boost,harm=rows[3:]
        loss=(-harm[4])*(10000-rows[1][3])//10000
        stat,pool,cost=[key.split(':')[1] for key in (boost[3],heal[3],boost[9])]
        steps=report[0]['steps']
        base=steps[0][3][stat]
        health=steps[0][4][pool]
        reserve=steps[0][4][cost]
        factor=3 if n=='quarantine' else 5
        check([s[0] for s in steps]==['initial','gear','boost','expose','harm','heal','remove','restore','last pulse','expired'],'input')
        for i,(name,t,fx,stats,current,maxima,can) in enumerate(steps):
            active=2<=i<=8
            points=(1 if 1<=i<=5 else 0)+(boost[4] if active else 0)
            check(t==[0,0,0,0,60,60,60,60,180,300][i] and can==active,name+' clock or quest')
            check(stats[stat]==base+points and maxima[pool]==health+points*factor,name+' effective')
            check(current[cost]==reserve-(boost[10] if i>=2 else 0)-(heal[10] if i>=5 else 0),name+' cost')
            check(current[pool]==health-loss*(t//60 if t<=180 else 3)+(heal[4] if i>=5 else 0),name+' pulse')
            check([e[0] for e in fx['entries']]==(([1] if active else [])+([2] if 3<=i<=7 else [])),name+' active order')
        evidence.append(n+' '+report[0]['end']+' verified draft and 30/60/120')
    (out/'effects-audit.txt').write_text('\n'.join(evidence)+'\n')
    print('EFFECT AUDIT PASS')

if __name__=='__main__':
    for phase in sys.argv[1:]:
        if phase not in ('studio','migration','cases','exported','audit'): raise ValueError(phase)
        globals()[phase]()
