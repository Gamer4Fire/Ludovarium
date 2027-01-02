"""Run in Windows with owned assets and pinned Godot dependencies installed."""
import csv, hashlib, json, math, os, shutil, subprocess as sp, sys, zipfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
os.chdir(root)
out=root/('results/m12c' if os.getenv('LUDO_M12C')=='1' else 'results/m12b' if os.getenv('LUDO_M12B')=='1' else 'results/m12a' if os.getenv('LUDO_M12A')=='1' else 'results/m11e' if os.getenv('LUDO_M11E')=='1' else 'results/m11d' if os.getenv('LUDO_M11D')=='1' else 'results/m11c' if os.getenv('LUDO_M11C')=='1' else 'results/m11b' if os.getenv('LUDO_M11B')=='1' else 'results/m11a' if os.getenv('LUDO_M11A')=='1' else 'results/m10c' if os.getenv('LUDO_M10C')=='1' else 'results/m10b' if os.getenv('LUDO_M10B')=='1' else 'results/m10a' if os.getenv('LUDO_M10A')=='1' else 'results/m09b' if os.getenv('LUDO_M09B')=='1' else 'results/m09a' if os.getenv('LUDO_M09A')=='1' else 'results/m08e' if os.getenv('LUDO_M08E')=='1' else 'results/m08d' if os.getenv('LUDO_M08D')=='1' else 'results/m08c' if os.getenv('LUDO_M08C')=='1' else 'results/m08b' if os.getenv('LUDO_M08B')=='1' else 'results/m08a' if os.getenv('LUDO_M08A')=='1' else 'results/m07d' if os.getenv('LUDO_M07D')=='1' else 'results/m07c' if os.getenv('LUDO_M07C')=='1' else 'results/m07b' if os.getenv('LUDO_M07B')=='1' else 'results/m07a' if os.getenv('LUDO_M07A')=='1' else 'results/m07' if os.getenv('LUDO_M07')=='1' else 'results/m06' if os.getenv('LUDO_M06')=='1' else 'results/m05' if os.getenv('LUDO_M05')=='1' else 'results/m04')
build=root/('Releases/.candidate' if os.getenv('LUDO_M05')=='1' else 'm04-build')
for p in (out,build): p.mkdir(exist_ok=True,parents=True)
editor=os.getenv('GODOT03',r'C:\Games\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe')
head=[editor,'--headless','--path','game']
exe=build/'Ludovarium.exe'
os.environ.update(LUDO_BUILD=str(build),LUDO_RECEIPTS=str(out))
def check(ok,why):
    if not ok: raise RuntimeError(why)
def run(label,command,marker):
    path=out/(label+'.log')
    startup=sp.STARTUPINFO()
    startup.dwFlags|=sp.STARTF_USESHOWWINDOW
    release=Path(command[0]).name.lower()=="ludovarium.exe"
    if release: command[1:1]=['--log-file',str(path)]
    path.write_text('')
    with open(os.devnull if release else path,'wb') as f:
        result=sp.run(command,stdout=f,stderr=sp.STDOUT,timeout=160,startupinfo=startup)
    log=path.read_text(encoding='utf8',errors='replace')
    check(result.returncode==0 and marker in log and not any(k in log for k in ['ERROR:','FAIL ','SCRIPT ERROR']),label+' failed, see '+str(path))
    print(label,'pass',flush=True)
    return log
def summary(values):
    x=sorted(values)
    return {'n':len(x),'mean':round(sum(x)/len(x),2),'max':max(x),**{'p'+str(p):x[math.ceil(len(x)*p/100)-1] for p in [50,95,99]}}
def save(name,obj):
    (out/name).write_text(json.dumps(obj,indent=2)+'\n')
def simulate():
    kit=run('residents',head+['--editor','--quit-after','400','--','kit-check','life-kit'],'KIT failures=0')
    play=run('ninth',head+['--fixed-fps','60','--quit-after','900','res://vale.tscn','--','world=vale','ninth-check'],'match=true')
    tests=head+['--script','res://life/check.gd','--']
    stage=run('stage',tests+['stage'],'REPLAY ')
    resume=run('resume',tests+['resume'],'REPLAY ')
    replays=lambda t:[x for x in t.splitlines() if x.startswith('REPLAY ')]
    check(len(replays(stage))==2 and replays(stage)==replays(resume),'fresh process restore')
    reference=None
    trials=[]
    for rate in [60,30,120]:
        for i in range(3):
            label='life-%d-%d'%(rate,i)
            run(label,tests+[str(rate),str(i)],'LIFE failures=0')
            path=out/(label+'.json')
            d=json.loads(path.read_text())
            check(len(d['cases'])>=14 and len(d['near']['hashes'])==24 and not d['errors'],'incomplete simulation')
            logical={k:d[k] for k in ['cases','day_events','perturbations']}
            logical['hours']=d['near']['hashes']
            digest=hashlib.sha256(json.dumps(logical,sort_keys=True).encode()).hexdigest()
            if reference is None: reference=digest
            check(reference==digest,'divergence '+label)
            trials.append(dict(rate=rate,process=i,hash=digest,commits=len(d['day_events'])))
            if label!='life-60-0':
                # Keep individual per-process hashes and resource counters.
                save(path.name,{k:d[k] for k in ['near','far','mixed','saturation','errors']})
    with (out/'timings.csv').open() as f: rows=list(csv.DictReader(f))
    perf={mode:summary([int(r['us']) for r in rows if r['mode']==mode and int(r['tick'])>=600]) for mode in ['idle','active','tracing']}
    save('life-replay.json' if os.getenv('LUDO_M05')=='1' else 'simulation.json',dict(trials=trials,timing_us=perf,replay=replays(resume),editor=[x for x in (kit+play).splitlines() if x.startswith(('RESIDENTS','NINTH','KIT failures'))]))
    check(all(x['n']==10000 and x['p95']<1000 and x['p99']<2000 for x in perf.values()),'tick budget')
def hardware():
    startup=[exe,'--headless','--fixed-fps','60','--quit-after','3000','--']
    receipt=[]
    for name,flags,marker in [('foundation',['m03-test','foundation','world=salt'],'incompatible=6 failures=0'),('cycle',['m03-test','foundation','cycle','world=salt'],'SWITCH '),('intervention',['life-probe','world=vale'],'SETTLEMENT ')]:
        receipt+=run(name,startup+flags,marker).splitlines()
    for name in ['vale','salt']:
        photo=build/'market.png'
        photo.unlink(missing_ok=True)
        run(name,[exe,'--quit-after','260','--','town-capture','world='+name],'OpenGL')
        shutil.copy(photo,out/(name+'.png'))
    frames=build/'input.csv'
    frames.unlink(missing_ok=True)
    receipt+=run('input',[exe,'--resolution','1280x720','--max-fps','60','--quit-after','5200','--','input-probe'],'CAMERA entrance=').splitlines()
    (out/'release.txt').write_text('\n'.join(line for line in receipt if line.startswith(('Godot Engine','OpenGL','CAMERA ','INPUT ','SWITCH ','FOUNDATION ','INTERVENTION ','SETTLEMENT ')))+'\n')
    shutil.copy(frames,out/'input.csv')
    analyze()
def analyze():
    with (out/'input.csv').open() as f: data=list(csv.DictReader(f))
    pacing={}
    for mode in ['third-walk','third-run','first-walk','first-run']:
        rows=[r for r in data if r['mode']==mode]
        times=[int(r['frame_us']) for r in rows]
        check(len(times)>100 and float(rows[-1]['x'])>53 and any(r['animation']==mode.split('-')[-1].title() for r in rows),'movement '+mode)
        pacing[mode]=dict(frame_us=summary(times),fps=round(1000000*len(times)/sum(times),2),over_20ms=sum(x>20000 for x in times),over_33ms=sum(x>33333 for x in times),stream_us=summary([int(r['stream_us']) for r in rows]))
    save('pacing.json',pacing)
def bundle():
    files=[build/x for x in ['Ludovarium.exe','Ludovarium.pck','world.dll','Godot-notices.txt','godot-cpp-license.txt']]
    archive=root/'Ludovarium-04.zip'
    with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
        for path in files: z.write(path,path.name)
        z.write('PLAY04.txt','Play.txt')
        z.writestr('Millwater.cmd','@echo off\r\ncd /d "%~dp0"\r\nLudovarium.exe -- world=vale\r\n')
    with zipfile.ZipFile(archive) as z:
        check(not z.testzip() and all(z.read(f.name)==f.read_bytes() for f in files),'archive')
    (out/'build.txt').write_text(''.join(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+f.name+'\n' for f in files+[archive]))
if __name__=='__main__':
    tasks=sys.argv[1:] or ['sim','soak','export','play','routes','bundle']
    for task in tasks:
        if task=='sim': simulate()
        elif task=='soak': run('soak',head+['--script',str(root/'tools/soak04.gd')],'failures=0')
        elif task=='export': sp.run([sys.executable,'tools/accept03.py','--export'],check=True)
        elif task=='play': hardware()
        elif task=='routes': sp.run([sys.executable,'tools/accept03.py','--hardware'],check=True)
        elif task=='analyze': analyze()
        elif task=='bundle': bundle()
        else: raise ValueError(task)
