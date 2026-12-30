"""Milestone 06. Keep prior evidence directories immutable."""
import os,sys,subprocess
os.environ["LUDO_M06"]="1"
from accept05 import root, head, run, out, build, exe, kit, navigation, release, geometry, check

def sheets():
    recipes=[str(root/'recipes'/(name+'.rpg.json')) for name in ('harbor','vale')]
    log=run('author-items',head+['--editor','--quit-after','450','--','kit-sheets',*recipes],'KIT SHEETS failures=0')
    check(all('SHEETS '+name+' ' in log for name in ('harbor','vale')),'kit import skipped')
    (out/'kit.txt').write_text(''.join(l+'\n' for l in log.splitlines() if 'SHEETS' in l))
def test(label,marker):
    log=run(label,head+['--script',str(root/'tools'/(label+'06.gd'))],marker)
    (out/(label+'.txt')).write_text(log,encoding='utf8')
def items(): test('items','ITEMS failures=0')
def edge(): test('edge','EDGE failures=0')
def exported():
    logs=[]
    for world in ['harbor','vale']:
        logs.append(run('sheet-'+world,[exe,'--headless','--fixed-fps','60','--quit-after','600','--','sheet-probe','world='+world],'SHEET '+world+' failures=0'))
    (out/'exported.txt').write_text(''.join(logs))
if __name__=='__main__':
    for phase in sys.argv[1:] or ['sheets','kit','edge','items','navigation','sim','soak','export','exported','release','play','routes']:
        if phase in ['sheets','kit','navigation','edge','geometry','items','exported','release']: globals()[phase]()
        elif phase in ['sim','soak','export','play','routes']: subprocess.run([sys.executable,'tools/accept04.py',phase],check=True)
        else: raise ValueError(phase)
