"""One-time 05 -> 06 rotation. Fail closed on any unrecognized file."""
import json, os, sys, zipfile
sys.dont_write_bytecode=True
os.environ['LUDO_M06']='1'
from release05 import root, build, out, archive, current, releases, files, sha, safe, checked_zip, sizes, save, check, smoke
from accept05 import run

bundle=safe(releases/'Ludovarium-06.zip')
prior=safe(releases/'Ludovarium-05.zip')
old=safe(archive/prior.name)
retired=safe(releases/'.retired-05')
def manifest(folder):
    safe(folder)
    return {p.name:sha(safe(p)) for p in folder.iterdir()}

def verify(folder,path,record):
    check(sha(safe(path))==record['zip'],'archive digest')
    check(checked_zip(path)==record['current']==manifest(folder),'archive / folder mismatch')

def rotate():
    record=json.loads((root/'results/m05/build.json').read_text())
    verify(current,prior,record)
    for path in (old,bundle,retired):
        check(not path.exists(),str(path)+' already exists')
    for receipt,marker in [('physics.txt','NAV RELEASE failures=0'),('life-replay.json','trials'),
                           ('simulation.json','hashes'),('oracle.json','segments'),('release.txt','CAMERA '),
                           ('hardware.txt','teleport samples=2400'),('acceptance.txt','REGRESSION failures=0'),
                           ('pacing.json','first-run'),('kit.txt','KIT SHEETS failures=0'),
                           ('items.txt','ITEMS failures=0 checks=88'),('edge.txt','EDGE failures=0'),
                           ('exported.txt','SHEET vale failures=0')]:
        check(marker in (out/receipt).read_text(encoding='utf8'),receipt)
    contents=manifest(build)
    extras={}
    for name,digest in contents.items():
        if name in files: continue
        check(name in ['market.png','walker.png','town.csv','input.csv'],'unknown candidate file '+name)
        captures=[p for p in out.iterdir() if p.suffix in ['.csv','.png'] and sha(p)==digest]
        if not captures:
            copy=safe(out/('candidate-'+name))
            with copy.open('xb') as f: f.write((build/name).read_bytes())
            check(sha(copy)==digest,'evidence readback')
            captures=[copy]
        extras[name]=captures[0].name
    for name,src in [('Play.cmd',root/'Play.cmd'),('Play.txt',root/'PLAY06.txt')]:
        with safe(build/name).open('xb') as f: f.write(src.read_bytes())
    stage=safe(releases/'candidate-06.zip')
    with zipfile.ZipFile(stage,'x',zipfile.ZIP_DEFLATED) as z:
        for name in files+['Play.cmd','Play.txt']: z.write(safe(build/name),name)
    checks=checked_zip(stage)
    check(checks=={n:sha(build/n) for n in files+['Play.cmd','Play.txt']},'candidate mismatch')
    for name,receipt in extras.items():
        p=safe(build/name)
        check(sha(p)==contents[name]==sha(out/receipt),'extra changed')
        p.unlink()
    new=dict(zip=sha(stage),current=checks)
    verify(build,stage,new)
    verify(current,prior,record)
    prior.rename(old)
    stage.rename(bundle)
    current.rename(retired)
    try:
        build.rename(current)
        verify(current,bundle,new)
        (out/'installed.txt').write_text(smoke(current/'Ludovarium.exe'))
    except Exception:
        if current.exists(): current.rename(build)
        retired.rename(current)
        old.rename(prior)
        raise
    verify(retired,old,record)
    save('build.json',new)
    save('archive.json',dict(archived=old.name,zip=record['zip'],candidate_evidence=extras,retired=record['current']))
    for name,digest in record['current'].items():
        path=safe(retired/name)
        check(sha(path)==digest,'retired file changed')
        path.unlink()
    safe(retired).rmdir()
    check(not build.exists(),'residual staging directory')
    verify(current,bundle,new)
    log=smoke(current/'Ludovarium.exe')
    for world in ['harbor','vale']:
        log+=run('installed-'+world,[current/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','600','--','sheet-probe','world='+world],'SHEET '+world+' failures=0')
    (out/'after-smoke.txt').write_text(log)
    print('Installed',current/'Ludovarium.exe',new['zip'])

def measure():
    if build.exists() and not any(build.iterdir()): safe(build).rmdir()
    check(not build.exists() and not retired.exists(),'staging files')
    before=json.loads((out/'before.json').read_text())
    after=sizes()
    save('after.json',after)
    print('Logical bytes',sum(before.values()),sum(after.values()),'delta',sum(after.values())-sum(before.values()))

if __name__=='__main__':
    if sys.argv[1:]==['rotate']: rotate()
    elif sys.argv[1:]!=['measure']: raise ValueError('rotate or measure')
    measure()
