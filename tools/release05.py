"""Package the tested candidate and retire only byte-verified duplicates."""
import hashlib,json,sys,zipfile
from pathlib import Path
sys.dont_write_bytecode=True
from accept05 import root,build,out,check,save,smoke

archive=root/'Archive'
releases=root/'Releases'
current=root/'Current'
legacy={'Ember-Road':'dist','Town-Review':'town-build','Ludovarium-03':'m03-build','Ludovarium-031':'m031-build','Ludovarium-04':'m04-build'}
files=['Ludovarium.exe','Ludovarium.pck','world.dll','Godot-notices.txt','godot-cpp-license.txt']
bundle=releases/'Ludovarium-05.zip'
def sha(p):
    with p.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()
def safe(p):
    p=p.absolute()
    check(p.is_relative_to(root) and p!=root and p.resolve()==p and not p.is_symlink(),'unexpected path '+str(p))
    return p
def checked_zip(p):
    with zipfile.ZipFile(p) as z:
        check(not z.testzip() and len(z.namelist())==len(set(z.namelist())),p)
        for info in z.infolist():
            check(Path(info.filename).name==info.filename and not info.is_dir(),info.filename)
        return {n:hashlib.sha256(z.read(n)).hexdigest() for n in z.namelist()}
def sizes():
    return {p.name:(sum(f.stat().st_size for f in p.rglob('*') if f.is_file() and not f.is_symlink()) if p.is_dir() else p.stat().st_size) for p in root.iterdir()}
def publish():
    for directory in [current,archive,releases,build]:
        safe(directory).mkdir(exist_ok=True)
    for receipt in ['physics.txt','life-replay.json','simulation.json','oracle.json','release.txt','hardware.txt','acceptance.txt','pacing.json']:
        check((out/receipt).stat().st_size>0,receipt)
    staged={n:safe(build/n) for n in files}
    staged.update({'Play.cmd':root/'Play.cmd','Play.txt':root/'PLAY05.txt'})
    stage=safe(releases/'candidate-05.zip')
    with zipfile.ZipFile(stage,'x',zipfile.ZIP_DEFLATED) as z:
        for name,p in staged.items(): z.write(p,name)
    checks=checked_zip(stage)
    check(checks=={n:sha(p) for n,p in staged.items()},'ZIP mismatch')
    if current.exists():
        for p in current.iterdir():
            check(p.name in checks and sha(safe(p))==checks[p.name],'archive existing Current before replacement')
    # Reject accidental replacement of a different artifact or archive.
    if bundle.exists():
        check(checked_zip(bundle)==checks,'version already published')
        stage.unlink()
    else: stage.rename(bundle)
    with zipfile.ZipFile(bundle) as z:
        for name,expected in checks.items():
            target=safe(current/name)
            if not target.exists():
                tmp=target.with_suffix(target.suffix+'.incoming')
                with tmp.open('xb') as f: f.write(z.read(name))
                check(sha(tmp)==expected,'extract mismatch')
                tmp.rename(target)
            check(sha(target)==expected,'current mismatch')
    (out/'installed.txt').write_text(smoke(current/'Ludovarium.exe'))
    save('build.json',dict(zip=sha(bundle),current=checks))
    print('Verified',current/'Ludovarium.exe',bundle)
def retire():
    record=json.loads((out/'build.json').read_text())
    check(sha(bundle)==record['zip'] and checked_zip(bundle)==record['current'],'current ZIP changed')
    for n,digest in record['current'].items(): check(sha(safe(current/n))==digest,'current file changed')
    before=json.loads((out/'before.json').read_text())
    folders=[]
    backups={}
    old={}
    copies={}
    safe(archive).mkdir(exist_ok=True)
    for name,folder in legacy.items():
        path=safe(root/(name+'.zip'))
        archived=safe(archive/path.name)
        if path.exists():
            check(not archived.exists(),'archive already exists')
            verified=checked_zip(path)
            digest=sha(path)
            path.rename(archived)
            check(sha(archived)==digest,'archive move')
        else: verified=checked_zip(archived)
        check(any(n.endswith('.exe') for n in verified) and 'world.dll' in verified,'incomplete archive')
        copies[folder]=verified
        old[name]=sha(archived)
        folders.append(safe(root/folder))
    copies['.candidate']=record['current']
    folders.append(safe(build))
    remove={}
    empty=[]
    for folder in folders:
        if not folder.exists(): continue
        for path in folder.rglob('*'):
            safe(path)
            if path.is_dir():
                empty.append(path)
                continue
            if folder.name=='dist' and path.name in files[-2:]: continue
            digest=sha(path)
            if copies[folder.name].get(path.relative_to(folder).as_posix())!=digest:
                check(path.suffix.lower() in {'.log','.png','.csv','.json','.txt'} and 'save' not in path.name.lower(),'Unrecognized or unique file, review before retirement: '+str(path))
                backups[path]=digest
            remove[path]=digest
        if folder.name!='dist': empty.append(folder)
    for name in before:
        if name.endswith('.log') or name=='.sconsign.dblite':
            path=safe(root/name)
            if path.exists():
                check(path.is_file() and path.parent==root,path)
                remove[path]=backups[path]=sha(path)
    evidence=safe(archive/'Historical-evidence-05.zip')
    with zipfile.ZipFile(evidence,'x',zipfile.ZIP_DEFLATED) as z:
        for path in backups: z.write(path,path.relative_to(root).as_posix())
    with zipfile.ZipFile(evidence) as z:
        check(z.testzip() is None,'evidence CRC')
        for path,digest in backups.items():
            check(hashlib.sha256(z.read(path.relative_to(root).as_posix())).hexdigest()==digest,'evidence readback')
    save('archive.json',dict(archived=old,evidence=sha(evidence),preserved={str(p.relative_to(root)):h for p,h in backups.items()},duplicates=len(remove)-len(backups)))
    for path,digest in remove.items():
        check(sha(safe(path))==digest,'concurrent modification')
        path.unlink()
    for folder in sorted(empty,key=lambda p:-len(p.parts)):
        if folder.exists() and not any(folder.iterdir()): safe(folder).rmdir()
    print('Retired verified files',len(remove),'unique files preserved',len(backups))
if __name__=='__main__':
    for action in sys.argv[1:]:
        if action=='publish': publish()
        elif action=='retire': retire()
        elif action=='measure':
            before=json.loads((out/'before.json').read_text())
            if build.exists() and not any(build.iterdir()): safe(build).rmdir()
            after=sizes()
            save('after.json',after)
            print('Workspace logical bytes',sum(before.values()),sum(after.values()),'saved',sum(before.values())-sum(after.values()))
        else: raise ValueError(action)
