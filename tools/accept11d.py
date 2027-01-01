"""Run against the private build with the pinned 11C archive."""
import os,sys,json,tempfile,hashlib
os.environ['LUDO_M11D']='1'
from accept11c import head,run,check,out,root,exe
from accept10b import archive_version
def profiles():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        cmd,src=archive_version("11C",folder,[])
        log=run("profiles",cmd+["--script",root/"tools/profiles11d.gd","--",src,root/"game/life/graph_identity.gd"],"PROFILE PASS")
        table={l.split()[1]:l.split()[2] for l in log.splitlines() if l.startswith("PROFILE ") and l!="PROFILE PASS"}
        check(len(table)==25,"expected 25 verified graphs")
        (out/"profiles.txt").write_text(log)
        path=root/"game/life/compat11c.gd"
        code="# Generated from verified 11C archive by tools/accept11d.py profiles\nextends RefCounted\nconst GRAPHS="+json.dumps(table,indent=2,sort_keys=True)+"\n"
        if path.exists():check(code==path.read_text(),"migration table changed")
        else:path.write_text(code)
def migration():
    reports=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        cmd,src=archive_version("11C",folder,reports)
        for mode in ["write","old-body","read"]:
            reports.append(run("graph-"+mode,(head if mode=="read" else cmd)+["--script",root/"tools/migrate11d.gd","--",mode,folder+"/slot",src],"MIGRATION failures=0"))
    states=[l for log in reports for l in log.splitlines() if l.startswith("RESUME ")]
    check(len(states)==3 and len(set(states))==1,"restored graph")
    (out/"migration11c.txt").write_text("\n".join(reports))
def local():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        logs=[run("local-"+mode,head+["--script",root/"tools/local11d.gd","--",mode,folder],"LOCAL failures=0") for mode in ("write","read")]
    a,b=([l for l in text.splitlines() if l.startswith("STATE ")] for text in logs)
    check(len(a)==17 and a==b,"local replay")
    (out/"local.txt").write_text("".join(logs))
names=("copse","yard")
def studio():
    log=run("local-studio",[head[0],"--path","game","--editor","--resolution","1480x900","--quit-after","3200","--","contacts-studio"],"CONTACTS KIT ok=true")
    for n in names:
        child=(out/(n+"-child.log")).read_text()
        check("LOCAL "+n+" failures=0" in child and "ERROR:" not in child,n)
        log+=child
    (out/"local-kit.txt").write_text(log,encoding="utf8")

def exported():
    from accept08a import measured
    results={}
    for n in names:
        for cap in [30,60,120]:
            tag=n+str(cap)
            log,metrics=measured(tag,[exe,"--resolution","1280x720","--disable-vsync","--max-fps",str(cap),"--quit-after","1450","--","location="+n,"location-test","contacts-input","hz="+str(cap)],"LOCAL "+n+" failures=0")
            check("780M" in log,n)
            results[tag]=metrics
    for cap in [30,60,120]:
        log,metrics=measured("withdraw"+str(cap),[exe,"--resolution","1280x720","--disable-vsync","--max-fps",str(cap),"--quit-after","1450","--","location=yard","location-test","contacts-input","withdraw","hz="+str(cap)],"LOCAL yard failures=0")
        check("780M" in log,"withdraw renderer")
        results["withdraw"+str(cap)]=metrics
    (out/"local-process.json").write_text(json.dumps(results,indent=2))
    launch=run("direct",[exe,"--resolution","1280x720","--quit-after","175"],"Published location nightbook / The Last Two Beds")
    (out/"direct.txt").write_text(launch)

def audit():
    lines=[]
    for n in names:
        previous=None
        pids=set()
        for tag in ("draft","30","60","120"):
            result=json.loads((out/(n+"-"+tag+"-local.json")).read_text())
            path=result["path"]
            rate=result["draws"]*1e6/result["elapsed"]
            cap=60 if tag=="draft" else int(tag)
            check(result["pid"] not in pids and len(path)==301 and not result["errors"] and .8*cap<rate<1.15*cap,n+" rendering")
            pids.add(result["pid"])
            hashes=[r[1] for r in path]
            if previous:check(hashes==previous,n+" divergence "+tag)
            previous=hashes
            for j,(tick,digest,duel,state,serial,pos) in enumerate(path):
                check(tick==j and state[1]==path[0][3][1] and duel["turns"][1]==[-1,0,0,0],"neutral")
                if n=="copse":
                    lunges=sum(j>=t for t in (25,112,199,286))
                    jabs=sum(j>=t for t in (19,123,227))
                    check(serial==2*lunges+jabs and state[2]["Life"]==40-6*lunges-3*jabs and state[4]["Life"]==40-6*lunges,n+str(j))
                    check(state[0]==path[0][3][0] and all(state[i]["Grace"]==18-sum(j>=t for t in (1,88,175,262)) for i in (2,3)) and state[4]["Grace"]==18-sum(j>=t for t in (1,105,209)),"charges")
                    if j==1:check(duel["tracking"]=={"harbor:fen":"harbor:sol","harbor:gia":"harbor:fen","harbor:sol":"harbor:fen"},"roles")
                else:
                    check(serial==int(j>=19)+int(j>=25)+int(j>=31),"events")
                    check(state[2]["Shield"]==(0 if j>=31 else 62-3*int(j>=19)) and state[3]["Shield"]==62-9*int(j>=25),"damage")
                    check(state[0]["Cells"]==12-3*int(j>=10) and all(state[i]["Cells"]==12-int(j>=1) for i in (2,3)),"cost")
                    if j>=31:check(not duel["pending"] and duel["turns"][2][3],"defeat")
            if n=="yard":check(float(path[-1][-1].strip("()").split(",")[-1])>22,"departure")
            lines.append(f"{n} {tag} fps {rate:.2f} final {hashes[-1]}")
    reference=None
    for cap in [30,60,120]:
        doc=json.loads((out/f"yard-{cap}-withdraw-local.json").read_text())
        p=doc["path"]
        hashes=[r[1] for r in p]
        check(len(hashes)==301 and not doc["errors"] and (not reference or hashes==reference),"withdraw replay")
        reference=hashes
        check(p[10][2]["pending"]["player"][0]=="harbor:sol" and "player" in p[10][2]["threats"]["harbor:sol"],"witness aggression")
        check("player" not in p[11][2]["pending"] and all(r[3][0]["Cells"]==9 for r in p[10:]),"paid cancellation")
        check(p[31][4]==2 and p[-1][4]>2 and float(p[-1][-1].strip("()").split(",")[-1])>22,"fight continues")
        lines.append(f"withdraw {cap} final {hashes[-1]}")
    lines.append("CONTACT AUDIT PASS")
    (out/"local-audit.txt").write_text("\n".join(lines)+"\n")
    print(lines[-1])

def baseline():
    import shutil
    source=root/"results/m11c/first-publication.json"
    if not (out/source.name).exists():shutil.copyfile(source,out/source.name)
    check((out/source.name).read_bytes()==source.read_bytes(),"11C reference capture")
if __name__=="__main__":
    for task in sys.argv[1:]:globals()[task]()
