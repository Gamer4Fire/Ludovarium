"""Rendered A/B with signed-off PCKs, one engine and one elapsed-time driver."""
import csv,hashlib,json,os,statistics,subprocess,sys,zipfile,math
from pathlib import Path
root=Path(__file__).resolve().parents[1]
out=root/('results/m12c' if os.getenv('LUDO_M12C')=='1' else 'results/m12b' if os.getenv('LUDO_M12B')=='1' else 'results/m12a' if os.getenv('LUDO_M12A')=='1' else 'results/m11e' if os.getenv('LUDO_M11E')=='1' else 'results/m11d' if os.getenv('LUDO_M11D')=='1' else 'results/m11c' if os.getenv('LUDO_M11C')=='1' else 'results/m11b' if os.getenv('LUDO_M11B')=='1' else 'results/m11a' if os.getenv('LUDO_M11A')=='1' else 'results/m10c' if os.getenv('LUDO_M10C')=='1' else 'results/m10b' if os.getenv('LUDO_M10B')=='1' else 'results/m10a' if os.getenv('LUDO_M10A')=='1' else 'results/m09b' if os.getenv('LUDO_M09B')=='1' else 'results/m09a' if os.getenv('LUDO_M09A')=='1' else 'results/m08e' if os.getenv('LUDO_M08E')=='1' else 'results/m08d' if os.getenv('LUDO_M08D')=='1' else 'results/m08c' if os.getenv('LUDO_M08C')=='1' else 'results/m08b' if os.getenv('LUDO_M08B')=='1' else 'results/m08a' if os.getenv('LUDO_M08A')=='1' else 'results/m07d' if os.getenv('LUDO_M07D')=='1' else 'results/m07c' if os.getenv('LUDO_M07C')=='1' else 'results/m07b' if os.getenv('LUDO_M07B')=='1' else 'results/m07a' if os.getenv('LUDO_M07A')=='1' else 'results/m07')
scratch=root/'Releases/.paired'
editor=Path(os.getenv('GODOT03',r'C:\Games\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe'))
route=root/'game/town/timed_route.gd'
driver=root/'tools/compare07.gd'
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def check(ok,what):
    if not ok: raise ValueError(what)
def stage(version):
    name='Ludovarium-'+version+'.zip'
    path=next(p/name for p in [root/'Archive',root/'Releases'] if (p/name).is_file())
    record=json.loads((root/('results/m'+version+'/build.json')).read_text())
    check(sha(path)==record['zip'],path)
    pck=scratch/(version+'.pck')
    with zipfile.ZipFile(path) as z:
        for dest,n in [(scratch/'bin/world.dll','world.dll'),(pck,'Ludovarium.pck')]:
            dest.parent.mkdir(parents=True,exist_ok=True)
            if not dest.exists():
                with dest.open('xb') as f: f.write(z.read(n))
            check(sha(dest)==record['current'][n],dest)
    return pck
def render(version,hz):
    pck=stage(version)
    label='paired-'+version+'-'+str(hz)
    path=out/(label+'.csv')
    log=out/(label+'.log')
    cmd=[editor,'--path',scratch,'--main-pack',pck,'--script',driver,'--resolution','1280x720','--disable-vsync','--max-fps',str(hz),'--quit-after','5500','--','stress',route,path]
    startup=subprocess.STARTUPINFO()
    startup.dwFlags|=subprocess.STARTF_USESHOWWINDOW
    with log.open('wb') as f:
        result=subprocess.run(cmd,stdout=f,stderr=subprocess.STDOUT,startupinfo=startup,timeout=65)
    data=log.read_text(errors='replace')
    check(not result.returncode and 'TIMED frames=' in data and 'ERROR:' not in data and ('CATALOG '+str(version=='06').lower()+' cap='+str(hz)) in data,log)
    print(label,analyze(path),flush=True)
def analyze(path):
    with path.open() as f: rows=list(csv.DictReader(f))
    time=0
    frames=[]
    missing=[]
    holds=set()
    points=[(12,12),(108,12),(108,108),(12,108),(12,12),(60,60)]
    for r in rows:
        t=int(r['time_us'])
        check(t==time,'coverage')
        u=t%10000000
        k,rem=divmod(u*6,10000000)
        if u>=9400000:
            jump=(u-9400000)//100000
            holds.add((t//10000000,jump))
            expected=points[(jump%2)*2]
        else:
            expected=[a+(b-a)*rem/10000000 for a,b in zip(points[k],points[(k+1)%6])]
        check(math.dist(expected,[float(r['x']),float(r['z'])])<.001,'trajectory')
        dt=int(r['covered_us'])
        check(0<dt<=int(r['frame_us']),'duration')
        if r['center_ready']=='0': missing.append(dt)
        frames.append(int(r['frame_us']))
        time+=dt
    check(time==20000000 and len(holds)==12,'route coverage')
    frames.sort()
    return dict(samples=len(rows),missing=len(missing),unavailable_ms=sum(missing)/1000,fps=len(rows)/20,
                p50_ms=statistics.median(frames)/1000,p95_ms=frames[math.ceil(.95*len(rows))-1]/1000,
                p99_ms=frames[math.ceil(.99*len(rows))-1]/1000,max_ms=max(frames)/1000)
if __name__=='__main__':
    order=[('05',30),('06',30),('06',60),('05',60),('05',120),('06',120)]
    if 'analyze' not in sys.argv:
        for v,h in order: render(v,h)
    summary={v+'-'+str(h):analyze(out/f'paired-{v}-{h}.csv') for v,h in order}
    summary['environment']={'engine_sha256':sha(editor.with_name(editor.name.replace('_console',''))),'route':sha(route),'driver':sha(driver),
        'resolution':[1280,720],'vsync':False,'pack_sha256':{v:json.loads((root/('results/m'+v+'/build.json')).read_text())['current']['Ludovarium.pck'] for v in ['05','06']},
        'order':order}
    if 'analyze' not in sys.argv:
        evidence=[]
        for v,h in order:
            file=out/f'paired-{v}-{h}.log'
            evidence.append(file.stem+'\n'+file.read_text(errors='replace'))
        (out/'renderers.txt').write_text('\n'.join(evidence))
    (out/'paired.json').write_text(json.dumps(summary,indent=2)+'\n')
