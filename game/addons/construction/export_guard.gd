@tool
extends EditorExportPlugin
const Location=preload("res://town/location.gd")
var issue=""

func _get_name():
	return "LudovariumImportGuard"

func validate():
	var db=Location.Assets.new()
	var error=db.read()
	if not error: error=db.audit()
	if error: return error
	for file in DirAccess.get_files_at("res://locations"):
		if not file.ends_with(".json"): continue
		var doc=Location.Story.read("res://locations/"+file)
		if not Location.Story.shape(doc,["design","story"]): return "Invalid "+file
		var problem=Location.new().compile_document(doc.design,doc.story)
		if problem: return file+" / "+problem
	return ""

func _export_begin(_features,_debug,_path,_flags):
	issue=validate()
	if issue:
		push_error(issue)
		get_export_platform().add_message(EditorExportPlatform.EXPORT_MESSAGE_ERROR,"Asset audit",issue)
	else:
		add_file("res://validated.catalog",FileAccess.get_sha256(Location.Assets.PATH).to_utf8_buffer(),false)
		print("EXPORT GUARD PASS")

func _export_file(path,_type,_features):
	if issue and (path=="res://library.json" or path.begins_with("res://locations/")): skip()
