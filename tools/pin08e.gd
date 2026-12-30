extends SceneTree
const Assets=preload("res://town/assets.gd")
const Writer=preload("res://addons/construction/road_builder.gd")
func _initialize():
	var lib=Assets.new()
	var issue=lib.read()
	var upgrade="upgrade" in OS.get_cmdline_user_args()
	if not issue: issue=lib.audit(upgrade)
	if not issue and upgrade:
		var writer=Writer.new()
		writer.files[Assets.PATH]=JSON.stringify({"schema":1,"assets":lib.entries,"previous":lib.previous,"materials":lib.material_ids},"  ",true)+"\n"
		issue=writer.publish(lib.saved)
	print("IMPORT AUDIT ",issue if issue else "PASS")
	quit(int(not issue.is_empty()))
