"""08E layered acceptance. Run only in private review copies."""
import os,sys,json,subprocess,tempfile,zipfile,hashlib
os.environ['LUDO_M08E']='1'
import accept08d as prior
from accept08a import measured,load
from accept04 import run,head,exe,out,root,check,summary,save
names=('kettle','relay')
def migration():
    known=json.loads((root/'results/m08d/build.json').read_text())
    archive=next(p/'Ludovarium-08D.zip' for p in [root/'Archive',root/'Releases'] if (p/'Ludovarium-08D.zip').is_file())
    check(hashlib.sha256(archive.read_bytes()).hexdigest()==known['zip'],'08D archive')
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
        for name in prior.names:
            states=[]
            for phase,cmd in [('write',head[:2]+['--path',p,'--main-pack',p/'Ludovarium.pck']),('read',head)]:
                log=run('old-'+name+phase,cmd+['--script',root/'tools/restore08e.gd','--',name,phase,p/name,out/(name+'.test.restored')],'ARCHIVED ok=true')
                states.append(next(l for l in log.splitlines() if l.startswith('BANK ')))
                reports.append(log)
            check(states[0]==states[1],name+' migration drift')
    (out/'migrate08d.txt').write_text('\n'.join(reports))

def studio():
    run('floors',[head[0],'--path','game','--editor','--resolution','1480x900','--quit-after','3600','--','floor-studio'],'FLOORS ok=true')
    proof()

def proof():
    full=(out/'floors.log').read_text()
    first=(out/'first-kit.txt').read_text() if (out/'first-kit.txt').is_file() else full
    check(first.count('UPPER DUPLICATE UNDO REDO true')==2 and 'FLOORS ok=true' in full and full.count('FURNISHED')==2,'editor proof')
    for n in names:
        child=(out/(n+'-child.log')).read_text()
        check('LOCATION '+n+' failures=0' in child,n)
        full+=child
    check('ERROR:' not in full and 'FAIL ' not in full,'draft')
    (out/'floor-kit.txt').write_text(full)

def adversary():
    log=run('layers',head+['--script',root/'tools/layers08e.gd'],'LAYER CASES failures=0')
    (out/'layers.txt').write_text(log)

def package():
    run('import-audit',head+['--script',root/'tools/pin08e.gd'],'IMPORT AUDIT PASS')
    prior.package()
    check('EXPORT GUARD PASS' in (out/'final-export.log').read_text(),'guard not active')
    (out/'guard.txt').write_text('IMPORT AUDIT PASS\nEXPORT GUARD PASS\n'+hashlib.sha256(exe.with_suffix('.pck').read_bytes()).hexdigest()+'\n')

def exported():
    results={}
    original=os.environ['LUDO_RECEIPTS']
    try:
        for trial in ['first','repeat']:
            folder=out/trial
            folder.mkdir(exist_ok=True)
            os.environ['LUDO_RECEIPTS']=str(folder)
            for name in (*names,*prior.names):
                log,process=measured(trial+name,[exe,'--resolution','1280x720','--disable-vsync','--max-fps','60','--quit-after','1800','--','location='+name,'location-test'],'LOCATION '+name+' failures=0')
                report=json.loads((folder/(name+'-export.json')).read_text())
                samples=report['frames_us']
                start=report['startup']
                check(len(samples)>=240 and '780M' in log and not report['draft'] and not report['errors'] and start['physics'] and start['assets'] and start['settled']>=start['compiled'],name)
                results[trial+'-'+name]=dict(device=next(l for l in log.splitlines() if '780M' in l),first30_us=summary(samples[:30]),steady_us=summary(samples[30:]),process=process,over33ms=[(i,x) for i,x in enumerate(samples) if x>33333],compile_us=start['compiled']-start['compile_start'],settled_us=start['settled'],first_physics_us=start['physics'][0],max_stream_us=max(x[1] for x in start['stream']))
    finally: os.environ['LUDO_RECEIPTS']=original
    save('startup.json',results)

def audit():
    check(hashlib.sha256(exe.with_suffix('.pck').read_bytes()).hexdigest() in (out/'guard.txt').read_text(),'PCK changed')
    for name in names:
        rows=json.loads((root/'game/locations'/(name+'.json')).read_text())['design']['rows']
        d={r['id']:r for r in rows}
        for trial in ['draft','first','repeat']:
            report=load(name+'-draft.json' if trial=='draft' else trial+'/'+name+'-export.json')
            check(not report['errors'] and report['draft']==(trial=='draft') and d[report['gate']]['link']==name+':pass',name)
            pair=report['pair']
            low,high=[d[k]['at'] for k,_,target in pair if target==k]
            check(report['target']==report['service'] and report['market'][0]-report['market'][1]==1,'market transaction')
            if trial!='draft': check(report['restored'][0]<.2 and report['restored'][1]>2.9 and report['restored'][2]==2,'restore')
            check(low[::2]==high[::2] and high[1]-low[1]==300,'separation')
            path=report['path']
            check(all(a[0]<=b[0] for a,b in zip(path,path[1:])),'clock')
            for i in (2,5):
                check(path[0][i]<.2 and any(.4<p[i]<2.7 for p in path) and path[-1][i]>2.9,'vertical traversal')
            x,y,z=d[report['service']]['at']
            check(y==300 and abs(path[-1][4]-x/100+1)<.1 and abs(path[-1][6]-z/100-2)<(.21 if trial=='draft' else .01),'actual staff post')
            print('LAYER AUDIT',trial,name,report['staff'],path[-1])

if __name__=='__main__':
    phases=['migration','studio','adversary','package','exported','audit']
    for phase in sys.argv[1:] or phases:
        if phase not in phases+['proof']: raise ValueError(phase)
        globals()[phase]()
