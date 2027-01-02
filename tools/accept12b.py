import os,sys,json,zipfile,tempfile,hashlib
from pathlib import Path
os.environ["LUDO_M12B"]="1"
from accept11e import root,head,exe,check,out,run,archive_version

def migration():
    logs=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        cmd,src=archive_version("12A",folder,logs)
        z=next(root/f/"Ludovarium-12A.zip" for f in ["Archive","Releases"] if (root/f/"Ludovarium-12A.zip").exists())
        with zipfile.ZipFile(z) as f:
            path=Path(folder)/"NightShelf.ludomod"
            path.write_bytes(f.read(path.name))
        for phase in ["write","current"]:
            logs.append(run("shelf-"+phase,(head if phase=="current" else cmd)+["--script",root/"tools/migrate12b.gd","--",phase,path,folder+"/slot",src],"PACK MIGRATION failures=0"))
    rows=[s for log in logs for s in log.splitlines() if s.startswith("DIGEST ")]
    check(len(rows)==2 and len(set(rows))==1,"migrated state")
    (out/"shelf.txt").write_text("\n".join(logs),encoding="utf8")

def precision():
    import subprocess
    controls=[]
    for rate in [30,60,120]:
        for order in ['ascending','descending']:
            for rep in range(2):
                k=f"{order}-{rate}-{rep}"
                folder=out/"precision"/k
                folder.mkdir(parents=True,exist_ok=True)
                previous=os.environ['LUDO_RECEIPTS']
                try:
                    os.environ['LUDO_RECEIPTS']=str(folder)
                    logs=run('contact-'+k,[exe,'--resolution','1280x720','--disable-vsync','--max-fps',str(rate),'--quit-after','1800','--','location=ashvault','location-test','hz='+str(rate),'contact-study',order],'ZONE ashvault failures=0')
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
    (out/'precision.json').write_text(json.dumps(lines,indent=2))
    print("PRECISION RECORDED",len(lines))
def conflicts():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        logs=[run('conflicts12-'+mode,head+['--script',root/'tools/composition12b.gd','--',folder,mode],'COMPOSE failures=0') for mode in ['write','read']]
    rows=[l for log in logs for l in log.splitlines() if l.startswith('COMPOSED ')]
    check(len(rows)==2 and len(set(rows))==1,"composition mismatch")
    (out/'composition.txt').write_text("".join(logs),encoding="utf8")

if __name__=="__main__":
    for phase in sys.argv[1:]:globals()[phase]()
