"""Promote a reviewed closed triangular OBJ or roll back from the checked-in source."""
from pathlib import Path
from hashlib import sha256
import json, argparse, tempfile, os
from collections import Counter

root=Path(__file__).resolve().parents[1]
sources=root/'fixtures/revisions'
spec=json.loads((sources/'manifest.json').read_text())
target=root/spec['destination']
def normalized(path):
    return path.read_bytes().replace(b'\r\n',b'\n')
def digest(data):
    return sha256(data).hexdigest()
def check(value,why):
    if not value: raise ValueError(why)
def validate(data):
    vertices=[]
    edges=Counter()
    count=0
    for row in data.decode('ascii').splitlines():
        key,*args=row.split()
        if key=='o': continue
        check(len(args)==3,'Require triangle OBJ')
        if key=='v':
            x,y,z=map(float,args)
            check(abs(x)<=.7 and abs(z)<=.7 and 0<=y<=2.4,'Outside authored collider')
            vertices.append((x,y,z))
        else:
            check(key=='f','Unsupported OBJ directive')
            a,b,c=map(int,args)
            check(1<=min(a,b,c) and max(a,b,c)<=len(vertices),'Invalid index')
            u,v=([j-i for i,j in zip(vertices[a-1],vertices[t-1])] for t in [b,c])
            check(sum((u[i]*v[i-1]-v[i]*u[i-1])**2 for i in range(3))>1e-10,'Degenerate face')
            edges.update([(a,b),(b,c),(c,a)])
            count+=1
    check(4<=count<=512 and all(edges[b,a]==n==1 for (a,b),n in edges.items()),'Open or inconsistent surface')
    return count
def promote(index):
    versions=spec['revisions']
    selected=versions[index]
    original=normalized(target)
    previous=digest(original)
    check(previous in [v['sha256'] for v in versions],'Local geometry edits protected')
    protected=[root/'game/packs/salt.json',target.with_suffix('.tscn'),target.with_suffix('.obj.import')]
    def snapshot(): return {p.name:digest(normalized(p)) for p in protected}
    before=snapshot()
    # Stage beside the destination so the published file inherits project permissions.
    with tempfile.NamedTemporaryFile(dir=target.parent,suffix='.incoming',delete=False) as stream:
        stage=Path(stream.name)
    try:
        stage.write_bytes(normalized(sources/selected['file']))
        data=stage.read_bytes()
        check(digest(data)==selected['sha256'],'Unreviewed source')
        triangles=validate(data)
        check(snapshot()==before and normalized(target)==original,'Concurrent edit')
        if data!=original: os.replace(stage,target)
    finally:
        stage.unlink(missing_ok=True)
    check(snapshot()==before and normalized(target)==data,'Readback failure')
    return dict(asset=spec['asset'],previous=previous,active=digest(data),triangles=triangles,protected=before)
if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('action',choices=['apply','rollback'])
    print(json.dumps(promote(int(cli.parse_args().action=='apply'))))
