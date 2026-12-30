"""Scaffold a world from a validated project's manifest, player and cell palette."""
from pathlib import Path
import re, json, argparse
p=argparse.ArgumentParser()
p.add_argument("id")
p.add_argument("title")
p.add_argument("--template", default="glass")
a=p.parse_args()
root=Path("game")
for key in [a.id,a.template]:
    if not re.fullmatch('[a-z][a-z0-9_]*',key): p.error("invalid world ID")
world=json.loads((root/"worlds"/(a.template+".json")).read_text())
world.update(id=a.id,title=a.title,entry="res://"+a.id+".tscn",save=a.id,edit=a.id,packs=["core",a.id])
pack=dict(schema=1,id=a.id,version=1,requires=["core"],definitions=[],instances=[])
scene=(root/"glass.tscn").read_text().replace('world_id="glass"',f'world_id="{a.id}"').replace('GlassReach',a.id)
files={root/(a.id+".tscn"):scene,root/"packs"/(a.id+".json"):json.dumps(pack,indent=2)+"\n",
       root/"worlds"/(a.id+".json"):json.dumps(world,indent=2)+"\n"}
if any(f.exists() for f in files): p.error("destination exists")
for path,text in files.items():
    with path.open("x",encoding="utf8") as f: f.write(text)
