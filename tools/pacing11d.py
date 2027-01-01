"""Recompute first-process and repeated timing summaries from raw Godot clocks."""
from pathlib import Path
import json,math
out=Path(__file__).resolve().parents[1]/'results/m11d'
def describe(raw):
    seq=sorted(raw)
    return {**{'n':len(raw),'max':max(raw)},**{'p'+str(p):seq[math.ceil(len(seq)*p/100)-1] for p in (50,95,99)}}
def review(path):
    doc=json.loads(path.read_text())
    data=doc['startup']
    raw=doc['frames_us']
    frames=data['frames']
    assert data['ready_us']<=data['compile_start']<data['compiled']<=data['settled']<=data['trace_begin']
    assert all(x[0]-y[0]==x[1] for y,x in zip(frames,frames[1:]))
    assert len(data['physics'])>=10 and len(data['presented_us'])>=10
    second=data['trace_begin']+raw[0]
    def costs(group): return sum(dt for t,dt,*_ in data[group] if second<=t<second+raw[1])
    return dict(ready=data['ready_us'],compile=data['compiled']-data['compile_start'],settled=data['settled'],
        transition=describe([dt for t,dt in frames[1:] if t<=data['trace_begin']+raw[0]]),
        second=raw[1],stream_during_second=costs('stream'),physics_during_second=costs('physics'),
        post_draw_during_second=[t-second for t in data['presented_us'] if second<=t<second+raw[1]],
        stream=describe([r[1] for r in data['stream']]),asset_attach=describe([r[1] for r in data['assets']]),
        physics=describe([r[1] for r in data['physics']]),first30=describe(raw[:30]),steady=describe(raw[30:]),
        save_load=doc.get('restore_cost'),capture=doc.get('capture_cost'))
result={}
for label in ('first','repeat'):
    for name in ('kettle','relay','windfall','lastmile'):
        r=review(out/label/(name+'-export.json'))
        result[label+'-'+name]=r
        print(label,name,*[r[k] for k in ('ready','compile','settled')],r['transition']['max'],r['second'],r['stream_during_second'],r['physics_during_second'],r['steady'])
(out/'windows-us.json').write_text(json.dumps(result,indent=2)+'\n')
