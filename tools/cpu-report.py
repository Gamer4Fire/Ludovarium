"""Verify full continuous walk logs and report total-time FPS, including stalls."""
from pathlib import Path
import csv, math, statistics, sys
folder=Path(sys.argv[1]) if len(sys.argv)>1 else Path('results/cpu')
for path in sorted(folder.rglob('*.csv')):
    with path.open() as f:
        rows=list(csv.DictReader(f))
    if not rows or 'shadow_primitives' not in rows[0]: continue
    assert len(rows)==360, path
    assert 'llvmpipe' in path.with_suffix('.log').read_text(), path
    for key in ['visible_primitives','shadow_primitives','center_ready','npcs']:
        assert all(int(r[key])>0 for r in rows), (path,key)
    assert all(a['walk_seconds']!=b['walk_seconds'] for a,b in zip(rows,rows[1:])), path
    assert int(rows[-1]['insertions'])>=15, path
    times=sorted(int(r['frame_us']) for r in rows)
    def percentile(p):
        return times[math.ceil(len(times)*p)-1]/1000
    print(f"{str(path.relative_to(folder)):28} {1e6/statistics.mean(times):5.2f} fps  p95 {percentile(.95):6.2f}  p99 {percentile(.99):6.2f}  worst {percentile(1):6.2f}  late {sum(t>33333 for t in times):3d}  visible {int(statistics.mean(int(r['visible_primitives']) for r in rows))}  shadow {int(statistics.mean(int(r['shadow_primitives']) for r in rows))}")

