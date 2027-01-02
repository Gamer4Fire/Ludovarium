"""Private game and Kit acceptance. Use the matching source checkout."""
import json,os,sys,tempfile
os.environ["LUDO_M11C"]="1"
from accept11b import run,head,exe,out,root,check

def aim():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        logs=[run("aim-"+mode,head+["--script",root/"tools/aim11c.gd","--",folder,mode],"AIM failures=0") for mode in ["write","read"]]
    (out/"aim.txt").write_text("".join(logs))
    audit_aim()

def audit_aim():
    rows=(out/"aim.txt").read_text().splitlines()
    final=[r.split() for r in rows if r.startswith("FINAL ")]
    pairs={str(i)+"_"+str(y) for i in range(9) for y in [0,9000,-18000]}
    check(len(final)==54 and final[:27]==final[27:] and {r[1] for r in final}==pairs,"aim restore")
    check(rows.count("AIM failures=0")==2,"aim checks")

def studio():
    log=run("quest-kit",[head[0],"--path","game","--editor","--resolution","1480x900","--quit-after","3100","--","quest-studio"],"QUEST KIT ok=true")
    child=(out/"nightbook-child.log").read_text()
    check("TRIP failures=0" in child and "ERROR:" not in child,"preview")
    (out/"revision.txt").write_text(log+child)

def exported():
    for label in ["published","delayed"]:
        log=run("trip-"+label,[exe,"--resolution","1280x720","--max-fps","60","--quit-after","4400","--","location=nightbook","location-test","quest-input"]+([] if label=="published" else ["delayed"]),"TRIP failures=0")
        check("780M" in log,label+" renderer")
        (out/("trip-"+label+".txt")).write_text(log,encoding="utf8")

def audit():
    audit_aim()
    original=json.loads((out/"first-publication.json").read_text())
    final=json.loads((root/"game/locations/nightbook.json").read_text())
    prior=original["design"]["rows"]
    check(all(row in final["design"]["rows"] for row in prior) and len(prior)+1==len(final["design"]["rows"]),"placement drift")
    ids=lambda d:[r["id"] for r in d["story"]["nodes"]]
    check(ids(original)==ids(final) and original["story"]!=final["story"],"revision")
    lines=[]
    processes=set()
    graphs=set()
    for label in ["draft","published","delayed"]:
        doc=json.loads((out/("nightbook-"+label+"-trip.json")).read_text())
        check(not doc["errors"] and doc["pid"] not in processes,label)
        processes.add(doc["pid"])
        states=doc["states"]
        steps={r[0]:r for r in states}
        graphs.update(r[2]["graph"] for r in states)
        check(steps["start"][3:7]==[0,8,70,6] and steps["accept"][3:5]==[2,6],"advance")
        check(all(r[3]==2 for r in states[states.index(steps["accept"]):]),"duplicate")
        check(steps["book"][5]<70 and steps["use"][6]==4 and steps["outside"][6]==4,"ash and leaves")
        check(steps["accept"][7]!=steps["outside"][7],"clerk did not move")
        path=doc["path"]
        check(max(r[2] for r in path)>2.9 and any(.4<r[2]<2.5 for r in path),"stairs")
        check(steps["outside"][1]>steps["book"][1] and any(t>=steps["book"][1] and y<.2 and z>18 for t,x,y,z in path),"return")
        if label!="draft":
            check(steps["locked"][3]==0 and not steps["locked"][2]["log"],"premature")
            check(steps["book"][2:]==steps["restore"][2:],"upstairs restore")
            check(steps["end"][2]==steps["reward"][2] and sum(r[0]=="reward" for r in states)==2,"reload")
        if label=="delayed":check(steps["follow"][8]!=steps["start"][8] and steps["follow"][1]>2500,"schedule")
        for r in states:
            if r[0] in ["reward","repeat","end"]:
                check([e[0] for e in r[2]["log"]]==["kettle:pass","kettle:entry","kettle:tell"] and r[2]["stage"]=="kettle:inside","history")
        lines.append(f"{label} pid={doc['pid']} movement_samples={len(path)} final={states[-1]}")
    check(len(graphs)==1,"draft/publication mismatch")
    lines.append("TRIP AUDIT PASS")
    (out/"trip-audit.txt").write_text("\n".join(lines)+"\n")
    print(lines[-1])

if __name__=="__main__":
    for name in sys.argv[1:]:
        if name not in ("aim","studio","exported","audit"):raise ValueError(name)
        globals()[name]()
