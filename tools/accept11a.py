import os,sys,json,tempfile
from pathlib import Path
os.environ['LUDO_M11A']='1'
import accept10c as prior
from accept08a import measured,load
from accept04 import run,head,exe,out,root,check,save
names=('briar','lockdown')
def studio():
    log=run('duels-kit',[head[0],'--path','game','--editor','--resolution','1480x900','--quit-after','5500','--','duel-studio'],'DUEL KIT ok=true')
    for n in names:
        child=(out/(n+'-child.log')).read_text()
        check('DUEL '+n+' failures=0' in child and 'ERROR:' not in child,n)
        log+=child
    (out/'duels-kit.txt').write_text(log,encoding='utf8')

def exported():
    results={}
    for n in names:
        for hz in (30,60,120):
            key=n+str(hz)
            log,process=measured(key,[exe,'--resolution','1280x720','--disable-vsync','--max-fps',str(hz),'--quit-after','1800','--','location='+n,'location-test','hz='+str(hz)],'DUEL '+n+' failures=0')
            check('780M' in log,n)
            results[key]=process
    save('duels-process.json',results)

def replay(label):
    logs=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        for mode in ("write","read"):
            logs.append(run(label+"-"+mode,head+["--script",root/("tools/"+label+"11a.gd"),"--",folder,mode],label.upper()+" failures=0"))
    a,b=([l for l in s.splitlines() if l.startswith("FINAL ")] for s in logs)
    check(a and a==b,label+" restore divergence")
    (out/(label+"11a.txt")).write_text("".join(logs),encoding="utf8")
def spatial():replay("spatial")
def cases():replay("cases")

def migration():
    reports=[]
    with tempfile.TemporaryDirectory(dir=out) as folder:
        cmd,src=prior.prior.archive_version("10C",folder,reports)
        for mode in ("write","read"):
            reports.append(run("trail-"+mode,cmd+["--script",root/"tools/migrate11a.gd","--",mode,Path(folder)/"bank",src],"10C MIGRATION PASS"))
            cmd=head
    states=[l for r in reports for l in r.splitlines() if l.startswith("STATE ")]
    check(len(states)==2 and states[0]==states[1],states)
    (out/"migrate10c.txt").write_text("\n".join(reports))

def audit():
    lines=[]
    for n in names:
        trials=[load(n+'-'+mode+'-fight.json') for mode in ('draft','30','60','120')]
        check(len({x['pid'] for x in trials})==4,n+' process reuse')
        rules=json.loads((root/'game/locations'/(n+'.json')).read_text())['design']
        act,reply,role=rules['melee']
        damage=rules['effects']['rows'][-2][4]
        health=rules['effects']['rows'][-2][3].split(':')[1]
        cost=act[8].split(':')[1]
        for x,hz in zip(trials,(60,30,60,120)):
            fps=1e6*x['draws']/x['elapsed']
            path=x['path']
            check(not x['errors'] and len(path)==361 and .8*hz<fps<1.15*hz,n+' fps')
            check([a[1] for a in path]==[a[1] for a in trials[0]['path']],n+' state divergence')
            check(path[0][6]!=path[145][6] and path[0][7]!=path[30][7],n+' pursuit and input')
            for j,r in enumerate(path):
                count=sum(j>=t for t in (155,220))
                hits=sum(j>=t+act[5] for t in (155,220))
                check(r[3][cost]==path[0][3][cost]-count*act[9],n+' cost '+str(j))
                check(r[4][health]==max(0,path[0][4][health]+damage*hits),n+' hit '+str(j))
            # From one visible grid step per 25 ticks, the opponent first enters
            # 1.50 m reach at tick 115. Recompute each charge and impact.
            period=sum(reply[5:8])
            counter=rules['effects']['rows'][-1][4]
            for j,r in enumerate(path):
                starts=sum(j>=t for t in (115,115+period))
                impacts=sum(j>=t+reply[5] for t in (115,115+period))
                check(r[0]==j and r[4][cost]==path[0][4][cost]-starts*reply[9],n+' NPC payment')
                check(r[3][health]==path[0][3][health]+impacts*counter,n+' NPC impact')
                check(r[5]==impacts+sum(j>=t+act[5] for t in (155,220)),n+' effect count')
            check(path[-1][2]['turns'][1][3]==1 and path[-1][3][health]<path[0][3][health],n+' counter')
            lines.append(f"{n} cap {hz} observed {fps:.2f} final {path[-1][1]}")
    (out/'duels-audit.txt').write_text('\n'.join(lines)+'\n')
    print("DUEL AUDIT PASS")

if __name__=='__main__':
    for phase in sys.argv[1:]:
        if phase not in ('spatial','studio','migration','cases','exported','audit'): raise ValueError(phase)
        globals()[phase]()
