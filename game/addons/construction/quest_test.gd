@tool
extends "res://addons/construction/gear_test.gd"
const ID="nightbook"

func wording(editor,id,title,text,scope="kettle:"):
	editor.selected=scope+id
	editor.details()
	for pair in [["title",title],["body",text]]:
		var input=editor.controls[pair[0]]
		input.text=pair[1]
		input.text_changed.emit(pair[1])

func assemble_trip():
	studio.slug.text="ashvault"
	expect(studio.reopen() and studio.copy_layout(ID),"copy "+studio.status.text)
	if not ok:return
	var editor=studio.ui
	for n in studio.root.get_children():
		if n.get_script()==studio.Brush and n.stable_id=="harbor:gia":
			studio.move(n,Vector3(25,0,18))
	editor.controls.title.text_changed.emit("The Last Two Beds")
	wording(editor,"outside","Speak to Gia by the inn steps","Gia: Two children are missing after the fire. The night book lists everyone who slept here. Can you read the last entry for me? There's still ash in the upstairs room.")
	wording(editor,"pass","I'll check the night book.","Gia: I'll unbar the upstairs door. Open it with E. Look at the stall straight ahead. Get clear of the ash before you stop to read. Two emberleaves make a restorative.")
	var task=editor.find_node("kettle:pass")
	editor.set_option(task,"test",0)
	editor.set_option(task,"who","harbor:gia")
	expect(editor.author("search",1,680,610,{}),"stage")
	expect(editor.link("kettle:pass","kettle:search"),"redirect")
	wording(editor,"search","Read the night book upstairs","Go through the door at the top of the steps. Approach the stall straight ahead. Return to Gia outside with the last entry. Ash drains Vitality. Use emberleaf in your inventory (I).")
	expect(editor.author("entry",5,960,610,{"title":"Copy the last entry","who":"harbor:market","body":"Two beds cancelled. Nell and Kit left with the ferryman before the fire. Tell Gia outside."}),"entry")
	expect(editor.author("return",1,960,320,{"title":"Bring the names to Gia","body":"Nell and Kit took the ferry before the fire. Return down the stairs to Gia at the foot of the steps."}),"return")
	expect(editor.author("tell",4,640,320,{"title":"Nell and Kit left on the ferry.","body":"Gia: Both of them? Thank the river. I'll call off the search and send word downstream. Take these two coins.","who":"harbor:gia","test":6,"ref":"kettle:entry","threshold":1,"effect":1,"target":"harbor:gia","amount":2}),"reply")
	wording(editor,"inside","Two names accounted for","Gia called off the search. The children left before the fire. You received two coins.")
	for pair in [["search","entry"],["entry","return"],["return","tell"],["tell","inside"]]:
		expect(editor.link("kettle:"+pair[0],"kettle:"+pair[1]),"ports")
	editor.draw_graph()
	expect(editor.validate() and studio.validate(),"check "+editor.status.text+" "+studio.status.text)

func install(asset,x,name,text,event,access):
	var b=null
	for brush in studio.root.get_children():
		if brush.get_script()==studio.Brush and brush.asset==asset:b=brush
	if not b:b=studio.place(asset,Vector3(x,3,7))
	if not b:expect(false,"placement");return
	studio.refresh_links(b)
	studio.select_node(b)
	expect(event in b.visits and access in b.choices,"typed selectors")
	var u=studio.kit.get_undo_redo()
	u.create_action("Edit readable",UndoRedo.MERGE_DISABLE,studio.root)
	for pair in [["display_name",name],["read_text",text],["visit_event",event],["unlock_after",access]]:
		u.add_do_property(b,pair[0],pair[1])
		u.add_undo_property(b,pair[0],b.get(pair[0]))
	u.commit_action()
	var history=u.get_history_undo_redo(u.get_object_history_id(studio.root))
	expect(history.undo() and history.redo() and b.contents==text and b.event==event,"inspector history")
	print("READABLE ",b.stable_id," ",event," undo/redo ",ok)

func terminal():
	studio.slug.text="coolant"
	expect(studio.reopen() and studio.copy_layout("lifepod"),"terminal layout")
	if not ok:return
	var editor=studio.ui
	editor.controls.title.text_changed.emit("Signal in the Coolant")
	expect(editor.author("scan",1,670,340,{"title":"Inspect the signal","body":"Open the upper door with E. Read the emergency terminal on the left with X."}),"scan")
	expect(editor.author("entry",5,990,340,{"title":"Read the emergency terminal","body":"Signal recorded.","who":"harbor:market"}),"entry")
	for pair in [["pass","scan"],["scan","entry"],["entry","inside"]]:
		expect(editor.link("relay:"+pair[0],"relay:"+pair[1]),"ports")
	wording(editor,"inside","Beacon located","The missing crew made it to the lifeboats. Rescue has their coordinates.","relay:")
	editor.draw_graph()
	install("Terminal",41,"Emergency terminal","DISTRESS LOG   /   03:17 UTC\n\nCooling loop offline. All hands evacuated in pod 4.\n\nLast transmission routed to Rescue Control. Beacon acknowledged.","relay:entry","relay:pass")
	await preview_and_publish("lifepod",true)

func attempt(revise):
	var editor=studio.ui
	if revise:
		studio.slug.text=ID
		expect(studio.reopen(),"reopen")
		if not ok:return
		editor.set_option(editor.find_node("kettle:tell"),"effect",0)
		editor.set_option(editor.find_node("kettle:pass"),"effect",1)
		wording(editor,"pass","I'll check the night book.","Gia: Take two coins for the risk. Open the upstairs door with E. Look for the open ledger on your left. If I'm not by the steps, I'll be looking for you upstairs.")
		editor.controls.Coins.text_changed.emit("2")
		wording(editor,"search","Read the night book upstairs","Use E at the door. Read the open ledger on the left with X. Ash drains Vitality. Step back out to the landing and use emberleaf in your inventory (I).")
		wording(editor,"entry","Copy the last entry","Two beds cancelled. Nell and Kit left with the ferryman before the fire. Tell Gia.")
		wording(editor,"return","Bring the names to Gia","Nell and Kit took the ferry before the fire. Find Gia by the steps. If she has followed you up, check the stall and the beds on the upper floor.")
		wording(editor,"tell","Nell and Kit left on the ferry.","Gia: Both of them? Thank the river. I'll call off the search and send word downstream.")
		wording(editor,"inside","Two names accounted for","Gia called off the search and sent a runner to the ferry landing. Your advance of two coins is yours to keep.")
		install("Ledger",23,"Night book","LAST TWO BEDS   /   River room\n\nNell and Kit — cancelled before the fire. The ferryman collected both children at dusk.\n\nTwo empty beds. No charge.","kettle:entry","kettle:pass")
	else:assemble_trip()
	await preview_and_publish(ID,revise)

func preview_and_publish(slug,revise):
	var editor=studio.ui
	if not ok:return
	expect(studio.validate(),"validate "+studio.status.text)
	if not ok:return
	editor.show()
	await wait_frames(5)
	await photo(slug+("-edit" if revise else "-graph"))
	editor.hide()
	expect(studio.walk(),"play "+studio.status.text)
	if not ok:return
	for i in 400:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(editor.child_pid):break
	var file=folder+"/"+slug+"-draft-trip.json"
	if not FileAccess.file_exists(file):expect(false,"no preview");return
	var proof=JSON.parse_string(FileAccess.get_file_as_string(file))
	expect(proof.pid==editor.child_pid and not proof.errors,"preview")
	if ok:expect(studio.publish(),"publish "+studio.status.text)
	print("PUBLISH ",revise," ",ok," ",Time.get_ticks_msec())

func run(dock):
	studio=dock
	tree=dock.get_tree()
	folder=OS.get_environment("LUDO_RECEIPTS")
	await wait_frames(45)
	studio.canvas()
	for i in 160:
		await tree.process_frame
		if studio.ready_canvas():break
	studio.ui.show_editor()
	await wait_frames(4)
	studio.ui.hide()
	if not FileAccess.file_exists(studio.Location.path(ID)):
		await attempt(false)
		if ok:capture_document("first-publication")
	if ok:await attempt(true)
	if ok and not FileAccess.file_exists(studio.Location.path("lifepod")):await terminal()
	print("QUEST KIT ok=",ok)
	tree.quit(int(not ok))
