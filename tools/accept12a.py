"""First-time Workshop proof. Separate profile and disposable save banks."""
import os,sys,tempfile,uuid,json,hashlib
os.environ['LUDO_M12A']='1'
from accept11e import root,head,exe,check,out,run

def guards():
    with tempfile.TemporaryDirectory(dir=out) as folder:
        logs=[run("guard-"+mode,head+["--script",root/"tools/guard12a.gd","--",folder+"/slot",mode],"REST failures=0") for mode in ("write","read")]
    check(all(s.count("INVALID TURNS")==3 and "MUTUAL Impossible" in s for s in logs),"negative cases")
    (out/"guards.txt").write_text("".join(logs)+"GUARDS PASS\n",encoding="utf8")
    (out/"check12a.txt").write_text(run("invalid-package",head+["--script",root/"tools/check12a.gd"],"MOD failures=0"),encoding="utf8")

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def workshop():
    sources=[root/"game/locations"/(k+".json") for k in ["nightbook","lifepod"]]
    before=[digest(p) for p in sources]
    text=run("workshop",[exe,"--resolution","1280x720","--quit-after","7200","--","kit","kit-replay","kit-proof="+uuid.uuid4().hex],"WORKSHOP failures=0")
    check("780M" in text and text.count("WORKSHOP LIVE Original")==2 and text.count("slot=isolated")==2,"launch modes")
    for src in sources:
        path=out/(src.stem+".ludomod")
        outer=json.loads(path.read_text(encoding="utf8"))
        check(hashlib.sha256(outer["payload"].encode()).hexdigest()==outer["digest"],"package digest")
        data=json.loads(outer["payload"])
        a,b=data["rows"]
        check(data["base"]==src.stem and a["profile"]=="My resident" and data["profiles"][a["profile"]]["hunger"]==47,"profile")
        check(a["id"]!=b["id"] and not b["event"] and not b["link"] and b["changes"]["text"],"lore")
        check("-mod-"+data["uid"] in text,"save separation")
        text+="\n"+src.stem+" "+digest(path)+" base "+digest(src)
    check(before==[digest(p) for p in sources],"base changed")
    (out/"workshop.txt").write_text(text+"\n",encoding="utf8")

if __name__=="__main__":
    for phase in sys.argv[1:]:globals()[phase]()
