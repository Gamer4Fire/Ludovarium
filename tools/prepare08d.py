"""Private source conversion only. Kit admission and revisions are separate operations."""
from pathlib import Path
import sys,zipfile,json,hashlib
import bpy
from mathutils import Vector
sys.path.insert(0,str(Path.cwd()/'tools'))
sys.dont_write_bytecode=True
from admit import ROOT,STAGE,DEST,validate_mesh,approve,require,sha
src=Path.home()/'Desktop/Synty'
stage=STAGE/'08d'
stage.mkdir(exist_ok=True,parents=True)
out=ROOT/'results/m08d'
records={}
for pack,models in [('Farm',{'silo':'Bld_Silo_Small','bale':'Prop_Hay_Bale_Round','apple':'Prop_Box_Apple','orchard':'Env_Tree_Apple_Grown','fence':'Prop_Fence_Fancy','tower':'Bld_WaterTower'}),('City',{'shop':'Bld_Shop','taxi':'Veh_Car_Taxi','palm':'Env_PalmTree','hydrant':'Prop_Hydrant','bench':'Prop_ParkBench','bin':'Prop_Trashbin'})]:
    archive=src/('POLYGON_'+pack+'_SourceFiles_v6.zip')
    with zipfile.ZipFile(archive) as z:
        for key,model in models.items():
            for suffix in (['A','B'] if key=='apple' else ['A']):
                member=next(x for x in z.namelist() if x.endswith('/SM_'+model+'_01.fbx'))
                texture='Textures/Polygon'+pack+'_Texture_01_'+suffix+'.png'
                paths=[stage/Path(f).name for f in (member,texture)]
                for p,f in zip(paths,(member,texture)): p.write_bytes(z.read(f))
                source={f:hashlib.sha256(z.read(f)).hexdigest() for f in (member,texture)}
                entry=dict(scope='local-review',rights='Owned Synty library, private use only',author='Synty Studios',source=archive.name,sources=source)
                approve(entry,dict(package=archive.name,sources={f:sha(p) for f,p in zip((member,texture),paths)}))
                bpy.ops.wm.read_factory_settings(use_empty=True)
                bpy.ops.import_scene.fbx(filepath=str(paths[0]),use_image_search=False)
                meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
                require(meshes,model)
                image=bpy.data.images.load(str(paths[1]))
                for o in meshes:
                    if not o.data.materials: o.data.materials.append(bpy.data.materials.new(name=key))
                    for mat in o.data.materials:
                        mat.use_nodes=True
                        t=mat.node_tree
                        tex=t.nodes.new('ShaderNodeTexImage')
                        tex.image=image
                        shader=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED')
                        t.links.new(tex.outputs[0],shader.inputs['Base Color'])
                        shader.inputs['Metallic'].default_value=0
                        shader.inputs['Roughness'].default_value=.7
                    if key=='apple' and suffix=='B':
                        for v in o.data.vertices: v.co.z*=1.04
                file=stage/(key+suffix+'.glb')
                bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLB',export_animations=False,export_cameras=False,export_lights=False)
                report=validate_mesh(file)
                dest=DEST/file.name
                require(not dest.exists() or sha(dest)==sha(file),'Changed output '+key)
                if not dest.exists(): dest.write_bytes(file.read_bytes())
                require(sha(dest)==report['hash'],'readback')
                records[file.name]=dict(entry,**report)
                print('STAGED',key,suffix,report['triangles'])
(out/'sources.json').write_text(json.dumps(records,indent=2)+'\n')
