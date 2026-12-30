"""Verify known private sources and generated outputs before touching the game."""
from pathlib import Path
import os, hashlib, json, shutil, subprocess, struct, sys

ROOT=Path(__file__).resolve().parents[1]
STAGE=ROOT/'deps/admission'
DEST=ROOT/'game/private'
RESULT=ROOT/'results/m03/admission.json'
BLENDER=Path('C:/Program Files/Blender Foundation/Blender 5.1/blender.exe')
def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
def require(ok,message):
    if not ok: raise ValueError(message)
def authored():
    return {str(p.relative_to(ROOT)):sha(p) for d in ['packs','worlds','cells','kit','dusk','town'] for p in (ROOT/'game'/d).rglob('*') if p.is_file() and not p.name.endswith('.uid')}
def validate_mesh(p):
    data=p.read_bytes()
    magic,version,length,size,kind=struct.unpack_from('<4sIIII',data)
    require(magic==b'glTF' and version==2 and length==len(data) and kind==0x4e4f534a,'Malformed GLB')
    doc=json.loads(data[20:20+size])
    require(not doc.get('extensionsRequired'), 'Unsupported required extension')
    require(all('uri' not in x for x in doc['buffers']+doc['images']),'Untracked external dependencies')
    primitives=[prim for m in doc['meshes'] for prim in m['primitives']]
    for prim in primitives:
        require({'POSITION','TEXCOORD_0','NORMAL'}<=prim['attributes'].keys(),'Missing vertex stream')
        mat=doc['materials'][prim['material']]['pbrMetallicRoughness']
        require('baseColorTexture' in mat,'No colour texture')
    clips=[a['name'] for a in doc.get('animations',[])]
    if p.stem=='Walker':
        require(set(clips)=={'Walk','Idle'} and len(doc['skins'])==1,'Missing character animation')
        require(abs(mat['roughnessFactor']-.864)<.001 and mat['metallicFactor']==0,'Incorrect material')
        require(all({'JOINTS_0','WEIGHTS_0'}<=prim['attributes'].keys() for prim in primitives),'No skin weights')
    return dict(hash=sha(p),clips=clips,triangles=sum(doc['accessors'][x['indices']]['count']//3 for x in primitives),
                roughness=mat['roughnessFactor'],metallic=mat['metallicFactor'])
def approve(entry,record):
    require(entry['scope']=='local-review' and entry['rights'] and entry['author'],'Missing provenance')
    require(entry['source']==record.get('package',record.get('pack')),'Source archive mismatch')
    require(entry['sources']==record['sources'],'Source hash or member path changed')
def run():
    spec=json.loads((ROOT/'fixtures/admission.json').read_text())
    require(spec['schema']==1,'Unsupported admission schema')
    before=authored()
    DEST.mkdir(exist_ok=True)
    STAGE.mkdir(parents=True,exist_ok=True)
    report=dict(schema=1,settings=spec['settings'],files={},warnings=[],authored_before=before)
    for entry in spec['entries']:
        key=entry['adapter']
        require(key in ('motion','props'),'Unknown adapter')
        with (STAGE/(key+'.log')).open('w') as log:
            subprocess.run([BLENDER,'-b','-t','4','--factory-startup','--python-exit-code','1','-P',ROOT/'tools'/(key+'.py')],
                env=dict(os.environ,LUDO_STAGE=str(STAGE)),cwd=ROOT,stdout=log,stderr=subprocess.STDOUT,check=True)
        record=json.loads((STAGE/(key+'.json')).read_text())
        approve(entry,record)
        # Negative test exercises the identical source-hash gate.
        try: approve(entry,dict(record,sources={}))
        except ValueError: pass
        else: raise AssertionError('Hash substitution accepted')
        report['warnings']+=entry['limits']
        for name,digest in entry['outputs'].items():
            require(Path(name).name==name and name.endswith('.glb'),'Unsafe destination')
            info=validate_mesh(STAGE/name)
            require(info['hash']==digest,'Output mismatch '+name+' (review in staging)')
            target=DEST/name
            require(not target.exists() or sha(target)==digest,'Local changes protected: '+name)
            report['files'][name]=dict(info,author=entry['author'],source=entry['source'],source_hashes=entry['sources'])
    # New files only. Repeated admission must leave the author's overrides and import sidecars alone.
    for name,info in report['files'].items():
        target=DEST/name
        if not target.exists():
            temp=STAGE/(name+'.incoming')
            shutil.copyfile(STAGE/name,temp)
            temp.rename(target)
        require(sha(target)==info['hash'],'Output failed readback')
        sidecar=DEST/(name+'.import')
        if sidecar.exists(): info['import_settings']=sidecar.read_text().split('[params]')[-1].strip().splitlines()
    require(before==authored(),'Authored changes detected during conversion')
    report.update(result='PASS',negative_source_check='rejected',authored_unchanged=True)
    return report
if __name__=='__main__':
    RESULT.parent.mkdir(exist_ok=True,parents=True)
    try: output=run()
    except Exception as exc:
        RESULT.write_text(json.dumps(dict(result='FAIL',error=str(exc)),indent=2))
        raise
    RESULT.write_text(json.dumps(output,indent=2,sort_keys=True)+'\n')
    print('ADMISSION PASS',len(output['files']),'unchanged authored files',len(output['authored_before']))
