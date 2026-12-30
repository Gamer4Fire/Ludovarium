"""Review 08A in a private copy with the pinned dependencies."""
import csv, os, sys, subprocess, tempfile, hashlib, zipfile, json
from pathlib import Path
os.environ["LUDO_M08A"]="1"
import accept07d
from accept07c import root,out,head,run,check,exe,save,load,parse,measured,summary

stories=("reedlight","deadband")
modes=("main","alternate")

def studio():
    log=run("story-studio",[head[0],"--path","game","--editor","--resolution","1280x820","--quit-after","600","--","kit-story"],"STORY KIT ok=true")
    check(log.count("publish=true")==2 and (out/"stories.png").is_file(),"Kit coverage")
    (out/"story-studio.txt").write_text(log,encoding="utf8")

def adversary():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        log=run("story-boundary",head+["--script",root/"tools/adversary08a.gd","--",Path(folder)/"slot"]," failures=0")
        check("PASS explicit salvage" in log and log.count("PASS ")>=45,"adversarial checks")
        (out/"adversary.txt").write_text(log,encoding="utf8")

def migration():
    known=json.loads((root/'results/m07d/build.json').read_text())
    archive=next(p/'Ludovarium-07D.zip' for p in [root/'Archive',root/'Releases'] if (p/'Ludovarium-07D.zip').is_file())
    check(hashlib.sha256(archive.read_bytes()).hexdigest()==known['zip'],'07D zip')
    reports=[known['zip']]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        p=Path(folder)
        (p/'bin').mkdir()
        with zipfile.ZipFile(archive) as z:
            for f in [p/'Ludovarium.pck',p/'bin/world.dll']:
                data=z.read(f.name)
                check(hashlib.sha256(data).hexdigest()==known['current'][f.name],f)
                f.write_bytes(data)
        for name in ("fairwater","vale"):
            states=[]
            for mode,cmd in [('write',head[:2]+['--path',p,'--main-pack',p/'Ludovarium.pck']),('read',head)]:
                log=run('legacy-'+name+mode,cmd+['--script',root/'tools/migrate08a.gd','--',mode,name,p/name],'ok=true')
                states.append([line for line in log.splitlines() if line.startswith(('MID ','END '))])
                reports.append(log)
            check(len(states[0])==2 and states[0]==states[1],'legacy drift')
    (out/'migrate07d.txt').write_text('\n'.join(reports))


def regression():
    subprocess.run([sys.executable,"-B","tools/accept07d.py"],check=True)

def package():
    run("final-export",head+["--export-release","Alderwick",exe],"")
    check((exe.parent/"world.dll").read_bytes()==(root/"game/bin/world.dll").read_bytes(),"native mismatch")

def observe(binary,name,mode,label=""):
    log=run(label+name+"-"+mode,[binary,"--headless","--fixed-fps","60","--quit-after","1200","--","story="+name,"story-test",mode],"ADVENTURE failures=0")
    return parse(log,"OUTCOME ")

def exported():
    for name in stories:
        for mode in modes:
            save(name+"-"+mode+".json",observe(exe,name,mode))

def audit():
    report={}
    for name in stories:
        graph=json.loads((root/"game/stories"/(name+".json")).read_text())
        nodes={n["id"]:n for n in graph["nodes"]}
        for mode in modes:
            key=name+"-"+mode
            row=load(key+".json")
            state=next(n["id"] for n in nodes.values() if n["kind"]==0)
            history=set()
            previous=0
            reward=0
            for id_,tick,value in row["snapshot"]["log"]:
                n=nodes[id_]
                check(id_ not in history and tick>=previous and n["source"]==state,"order")
                check(n["ref"] in history if n["test"]==6 else value>=n["threshold"],"condition")
                if n["mark"]==0:
                    check(all(o["id"] in history for o in nodes.values() if o["source"]==state and o["mark"]==1),"objectives")
                if n["effect"]==1: reward+=n["amount"]
                if n["effect"]==2: check(row["gates"][n["target"]],"gate")
                history.add(id_)
                previous=tick
                state=n["dest"]
            a,b,c,d=row["balance"]
            check(b-a==c-d==reward and min(a,b,c,d)>=0,"cash")
            check(state==row["snapshot"]["stage"]==name+(":pass" if mode=="main" else ":vow"),"ending")
            check(row["evicted"] and len(history)==7 and name+":false" not in history,"churn")
            if name=="reedlight": check(row["gates"]["fairwater:road_0_1"]==(mode=="main"),"causeway")
            else: check(reward==(2 if mode=="main" else 1),"payout")
            report[key]=dict(stage=state,reward=reward,entries=len(history),evicted=row["evicted"])
    save("story-audit.json",report)
    print("STORY audit passed",report)

def pace(result_path="story-pacing.json"):
    receipt={}
    for name in stories:
        run("scene-"+name,[exe,"--resolution","1280x720","--disable-vsync","--max-fps","60","--quit-after","1300","--","story="+name,"story-test","capture-story"],"ADVENTURE failures=0")
        log,process=measured("play-"+name,[exe,"--resolution","1280x720","--disable-vsync","--max-fps","60","--quit-after","1300","--","story="+name,"story-test","pace"],"ADVENTURE failures=0")
        frames=parse(log,"SESSION ")
        check("780M" in log and len(frames)>250 and sum(r[4] for r in frames)>70,"profile")
        with (out/(name+"-frames.csv")).open("w",newline="") as f:
            w=csv.writer(f)
            w.writerow(["frame_us","tick","stream_us","cells","panel","ground"])
            w.writerows(frames)
        samples=[r[0] for r in frames]
        receipt[name]=dict(process=process,device=next(l for l in log.splitlines() if "780M" in l),fps=len(samples)*1e6/sum(samples),
            frame_us=summary(samples),panel_us=summary([r[0] for r in frames if r[4]]),over33ms=sum(t>33333 for t in samples))
    save(result_path,receipt)

if __name__=="__main__":
    phases="studio regression migration adversary package exported audit pace".split()
    for phase in sys.argv[1:] or phases:
        if phase not in phases: raise ValueError(phase)
        globals()[phase]()
