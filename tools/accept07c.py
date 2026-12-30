"""07C acceptance on Windows. Use an isolated copy and an idle GPU."""
import csv, ctypes as ct, hashlib, json, math, os, subprocess as sp, sys, tempfile, time, zipfile
from pathlib import Path
os.environ['LUDO_M07C']='1'
import accept07b as prior
from accept07b import head,run,root,out,exe,build,unique,check
from accept04 import summary,save

worlds=('bellford','uplands')
modes=('station','intercept','late','interrupt')

def load(name):
    return json.loads((out/name).read_text(),object_pairs_hook=unique)

def parse(log,tag):
    return json.loads(next(line[len(tag):] for line in log.splitlines() if line.startswith(tag)),object_pairs_hook=unique)

def exact():
    text=run('continuity',head+['--script',root/'tools/continuity07c.gd'],'CONTINUITY failures=0')
    (out/'continuity.txt').write_text(text)
    with tempfile.TemporaryDirectory(dir=out) as folder:
        text=run('codec',head+['--script',root/'tools/codec07c.gd','--',folder+'/slot'],'CODEC failures=0')
        (out/'codec.txt').write_text(text)
        previous=json.loads((root/'results/m07b/build.json').read_text())
        archive=next(path/'Ludovarium-07B.zip' for path in [root/'Archive',root/'Releases'] if (path/'Ludovarium-07B.zip').is_file())
        check(hashlib.file_digest(archive.open('rb'),'sha256').hexdigest()==previous['zip'],'07B hash')
        p=Path(folder)
        (p/'bin').mkdir()
        with zipfile.ZipFile(archive) as z:
            for target in [p/'Ludovarium.pck',p/'bin/world.dll']:
                raw=z.read(target.name)
                check(hashlib.sha256(raw).hexdigest()==previous['current'][target.name],target)
                target.write_bytes(raw)
        evidence=[previous['zip']]
        for world in ('saltway','fenloop'):
            logs=[]
            for task,cmd in [('write',head[:2]+['--path',p,'--main-pack',p/'Ludovarium.pck']),('read',head)]:
                logs.append(run('bank-'+world+task,cmd+['--script',root/'tools/migrate07c.gd','--',task,world,p/world],'ok=true'))
            lines=lambda log:[l for l in log.splitlines() if l.startswith(('MID ','END '))]
            check(len(lines(logs[0]))==2 and lines(logs[0])==lines(logs[1]),'07B drift')
            evidence.extend(logs)
        (out/'migrate07b.txt').write_text('\n'.join(evidence))

# OS timings include startup and shutdown. Engine timings inside the driver
# cover just advancement. Sample working sets separately from engine heaps.
class Counters(ct.Structure):
    _fields_=[('cb',ct.c_uint32),('faults',ct.c_uint32)]+[(k,ct.c_size_t) for k in
        ('peak','working','paged_peak','paged','nonpaged_peak','nonpaged','pagefile','pagefile_peak','private')]

def measured(label,cmd,marker):
    stat=ct.WinDLL('psapi',use_last_error=True).GetProcessMemoryInfo
    times=ct.WinDLL('kernel32',use_last_error=True).GetProcessTimes
    path=out/(label+'.log')
    info=sp.STARTUPINFO()
    info.dwFlags|=sp.STARTF_USESHOWWINDOW
    rows=[]
    begin=time.perf_counter_ns()
    with path.open('wb') as f,sp.Popen(cmd,stdout=f,stderr=sp.STDOUT,startupinfo=info) as proc:
        handle=ct.c_void_p(int(proc._handle))
        counters=Counters()
        counters.cb=ct.sizeof(counters)
        def cpu():
            values=[ct.c_uint64() for _ in range(4)]
            check(times(handle,*[ct.byref(v) for v in values]),'GetProcessTimes')
            return [values[2].value//10,values[3].value//10]
        while proc.poll() is None:
            elapsed=(time.perf_counter_ns()-begin)//1000
            if elapsed>150000000:
                proc.kill()
                raise TimeoutError(label)
            if stat(handle,ct.byref(counters),counters.cb):
                rows.append([elapsed,*cpu(),counters.working,counters.peak,counters.private])
            time.sleep(.025)
        final=cpu()
    text=path.read_text(encoding='utf8',errors='replace')
    check(rows and not proc.returncode and marker in text and not any(k in text for k in ['ERROR:','FAIL ','leaked']),label+' failed, see '+str(path))
    with (out/(label+'-process.csv')).open('w',newline='') as f:
        w=csv.writer(f)
        w.writerow(['wall_us','kernel_us','user_us','working_bytes','peak_working_bytes','private_bytes'])
        w.writerows(rows)
    result=dict(wall_us=(time.perf_counter_ns()-begin)//1000,kernel_us=final[0],user_us=final[1],
                peak_working_bytes=max(r[4] for r in rows),sampled_private_bytes=max(r[5] for r in rows))
    print(label,'passed',result,flush=True)
    return text,result

def weekly():
    driver=[head[0].replace('_console.exe','.exe'),*head[1:]]+['--script',root/'tools/weekly07c.gd','--']
    result={}
    for world in worlds:
        for step in (86400,60,1):
            key=world+'-'+str(step)
            text,process=measured('week-'+key,driver+[world,str(step)],'WEEK ')
            row=parse(text,'WEEK ')
            check(row['valid'] and row['days'][-1]['tick']==604800,key)
            result[key]=dict(process=process,**row)
    local=run('no-network',driver+['harbor','60'],'LOCAL ')
    result['disabled']=parse(local,'LOCAL ')
    check(not result['disabled']['region'] and not result['disabled']['regional_fields'] and result['disabled']['local_commits']>0,'disabled')
    save('weekly.json',result)

def observe(binary,world,mode,label=''):
    cmd=[binary,'--headless','--fixed-fps','60','--quit-after','2400','--','world='+world,'road-probe',mode]
    text=run(label+world+'-'+mode,cmd,'DAILY failures=0')
    return parse(text,'DAILY ')

def replays():
    for world in worlds:
        for mode in modes: save(world+'-'+mode+'.json',observe(exe,world,mode))

def traversal(layouts=worlds, receipt='traversal.json'):
    result={}
    for world in layouts:
        text,process=measured('travel-'+world,[exe,'--resolution','1280x720','--disable-vsync','--max-fps','60','--quit-after','2000','--','world='+world,'daily-walk'],'TRAVEL failures=0')
        frames=parse(text,'FRAMES ')
        check('AMD Radeon 780M' in text and 'seams=2 missing=0' in text,world)
        with (out/(world+'-frames.csv')).open('w',newline='') as f:
            w=csv.writer(f)
            w.writerow(['mode','frame_us','stream_us','x','z','tick','engine_static_bytes','live_cells'])
            w.writerows(frames)
        result[world]=dict(process=process,log=[s for s in text.splitlines() if s.startswith(('LEG ','OpenGL ','TRAVEL '))])
        for mode in ('walk','run'):
            samples=[row[1] for row in frames if row[0]==mode]
            check(len(samples)>100,world+' '+mode)
            result[world][mode]=dict(frame_us=summary(samples),fps=len(samples)*1e6/sum(samples),over33ms=sum(v>33333 for v in samples))
        for image in ['market','walker']:
            if image=='market': run('capture-'+world,[exe,'--quit-after','230','--','town-capture','world='+world],'OpenGL')
            (out/(world+'-'+image+'.png')).write_bytes((build/(image+'.png')).read_bytes())
    save(receipt,result)

def audit():
    report={}
    ticks=86400
    weekly_data=load('weekly.json')
    for world in worlds:
        pack=json.loads((root/'game/packs'/(world+'.json')).read_text(),object_pairs_hook=unique)
        net=pack['rules']['network']
        profiles={row['id']:row for row in pack['instances'] if 'mind' in row}
        roles={a[0]:a for a in net['assign']}
        baseline=load(world+'-late.json')
        expected={s['tick']:s['hash'] for s in baseline['samples']}
        for block in [1,60,86400]:
            run_data=weekly_data[world+'-'+str(block)]
            check(all(expected[d['tick']]==d['hash'] for d in run_data['days']),world+' day partition')
        for mode in modes:
            key=world+'-'+mode
            record=load(key+'.json')
            state=record['state']
            region=state['region']
            history=region['history']
            samples=record['samples']
            check(record['bank_bytes']>0 and state['tick']==7*ticks,key)
            if mode!='interrupt':
                check(state==baseline['state'] and not region['commands'],key+' observer')
                check(all(expected[s['tick']]==s['hash'] for s in samples),key+' sample hash')
            else:
                check(record['hash']!=baseline['hash'] and [c['key'] for c in region['commands']]==['purchase',net['links'][1][0],net['links'][0][0]],key+' commands')
                check(any(e['event']=='blocked' for e in history),key+' blockage')
            if mode=='intercept': check(record['evicted']>0,key+' churn')
            if mode=='late': check(not samples[-2]['cells'] and samples[-1]['views'],key+' first visit')
            for sample in samples:
                views={i:p for i,p in sample['poses'].items() if [p[0]//2400,p[1]//2400] in sample['cells']}
                check(views==sample['views'] and len(views)==len(set(sample['handles'].values())),key+' bindings')
            funds={i:r['mind']['cash'] for i,r in profiles.items()}
            food={i:r['mind']['food'] for i,r in profiles.items()}
            meals=0
            shifts=set()
            home=set()
            paid=set()
            failed=set()
            sales=set()
            stationed=set()
            player=net['pocket']
            purchased=0
            previous=-1
            for event in history:
                t=event['tick']
                day=t//ticks
                check(previous<=t<=state['tick'],key+' timeline')
                previous=t
                person=event['actor']
                tag=event['event']
                target=event['target']
                amount=event['amount']
                task=person,day
                if tag=='meal':
                    food[person]-=1
                    meals+=1
                if tag=='meal purchased':
                    check(amount==1 and player>=1,key+' exchange')
                    food[person]-=1
                    funds[person]+=1
                    player-=1
                    purchased+=1
                if tag=='staff': stationed.add((person,day))
                if tag=='shift' and person in net['workers']:
                    check(task not in shifts and t%ticks==profiles[person]['mind']['shift'][0],key+' shift')
                    shifts.add(task)
                if tag in ('wage','sale','insufficient funds'):
                    _,_,_,employer,price,_,uid=roles[person]
                    check(target==employer and amount==price,key+' agreement')
                    if tag=='insufficient funds':
                        check(funds[target]<price and task in shifts-home-paid-failed,key+' supply')
                        failed.add(task)
                    else:
                        check((target,day) in stationed,key+' staffed')
                        funds[target]-=amount
                        funds[person]+=amount
                        if tag=='wage':
                            check(task in shifts-home-paid-failed and not uid,key+' wage')
                            paid.add(task)
                        else:
                            check(uid==event['uid'] and uid not in sales and state['rpg']['stacks'][uid]['bag']==target,key+' reserved unit')
                            sales.add(uid)
                if tag=='home' and person in net['workers']:
                    check(task in paid|failed and task not in home and target==roles[person][1],key+' home')
                    home.add(task)
                check(min(funds.values())>=0 and min(food.values())>=0,key+' overdraft')
            check(shifts==home==paid|failed and len(home)==7*len(net['workers']) and failed,key+' attendance')
            check(sales==set(state['rpg']['stacks']) and len(sales)==region['sales'],key+' unique')
            check(state['player_food']==purchased and state['rpg']['wallet']==player and state['eaten']==meals,key+' player')
            for actor,row in state['people'].items():
                check((row['cash'],row['food'])==(funds[actor],food[actor]),key+' receipts')
                if actor in net['workers']:
                    src=profiles[actor]
                    check(all(s['poses'][actor]==[src['x']*100,src['z']*100] for s in samples if s['tick']%ticks==42000),key+' sleeping berth')
            report[key]=dict(hash=record['hash'],events=len(history),shifts=len(shifts),home=len(home),paid=len(paid),shortfalls=len(failed),sales=len(sales),meal_purchases=purchased,meals=meals,coins=funds,bank_bytes=record['bank_bytes'])
    save('daily-audit.json',report)
    print('DAILY audit passed',len(report))

def regression():
    sp.run([sys.executable,'-B','tools/accept07b.py'],check=True)

if __name__=='__main__':
    for phase in sys.argv[1:] or ['regression','exact','weekly','replays','audit','traversal']:
        if phase not in ['regression','exact','weekly','replays','audit','traversal']: raise ValueError(phase)
        globals()[phase]()
