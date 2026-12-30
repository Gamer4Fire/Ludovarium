"""08C acceptance. Run in a disposable private workspace on the review machine."""
import os,sys,json,subprocess
os.environ['LUDO_M08C']='1'
import accept08b as prior
from accept08a import measured
from accept04 import run,head,exe,out,root,check,summary,save
names=('hawthorn','nadir')
def legacy():
    subprocess.run([sys.executable,'-B','tools/accept08b.py'],check=True)
def studio():
    log=run('kit3d',[head[0],'--path','game','--editor','--resolution','1480x900','--quit-after','3500','--','location-studio'],'LOCATION KIT ok=true')
    check('PROFILE restored' in log and log.count('REJECT Bad position')==2,'editor rejection and controls')
    for name in names:
        child=(out/(name+'-child.log')).read_text(encoding='utf8')
        check('LOCATION '+name+' failures=0' in child and 'ERROR:' not in child,name)
        log+=child
        draft=prior.load(name+'-draft.json')
        check(draft['draft'] and draft['cell']==1 and not draft['errors'] and draft['reset'] and draft['metres']>.25,name)
        for image in ('-canvas','-draft','-draft-nav'):
            check((out/(name+image+'.png')).stat().st_size>10000,image)
    (out/'location-kit.txt').write_text(log,encoding='utf8')
def adversary():
    log=run('trapped',head+['--script',root/'tools/softlock08c.gd'],'HISTORIES failures=0')
    (out/'trapped.txt').write_text(log)
def package(): prior.package()
def exported():
    results={}
    for name in names:
        marker='LOCATION '+name+' failures=0'
        log,process=measured(name+'-render',[exe,'--resolution','1280x720','--disable-vsync','--max-fps','60','--quit-after','900','--','location='+name,'location-test'],marker)
        report=prior.load(name+'-export.json')
        samples=report['frames_us']
        check(len(samples)==100 and '780M' in log and report['metres']>.25 and not report['draft'] and not report['errors'],name)
        results[name]=dict(device=next(l for l in log.splitlines() if '780M' in l),frame_us=summary(samples),process=process)
    save('location-pacing.json',results)
def audit():
    for name in names:
        bundle=json.loads((root/'game/locations'/(name+'.json')).read_text())
        rows=bundle['design']['rows']
        by_id={r['id']:r for r in rows}
        check(len(rows)==len(by_id),'identity')
        draft=prior.load(name+'-draft.json')
        play=prior.load(name+'-export.json')
        gate=by_id[play['gate']]
        check(draft['gate']==play['gate'] and gate['at'][0]//2400==play['cell']==0 and draft['cell']==1,'move')
        action=next(n for n in bundle['story']['nodes'] if n['id']==gate['link'])
        check(action['who']==draft['speaker']==play['speaker'] and action['who'] in by_id,'quest binding')
        check(gate['label']!='discard this' and not play['errors'] and draft['reset'],'discard')
        print('AUDIT',name,len(rows),play['gate'],action['id'],play['speaker'])
if __name__=='__main__':
    phases='legacy studio adversary package exported audit'.split()
    for phase in sys.argv[1:] or phases:
        if phase not in phases: raise ValueError(phase)
        globals()[phase]()
