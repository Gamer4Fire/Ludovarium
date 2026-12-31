"""Extract migration-only labels from immutable 09B Kit documents."""
import subprocess,json,pathlib
source="a5d9fcb"
labels={}
for path in subprocess.check_output(["git","ls-tree","-r","--name-only",source,"game/locations"]).decode().splitlines():
    if not path.endswith(".json"): continue
    design=json.loads(subprocess.check_output(["git","show",source+":"+path]))["design"]
    if "growth" in design:
        labels[design["id"]]={key:text for k,key,text,_ in design["growth"]["rows"] if k in (0,1,2,4,8,16)}
pathlib.Path("game/town/growth09b.json").write_text(json.dumps(labels,indent=2,sort_keys=True)+"\n")
