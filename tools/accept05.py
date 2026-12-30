"""Independent geometric checks and repeatable acceptance for the current release."""
from pathlib import Path
import csv, hashlib, itertools, json, math, os, subprocess, sys
os.environ['LUDO_M05']='1'
import accept04 as base
from accept04 import run, check, out, root, exe, build, head, save
def geometry():
    # Deliberately no dependency on Godot or the simulation's search grid.
    pack=json.loads((root/'game/packs/harbor.json').read_text())
    rows={r['id']:r for r in pack['instances']}
    definitions={d['id']:d for d in pack['definitions']}
    points={name:(r['x'],r['z']) for name,r in rows.items() if 'mind' in r}
    boxes=[(x,z,w,d) for x,z,w,d,h,b,c in pack['rules']['navigation']['geometry'] if b<1.85]
    for r in rows.values():
        if 'site' in r:
            w,_,d=definitions[r['definition']]['size']
            boxes.append((r['x'],r['z'],w,d))
    def clear(p,q,box):
        x,z,w,d=box
        dx=max(min(p[0],q[0])-x-w/2,x-w/2-max(p[0],q[0]),0)
        dz=max(min(p[1],q[1])-z-d/2,z-d/2-max(p[1],q[1]),0)
        return dx*dx+dz*dz>=.32**2
    closest=100
    crossings=0
    intervals=0
    moved=0
    with (out/'routes.csv').open() as f:
        for time,group in itertools.groupby(csv.DictReader(f),lambda r:int(r['tick'])):
            current={r['actor']:(int(r['x_cm'])/100,int(r['z_cm'])/100) for r in group}
            intervals+=1
            check(time==intervals*25 and current.keys()==points.keys(),'missing sample')
            solids=boxes+([(31,12,2.4,.32)] if 200<time<=2200 else [])
            for name,q in current.items():
                p=points[name]
                check(math.dist(p,q) in (0,1),'jump')
                moved+=p!=q
                crossings+=p[0]//24!=q[0]//24
                check(all(clear(p,q,b) for b in solids),f'penetration {time} {name}')
            for a,b in itertools.combinations(points,2):
                r=[x-y for x,y in zip(points[a],points[b])]
                v=[x-y-z for x,y,z in zip(current[a],current[b],r)]
                t=max(0,min(1,-sum(x*y for x,y in zip(r,v))/(sum(x*x for x in v) or 1)))
                closest=min(closest,math.hypot(*(x+t*y for x,y in zip(r,v))))
            points=current
    check(intervals==480 and crossings>=3 and moved>100 and closest>=.64,'spacing or coverage')
    data=json.loads((out/'simulation.json').read_text())
    check(not data['errors'] and data['0']['hashes']==data['1']['hashes']==data['2']['hashes'],'replay mismatch')
    for event in data['commits']:
        if 'use' in rows[event['target']]:
            check(event['pos']==[x*100 for x in rows[event['target']]['use']],'remote commit')
    save('oracle.json',dict(frames=intervals,segments=intervals*len(points),moves=moved,crossings=crossings,
                            closest_metres=closest,static_boxes=len(boxes),sha256=hashlib.sha256((out/'routes.csv').read_bytes()).hexdigest()))
def kit():
    log=run('author',head+['--editor','--quit-after','450','--','kit-import',str(root/'recipes/westhaven.json')],'AUTHOR harbor Imported and validated')
    (out/'author.txt').write_text(next(l for l in log.splitlines() if l.startswith('AUTHOR '))+'\n')
def navigation():
    run('nav',head+['--script',str(root/'tools/verify05.gd')],'NAVIGATION failures=0')
    geometry()
def smoke(binary):
    return run('physical-'+binary.parent.name,[binary,'--headless','--fixed-fps','60','--quit-after','4700','--','world=harbor','nav-probe'],'NAV RELEASE failures=0')
def release():
    log=smoke(exe)
    (out/'physics.txt').write_text(log)
    run('harbor',[exe,'--quit-after','250','--','town-capture','world=harbor'],'OpenGL')
    for shot,name in [('market','westhaven'),('walker','plaza')]:
        (out/(name+'.png')).write_bytes((build/(shot+'.png')).read_bytes())
if __name__=='__main__':
    for phase in sys.argv[1:] or ['kit','navigation','sim','soak','export','release','play','routes']:
        if phase in ['kit','navigation','release','geometry']: globals()[phase]()
        elif phase in ['sim','soak','export','play','routes']:
            subprocess.run([sys.executable,'tools/accept04.py',phase],check=True)
        else: raise ValueError(phase)
