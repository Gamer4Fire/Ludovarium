"""M06 corrections. Run paired07.py separately on an idle machine."""
import os,json,sys,subprocess
os.environ['LUDO_M07']='1'
from accept06 import run,head,exe,out,root,check,sheets,items,edge,kit,navigation,exported,release,geometry

def migration():
    from paired07 import stage,editor,scratch
    import tempfile
    logs=[]
    with tempfile.TemporaryDirectory(dir=out,prefix="banks-") as temp:
        for v in ['05','06']:
            write=[editor,'--headless','--path',scratch,'--main-pack',stage(v)]
            for task,cmd in [('write',write),('read',head)]:
                logs.append(run('banks-'+v+task,cmd+['--script',root/'tools/migrate07.gd','--',task,v,temp],'MIGRATION failures=0'))
    (out/'migration.txt').write_text(''.join(logs))

def identity():
    log=run('identity',head+['--script',root/'tools/identity07.gd'],'IDENTITY failures=0 checks=46')
    (out/'identity.txt').write_text(log)

def rates():
    results=[]
    for rate in (1,2):
        for hz in (30,60,120):
            log=run(f'rate-{rate}-{hz}',[exe,'--resolution','1280x720','--disable-vsync','--max-fps',str(hz),
                '--quit-after','1800','--','world=vale','rate-probe','world-rate='+str(rate)],'RATES failures=0')
            rows=[json.loads(line[5:]) for line in log.splitlines() if line.startswith('RATE ')]
            check([r['mode'] for r in rows]==['walk','run'],'missing leg')
            for row in rows:
                row['observed_fps']=round(row['frames']*1000000/row['wall_us'],2)
                check(row['cap']==hz and row['rate']==rate and abs(row['observed_fps']/hz-1)<.08,'render rate '+str(row))
                check(abs(row['wall_us']-3000000)<80000 and not row['missing'],'time or ground')
                check(abs(row['dx']-row['expected'])<.002 and row['world_delta']==180*rate,'speed or clock')
                check(row['npc_tick']==rate*(240 if row['mode']=='walk' else 420),'tick')
                results.append(row)
    for mode in ['walk','run']:
        check(len({r['dx'] for r in results if r['mode']==mode})==1,'displacement drift')
        for rate in [1,2]:
            check(len({r['npc_hash'] for r in results if r['mode']==mode and r['rate']==rate})==1,'NPC drift')
    (out/'rates.json').write_text(json.dumps(results,indent=2)+'\n')
if __name__=='__main__':
    for phase in sys.argv[1:] or ['sheets','kit','migration','identity','edge','items','navigation','sim','soak','export','rates','exported','release','play','routes']:
        if phase in ['migration','identity','rates','sheets','kit','navigation','edge','geometry','items','exported','release']: globals()[phase]()
        elif phase in ['sim','soak','export','play','routes']: subprocess.run([sys.executable,'-B','tools/accept04.py',phase],check=True)
        else: raise ValueError(phase)
