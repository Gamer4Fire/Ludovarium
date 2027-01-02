"""Run with LUDO_M11E=1. All saves in disposable private directories."""
import os,sys,tempfile,json
os.environ["LUDO_M11E"]="1"
from accept11d import root,head,exe,check,archive_version,run,out

def recovery():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        logs=[run("rest-"+mode,head+["--script",root/"tools/rest11e.gd","--",folder+"/slot",mode],"REST failures=0") for mode in ("write","read")]
    a,b=([row.split()[-1] for row in log.splitlines() if "charge=" in row] for log in logs)
    check(a==b and len(a)==3,"rest mismatch")
    (out/"rest.txt").write_text("".join(logs))

def cases():
    reports=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        cmd,src=archive_version("11D",folder,reports)
        for mode in ("write","reject"):
            reports.append(run("legacy-ledger-"+mode,(cmd if mode=="write" else head)+["--script",root/"tools/migrate11d.gd","--",mode,folder+"/slot",src],"MIGRATION failures=0"))
        (out/"migration11d.txt").write_text("\n".join(reports))
        logs=[run("readable-"+mode,head+["--script",root/"tools/read11e.gd","--",folder,mode],"READ PASS") for mode in ("write","read")]
        (out/"deliberate.txt").write_text("".join(logs),encoding="utf8")

def exported():
    log=run("terminal",[exe,"--resolution","1280x720","--max-fps","60","--quit-after","1900","--","location=lifepod","location-test","quest-input"],"TRIP failures=0")
    check("DELIBERATE relay:entry" in log,"terminal")
    (out/"terminal.txt").write_text(log,encoding="utf8")
    for slug in ["lifepod","nightbook"]:
        for mode in ["published","draft"]:
            doc=json.loads((out/(slug+"-"+mode+"-trip.json")).read_text())
            journal=doc["journal"] if slug=="lifepod" else doc["states"][-1][2]
            check(not doc["errors"] and sum(e[0].endswith(":entry") for e in journal["log"])==1,slug+mode)

if __name__=="__main__":
    for phase in sys.argv[1:]:globals()[phase]()
