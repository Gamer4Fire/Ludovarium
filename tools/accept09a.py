"""09A social acceptance. Run only in private review copies."""
import os,sys,json,subprocess,tempfile,zipfile,hashlib
os.environ['LUDO_M09A']='1'
import accept08e as prior
from accept08a import measured,load
from accept04 import run,head,exe,out,root,check,summary,save
names=('guildhall','outpost')
def migration():
    known=json.loads((root/'results/m08e/build.json').read_text())
    archive=next(p/'Ludovarium-08E.zip' for p in [root/'Archive',root/'Releases'] if (p/'Ludovarium-08E.zip').is_file())
    check(hashlib.sha256(archive.read_bytes()).hexdigest()==known['zip'],'08E archive')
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
                log=run('archived-'+name+phase,cmd+['--script',root/'tools/position09a.gd','--',name,phase,p/name,p/'sources.zip'],'POSITION failures=0')
                states.append(next(l for l in log.splitlines() if l.startswith('BANK ')))
                reports.append(log)
            check(states[0]==states[1],name+' migration drift')
    (out/'migrate08e.txt').write_text('\n'.join(reports))


def studio():
    log=run("civic-kit",[head[0],"--path","game","--editor","--resolution","1480x900","--quit-after","3200","--","civic-studio"],"CIVIC KIT ok=true")
    for n in names:
        child=(out/(n+'-child.log')).read_text()
        check('CIVIC '+n+' failures=0' in child and "ERROR:" not in child,n)
        log+=child
    (out/'civic-kit.txt').write_text(log)

def adversary():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        log=run('social-cases',head+['--script',root/'tools/cases09a.gd','--',folder],'SOCIAL CASES failures=0')
        (out/'social-cases.txt').write_text(log)
    prior.adversary()

def exported():
    results={}
    for name in names:
        for mode in ['here','churn']:
            log,process=measured(name+mode,[exe,'--resolution','1280x720','--disable-vsync','--max-fps','60','--quit-after','1500','--','location='+name,'location-test',mode],'CIVIC '+name+' failures=0')
            check('780M' in log,name)
            results[name+mode]=process
    save('civic-process.json',results)
    prior.exported()

def audit():
    prior.audit()
    lines=[]
    for name in names:
        bundle=json.loads((root/'game/locations'/(name+'.json')).read_text())
        settings=bundle['design']['society']['rows']
        raw=[load(name+'-'+mode+'-social.json') for mode in ['draft','here','away']]
        for r in raw:
            check(not r['errors'] and r['stock']==1 and r['player']==4 and r['owner']=='harbor:lin',name)
            keys=r['names']
            history=r['history']
            check([a[0] for a in history]==[1,1,2,3,3,0] and [a[3] for a in history]==sorted(a[3] for a in history),'ordering')
            check([keys[e[1]] for e in history if e[0]==3]==[name+':join',name+':advance'],'effects')
            check(keys[history[0][2]]=='harbor:lin' and history[1][2]==0 and history[2][1]==1 and keys[history[2][2]]=='harbor:bea','witness chain')
            check(r['views'][0]['known']==r['views'][1]['known']==[[keys.index('harbor:lin'),1]],'knowledge leak')
            check(sorted((keys[a],b) for a,b in r['after']['known'])==[('harbor:bea',1),('harbor:lin',1)],'report')
            values={k:v for k,a,b,v in settings}
            g,rank,local,wide=r['after']['standings'][0]
            check(rank==2 and local==values[3]-10 and wide==values[4]+values[7]+values[13],'reputation')
            check(r['quest']['stage']==name+':trusted' and r['quest']['log']==[[keys[e[1]],e[3],0] for e in history if e[0]==3],'quest')
            membership=[[keys.index(a),keys.index(b),v] for k,a,b,v in settings if k==1]
            check(r['after']['members']==sorted(membership+[[0,g,2]]),'membership')
            check(all(keys[e[1]]=='harbor:cupboard' for e in history if e[0] in (0,1)),'property')
            for i,v in enumerate(r['views']):
                check(v['standings'][0]==[g,max(0,i-2),values[3]-10,values[4]+(values[7] if i>=2 else 0)+(values[13] if i==4 else 0)],'intermediate standing')
                check(v['access'][keys.index('harbor:market')]==(max(0,i-2)>=values[5] and values[3]-10>=values[14]),'service')
            check(r['after']['relations']==[[keys.index(a),keys.index(b),v] for k,a,b,v in settings if k==2],'ties')
        for k in ['original','history','owner','after','quest','player','stock','snapshot','end']:
            check(raw[0][k]==raw[1][k]==raw[2][k],name+' observation drift '+k)
        lines.append(name+' '+str(raw[1]['after'])+' final '+raw[1]['end'])
    (out/'civic-audit.txt').write_text('\n'.join(lines)+'\n')
    print('CIVIC AUDIT PASS')

if __name__=='__main__':
    for phase in sys.argv[1:] or ['migration','studio','adversary','package','exported','audit']:
        if phase=='package': prior.package()
        elif phase in ['migration','studio','adversary','exported','audit']: globals()[phase]()
        else: raise ValueError(phase)
