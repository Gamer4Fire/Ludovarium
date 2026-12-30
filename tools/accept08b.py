"""Private 08B acceptance. Keep fixture authorship in the Godot Kit."""
import os,sys,json,hashlib,zipfile,subprocess,tempfile
from pathlib import Path
os.environ['LUDO_M08B']='1'
import accept08a as prior
from accept08a import out,root,head,exe,load,save,check,run,parse,package
games=('toll','flux')

def legacy():
    subprocess.run([sys.executable,'-B','tools/accept08a.py'],check=True)

def studio():
    log=run('coordinated',[head[0],'--path','game','--editor','--resolution','1280x820','--quit-after','10000','--','coordinated-test'],'COORDINATED KIT ok=true')
    (out/'coordinated.txt').write_text(log,encoding='utf8')
    check('deadband:bell needs deadband:bargain' in log,'cycle')
    for key in games:
        proof=load(key+'-walk.json')
        check(all(proof.get(k) for k in ('reset','isolated','paused','stepped','journal','opened')) and proof['ticks']>20 and proof['metres']>.1,'walk '+key)
        check(proof['reply']=='UNPUBLISHED '+key and ':active' in proof['stages'][1],'seed')
        check('UNPUBLISHED' not in (root/'game/stories'/(key+'.json')).read_text(),'draft leaked')
        check(proof['stats']['Trade' if key=='toll' else 'Repair']==9,'inventory setup')
        if key=='flux': check(proof['items']['vale:supply']['bag']=='vale:locker','stow')
        check((out/(key+'-draft.png')).stat().st_size>20000,'render')

def adversary():
    log=run('cycle',head+['--script',root/'tools/cycle08b.gd'],'accepted=false')
    log+=run('conflicts',head+['--script',root/'tools/conflicts08b.gd'],'CONFLICTS failures=0')
    (out/'conflicts.txt').write_text(log,encoding='utf8')

def migration():
    known=json.loads((root/'results/m08a/build.json').read_text())
    archive=next(p/'Ludovarium-08A.zip' for p in [root/'Archive',root/'Releases'] if (p/'Ludovarium-08A.zip').is_file())
    check(hashlib.sha256(archive.read_bytes()).hexdigest()==known['zip'],'08A zip')
    reports=[known['zip']]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        p=Path(folder)
        (p/'bin').mkdir()
        with zipfile.ZipFile(archive) as z:
            for f in [p/'Ludovarium.pck',p/'bin/world.dll']:
                data=z.read(f.name)
                check(hashlib.sha256(data).hexdigest()==known['current'][f.name],f)
                f.write_bytes(data)
        for name in (*prior.stories,*games):
            states=[]
            writer=head if name in games else head[:2]+['--path',p,'--main-pack',p/'Ludovarium.pck']
            for mode,cmd in [('write',writer),('read',head)]:
                log=run('process-'+name+mode,cmd+['--script',root/'tools/restore08b.gd','--',name,mode,p/name],' failures=0')
                states.append(next(line for line in log.splitlines() if line.startswith('RESTORE ')))
                reports.append(log)
            check(states[0]==states[1],name+' restart mismatch')
    (out/'migrate08a.txt').write_text('\n'.join(reports))

def observe(binary,key,label=''):
    text=run(label+key,[binary,'--headless','--fixed-fps','60','--quit-after','1600','--','story='+key,'story-test','joint'],'ADVENTURE failures=0')
    return parse(text,'COORDINATED ')

def exported():
    for key in games: save(key+'.json',observe(exe,key))

def audit():
    result={}
    for key in games:
        game=json.loads((root/'game/stories'/(key+'.json')).read_text())
        rows={r['id']:r for r in game['nodes']}
        states=[r['id'] for r in game['nodes'] if r['kind']==0]
        report=load(key+'.json')
        log=report['story']['log']
        done=set()
        payout=0
        for action,tick,value in log:
            row=rows[action]
            check(action not in done and row['source'] in states and row['kind']==4,'order')
            check(row['ref'] in done if row['test']==6 else value>=row['threshold'],'cross dependency')
            states[states.index(row['source'])]=row['dest']
            done.add(action)
            payout+=row['amount']
            if row['effect']==2: check(report['gates'][row['target']],'gate')
        check(states==report['story']['stage'] and all(rows[s]['kind']==3 for s in states),'journal')
        check(len(log)==5 and log[-1][1]==log[-2][1] and report['evicted']>0,'coverage')
        if key=='flux': check(report['wallet']==payout==6 and report['payer']==0,'cash')
        result[key]=dict(payout=payout,stages=states,ordered=log)
    save('joint-audit.json',result)
    print('08B joint audit passed')

def pace():
    names=prior.stories
    try:
        prior.stories=games
        prior.pace('joint-pacing.json')
    finally: prior.stories=names

if __name__=='__main__':
    names='legacy studio adversary migration package exported audit pace'.split()
    for task in sys.argv[1:] or names:
        if task not in names: raise ValueError(task)
        globals()[task]()
