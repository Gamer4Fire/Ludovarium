"""08D private acceptance. Use a disposable project and the pinned dependencies."""
import os,sys,json,subprocess,tempfile,zipfile,hashlib
os.environ['LUDO_M08D']='1'
import accept08c as prior
from accept08a import measured,load
from accept04 import run,head,exe,out,root,check,summary,save
names=('windfall','lastmile')
def legacy():
    subprocess.run([sys.executable,'-B','tools/accept08c.py'],check=True)
def identity():
    for phase in ('delete','replace'):
        run(phase,[head[0],'--path','game','--editor','--quit-after','1000','--','id-studio',phase],'IDENTITY ok=true')
    identity_audit()
def identity_audit():
    report=''
    for phase in ('delete','replace'):
        log=(out/(phase+'.log')).read_text()
        check('IDENTITY ok=true' in log and 'ERROR:' not in log,phase)
        report+=log
    for name in prior.names:
        old='harbor:'+name+'_2'
        doc=json.loads((out/(name+'.test')).read_text())['design']
        check(doc['allocation']['retired'][old]=='Door','retirement')
        check(all(r['id']!=old for r in doc['rows']),'recycled')
        check(doc['rows'][-1]['asset']=='Cargo' and doc['rows'][-1]['id'].endswith('_'+str(doc['allocation']['high'])),'new id')
    (out/'identity08d.txt').write_text(report)
def migration():
    known=json.loads((root/'results/m08c/build.json').read_text())
    archive=next(p/'Ludovarium-08C.zip' for p in [root/'Archive',root/'Releases'] if (p/'Ludovarium-08C.zip').is_file())
    check(hashlib.sha256(archive.read_bytes()).hexdigest()==known['zip'],'08C archive')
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
                log=run('old-'+name+phase,cmd+['--script',root/'tools/restore08d.gd','--',name,phase,p/name,out/(name+'.test.restored')],'ARCHIVED ok=true')
                states.append(next(l for l in log.splitlines() if l.startswith('BANK ')))
                reports.append(log)
            check(states[0]==states[1],name+' migration drift')
    (out/'migrate08c.txt').write_text('\n'.join(reports))
def studio():
    run('library',[head[0],'--path','game','--editor','--resolution','1480x900','--quit-after','3500','--','asset-studio'],'ASSETS ok=true')
    proof()
def proof():
    log=(out/'library.log').read_text(encoding='utf8')
    check('ASSETS ok=true' in log and 'rollback and reapply true' in log and 'ADMIT apple false Incompatible' in log,'revision')
    for name in names:
        child=(out/(name+'-child.log')).read_text()
        check('LOCATION '+name+' failures=0' in child and 'ERROR:' not in child,name)
        log+=child
    check('ERROR:' not in log and 'FAIL ' not in log,'editor errors')
    (out/'library.txt').write_text(log,encoding='utf8')
def adversary():
    log=run('cases',head+['--script',root/'tools/asset_cases.gd'],'ASSET CASES failures=0')
    (out/'cases.txt').write_text(log)
def package(): prior.package()
def exported():
    results={}
    for name in names:
        marker='LOCATION '+name+' failures=0'
        log,process=measured(name+'-render',[exe,'--resolution','1280x720','--disable-vsync','--max-fps','60','--quit-after','1400','--','location='+name,'location-test'],marker)
        report=load(name+'-export.json')
        samples=report['frames_us']
        check(len(samples)==240 and '780M' in log and report['metres']>.25 and not report['draft'] and not report['errors'],name)
        results[name]=dict(device=next(l for l in log.splitlines() if '780M' in l),frame_us=summary(samples),process=process)
    save('asset-pacing.json',results)
def repeat():
    original=os.environ['LUDO_RECEIPTS']
    try:
        for i in [1,2]:
            folder=out/('repeat'+str(i))
            folder.mkdir(exist_ok=True)
            os.environ['LUDO_RECEIPTS']=str(folder)
            for name in names:
                log,process=measured('repeat'+str(i)+name,[exe,'--resolution','1280x720','--disable-vsync','--max-fps','60','--quit-after','1400','--','location='+name,'location-test'],'LOCATION '+name+' failures=0')
                data=json.loads((folder/(name+'-export.json')).read_text())
                frames=data['frames_us']
                check(len(frames)==240 and not data['errors'] and '780M' in log and data['assets']==load(name+'-export.json')['assets'],'repetition')
                save('repeat'+str(i)+'/'+name+'-timings.json',dict(frame_us=summary(frames),process=process,over33ms=[(j,x) for j,x in enumerate(frames) if x>33333]))
    finally: os.environ['LUDO_RECEIPTS']=original

def audit():
    catalog=json.loads((root/'game/library.json').read_text())
    for name in names:
        bundle=json.loads((root/'game/locations'/(name+'.json')).read_text())
        rows=bundle['design']['rows']
        ids={r['id']:r for r in rows}
        draft=load(name+'-draft.json')
        play=load(name+'-export.json')
        check(len(ids)==len(rows) and draft['reset'] and not draft['errors'] and draft['gate']==play['gate'],'identity')
        check(play['speaker']==draft['speaker'] and ids[play['speaker']]['asset']=='library:worker','cast')
        check(len(play['assets'])==2 and play['assets'].keys()==draft['assets'].keys() and play['instances']>=10,'library')
        check(play['solids'] and any(turn%9000 for key,turn,size in play['solids']),'oblique coverage')
        for key,turn,size in play['solids']:
            record=ids[key]
            check(record['turn']==turn and catalog['assets'][record['asset']]['mm']==size,'collision dimensions')
        for key,(asset,digest,tint,link) in play['assets'].items():
            check([asset,tint,link]==[ids[key][f] for f in ('asset','tint','link')],'placement drift')
            check(draft['assets'][key][2:]==[tint,link] and link==name+':pass','override or quest drift')
            current=catalog['assets'][asset]
            check(digest==current['hash']==hashlib.sha256((root/'game'/current['path'][6:]).read_bytes()).hexdigest(),'wrong revision')
            if name=='windfall': check(draft['assets'][key][1]==catalog['previous'][asset]['hash']!=digest,'missing revision')
        print('ASSET AUDIT',name,len(ids),play['speaker'],play['assets'])
if __name__=='__main__':
    phases='legacy identity migration studio adversary package exported repeat audit'.split()
    for phase in sys.argv[1:] or phases:
        if phase not in phases+['identity_audit','proof']: raise ValueError(phase)
        globals()[phase]()
