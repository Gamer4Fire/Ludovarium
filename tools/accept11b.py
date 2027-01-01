import os,sys,json,tempfile
from pathlib import Path
os.environ['LUDO_M11B']='1'
import accept11a as prior
from accept08a import measured,load
from accept04 import run,head,exe,out,root,check,save
names=('glade','depot')
def studio():
    log=run('roster-kit',[head[0],'--path','game','--editor','--resolution','1480x900','--quit-after','5500','--','roster-studio'],'ROSTER KIT ok=true')
    for n in names:
        child=(out/(n+'-child.log')).read_text()
        check('DUEL '+n+' failures=0' in child and 'ERROR:' not in child,n)
        log+=child
    (out/'roster-kit.txt').write_text(log,encoding='utf8')

def exported():
    results={}
    for n in names:
        for hz in (30,60,120):
            key=n+str(hz)
            log,process=measured(key,[exe,'--resolution','1280x720','--disable-vsync','--max-fps',str(hz),'--quit-after','1800','--','location='+n,'location-test','hz='+str(hz)],'DUEL '+n+' failures=0')
            check('780M' in log,n)
            results[key]=process
    save('roster-process.json',results)

def replay(label):
    logs=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        for mode in ("write","read"):
            logs.append(run(label+"-"+mode,head+["--script",root/("tools/"+label+"11b.gd"),"--",folder,mode],label.upper()+" failures=0"))
    a,b=([l for l in s.splitlines() if l.startswith("FINAL ")] for s in logs)
    check(a and a==b,label+" restore divergence")
    (out/(label+"11b.txt")).write_text("".join(logs),encoding="utf8")
def banks():replay("banks")
def groups():replay("groups")

def migration():
    reports=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        cmd,src=prior.prior.prior.archive_version("11A",folder,reports)
        for mode in ("write","read"):
            reports.append(run("swing-"+mode,cmd+["--script",root/"tools/migrate11b.gd","--",mode,Path(folder)/"bank",src],"11A MIGRATION PASS"))
            cmd=head
    states=[l for r in reports for l in r.splitlines() if l.startswith("STATE ")]
    check(len(states)==2 and states[0]==states[1],states)
    (out/"migrate11a.txt").write_text("\n".join(reports))

def audit():
    lines=[]
    for n in names:
        runs=[load(n+'-'+mode+'-fight.json') for mode in ('draft','30','60','120')]
        check(len(set(r["pid"] for r in runs))==4,n+" process reuse")
        design=json.loads((root/"game/locations"/(n+".json")).read_text())["design"]
        rules=design["melee"]
        heavy=rules[3]
        pool=heavy[8].split(":")[1]
        health=design["effects"]["rows"][-2][3].split(":")[1]
        hostile=rules[5][3]
        for x,cap in zip(runs,(60,30,60,120)):
            path=x["path"]
            fps=x["draws"]*1e6/x["elapsed"]
            check(not x["errors"] and len(path)==361 and x["hz"]==cap and .8*cap<fps<1.15*cap,n+" rendering")
            check([s[1] for s in path]==[s[1] for s in runs[0]["path"]],n+" divergence")
            first=path[0][8]
            check(path[0][6]!=path[140][6] and path[0][7]!=path[30][7],n+" pursuit")
            for j,r in enumerate(path):
                d=r[2]
                a=r[8]
                charges=int(j>=155)+hostile*int(j>=245)
                check(a[0][pool]==first[0][pool]-charges*heavy[9],n+" cost "+str(j))
                check(r[0]==j and r[9]==(j>=315),n+" quest "+str(j))
                check(d["focus"]==d["ids"][1 if j<245 else 2],n+" target")
                for i,start in ((1,155),(2,245)):
                    active=i==1 or hostile
                    down=active and j>=start+heavy[5]
                    check(a[i][health]==(0 if down else first[i][health]) and d["turns"][i][3]==int(down),n+" hit "+str(j))
                    if active and start<=j<start+heavy[5]:
                        check(d["pending"]["player"]==[d["ids"][i],heavy[1]],n+" target changed")
            lines.append(f"{n} cap {cap} observed {fps:.2f} final {path[-1][1]}")
    (out/"roster-audit.txt").write_text("\n".join(lines)+"\n")
    print("ROSTER AUDIT PASS")

if __name__=="__main__":
    for phase in sys.argv[1:]:
        if phase not in ("studio","banks","groups","migration","exported","audit"):raise ValueError(phase)
        globals()[phase]()
