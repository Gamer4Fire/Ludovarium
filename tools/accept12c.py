import os, sys, tempfile, json
os.environ["LUDO_M12C"]="1"
from accept12b import root, head, exe, check, out, run, archive_version

def migration():
    reports=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        cmd,src=archive_version("12B",folder,reports)
        import zipfile
        from pathlib import Path
        packdir=Path(folder)/"examples"
        packdir.mkdir()
        with zipfile.ZipFile(next(root/f/"Ludovarium-12B.zip" for f in ["Archive","Releases"] if (root/f/"Ludovarium-12B.zip").exists())) as z:
            for name in ["NightShelf.ludomod","MarketDay.ludomod"]:
                (packdir/name).write_bytes(z.read(name))
        for mode in ["write","read"]:
            reports.append(run("context-"+mode,(cmd if mode=="write" else head)+["--script",root/"tools/compose12c.gd","--",mode,folder,packdir,src],"CONTEXT failures=0"))
    rows=[l for s in reports for l in s.splitlines() if l.startswith("RESULT ")]
    check(len(rows)==2 and len(set(rows))==1,"state mismatch")
    (out/"context.txt").write_text("\n".join(reports),encoding="utf8")

def house():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        logs=[run("house-"+mode,head+["--script",root/"tools/house12c.gd","--",mode,folder],"HOUSE errors=0") for mode in ["write","read"]]
    rows=[l for log in logs for l in log.splitlines() if l.startswith("PLAN ")]
    check(len(rows)==2 and len(set(rows))==1,"house mismatch")
    (out/"house.txt").write_text("".join(logs),encoding="utf8")

def continuous():
    controls=[]
    for rate in [30,60,120]:
        for order in ['ascending','descending']:
            for rep in range(2):
                k=f"{order}-{rate}-{rep}"
                folder=out/"continuous"/k
                folder.mkdir(parents=True,exist_ok=True)
                previous=os.environ['LUDO_RECEIPTS']
                try:
                    os.environ['LUDO_RECEIPTS']=str(folder)
                    logs=run('contact-'+k,[exe,'--resolution','1280x720','--disable-vsync','--max-fps',str(rate),'--quit-after','1800','--','location=ashvault','location-test','hz='+str(rate),'contact-study','continuous-ground',order],'ZONE ashvault failures=0')
                finally:os.environ['LUDO_RECEIPTS']=previous
                (folder/'console.txt').write_text(logs,encoding='utf8')
                p=json.loads((folder/f"ashvault-{rate}-zone.json").read_text())
                trace=json.loads((folder/f"ashvault-{rate}-contacts.json").read_text())
                check(len(trace)>=349 and not p['errors'] and '780M' in logs,k)
                controls.append((k,p,trace))
    lines=[]
    ref=controls[0][2]
    for k,p,trace in controls:
        first=next((i for i,(a,b) in enumerate(zip(ref,trace)) if a['result']!=b['result']),None)
        keys=['origin','velocity','step','direction','floor']
        same=first is None or all(trace[first][key]==ref[first][key] for key in keys)
        lines.append([k,len(trace),trace[60]['cells'],first,same,p['points'][-1],p['steps'][1][-1]])
    (out/'continuous.json').write_text(json.dumps(lines,indent=2))
    print("CONTINUOUS RECORDED",len(lines))
    compare()

def compare():
    report={}
    for mode in ["precision","continuous"]:
        trials=[]
        for key in sorted((out/mode).iterdir()):
            trace=json.loads(next(key.glob("*contacts.json")).read_bytes())
            result=json.loads(next(key.glob("*zone.json")).read_bytes())
            floor=[c[0] for c in trace[60]["collisions"] if c[1]==[0,1,0]]
            trials.append(dict(name=key.name,z=trace[-1]["result"][2],step61=floor,
                path=[t["result"] for t in trace],checkpoints=result["steps"]))
        check(len(trials)==12,mode)
        report[mode]={k:len({json.dumps(t[k]) for t in trials}) for k in ["path","checkpoints","z"]}
        report[mode]["trials"]=[{k:t[k] for k in ["name","z","step61"]} for t in trials]
    (out/"seams.json").write_text(json.dumps(report,indent=2))

def workshop():
    import uuid
    text=run("house-kit",[exe,"--resolution","1280x720","--quit-after","4000","--","kit","house-replay","kit-proof="+uuid.uuid4().hex],"HOUSE KIT failures=0")
    check("780M" in text and text.count("HOUSE ENTER true")==2,"walk")
    (out/"house-kit.txt").write_text(text,encoding="utf8")
    from accept04 import summary
    times={}
    for mode in ["draft","published"]:
        raw=(out/(mode+"-house.txt")).read_text(encoding="utf8")
        check("780M" in raw and "HOUSE ENTER true" in raw,"child")
        frames=json.loads(next(l for l in raw.splitlines() if l.startswith("FRAMES ")).split(" ",2)[2])
        times[mode]=summary([y-x for x,y in zip(frames,frames[1:])])
    (out/"entry-us.json").write_text(json.dumps(times,indent=2))
    # Outer perimeter strip, minus door and window, plus board floor and roof.
    shell=(820*620-780*580)*300-200*20*240-160*20*120
    expected=shell+780*580*4+840*640*20
    bill=json.loads(next(l for l in text.splitlines() if l.startswith("BILL "))[5:])
    check(sum(bill.values())==expected and bill["Clay"]==840*640*16,"volume")
    mass=sum(bill[k]*density for k,density in zip(("Timber","Stone","Mortar","Clay"),(610,2600,2000,1900)))
    check(f"MASS {mass}" in text,"mass")
    print("LODGE",expected,times)

if __name__=="__main__":
    for phase in sys.argv[1:]:globals()[phase]()
