"""Reconstruct the authored journey without loading Godot or native code."""
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
import os
out=root/('results/m12c' if os.getenv('LUDO_M12C')=='1' else 'results/m12b' if os.getenv('LUDO_M12B')=='1' else 'results/m12a' if os.getenv('LUDO_M12A')=='1' else 'results/m11e' if os.getenv('LUDO_M11E')=='1' else 'results/m11d' if os.getenv('LUDO_M11D')=='1' else 'results/m11c' if os.getenv('LUDO_M11C')=='1' else 'results/m11b' if os.getenv('LUDO_M11B')=='1' else 'results/m11a' if os.getenv('LUDO_M11A')=='1' else 'results/m10c' if os.getenv('LUDO_M10C')=='1' else 'results/m10b' if os.getenv('LUDO_M10B')=='1' else 'results/m10a' if os.getenv('LUDO_M10A')=='1' else 'results/m09b' if os.getenv('LUDO_M09B')=='1' else 'results/m09a' if os.getenv('LUDO_M09A')=='1' else 'results/m08e' if os.getenv('LUDO_M08E')=='1' else 'results/m08d' if os.getenv('LUDO_M08D')=='1' else 'results/m08c' if os.getenv('LUDO_M08C')=='1' else 'results/m08b' if os.getenv('LUDO_M08B')=='1' else 'results/m08a' if os.getenv('LUDO_M08A')=='1' else 'results/m07d' if os.getenv('LUDO_M07D')=='1' else 'results/m07c' if os.getenv('LUDO_M07C')=='1' else 'results/m07b' if os.getenv('LUDO_M07B')=='1' else 'results/m07a')
def check(ok,msg):
    if not ok: raise ValueError(msg)
def unique(pairs):
    d=dict(pairs)
    check(len(d)==len(pairs),'duplicate JSON key')
    return d
def read(path):
    return json.loads(path.read_text(encoding='utf8'),object_pairs_hook=unique)

def audit():
    pack=read(root/'game/packs/highroad.json')
    catalog=read(root/'game/packs/highroad.rpg.json')
    data=pack['rules']['journey']
    people={r['id']:r for r in pack['instances'] if 'mind' in r}
    x={r['id']:int(r['x']) for r in pack['instances']}
    a=data['towns'][data['origin']]
    b=data['towns'][1-data['origin']]
    who=data['traveler']
    buyer=b['resident']
    cargo=data['cargo']
    price=data['price']
    start=data['start']
    origin=a['x']
    distance=lambda pos:abs(pos-origin)*25
    depart=start+distance(x[a['gate']])
    arrive=start+distance(x[b['gate']])
    checkpoint=start+distance(x[data['barrier']])-25
    market=start+distance(b['x'])
    due=market+data['service']
    direction=1 if b['x']>origin else -1
    base={i:r['mind']['cash'] for i,r in people.items()}
    paid=base.copy()
    paid[who]+=price
    paid[buyer]-=price
    control=None
    ticks={}
    report={}
    for mode in ['destination','intercept','late','blocked','pause']:
        raw=read(out/(mode+'.json'))
        state=raw['state']
        r=state['region']
        samples=raw['samples']
        shift=150 if mode in ('blocked','pause') else 0
        freeze={'blocked':checkpoint,'pause':2100}.get(mode,100000)
        def pos(t):
            u=t-min(shift,max(0,t-freeze))
            travel=max(0,min(market-start,u-start))
            rest=max(0,u-due)
            return [origin*100+direction*(travel*4+min(rest,50)*4),1200-min(75,max(0,rest-50))*4]
        expected=[]
        for town in [a,b]:
            expected.extend([(town['shift'],town['resident'],'shift'),(town['shift']+75,town['resident'],'working')])
        expected.extend((t+(shift if t>freeze else 0),who,event) for t,event in [
            (start,'start'),(depart-25,'approach'),(depart,'departure'),(checkpoint,'checkpoint'),
            (checkpoint+25,'pass'),(arrive-25,'approach'),(arrive,'arrival'),(market,'market'),
            (due,'sale'),(due+50,'leave_market'),(due+125,'resting')])
        if mode=='blocked':
            expected.extend([(2100,who,'bar '+data['barrier']),(checkpoint,who,'blocked'),(checkpoint+150,who,'open '+data['barrier'])])
        if mode=='pause': expected.append((2100,who,'pause'))
        expected.sort(key=lambda v:v[:2])
        history=r['history']
        check(expected==[(e['tick'],e['actor'],e['event']) for e in history],mode+' order')
        for i,e in enumerate(history):
            check(e['sequence']==i+1,'sequence')
            if e['actor']==who: check(e['pos']==pos(e['tick']),'event location')
        check(r['receipt']==dict(uid=cargo,buyer=buyer,seller=who,price=price,tick=due+shift),'receipt')
        check(r['sold'] and r['eta']==arrive+shift and set(state['people'])==set(people),'membership')
        check(state['rpg']['stacks']=={cargo:dict(catalog['instances'][cargo],bag=buyer)},'unique ownership')
        for actor,person in state['people'].items():
            for field in ['trust','known','role','shift','food']:
                check(person[field]==people[actor]['mind'][field],'identity '+field)
            check(person['cash']==paid[actor],'closing cash')
        check(all(c['due']==-1 and not c['moving'] for c in r['queue'].values()),'pending events')
        handles=set()
        for snap in samples:
            t=snap['tick']
            check(snap['count']==sum(e['tick']<=t for e in history),'history prefix')
            change=2100 if mode=='pause' else 2825
            check(snap['eta']==arrive+(shift if t>=change else 0),'ETA')
            poses={who:pos(t)}
            for town in [a,b]:
                poses[town['resident']]=[town['x']*100,1600-min(75,max(t-town['shift'],0))*4]
            check(snap['poses']==poses,f'{mode} position at {t}')
            check(snap['place']==(a['id'] if t<depart else data['road'] if t<arrive+shift else b['id']),'membership timeline')
            check(snap['coins']==(base if t<due+shift else paid) and sum(snap['coins'].values())==sum(base.values()),'money')
            check(snap['owner']==(who if t<due+shift else buyer),'owner')
            visible={k:v for k,v in poses.items() if v[0]//2400 in snap['cells']}
            check(snap['views']==visible and set(snap['handles'])==set(visible),'binding')
            check(len(set(snap['handles'].values()))==len(visible),'duplicate handle')
            if who in visible: handles.add(snap['handles'][who])
            if mode=='destination': check(buyer in visible,'lost destination')
            if mode=='late' and t<4800: check(not snap['cells'],'early observation')
            if not shift:
                check(ticks.setdefault(t,snap['hash'])==snap['hash'],f'logical divergence {mode} {t}')
        if mode=='intercept':
            check(len(handles)>=101 and any(s['tick']==2100 and s['views'].get(who)==[7200,1200] for s in samples),'churn or intercept')
        if mode=='late': check(not samples[-2]['views'] and buyer in samples[-1]['views'] and who in samples[-1]['views'],'first visit')
        if not shift:
            if control is None: control=state
            check(control==state,'whole state divergence')
        report[mode]=dict(departure=depart,arrival=arrive+shift,sale=due+shift,events=len(history),
            balance=paid,owner=buyer,bindings_checked=len(samples),courier_handles=len(handles),
            evictions=raw['evicted'],digest=samples[-1]['hash'])
    check(all(t in ticks for t in [1199,1200,2100,2107,4199,4200,4434,4435,4800]),'coverage')
    for hz in [30,60,120]:
        rows=(out/f'walk-{hz}.txt').read_text().splitlines()
        trace={int(line.split()[1]):line.split()[-1] for line in rows if line.startswith('PLAY ')}
        check(len(trace)==6 and all(ticks[t]==h for t,h in trace.items()),'clock '+str(hz))
    check('FINAL '+ticks[4800] in (out/'restart.txt').read_text(),'fresh process')
    (out/'audit.json').write_text(json.dumps(report,indent=2)+'\n')
    print('AUDIT passed',len(ticks),'ticks',ticks[4800])
if __name__=='__main__': audit()
