"""One-time 12B -> 12C rotation. Fail closed on any unrecognized file."""
import json, os, sys, zipfile
sys.dont_write_bytecode=True
os.environ['LUDO_M12C']='1'
os.environ['LUDO_M12B']='1'
os.environ['LUDO_M12A']='1'
os.environ['LUDO_M11E']='1'
os.environ['LUDO_M11D']='1'
os.environ['LUDO_M11C']='1'
os.environ['LUDO_M11B']='1'
os.environ['LUDO_M11A']='1'
os.environ['LUDO_M10C']='1'
os.environ['LUDO_M10B']='1'
os.environ['LUDO_M10A']='1'
os.environ['LUDO_M09B']='1'
os.environ['LUDO_M09A']='1'
os.environ['LUDO_M08E']='1'
os.environ['LUDO_M08D']='1'
os.environ['LUDO_M08C']='1'
os.environ['LUDO_M08B']='1'
os.environ['LUDO_M08A']='1'
os.environ['LUDO_M07D']='1'
os.environ['LUDO_M07C']='1'
os.environ['LUDO_M07B']='1'
os.environ['LUDO_M07A']='1'
os.environ['LUDO_M06']='1'
os.environ['LUDO_M07']='1'
from release05 import root, build, out, archive, current, releases, files, sha, safe, checked_zip, sizes, save, check, smoke
from accept05 import run

bundle=safe(releases/'Ludovarium-12C.zip')
prior=safe(releases/'Ludovarium-12B.zip')
old=safe(archive/prior.name)
retired=safe(releases/'.retired-12b')
def manifest(folder):
    safe(folder)
    return {p.name:sha(safe(p)) for p in folder.iterdir()}

def verify(folder,path,record):
    check(sha(safe(path))==record['zip'],'archive digest')
    check(checked_zip(path)==record['current']==manifest(folder),'archive / folder mismatch')

def retire_pair():
    # Only temporary PCKs and the shared DLL copied from the verified archives.
    scratch=safe(releases/'.paired')
    expected={}
    for version in ['05','06']:
        source=json.loads((root/f'results/m{version}/build.json').read_text())
        z=safe(archive/f'Ludovarium-{version}.zip')
        check(sha(z)==source['zip'] and checked_zip(z)==source['current'],z)
        expected[scratch/(version+'.pck')]=source['current']['Ludovarium.pck']
        dll=scratch/'bin/world.dll'
        check(expected.setdefault(dll,source['current']['world.dll'])==source['current']['world.dll'],dll)
    check({safe(p) for p in scratch.rglob('*')}==set(expected)|{scratch/'bin'},'unrecognized paired files')
    for p,h in expected.items(): check(sha(safe(p))==h,p)
    for p,h in expected.items():
        check(sha(safe(p))==h,p)
        p.unlink()
    safe(scratch/'bin').rmdir()
    safe(scratch).rmdir()

def rotate():
    record=json.loads((root/'results/m12b/build.json').read_text())
    verify(current,prior,record)
    for path in (old,bundle,retired):
        check(not path.exists(),str(path)+' already exists')
    for iteration in (1,2):
        for site in ('windfall','lastmile'):
            proof=json.loads((out/f'repeat{iteration}'/(site+'-timings.json')).read_text())
            check(proof['frame_us']['n']==240,'missing repeat '+site)
    for receipt,marker in [('context.txt','PRESERVED '),('house.txt','HOUSE errors=0'),('house-kit.txt','HOUSE KIT failures=0'),('entry-us.json','published'),('continuous.json','descending-120-1'),('construction-native.txt','Construction contracts passed'),('shelf.txt','rename read=true'),('composition.txt','installed cycle'),('precision.json','descending-120-1'),('workshop.txt','COMPOSITION '),('guards.txt','GUARDS PASS'),('workshop.txt','WORKSHOP failures=0'),('check12a.txt','MOD failures=0'),('deliberate.txt','READ PASS'),('rest.txt','REST failures=0'),('migration11d.txt','REJECT '),('terminal.txt','TRIP failures=0'),('native.txt','11D native targeting passed'),('profiles.txt','PROFILE PASS'),('migration11c.txt','MIGRATION failures=0'),('local.txt','LOCAL failures=0'),('local-kit.txt','CONTACTS KIT ok=true'),('local-audit.txt','CONTACT AUDIT PASS'),('direct.txt','Published location nightbook'),('trip-audit.txt','TRIP AUDIT PASS'),('creation11c.txt','IDENTICAL KIT PUBLICATION'),('revision.txt','QUEST KIT ok=true'),('aim.txt','AIM failures=0'),('native.txt','11B native lifecycle'),('banks11b.txt','BANKS failures=0'),('migrate11a.txt','11A MIGRATION PASS'),('groups11b.txt','GROUPS failures=0'),('roster-kit.txt','ROSTER KIT ok=true'),('roster-audit.txt','depot'),('native.txt','11A native melee'),('cases11a.txt','CASES failures=0'),('migrate10c.txt','10C MIGRATION PASS'),('spatial11a.txt','SPATIAL failures=0'),('duels-kit.txt','DUEL KIT ok=true'),('duels-audit.txt','lockdown'),('native.txt','10C native debit'),('zones-cases.txt','ZONE CASES failures=0'),('migrate10b.txt','10B MIGRATION PASS'),('zones-kit.txt','ENCOUNTER KIT ok=true'),('zones-audit.txt','coolant'),('native.txt','10B native effects'),('effects-cases.txt','EFFECT CASES failures=0'),('profile.txt','current customstudy label accepted=true'),('effects-kit.txt','EFFECT KIT ok=true'),('effects-audit.txt','quarantine'),('native.txt','10A native equipment'),('gear-cases.txt','EQUIPMENT CASES failures=0'),('migrate09b.txt','09B MIGRATION PASS'),('equipment-kit.txt','GEAR KIT ok=true'),('equipment-audit.txt','beacon'),('native.txt','09B native progression'),('growth-cases.txt','ADVANCEMENT failures=0'),('migrate09a.txt','09A MIGRATION PASS'),('growth-kit.txt','GROWTH KIT ok=true'),('growth-audit.txt','signal'),('native.txt','09A typed'),('social-cases.txt','SOCIAL CASES failures=0'),('migrate08e.txt','POSITION failures=0'),('civic-kit.txt','CIVIC KIT ok=true'),('civic-audit.txt','outpost'),('identity08d.txt','Retired placement harbor:hawthorn_2'),('cases.txt','ASSET CASES failures=0'),('migrate08c.txt','ARCHIVED ok=true'),('library.txt','ASSETS ok=true'),('asset-pacing.json','780M'),('migrate08d.txt','ARCHIVED ok=true'),('import.txt','EXTERNAL PASS'),('layers.txt','LAYER CASES failures=0'),('floor-kit.txt','FLOORS ok=true'),('startup.json','780M'),('native.txt','08C trapped branch'),('location-kit.txt','LOCATION KIT ok=true'),('trapped.txt','HISTORIES failures=0'),('location-pacing.json','780M'),('native.txt','08B structural checks passed'),('coordinated.txt','COORDINATED KIT ok=true'),
                           ('conflicts.txt','CONFLICTS failures=0'),('migrate08a.txt','PERSIST deadband read failures=0'),('joint-pacing.json','780M'),('native.txt','08A native story checks passed'),('story-studio.txt','STORY KIT ok=true'),
                           ('adversary.txt','PASS explicit salvage'),('migrate07d.txt','vale read ok=true'),('story-pacing.json','780M'),('persistent-traversal.json','780M'),('authority.txt','TERM fairwater checks=580 failures=0'),('migrate07c.txt','uplands read ok=true'),('continuity.txt','CONTINUITY failures=0'),('codec.txt','CODEC failures=0'),('native.txt','07D native checkpoint and storage passed'),('weekly.json','604800'),
                           ('daily-audit.json','uplands-interrupt'),('traversal.json','780M'),('migrate07b.txt','fenloop read ok=true'),
                           ('network-kit.txt','NETWORK KIT ok=true'),('network-banks.txt','NETWORK BANK errors=0'),
                           ('fractions.txt','BANK failures=0'),('native.txt','Native network checks passed'),('identity.txt','IDENTITY failures=0 checks=46'),('rates.json','observed_fps'),
                           ('recovery.txt','BANK failures=0'),('audit.json','intercept'),('regional.txt','REGIONAL failures=0'),('studio.txt','PLAYTEST running=true'),('migration.txt','MIGRATION failures=0'),
                           ('physics.txt','NAV RELEASE failures=0'),('life-replay.json','trials'),
                           ('simulation.json','hashes'),('oracle.json','segments'),('release.txt','CAMERA '),
                           ('hardware.txt','timed teleport '),('acceptance.txt','REGRESSION failures=0'),
                           ('pacing.json','first-run'),('kit.txt','KIT SHEETS failures=0'),
                           ('items.txt','ITEMS failures=0 checks=88'),('edge.txt','EDGE failures=0'),
                           ('exported.txt','SHEET vale failures=0')]:
        check(marker in (out/receipt).read_text(encoding='utf8'),receipt)
    from audit07a import audit
    from accept07a import observe
    audit()
    import accept07b as review
    review.audit()
    import accept07c as calendar
    calendar.audit()
    for name in calendar.worlds:
        for mode in calendar.modes:
            probe=calendar.observe(build/'Ludovarium.exe',name,mode,'candidate-')
            check(probe['state']==calendar.load(name+'-'+mode+'.json')['state'],'daily probe mismatch')
    for world in review.worlds:
        for mode in ('intercept','open'):
            actual=review.observe(build/'Ludovarium.exe',world,mode,'candidate-')
            check(actual['state']==json.loads((out/(world+'-'+mode+'.json')).read_text())['state'],'candidate evidence')
    import accept08b as joint
    joint.audit()
    import accept08c as places
    places.audit()
    import accept08d as assets
    assets.audit()
    import accept08e as floors
    import accept09a as civic
    civic.audit()
    import accept09b as growth
    growth.audit()
    import accept10a as gear
    gear.audit()
    import accept10b as effects
    effects.audit()
    import accept10c as encounters
    encounters.audit()
    import accept11a as melee
    melee.audit()
    import accept11b as roster
    roster.audit()
    import accept11d as local
    local.audit()
    import accept08a as story
    story.audit()
    import accept07d as track
    track.audit()
    def verify_worlds(folder,label):
        for name in local.names:
            run(label+'local-'+name,[folder/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','950','--','location='+name,'location-test','contacts-input'],'LOCAL '+name+' failures=0')
        launchlog=run(label+'direct',[folder/'Ludovarium.exe','--headless','--quit-after','140'],'Published location nightbook / The Last Two Beds')
        (out/(label+'direct.txt')).write_text(launchlog)
        for name in roster.names:
            run(label+'roster-'+name,[folder/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','950','--','location='+name,'location-test'],'DUEL '+name+' failures=0')
        for name in melee.names:
            run(label+'duel-'+name,[folder/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','950','--','location='+name,'location-test'],'DUEL '+name+' failures=0')
        for name in encounters.names:
            run(label+'zones-'+name,[folder/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','950','--','location='+name,'location-test'],'ZONE '+name+' failures=0')
        for name in effects.names:
            run(label+'effects-'+name,[folder/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','950','--','location='+name,'location-test'],'EFFECTS '+name+' failures=0')
        for name in gear.names:
            run(label+'gear-'+name,[folder/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','950','--','location='+name,'location-test'],'GEAR '+name+' failures=0')
        for name in growth.names:
            run(label+'growth-'+name,[folder/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','950','--','location='+name,'location-test'],'GROWTH '+name+' failures=0')
        for name in civic.names:
            run(label+'social-'+name,[folder/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','950','--','location='+name,'location-test'],'CIVIC '+name+' failures=0')
        for name in places.names+assets.names+floors.names:
            run(label+'location-'+name,[folder/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','1700','--','location='+name,'location-test'],'LOCATION '+name+' failures=0')
        for game in joint.games:
            data=joint.observe(folder/'Ludovarium.exe',game,label)
            reference_joint=joint.load(game+'.json')
            for field in ('story','world','wallet','payer','gates'):
                check(data[field]==reference_joint[field],game+' '+field)
        for name in story.stories:
            for mode in story.modes:
                replay=story.observe(folder/'Ludovarium.exe',name,mode,label)
                expected=story.load(name+'-'+mode+'.json')
                for field in ('snapshot','balance','gates','hash'):
                    check(replay[field]==expected[field],name+' story '+field)
        for name in track.towns:
            for mode in ('late','intercept'):
                info=track.observe(folder/'Ludovarium.exe',name,mode,label)
                check(info['hashes']==calendar.load(name+'-'+mode+'.json')['hashes'],'season mismatch')
    verify_worlds(build,'candidate-')
    check(sha(safe(build/'world.dll'))==sha(root/'game/bin/world.dll'),'native build mismatch')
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
    for name,src in [('Play.cmd',root/'Play.cmd'),('Play.txt',root/'PLAY12C.txt'),('Kit.cmd',root/'Kit.cmd'),('Cottage.ludomod',out/'cottage.ludomod'),('Lodge.ludomod',out/'lodge.ludomod'),('MarketDay.ludomod',out/'market.ludomod'),('NightShelf.ludomod',out/'nightbook.ludomod'),('ReliefCrew.ludomod',out/'lifepod.ludomod')]:
        with safe(build/name).open('xb') as f: f.write(src.read_bytes())
    stage=safe(releases/'candidate-12c.zip')
    with zipfile.ZipFile(stage,'x',zipfile.ZIP_DEFLATED) as z:
        for name in files+['Play.cmd','Play.txt','Kit.cmd','NightShelf.ludomod','ReliefCrew.ludomod','MarketDay.ludomod','Cottage.ludomod','Lodge.ludomod']: z.write(safe(build/name),name)
    checks=checked_zip(stage)
    check(checks=={n:sha(build/n) for n in files+['Play.cmd','Play.txt','Kit.cmd','NightShelf.ludomod','ReliefCrew.ludomod','MarketDay.ludomod','Cottage.ludomod','Lodge.ludomod']},'candidate mismatch')
    for name,receipt in extras.items():
        p=safe(build/name)
        check(sha(p)==contents[name]==sha(out/receipt),'extra changed')
        p.unlink()
    # Capture the process streams too. The engine may log shutdown errors
    # after closing --log-file. A successful probe marker alone is insufficient.
    import subprocess
    def launcher(path,label):
        result=subprocess.run(['cmd.exe','/c','Play.cmd','--verify'],cwd=path,capture_output=True,timeout=45)
        data=(result.stdout+result.stderr).decode('utf8',errors='replace').replace('\r','')
        (out/(label+'.txt')).write_text(data,encoding='utf8')
        check(result.returncode==0 and 'TRIP failures=0' in data and 'ERROR:' not in data and 'leaked' not in data,label)
        proof=subprocess.run(['cmd.exe','/c','Kit.cmd','--verify'],cwd=path,capture_output=True,timeout=45)
        output=(proof.stdout+proof.stderr).decode('utf8',errors='replace').replace('\\r','')
        (out/(label+'-kit.txt')).write_text(output,encoding='utf8')
        check(proof.returncode==0 and 'INSTALLED KIT OK' in output and 'ERROR:' not in output and 'leaked' not in output,label+' Kit')
    launcher(build,'candidate-launch')
    new=dict(zip=sha(stage),current=checks)
    verify(build,stage,new)
    verify(current,prior,record)
    prior.rename(old)
    stage.rename(bundle)
    current.rename(retired)
    try:
        build.rename(current)
        verify(current,bundle,new)
        launcher(current,'installed-launch')
        launcher(root,'root-launch')
        (out/'installed.txt').write_text(smoke(current/'Ludovarium.exe'))
    except Exception:
        if current.exists(): current.rename(build)
        retired.rename(current)
        bundle.rename(stage)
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
    retire_pair()
    log=smoke(current/'Ludovarium.exe')
    for world in ['harbor','vale']:
        log+=run('installed-'+world,[current/'Ludovarium.exe','--headless','--fixed-fps','60','--quit-after','600','--','sheet-probe','world='+world],'SHEET '+world+' failures=0')
    log+=run('installed-rate',[current/'Ludovarium.exe','--headless','--fixed-fps','30','--quit-after','600','--','world=vale','rate-probe','world-rate=2'],'RATES failures=0')
    for mode in ['late','blocked']:
        actual=observe(current/'Ludovarium.exe',mode,'installed-')
        reference=json.loads((out/(mode+'.json')).read_text())
        check(actual['state']==reference['state'],'installed journey mismatch')
        log+='INSTALLED '+mode+' '+actual['samples'][-1]['hash']+'\n'
    for world in review.worlds:
        for mode in review.modes:
            actual=review.observe(current/'Ludovarium.exe',world,mode,'installed-')
            check(actual['state']==json.loads((out/(world+'-'+mode+'.json')).read_text())['state'],'installed evidence')
            log+='INSTALLED '+world+' '+mode+' '+actual['samples'][-1]['hash']+'\n'
    for world in calendar.worlds:
        for mode in calendar.modes:
            actual=calendar.observe(current/'Ludovarium.exe',world,mode,'installed-')
            check(actual['state']==calendar.load(world+'-'+mode+'.json')['state'],'installed daily mismatch')
            log+='INSTALLED '+world+' '+mode+' '+actual['hash']+'\n'
    verify_worlds(current,'installed-')
    log+='Installed 07D four 90-day comparisons and 08A four story branches and 08B two coordinated worlds and 08C two locations and 08D two asset locations and 08E two layered locations and 09A two social locations and 09B progression and 10A equipment and 10B effects and 10C zones and 11A melee and 11B groups passed\n'
    (out/'after-smoke.txt').write_text(log)
    cache=safe(root/'.sconsign.dblite')
    if cache.is_file() and cache.name not in json.loads((out/'before.json').read_text()):
        digest=sha(cache)
        with zipfile.ZipFile(archive/'12C-build-cache.zip','x',zipfile.ZIP_DEFLATED) as z: z.write(cache,cache.name)
        check(checked_zip(archive/'12C-build-cache.zip')=={cache.name:digest} and sha(safe(cache))==digest,'cache backup')
        cache.unlink()
    checks_dir=safe(releases/'.checks')
    if checks_dir.exists():
        scratch=manifest(checks_dir)
        check(set(scratch)=={'check12c.exe','check12c.obj','check12c.pdb','check12c.nativecodeanalysis.xml','check11d.exe','check11d.obj','check11d.pdb','check11d.nativecodeanalysis.xml','check07b.exe','check07b.obj','check07b.nativecodeanalysis.xml','check07b.pdb','vc140.pdb','check07c.exe','check07c.pdb','check07c.nativecodeanalysis.xml','check07c.obj','check08a.exe','check08a.pdb','check08a.nativecodeanalysis.xml','check08a.obj','check09a.exe','check09a.pdb','check09a.obj','check09b.exe','check09b.obj','check10a.exe','check10a.obj','check10b.exe','check10b.obj','check10c.exe','check10c.obj','check11a.exe','check11a.obj','check11b.exe','check11b.obj','check11b.nativecodeanalysis.xml','check11b.pdb','check11a.nativecodeanalysis.xml','check11a.pdb','check10c.nativecodeanalysis.xml','check10c.pdb','check10b.nativecodeanalysis.xml','check10b.pdb','check10a.nativecodeanalysis.xml','check10a.pdb','check09b.nativecodeanalysis.xml','check09b.pdb','check09a.nativecodeanalysis.xml'},'unknown compiler scratch')
        stage=safe(archive/'12C-native-checks.zip')
        with zipfile.ZipFile(stage,'x',zipfile.ZIP_DEFLATED) as z:
            for name in scratch: z.write(safe(checks_dir/name),name)
        check(checked_zip(stage)==scratch,'scratch backup')
        for name,digest in scratch.items():
            p=safe(checks_dir/name)
            check(sha(p)==digest,'changed compiler scratch')
            p.unlink()
        checks_dir.rmdir()
    print('Installed' ,current/'Ludovarium.exe',new['zip'])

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
