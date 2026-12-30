"""Build a local candidate list from the owner's inventory, without network access."""
from pathlib import Path
import csv
import json
import re

root = Path(__file__).resolve().parents[1]
folder = root / "Inventory"

def read(name):
    with (folder / name).open(encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))

def supports_57(value):
    if not re.fullmatch(r"\d+\.\d+(?:\.\.\d+\.\d+)?", value):
        return False
    bounds = [tuple(map(int, v.split("."))) for v in value.split("..")]
    return bounds[0] <= (5, 7) <= bounds[-1]

data = json.loads((folder / "FAB_LIBRARY_MANIFEST.json").read_text(encoding="utf-8-sig"))
rows = read("FAB_LIBRARY_MANIFEST.csv")
cosmos = read("COSMOS_INVENTORY.csv")
if rows != data["assets"] or len(rows) != data["count"]:
    raise ValueError("Fab JSON and CSV disagree")
ids = {r["stable_id_if_available"] for r in rows}
if "" in ids or len(ids) != len(rows):
    raise ValueError("Missing or repeated Fab ID")
items = data["cosmos_inventory"]
if len(cosmos) != items["count"] or {x["cosmos_id"] for x in cosmos} != {x["cosmos_id"] for x in items["items"]}:
    raise ValueError("Cosmos IDs or counts disagree")
matches = [r for r in rows if supports_57(r["ue_versions"])
           and {"unity","unreal-engine","fbx"} <= set(r["formats"].split("+"))
           and r["ue_distribution"] == "asset_pack"]
out = root / "runs" / "UE57-Unity-FBX.csv"
out.parent.mkdir(exist_ok=True)
with out.open("w", encoding="utf-8-sig", newline="") as f:
    writer = csv.DictWriter(f, ["title","publisher","fab_url","ue_versions","formats","licence"], extrasaction="ignore")
    writer.writeheader()
    writer.writerows(sorted(matches, key=lambda r:r["title"].casefold()))
print(f"{len(rows)} Fab, {len(cosmos)} Cosmos, {len(matches)} candidate packs. Verify licenses and files separately.")

