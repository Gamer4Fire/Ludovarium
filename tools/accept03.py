"""Run from the workspace with the native extension and admitted assets installed."""
import argparse, csv, os, shutil, subprocess, sys
from pathlib import Path

os.chdir(Path(__file__).resolve().parents[1])
out = Path(os.getenv('LUDO_RECEIPTS','results/m03')).resolve()
out.mkdir(parents=True, exist_ok=True)
editor = os.getenv('GODOT03', r'C:\Games\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe')
build = Path(os.getenv('LUDO_BUILD','m03-build')).resolve()
parser = argparse.ArgumentParser()
for flag in ['assets','export','hardware']:
    parser.add_argument('--'+flag, action='store_true')
args = parser.parse_args()
if args.assets:
    for i in range(2):
        subprocess.run([sys.executable,'tools/admit.py'], check=True)
        now = (out/'admission.json').read_bytes()
        if i and now != before:
            raise RuntimeError('Admission report changed between runs')
        before = now

def run(cmd, name, marker='', rendered=False):
    log = out/(name+'.log')
    opt = {}
    if rendered:
        si = subprocess.STARTUPINFO()
        si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        opt['startupinfo'] = si
        cmd[1:1] = ['--log-file',str(log)]
        log.write_text('')
        p = subprocess.run(cmd,timeout=180,**opt)
    else:
        with log.open('wb') as f:
            p = subprocess.run(cmd,stdout=f,stderr=subprocess.STDOUT,timeout=180)
    data = log.read_text(encoding='utf8',errors='replace')
    if p.returncode or marker not in data or any(x in data for x in ['SCRIPT ERROR','PACK ERROR','FAIL ','ERROR:']):
        raise RuntimeError(f'Check {log} for {marker} (exit {p.returncode})')
    lines = [l for l in data.splitlines() if l.startswith(('REGRESSION ','TOWN failures','KIT failures','WALK frames','M03 '))]
    print(name,*lines,flush=True)
    return [name+' '+line for line in lines]

head = [editor,'--headless','--path','game']
summary = run(head+['--editor','--quit-after','300','--','kit-check'],'kit','KIT failures=0')
for name,scene,test,marker in [
    ('road','road','test','REGRESSION failures=0'),
    ('town','town','town-test','TOWN failures=0'),
    ('cpu-profile','town','town-test cpu diffuse','TOWN failures=0'),
    ('alder','town','m03-test seams alder','M03 alder failures=0'),
    ('glass','glass','m03-test seams glass','M03 glass failures=0')]:
    summary += run(head+['--fixed-fps','60','--quit-after','6000','res://'+scene+'.tscn','--']+test.split(), name+'-test', marker)
(out/'acceptance.txt').write_text('\n'.join(summary)+'\n')
exe = build/'Ludovarium.exe'
if args.export:
    build.mkdir(exist_ok=True)
    run(head+['--export-release','Alderwick',str(exe)],'export')
    for file in ['Godot-notices.txt','godot-cpp-license.txt']:
        shutil.copy(Path('dist')/file,build)
if args.hardware:
    results = []
    for world in ['alder','glass']:
        results += run([exe,'--resolution','1280x720','--max-fps','60','--quit-after','5400','--','m03-test','seams',world],
                       world+'-walk','M03 '+world+' failures=0',True)
        shot = build/'market.png'
        shot.unlink(missing_ok=True)
        run([exe,'--quit-after','210','--','town-capture',world],world,rendered=True)
        shutil.copy(shot,out/(world+'.png'))
    stress = build/'town.csv'
    stress.unlink(missing_ok=True)
    run([exe,'--resolution','1280x720','--disable-vsync','--max-fps','60','--quit-after','5500','--','stress'],'stress','TIMED frames=',rendered=True)
    rows = list(csv.DictReader(stress.read_text().splitlines()))
    if not rows or sum(int(r['covered_us']) for r in rows)!=20000000:
        raise RuntimeError('Incomplete teleport test')
    shutil.copy(stress,out/'teleport.csv')
    from paired07 import analyze
    results.append('timed teleport '+str(analyze(stress)))
    (out/'hardware.txt').write_text('\n'.join(results)+'\n')
