import bpy as b, math, os
from pathlib import Path
root=Path(__file__).resolve().parents[1]
out=root/'game/art'
b.ops.wm.read_factory_settings(use_empty=True)
def mat(name,rgb):
    m=b.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    m.node_tree.nodes.get("Principled BSDF").inputs[0].default_value=(*rgb,1)
    return m
gold=mat('Brass',(.95,.48,.09))
dark=mat('Iron',(.04,.055,.085))
cloth=mat('Cinnabar',(.7,.08,.025))
skin=mat('Clay',(.65,.34,.17))
wood=mat('Cedar',(.4,.12,.045))
wood.use_nodes=True
img=b.data.images.new('Grain',64,64)
img.pixels=[v for y in range(64) for x in range(64) for v in
            ([.17,.07,.04,1] if y%16==0 else [.58+.09*math.sin(y*3+x*.2),.285,.12,1])]
img.filepath_raw=str(root/'fixtures/grain.png')
img.file_format='PNG'
img.save()
img.pack()
nodes=wood.node_tree.nodes
tex=nodes.new('ShaderNodeTexImage')
tex.image=img
wood.node_tree.links.new(tex.outputs[0],nodes.get('Principled BSDF').inputs[0])
def part(pos,size,m,n=0):
    if n: b.ops.mesh.primitive_cone_add(vertices=10,radius1=1,radius2=n,depth=2,location=pos)
    else: b.ops.mesh.primitive_cube_add(location=pos)
    o=b.context.object
    o.scale=size
    o.data.materials.append(m)
    return o
def export(name):
    b.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_yup=True,export_animation_mode='ACTIONS')
    b.ops.object.select_all(action='SELECT')
    b.ops.object.delete()
part((0,0,.4),(.64,.41,.39),wood)
for x in (-.48,.48):
    part((x,0,.4),(.055,.43,.41),dark)
part((0,0,.59),(.66,.43,.035),gold)
part((0,0,.53),(.09,.46,.12),gold)
export('coffer')
for x in (-.15,.15):
    part((x,0,.32),(.115,.126,.32),dark)
    part((x,-.055,.095),(.13,.2,.095),dark)
part((0,0,.87),(.44,.33,.43),cloth,.68)
part((0,0,1.05),(.36,.29,.055),dark,.95)
part((0,0,1.3),(.42,.36,.12),gold,.68)
part((0,0,1.56),(.216,.21,.21),skin,.99)
part((0,0,1.78),(.37,.37,.045),dark,.93)
part((0,0,1.93),(.26,.26,.15),cloth,.38)
for x in (-.085,.085): part((x,-.207,1.59),(.024,.019,.033),dark)
part((-.37,0,1.03),(.09,.12,.26),cloth)
arm=part((.36,0,1.29),(.092,.11,.29),cloth)
for frame,angle in [(1,-.55),(16,-1.22),(31,-.55)]:
    arm.rotation_euler.y=angle
    arm.keyframe_insert(data_path='rotation_euler',frame=frame)
export('keeper')
