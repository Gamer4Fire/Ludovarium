"""10A equipment acceptance. Run only in private review copies."""
import os,sys,json,subprocess,tempfile,zipfile,hashlib
os.environ['LUDO_M10A']='1'
import accept09b as prior
from accept08a import measured,load
from accept04 import run,head,exe,out,root,check,summary,save
names=('vellum','beacon')
def migration():
    known=json.loads((root/'results/m09b/build.json').read_text())
    archive=next(p/'Ludovarium-09B.zip' for p in [root/'Archive',root/'Releases'] if (p/'Ludovarium-09B.zip').is_file())
    check(hashlib.sha256(archive.read_bytes()).hexdigest()==known['zip'],'09B archive')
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
                log=run('archived-'+name+phase,cmd+['--script',root/'tools/migrate10a.gd','--',name,phase,p/name,p/'sources.zip'],'09B MIGRATION PASS')
                states.append(next(l for l in log.splitlines() if l.startswith('BANK ')))
                reports.append(log)
            check(states[0]==states[1],name+' migration drift')
    (out/'migrate09b.txt').write_text('\n'.join(reports))



def studio():
    log=run("outfits-kit",[head[0],"--path","game","--editor","--resolution","1480x900","--quit-after","3200","--","gear-studio"],"GEAR KIT ok=true")
    for n in names:
        child=(out/(n+'-child.log')).read_text()
        check('GEAR '+n+' failures=0' in child and "ERROR:" not in child,n)
        log+=child
    (out/'equipment-kit.txt').write_text(log)


def adversary():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        log=run('gear-cases',head+['--script',root/'tools/cases10a.gd','--',folder],'EQUIPMENT CASES failures=0')
        (out/'gear-cases.txt').write_text(log,encoding='utf8')

def exported():
    results={}
    for name in names:
        log,process=measured(name+'-wear',[exe,'--resolution','1280x720','--disable-vsync','--max-fps','60','--quit-after','1500','--','location='+name,'location-test'],'GEAR '+name+' failures=0')
        check('780M' in log,name)
        results[name]=process
    save('equipment-process.json',results)

def audit():
    proof=[]
    for n in names:
        draft,play=[load(n+'-'+mode+'-gear.json') for mode in ['draft','play']]
        check(draft.pop('pid')!=play.pop('pid') and draft==play and not play['errors'],n+' preview drift')
        check(play['rigs']['player']=='Runner' and play['rigs']['harbor:lin']=='Walker','rigs')
        check(play['quest']['stage']==n+':finish' and play['journey'][1]!=play['journey'][2],'travel and quest')
        check([s[0] for s in play['steps']]==['initial','base','layer','remove','locker','return','again','restored'],'input coverage')
        doc=json.loads((root/'game/locations'/(n+'.json')).read_text())
        rows=doc['design']['equipment']['rows']
        masses={r[1]:r[3] for r in rows if r[0]==2}
        for i,(step,earned,stats,current,derived,grams,worn,npc,ready,stacks) in enumerate(play['steps']):
            on=i in [2,6,7]
            check(ready==on and earned['Reading']==1 and stats['Reading']==(3 if on else 1),'skill predicate')
            check(current['Vitality']==70 and derived['Vitality']==(80 if i else 70),'no refill')
            check(npc==[n+':e',n+':f'] and worn==([] if not i else [n+':a']+([n+':b'] if on else [])),'bindings')
            check(sum(masses.get(r['item'],0)*r['count'] for r in stacks.values() if r['bag']=='player')==grams,'weight')
            check(stacks[n+':b']['bag']==('harbor:locker' if i==4 else 'player') and stacks[n+':b']['condition']==8050,'ownership')
        proof.append(n+' '+play['end'])
    (out/'equipment-audit.txt').write_text('\n'.join(proof)+'\n')
    print('EQUIPMENT AUDIT PASS')

if __name__=='__main__':
    for phase in sys.argv[1:] or ['studio','migration','adversary','exported','audit']:
        if phase not in ['migration','studio','adversary','exported','audit']: raise ValueError(phase)
        globals()[phase]()
