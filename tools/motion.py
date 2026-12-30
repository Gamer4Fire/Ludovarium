import bpy as b, os, tarfile, hashlib, json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
pkg=next(Path(os.environ['APPDATA'],'Unity','Asset Store-5.x').rglob('Human Basic Motions FREE.unitypackage'))
cache=root/'deps/motion'
cache.mkdir(exist_ok=True,parents=True)
import os
stage=Path(os.environ['LUDO_STAGE']) if os.getenv("LUDO_STAGE") else None
dest=stage if stage else root/'game/private'
dest.mkdir(parents=True,exist_ok=True)
dest.mkdir(exist_ok=True,parents=True)
names=['HumanM_Model.fbx','HumanM@Walk01_Forward.fbx','HumanM@Idle01.fbx','HumanAnimations_ColorPalette.png','HumanAnimations_Dummy-Orange.mat']
runner="--runner" in __import__("sys").argv
if runner:
    assert not stage
    names.append('HumanM@Run01_Forward.fbx')
    dest=root/'deps/runner'
    dest.mkdir(exist_ok=True)
sources={}
with tarfile.open(pkg) as t:
    for item in t:
        if not item.name.endswith('/pathname'): continue
        path=t.extractfile(item).read().decode().splitlines()[0]
        name=Path(path).name
        if name in names:
            data=t.extractfile(item.name.split('/')[0]+'/asset').read()
            assert name not in sources
            sources[name]=[path,hashlib.sha256(data).hexdigest()]
            (cache/name).write_bytes(data)
assert len(sources)==len(names),sources
b.ops.wm.read_factory_settings(use_empty=True)
for name in names[:3]:
    b.ops.import_scene.fbx(filepath=str(cache/name),use_anim=True)
if runner: b.ops.import_scene.fbx(filepath=str(cache/names[-1]),use_anim=True)
from mathutils import Matrix
mesh=next(o for o in b.data.objects if o.type=='MESH')
rig=b.data.objects['Rig.001']
idle=b.data.objects['Rig.002']
walk=rig.animation_data.action
walk.name='Walk'
idle.animation_data.action.name='Idle'
assert all(v.name in rig.data.bones for v in mesh.vertex_groups)
actions=[walk,idle.animation_data.action]
if runner:
    run=b.data.objects['Rig.003'].animation_data.action
    run.name='Run'
    run.use_fake_user=True
    actions.append(run)
for action in actions:
    curves=action.layers[0].strips[0].channelbags[0].fcurves
    for curve in list(curves):
        if not curve.data_path.startswith('pose.') or '["B-root"]' in curve.data_path:
            curves.remove(curve)
rig.rotation_euler=(0,0,0)
rig.pose.bones['B-root'].matrix_basis=Matrix.Identity(4)
world=mesh.matrix_world.copy()
mesh.parent=None
mesh.matrix_world=world
mesh.modifiers[0].object=rig
for o in list(b.data.objects):
    if o not in (mesh,rig): b.data.objects.remove(o,do_unlink=True)
# This package uses a fixed root correction and centimetre channels.
# Verify source-space landmarks for cross-engine comparison.
poses=[]
for frame in (1,6,11):
    b.context.scene.frame_set(frame)
    poses.append({p.name:[round(v,5) for v in rig.matrix_world@p.head] for p in rig.pose.bones if p.name in ('B-hips','B-head','B-hand.L','B-foot.R')})
mesh.data.transform(mesh.matrix_world)
mesh.parent=rig
mesh.matrix_parent_inverse=Matrix.Identity(4)
mesh.matrix_basis=Matrix.Scale(100,4)
mat=mesh.data.materials[0]
mat.use_nodes=True
shader=mat.node_tree.nodes.get("Principled BSDF")
tex=mat.node_tree.nodes.new('ShaderNodeTexImage')
tex.image=b.data.images.load(str(cache/names[3]))
mat.node_tree.links.new(tex.outputs[0],shader.inputs[0])
# The source is Unlit/Texture. Its serialized legacy glossiness is a lit approximation.
material=(cache/names[4]).read_text()
for token in ['_Glossiness: 0.136','_Metallic: 0','m_Offset: {x: 0, y: 0.8125}','2c8e7f499d401414b8215275b03a4c66']:
    assert token in material, token
for loop in mesh.data.uv_layers.active.data:
    loop.uv.y=(loop.uv.y+.8125)%1
shader.inputs['Roughness'].default_value=.864
shader.inputs['Metallic'].default_value=0
rig.animation_data.action=None
for name in (['Idle','Walk','Run'] if runner else ['Idle','Walk']):
    track=rig.animation_data.nla_tracks.new()
    track.name=name
    track.strips.new(name,0,b.data.actions[name])
    track.mute=True
b.context.scene.frame_set(1)
b.ops.export_scene.gltf(filepath=str(dest/('Runner.glb' if runner else 'Walker.glb')),export_format='GLB',export_animation_mode='NLA_TRACKS',export_yup=True)
import struct
data=(dest/('Runner.glb' if runner else 'Walker.glb')).read_bytes()
g=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
print('GLB',[a['name'] for a in g.get('animations',[])],len(g.get('skins',[])),g['materials'][0]['pbrMetallicRoughness'])
if runner:
    assert {a['name'] for a in g['animations']}=={'Run','Walk','Idle'}
    assert len(g['skins'])==1
    report=dict(package=pkg.name,sources=sources,sha256=hashlib.sha256(data).hexdigest(),clips={a['name']:len(a['channels']) for a in g['animations']})
    receipt=root/'results/m04/runner.json'
    target=root/'game/private/Runner.glb'
    if receipt.exists(): assert json.loads(receipt.read_text())['sha256']==report['sha256']
    if target.exists(): assert target.read_bytes()==data
    else: target.write_bytes(data)
    receipt.write_text(json.dumps(report,indent=2))
    raise SystemExit(0)
assert len(g['animations'])==2
((stage or (root/'results'))/'motion.json').write_text(json.dumps(dict(poses=poses,package=pkg.name,sources=sources,triangles=len(mesh.data.polygons),bones=len(rig.data.bones),sha256=hashlib.sha256(data).hexdigest()),indent=2))

if stage:
    # Separate review FBX for Unreal. Export the normalized walk on its original clock.
    for track in rig.animation_data.nla_tracks: track.mute=True
    rig.animation_data.action=walk
    b.context.scene.frame_start=1
    b.context.scene.frame_end=21
    b.ops.export_scene.fbx(filepath=str(cache/'ReviewWalk.fbx'),use_mesh_modifiers=False,
        mesh_smooth_type='FACE',add_leaf_bones=False,bake_anim=True,bake_anim_use_nla_strips=False,
        bake_anim_use_all_actions=False,bake_anim_simplify_factor=0.0,path_mode='COPY',embed_textures=True)
