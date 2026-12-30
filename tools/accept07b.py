"""07B Windows acceptance. Run from repo root with the private toolchain."""
import hashlib, json, os, subprocess, sys, tempfile, zipfile
os.environ['LUDO_M07B']='1'
from accept07a import head, run, root, out, exe, unique, check, build
from pathlib import Path

def studio():
    record=json.loads((root/'results/m07a/build.json').read_text())
    old=next(p/'Ludovarium-07A.zip' for p in (root/'Archive',root/'Releases') if (p/'Ludovarium-07A.zip').is_file())
    check(hashlib.sha256(old.read_bytes()).hexdigest()==record['zip'],'07A archive')
    with tempfile.TemporaryDirectory(dir=out,prefix='legacy-') as directory:
        d=Path(directory)
        (d/'bin').mkdir()
        with zipfile.ZipFile(old) as z:
            for path in (d/'bin/world.dll',d/'Ludovarium.pck'):
                data=z.read(path.name)
                check(hashlib.sha256(data).hexdigest()==record['current'][path.name],path.name)
                path.write_bytes(data)
        bank=str(d/'legacy.save')
        original=root/'game/worlds/highroad.json'
        before=original.read_bytes()
        writer=run('old-writer',head[:2]+['--path',d,'--main-pack',d/'Ludovarium.pck','--script',root/'tools/bank07b.gd','--',bank],'07A WRITER ')
        os.environ['LUDO_OLD_BANK']=bank
        try:
            log=run('network-kit',head[:1]+['--path','game','--editor','--resolution','1280x800','--quit-after','1600','--','kit-network']+(['kit-daily'] if os.getenv('LUDO_M07C') else []),'NETWORK KIT ok=true')
        finally: del os.environ['LUDO_OLD_BANK']
        check(before==original.read_bytes() and writer.split('07A WRITER ')[1].split()[0]==log.split('07B READER ')[1].split()[0],'rename migration')
        count=6 if os.getenv("LUDO_M07D") else 4 if os.getenv('LUDO_M07C') else 2
        check(log.count('records preserved=true')==count and log.count('SAVE Saved')==count,'layout coverage')
        (out/'network-kit.txt').write_text(record['zip']+'\n'+writer+log,encoding='utf8')

def malformed():
    with tempfile.TemporaryDirectory(dir=out) as temp:
        log=run('fractions',head+['--script',root/'tools/recovery07b.gd','--',temp+'/road.save'],'BANK failures=0')
        check(log.count('refused=true intact=true')==14,'fraction cases')
        (out/'fractions.txt').write_text(log)
        log=run('network-banks',head+['--script',root/'tools/network07b.gd','--',temp+'/net.save'],'NETWORK BANK errors=0')
        (out/'network-banks.txt').write_text(log)

def observe(binary,world,mode,label=''):
    log=run(label+world+'-'+mode,[binary,'--headless','--fixed-fps','60','--quit-after','1600','--','world='+world,'road-probe',mode],'ROAD failures=0')
    return json.loads(next(line[8:] for line in log.splitlines() if line.startswith('NETWORK ')),object_pairs_hook=unique)

worlds=('saltway','fenloop')
modes=('destination','intercept','late','open')
def capture():
    for world in worlds:
        run('render-'+world,[exe,'--quit-after','250','--','town-capture','world='+world],'OpenGL')
        for name in ('market','walker'):
            (out/(world+'-'+name+'.png')).write_bytes((build/(name+'.png')).read_bytes())

def networks():
    for world in worlds:
        for mode in modes:
            data=observe(exe,world,mode)
            (out/(world+'-'+mode+'.json')).write_text(json.dumps(data,indent=2)+'\n')

def verify(condition,context):
    if not condition: raise AssertionError(context)

def trajectories():
    for world in worlds:
        log=run('trajectory-'+world,head+['--script',root/'tools/trajectory07b.gd','--',world],'PATHS ')
        raw=json.loads(next(line[6:] for line in log.splitlines() if line.startswith('PATHS ')),object_pairs_hook=unique)
        (out/(world+'-paths.json')).write_text(json.dumps(raw,indent=2)+'\n')

def validate_paths(world,reference,spec):
    rows=json.loads((out/(world+'-paths.json')).read_text(),object_pairs_hook=unique)
    verify(rows['hash']==reference['samples'][-1]['hash'],world+' tick partition')
    events=reference['state']['region']['history']
    roads={k:(a,b,opened) for k,a,b,opened in spec['links']}
    nodes={key:(x*100,z*100) for key,x,z in spec['nodes']}
    sales=[]
    paths={}
    for actor,path in rows['paths'].items():
        verify(path[0][0]==0 and path[-1][0]==8200,'coverage')
        frames=[]
        for i,(t,x,z,(dx,dz,cash,food,activity)) in enumerate(path):
            end=path[i+1][0] if i+1<len(path) else 8201
            verify(t==len(frames) and abs(dx)+abs(dz) in [0,4],actor+' speed')
            if frames: verify((frames[-1][0]+dx,frames[-1][1]+dz)==(x,z),actor+' discontinuity')
            for index in range(end-t):
                frames.append((x+index*dx,z+index*dz,cash,food,activity))
        paths[actor]=frames
    # Reconstruct each active lane independently from positions. A road
    # interior excludes the small local staging area at either endpoint.
    lane_ticks=0
    for t in range(8201):
        occupied=set()
        for actor,frames in paths.items():
            x,z,_,_,activity=frames[t]
            if activity!='traveling': continue
            for edge,(a,b,opened) in roads.items():
                u,v=nodes[a],nodes[b]
                if (u[0]==v[0]==x and min(u[1],v[1])<z<max(u[1],v[1])) or (u[1]==v[1]==z and min(u[0],v[0])<x<max(u[0],v[0])):
                    verify(opened and edge not in occupied,actor+' lane')
                    lane_ticks+=1
                    occupied.add(edge)
                    break
            else: verify((x,z) in nodes.values(),'off road')
    for e in events:
        if e['event']!='sale': continue
        t=e['tick']
        seller,buyer=paths[e['actor']],paths[e['target']]
        for i in range(t-spec['service'],t):
            a,b=seller[i],buyer[i]
            verify(a[4]=='trading' and b[4]=='at market' and abs(a[0]-b[0])+abs(a[1]-b[1])<=200,'remote posting')
        verify(seller[t][2]-seller[t-1][2]==buyer[t-1][2]-buyer[t][2]==e['amount'],'non-atomic posting')
        sales.append(dict(tick=t,seller=seller[t-1],buyer=buyer[t-1]))
    verify(lane_ticks>0 and len(sales)==2,'lane or service coverage')
    return dict(tracked_ticks=8201*len(paths),lane_ticks=lane_ticks,service=sales)

def audit():
    report={}
    for world in worlds:
        pack=json.loads((root/'game/packs'/(world+'.json')).read_text(),object_pairs_hook=unique)
        spec=pack['rules']['network']
        orders={a[0]:a for a in spec['assign'] if a[3]}
        accounts={r['id']:r['mind'] for r in pack['instances'] if 'mind' in r}
        coords={key:[100*x,100*z] for key,x,z in spec['nodes']}
        reference=None
        for mode in modes:
            key=world+'-'+mode
            data=json.loads((out/(key+'.json')).read_text(),object_pairs_hook=unique)
            state=data['state']
            samples=data['samples']
            events=state['region']['history']
            verify(len(orders)==2 and len(accounts)==5 and len(coords)==4,key)
            if reference is None: reference=data
            if mode!='open':
                verify(state==reference['state'],key+' final')
                hashes={row['tick']:row['hash'] for row in reference['samples']}
                verify(all(r['hash']==hashes[r['tick']] for r in samples),key+' intermediate')
            else: verify(state!=reference['state'] and events[0]['event']=='opened',key+' command')
            if mode=='late': verify(not samples[-2]['cells'] and samples[-1]['views'],key+' visit')
            if mode=='intercept': verify(data['evicted']>10 and sum(t['tick']==1000 for t in samples)>10,key+' churn')
            for sample in samples:
                visible={a:p for a,p in sample['poses'].items() if [p[0]//2400,p[1]//2400] in sample['cells']}
                verify(visible==sample['views'] and len(set(sample['handles'].values()))==len(visible),key+' projection')
            cash={k:v['cash'] for k,v in accounts.items()}
            food={k:v['food'] for k,v in accounts.items()}
            sold=set()
            t=-1
            for e in events:
                verify(t<=e['tick']<=8200,key+' order')
                t=e['tick']
                actor=e['actor']
                if e['event']=='meal':
                    food[actor]-=1
                    verify(food[actor]>=0,key+' meals')
                if e['event']=='sale':
                    _,_,_,buyer,price,_,uid=orders[actor]
                    verify(e['target']==buyer and e['amount']==price and e['uid']==uid and uid not in sold,key+' sale')
                    verify(t>=accounts[buyer]['shift'][0]+50+spec['service'],key+' shift')
                    sold.add(uid)
                    cash[buyer]-=price
                    cash[actor]+=price
                    stack=state['rpg']['stacks'][uid]
                    verify(stack['count']==1 and stack['bag']==buyer and cash[buyer]>=0,key+' ownership')
            verify(sold==set(state['rpg']['stacks']) and len(sold)==2,key+' unique')
            for person,a in state['people'].items():
                verify((a['cash'],a['food'])==(cash[person],food[person]),key+' balances')
            tags=[e['event'] for e in events]
            verify((mode=='open' or 'contention' in tags) and 'meal' in tags and 'sleep' in tags,key+' needs')
            for actor,order in orders.items():
                personal=[e for e in events if e['actor']==actor]
                times=[]
                for name in ['departure','arrival','sale']:
                    hits=[e['tick'] for e in personal if e['event']==name]
                    verify(len(hits)==1,key+' '+name)
                    times+=hits
                verify(times[0]<times[1]<times[2],key+' sequence')
                location=order[1]
                for e in personal:
                    if e['event'] not in ['via','arrival']: continue
                    edge=next(link for link in spec['links'] if set(link[1:3])=={location,e['target']})
                    verify(edge[3] or mode=='open',key+' road')
                    location=e['target']
                verify(location==order[2],key+' destination')
            verify(mode=='open' or 'detour' in tags,key+' alternate')
            report[key]=dict(events=len(events),coins=cash,meals=state['eaten'],sales=[e['tick'] for e in events if e['event']=='sale'],samples=len(samples),elapsed_us=data['elapsed_us'],hash=samples[-1]['hash'])
        report[world+'-paths']=validate_paths(world,reference,spec)
    (out/'network-audit.json').write_text(json.dumps(report,indent=2)+'\n')
    print('07B audit passed',len(report))

def regression():
    subprocess.run([sys.executable,'-B','tools/accept07a.py'],check=True)

if __name__=='__main__':
    for task in sys.argv[1:] or ['studio','malformed','regression','capture','networks','trajectories','audit']:
        if task not in ('studio','malformed','regression','capture','networks','trajectories','audit'): raise ValueError(task)
        globals()[task]()
