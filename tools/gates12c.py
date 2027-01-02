import sys,subprocess,os
from pathlib import Path
for v in '12C 12B 12A 11E 11D 11C 11B 11A 10C 10B 10A 09B 09A 08E 08D 08C 08B'.split():
    os.environ['LUDO_M'+v]='1'
out=Path('results/m12c').resolve()
os.environ['LUDO_RECEIPTS']=str(out)
steps=['accept08d','accept11d profiles migration local baseline','accept11e recovery','accept12b migration','accept12a guards','import08e','accept11c studio','accept11e cases','recreate11c','accept11d studio','accept11c aim','accept11b studio banks migration groups','accept08e migration studio','accept09a migration studio adversary','accept09b migration studio adversary','accept10a studio migration adversary','accept10b studio migration cases','accept10c studio migration cases','accept11a studio migration spatial cases','accept09a package','accept12a workshop','accept12b conflicts precision']+['accept'+v+' exported audit' for v in '11d 11c 11b 11a 10c 10b 10a 09b 09a'.split()]+['pacing12c','accept11e exported','accept12c workshop continuous']
for i,step in enumerate(steps):
    if i<int(sys.argv[1]) or i>int(sys.argv[2]):continue
    name,*args=step.split()
    print(i,step,flush=True)
    with (out/('import.txt' if name=='import08e' else 'gates.log')).open('ab') as f:
        subprocess.run([sys.executable,'-B','tools/'+name+'.py',*args],stdout=f,stderr=subprocess.STDOUT,check=True)
