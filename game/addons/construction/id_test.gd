@tool
extends RefCounted
var failed=false
func expect(ok,label):
	if not ok: failed=true
	print("PASS " if ok else "FAIL ",label)

func run(ui):
	var tree=ui.get_tree()
	for i in 55: await tree.process_frame
	ui.canvas()
	for i in 160:
		await tree.process_frame
		if ui.ready_canvas(): break
	ui.ui.show_editor()
	for i in 4: await tree.process_frame
	ui.ui.hide()
	var phase=OS.get_cmdline_user_args()[-1]
	for id in ["hawthorn","nadir"]:
		var target=ui.Location.path(id)
		var old="harbor:"+id+"_2"
		if phase in ["delete","before"]:
			expect(DirAccess.copy_absolute(ProjectSettings.globalize_path("res://locations/"+id+".json"),target)==OK,"disposable copy")
		ui.slug.text=id
		expect(ui.reopen(),"read "+id)
		if failed:
			print(ui.status.text)
			break
		if phase in ["delete","before"]:
			if phase=="delete":
				expect(ui.publish() and DirAccess.copy_absolute(target,target+".restored")==OK,"snapshot migrated document")
			var node=ui.root.get_children().filter(func(n):return n.get_script()==ui.Brush and n.stable_id==old)[0]
			var undo=ui.kit.get_undo_redo()
			undo.create_action("Delete door",UndoRedo.MERGE_DISABLE,ui.root)
			undo.add_do_method(ui,"remove",node)
			undo.add_undo_method(ui,"insert",node)
			undo.add_undo_reference(node)
			undo.commit_action()
			expect(ui.publish(),"publish gate deletion "+ui.status.text)
			if phase=="delete":
				var h=undo.get_history_undo_redo(undo.get_object_history_id(ui.root))
				h.undo()
				expect(node.stable_id==old and ui.publish(),"restore original")
				h.redo()
				expect(ui.publish(),"retire again")
				continue
			expect(ui.reopen(),"reopen")
		if phase=="replace":
			var broken=ui.ui.draft.duplicate(true)
			broken.nodes[2].ref=old
			var err=ui.Location.new().compile_document(ui.document(),broken)
			expect(err.contains("Retired placement"),err)
			expect(not ui.place("Cargo",Vector3(44,0,18),old),"explicit reuse refused")
		var n=ui.place("Cargo",Vector3(44,0,18))
		print("ALLOCATION ",old," -> ",n.stable_id)
		expect((n.stable_id==old)==(phase=="before") and ui.publish(),"published replacement "+ui.status.text)
	print("IDENTITY ok=",not failed)
	tree.quit(int(failed))
