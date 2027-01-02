"""Repeat Kit authoring in a disposable copy without the new location."""
from pathlib import Path
import os,shutil,subprocess,tempfile
from accept11c import root,head,out,check

with tempfile.TemporaryDirectory() as scratch:
    game=Path(scratch)/"game"
    receipts=Path(scratch)/"proof"
    receipts.mkdir()
    location="locations/nightbook.json"
    shutil.copytree(root/"game",game,ignore=shutil.ignore_patterns(".godot","*.pdb","nightbook.json","lifepod.json"))
    check(not (game/location).exists(),"not a clean project")
    logs=[]
    for args in [["--headless","--import"],["--editor","--resolution","1480x900","--quit-after","4400","--","quest-studio"]]:
        result=subprocess.run([head[0],"--path",str(game),*args],capture_output=True,timeout=180,env=dict(os.environ,LUDO_RECEIPTS=str(receipts)))
        text=(result.stdout+result.stderr).decode("utf8",errors="replace")
        (out/"clean-editor.log").write_text(text,encoding="utf8")
        check(result.returncode==0 and "SCRIPT ERROR" not in text,"clean editor")
        logs.append(text)
    check("PUBLISH false true" in text and "PUBLISH true true" in text and "QUEST KIT ok=true" in text and "ERROR:" not in text,"publication")
    check((game/"locations/lifepod.json").read_bytes()==(root/"game/locations/lifepod.json").read_bytes(),"terminal publication")
    check((game/location).read_bytes()==(root/"game"/location).read_bytes(),"published bytes")
    check((receipts/"first-publication.json").read_bytes()==(out/"first-publication.json").read_bytes(),"first publication drift")
    # Existing installations skip new-location creation. Keep the actual draft
    # evidence from the independent clean Kit run before removing its scratch tree.
    for receipt in receipts.glob("lifepod-draft*"):
        shutil.copyfile(receipt,out/receipt.name)
    (out/"creation11c.txt").write_text(text+"\nIDENTICAL KIT PUBLICATION\n",encoding="utf8")
    print("IDENTICAL KIT PUBLICATION")
