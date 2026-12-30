import bpy as b, zipfile, json, hashlib
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parents[1]
cache=root/'deps/motion'
import os
stage=Path(os.environ['LUDO_STAGE']) if os.getenv("LUDO_STAGE") else None
dest=stage if stage else root/'game/private'
dest.mkdir(parents=True,exist_ok=True)
pack=Path.home()/'Desktop/Synty/POLYGON_Adventure_Pack_SourceFiles_v6.zip'
assets={'Barrel':'SM_Prop_Barrel_01','Cart':'SM_Prop_Cart_01','Crate':'SM_Prop_Crate_01','Tree':'SM_Env_Tree_01','Spring':'SM_Bld_Well_01'}
sources={}
with zipfile.ZipFile(pack) as z:
    for member in ['Textures/PolyAdventureTexture_01.png']+['FBX/'+a+'.fbx' for a in assets.values()]:
        data=z.read(member)
        (cache/Path(member).name).write_bytes(data)
        sources[member]=hashlib.sha256(data).hexdigest()
metrics={}
for name,src in assets.items():
    b.ops.wm.read_factory_settings(use_empty=True)
    b.ops.import_scene.fbx(filepath=str(cache/(src+'.fbx')),use_anim=False)
    objs=[o for o in b.data.objects if o.type=='MESH']
    assert len(objs)==1
    obj=objs[0]
    print('SOURCE',name,tuple(obj.dimensions),[m.name for m in obj.data.materials])
    world=obj.matrix_world.copy()
    obj.parent=None
    obj.data.transform(world)
    obj.matrix_world.identity()
    obj.location=(0,0,0)
    obj.rotation_euler=(0,0,0)
    obj.scale=(1,1,1)
    b.context.view_layer.update()
    assert len(obj.data.uv_layers) and len(obj.data.materials)<=1
    obj.data.materials.clear()
    mat=b.data.materials.new(name)
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    tex=nodes.new('ShaderNodeTexImage')
    tex.image=b.data.images.load(str(cache/'PolyAdventureTexture_01.png'))
    mat.node_tree.links.new(tex.outputs[0],nodes.get('Principled BSDF').inputs[0])
    nodes.get('Principled BSDF').inputs['Roughness'].default_value=.82
    obj.data.materials.append(mat)
    obj.data.calc_loop_triangles()
    metrics[name]=dict(triangles=len(obj.data.loop_triangles),size=list(obj.dimensions),base=min(v.co.z for v in obj.data.vertices))
    b.ops.export_scene.gltf(filepath=str(dest/(name+'.glb')),export_format='GLB',export_yup=True)
((stage or (root/'results'))/'props.json').write_text(json.dumps(dict(pack=pack.name,sources=sources,metrics=metrics),indent=2))
if (cache/'ue-roundtrip.fbx').exists():
    b.ops.wm.read_factory_settings(use_empty=True)
    b.ops.import_scene.fbx(filepath=str(cache/'ue-roundtrip.fbx'))
    for o in b.data.objects:
        if o.type=='MESH':
            o.data.calc_loop_triangles()
            print('ROUNDTRIP',len(o.data.loop_triangles),tuple(o.dimensions),len(o.vertex_groups))

