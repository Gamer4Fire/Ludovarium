"""Independent double entry audit using pack seeds, daily events and snapshots."""
from pathlib import Path
import json, statistics, os
root=Path(__file__).resolve().parents[1]
out=root/('results/m12c' if os.getenv('LUDO_M12C')=='1' else 'results/m12b' if os.getenv('LUDO_M12B')=='1' else 'results/m12a' if os.getenv('LUDO_M12A')=='1' else 'results/m11e' if os.getenv('LUDO_M11E')=='1' else 'results/m11d' if os.getenv('LUDO_M11D')=='1' else 'results/m11c' if os.getenv('LUDO_M11C')=='1' else 'results/m11b' if os.getenv('LUDO_M11B')=='1' else 'results/m11a' if os.getenv('LUDO_M11A')=='1' else 'results/m10c' if os.getenv('LUDO_M10C')=='1' else 'results/m10b' if os.getenv('LUDO_M10B')=='1' else 'results/m10a' if os.getenv('LUDO_M10A')=='1' else 'results/m09b' if os.getenv('LUDO_M09B')=='1' else 'results/m09a' if os.getenv('LUDO_M09A')=='1' else 'results/m08e' if os.getenv('LUDO_M08E')=='1' else 'results/m08d' if os.getenv('LUDO_M08D')=='1' else 'results/m08c' if os.getenv('LUDO_M08C')=='1' else 'results/m08b' if os.getenv('LUDO_M08B')=='1' else 'results/m08a' if os.getenv('LUDO_M08A')=='1' else 'results/m07d')

def require(ok,msg):
    if not ok: raise ValueError(msg)

def read(name):
    return json.loads((out/name).read_text())

def audit_world(name):
    pack=json.loads((root/'game/packs'/(name+'.json')).read_text())
    plan=pack['rules']['network']
    bag={a['id']:[a['mind']['cash'],a['mind']['food']] for a in pack['instances'] if 'mind' in a}
    duties={a[0]:a for a in plan['assign']}
    stacks=json.loads((root/'game/packs'/(name+'.rpg.json')).read_text())['instances']
    total=[sum(x[k] for x in bag.values()) for k in [0,1]]
    total[0]+=plan['pocket']
    rows=[]
    simulation={}
    for step in (86400,137):
        parts=read(f'{name}-{step}.json')
        data=[row for part in parts for row in part['rows']]
        require(len(data)==90 and len(parts)==3,'duration')
        simulation[step]=dict(sim_us=sum(p['sim_us'] for p in parts),calls=sum(p['calls'] for p in parts),
            peak_process_bytes=max(p['process']['peak_working_bytes'] for p in parts))
        if not rows: rows=data
        require([d['hash'] for d in rows]==[d['hash'] for d in data],'partitions')
    for mode in ('late','intercept'):
        observed=read(name+'-'+mode+'.json')
        require([r['hash'] for r in rows]==observed['hashes'],'observation drift')
        require(all(s['poses'][a]==p for s in observed['samples'] for a,p in s['views'].items()),'binding')
    eaten=paid=failed=purchases=blocked=sold=returned=0
    for day,row in enumerate(rows):
        require(row['day']==day+1,'order')
        prev=day*86400
        home=set()
        settled=set()
        for tick,person,kind,target,n in row['events']:
            require(prev<=tick<=(day+1)*86400,'time')
            prev=tick
            if kind=='meal':
                bag[person][1]-=1
                eaten+=1
            if kind=='meal purchased':
                purchases+=1
                bag[person][0]+=1
                bag[person][1]-=1
            if kind=='blocked': blocked+=1
            if kind in ('wage','sale','insufficient funds'):
                _,_,_,boss,price,_,uid=duties[person]
                require(target==boss and n==price,'contract')
                if kind=='insufficient funds':
                    require(bag[boss][0]<price,'shortage')
                    failed+=1
                else:
                    bag[boss][0]-=price
                    bag[person][0]+=price
                    if kind=='sale':
                        require(stacks[uid]['bag']==person,'title')
                        stacks[uid]['bag']=boss
                        sold+=1
                    else: paid+=1
                if kind!='sale':
                    require(person not in settled,'duplicate')
                    settled.add(person)
            if kind=='home' and person in plan['workers']:
                require(person in settled-home and duties[person][1]==target,'commute')
                returned+=1
                home.add(person)
            require(all(min(v)>=0 for v in bag.values()),'overdraft')
        require(home==settled==set(plan['workers']),'missing obligation')
        require(row['stacks']==stacks and row['cash_food']==bag and row['eaten']==eaten,'ledger')
        require(row['box']=={plan['locker']:{'food':1,'cash':1}} and row['player']==[plan['pocket']-2,0],'personal storage')
        require([sum(x[k] for x in bag.values())+row['player'][k]+1+k*eaten for k in [0,1]]==total,'conservation')
    require(blocked>=3 and failed and paid and purchases==1 and sold==len(stacks),'coverage')
    return dict(returns=returned,wages=paid,shortfalls=failed,blocked=blocked,sales=sold,eaten=eaten,
        total_cash_food=total,hash=rows[-1]['hash'],simulation=simulation,
        metrics={k:[min(vals),statistics.median(vals),max(vals)] for k in
            ('checkpoint_bytes','history_bytes','bank_bytes','save_us','load_us') for vals in [[r[k] for r in rows]]})

def audit():
    results={w:audit_world(w) for w in ('fairwater','ridgeway')}
    (out/'season-audit.json').write_text(json.dumps(results,indent=2)+'\n')
    print('07D audit passed',results)

if __name__=='__main__': audit()
