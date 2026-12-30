"""Reproduce 07A after compile.cmd. Keep historical receipts separate."""
import os,sys,json,subprocess,tempfile,shutil
os.environ['LUDO_M07A']='1'
from accept07 import root,out,head,run,exe,check
from accept05 import build
from audit07a import audit,unique

def studio():
    log=run('kit-live',head[:1]+['--path','game','--editor','--resolution','1280x800','--quit-after','2200','--','kit-road','kit-live'],'PLAYTEST running=true')
    check('ROAD KIT ok=true' in log and 'REJECT Buyer' in log and (out/'studio.png').is_file(),'Kit')
    (out/'studio.txt').write_text(log)

def core():
    test=head+['--script',root/'tools/region07a.gd']
    log=run('region',test,'REGIONAL failures=0')
    (out/'regional.txt').write_text(log)
    with tempfile.TemporaryDirectory(dir=out,prefix='journey-') as temp:
        logs=[]
        for task in ['write','read']:
            logs.append(run('journey-'+task,test+['--',task,temp+'/road.save'],'REGIONAL failures=0'))
        check(logs[0].split('JOURNAL ')[1].split()[0]==logs[1].split('JOURNAL ')[1].split()[0],'restart drift')
        (out/'restart.txt').write_text(''.join(logs))

def recovery():
    with tempfile.TemporaryDirectory(dir=out,prefix='bad-journey-') as temp:
        log=run('recovery',head+['--script',root/'tools/recovery07a.gd','--',temp+'/road.save'],'BANK failures=0')
        (out/'recovery.txt').write_text(log)

def traverse():
    for hz in [30,60,120]:
        log=run('walk-'+str(hz),head+['--fixed-fps',str(hz),'--quit-after','12000','--script',root/'tools/walk07a.gd'],'TRAVERSE first=')
        check('seams=5 missing=0' in log and 'failures=0' in log,'walk')
        (out/f'walk-{hz}.txt').write_text(log)

def observe(binary,mode,label=''):
    log=run('journey-'+label+mode,[binary,'--headless','--fixed-fps','60','--quit-after','12000','--','world=highroad','road-probe',mode],'ROAD failures=0')
    raw=next(line[8:] for line in log.splitlines() if line.startswith('JOURNEY '))
    return json.loads(raw,object_pairs_hook=unique)

def observations():
    for mode in ['destination','intercept','late','blocked','pause']:
        data=observe(exe,mode)
        (out/(mode+'.json')).write_text(json.dumps(data,indent=2)+'\n')

def photo():
    run('highroad',[exe,'--quit-after','250','--','town-capture','world=highroad'],'OpenGL')
    for name in ['market','walker']: shutil.copy(build/(name+'.png'),out/('road-'+name+'.png'))

def old():
    subprocess.run([sys.executable,'-B','tools/accept07.py'],check=True)

if __name__=='__main__':
    for step in sys.argv[1:] or ['studio','core','recovery','traverse','old','observations','audit','photo']:
        if step not in ['studio','core','recovery','traverse','old','observations','audit','photo']: raise ValueError(step)
        globals()[step]()
