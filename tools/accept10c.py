import os,sys,json,tempfile
from pathlib import Path
os.environ['LUDO_M10C']='1'
import accept10b as prior
from accept08a import measured,load
from accept04 import run,head,exe,out,root,check,save
names=('ashvault','coolant')
def studio():
    log=run('zones-kit',[head[0],'--path','game','--editor','--resolution','1480x900','--quit-after','5500','--','encounter-studio'],'ENCOUNTER KIT ok=true')
    for n in names:
        child=(out/(n+'-child.log')).read_text()
        check('ZONE '+n+' failures=0' in child and 'ERROR:' not in child,n)
        log+=child
    (out/'zones-kit.txt').write_text(log,encoding='utf8')

def exported():
    results={}
    for n in names:
        for hz in (30,60,120):
            key=n+str(hz)
            log,process=measured(key,[exe,'--resolution','1280x720','--disable-vsync','--max-fps',str(hz),'--quit-after','1800','--','location='+n,'location-test','hz='+str(hz)],'ZONE '+n+' failures=0')
            check('780M' in log,n)
            results[key]=process
    save('zones-process.json',results)

def migration():
    reports=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        cmd,src=prior.archive_version("10B",folder,reports)
        for mode in ("write","read"):
            reports.append(run("vault-"+mode,cmd+["--script",root/"tools/migrate10c.gd","--",mode,Path(folder)/"bank",src],"10B MIGRATION PASS"))
            cmd=head
    states=[l for r in reports for l in r.splitlines() if l.startswith("STATE ")]
    check(len(states)==2 and states[0]==states[1],states)
    (out/"migrate10b.txt").write_text("\n".join(reports))

def cases():
    from pathlib import Path
    logs=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        for mode in ('write','read'):
            logs.append(run('zones-'+mode,head+['--script',root/'tools/cases10c.gd','--',Path(folder),mode],'ZONE CASES failures=0'))
    def states(log): return [l for l in log.splitlines() if l.startswith(('RESTORE ','FINAL '))]
    check(len(states(logs[0]))==4 and states(logs[0])==states(logs[1]),'restore drift')
    (out/'zones-cases.txt').write_text(''.join(logs),encoding='utf8')

def audit():
    lines=[]
    for n in names:
        records=[load(n+'-'+mode+'-zone.json') for mode in ('draft','30','60','120')]
        check(len({r['pid'] for r in records})==4,n+' fresh processes')
        for r,cap in zip(records,(60,30,60,120)):
            fps=1e6*r['draws']/r['elapsed']
            lines.append(f"{n} cap {cap} measured {fps:.2f} FPS {r['steps'][-1][-1]}")
            check(r['hz']==cap and not r['errors'] and .85*cap<fps<1.15*cap,n+' rendering')
            path=r['points']
            check(len(path)==350 and path[39][1]>24 and path[0][2]<.2 and path[-1][2]>2.9,n+' traversal')
            a=r['steps']
            check(a==records[0]['steps'],n+' outcome drift')
            check([s[0] for s in a]==['start','exposure','use','tool','restored','exit','expire'],n)
            check(a[3][1:]==a[4][1:] and not a[-1][6]['entries'],n+' save/expiry')
            tech=n=='coolant'
            q=1 if tech else 2
            hp=70-6-(2*2 if tech else 3*3)
            check(a[1][2]['Vitality']==hp and a[2][2]['Vitality']==min(70,hp+(12 if tech else 9)),n+' resistance/cadence')
            check(a[1][2]['Mana']-a[2][2]['Mana']==(3 if tech else 2) and a[2][2]['Mana']-a[3][2]['Mana']==1,n+' cost')
            check(all(s[3]==6-q and s[4]=={n+':supply#10000':q} for s in a[2:]),n+' depletion')
            check(a[4][5][n+':cloud']['player'][0]==1 and a[5][5][n+':cloud']['player'][0]==0,n+' exit')
    (out/'zones-audit.txt').write_text('\n'.join(lines)+'\n')
    print("ZONE AUDIT PASS")

if __name__=='__main__':
    for phase in sys.argv[1:]:
        if phase not in ('studio','migration','cases','exported','audit'): raise ValueError(phase)
        globals()[phase]()
