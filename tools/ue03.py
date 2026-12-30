import unreal as u
from pathlib import Path
project=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))
root=project.parents[1]
task=u.AssetImportTask()
task.filename=str(root/'deps/motion/ReviewWalk.fbx')
task.destination_path='/Game/Probe'
task.automated=True
task.replace_existing=True
task.save=False
options=u.FbxImportUI()
options.import_as_skeletal=True
options.import_mesh=True
options.import_materials=True
options.import_textures=True
options.import_animations=True
task.options=options
u.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
meshes=[o for o in task.get_objects() if isinstance(o,u.SkeletalMesh)]
assert len(meshes)==1,task.imported_object_paths
mesh=meshes[0]
out=root/'deps/motion/ue03-roundtrip.fbx'
export=u.AssetExportTask()
export.object=mesh
export.filename=str(out)
export.automated=True
export.replace_identical=True
export.prompt=False
export.options=u.FbxExportOption()
assert u.Exporter.run_asset_export_task(export),export.errors
assert out.exists()
import json
registry=u.AssetRegistryHelpers.get_asset_registry()
objects=[a.get_asset() for a in registry.get_assets_by_path("/Game/Probe",recursive=True)]
print("registry",[(o.get_name(),o.get_class().get_name()) for o in objects])
print("slots",mesh.get_editor_property("materials"))
clips=[o for o in objects if isinstance(o,u.AnimSequence)]
assert clips, [o.get_name() for o in objects]
clip=clips[0]
duration=clip.get_play_length()
assert abs(duration-.8)<.05,duration
slots=mesh.get_editor_property("materials")
materials=[slot.get_editor_property("material_interface") for slot in slots]
assert materials and all(materials)
textures=[]
for m in materials:
    if isinstance(m,u.Material):
        textures.extend(t.get_name() for t in u.MaterialEditingLibrary.get_used_textures(m))
assert textures, [m.get_name() for m in materials]
report=dict(engine=u.SystemLibrary.get_engine_version(),export_bytes=out.stat().st_size,
            clip=clip.get_name(),duration=duration,materials=[m.get_name() for m in materials],textures=textures)
(root/'results/m03/ue-motion.json').write_text(json.dumps(report,indent=2))
print("UE03 PASS",report)
