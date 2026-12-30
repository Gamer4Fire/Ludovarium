import unreal as u
from pathlib import Path
project=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))
root=project.parents[1]
task=u.AssetImportTask()
task.filename=str(root/'deps/motion/HumanM_Model.fbx')
task.destination_path='/Game/Probe'
task.automated=True
task.replace_existing=True
task.save=False
options=u.FbxImportUI()
options.import_as_skeletal=True
options.import_mesh=True
options.import_materials=False
options.import_textures=False
options.import_animations=False
task.options=options
u.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
meshes=[o for o in task.get_objects() if isinstance(o,u.SkeletalMesh)]
assert len(meshes)==1,task.imported_object_paths
mesh=meshes[0]
out=root/'deps/motion/ue-roundtrip.fbx'
export=u.AssetExportTask()
export.object=mesh
export.filename=str(out)
export.automated=True
export.replace_identical=True
export.prompt=False
export.options=u.FbxExportOption()
assert u.Exporter.run_asset_export_task(export),export.errors
assert out.exists()
(root/'results/unreal-motion.txt').write_text(f"UE {u.SystemLibrary.get_engine_version()} skeletal FBX export {mesh.get_name()} {out.stat().st_size} bytes")
