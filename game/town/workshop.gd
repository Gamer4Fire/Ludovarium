extends Control
const Mods=preload("res://town/local_mod.gd")
const Map=preload("res://town/workshop_map.gd")
var service=Mods.new()
var pack
var allocator
var undo=[]
var redo=[]
var selected=""
var brush=""
var moving=false
var dirty=false
var map
var status
var inspector
var title_input
var games
var search
var cards={}
var ui={}
var options={}
var preview_pid=-1
var package_path=""
var current_name
var proof
var args=OS.get_cmdline_user_args()
const CREAM="f3e8cf"
const GOLD="f2bc66"
const MINT="87e4cf"

func style(color,radius=8):
	var box=StyleBoxFlat.new()
	box.bg_color=Color(color)
	box.set_corner_radius_all(radius)
	return box

func put(parent,node,x,y,w,h):
	parent.add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	return node

func surface(parent,x,y,w,h,color):
	var panel=put(parent,Panel.new(),x,y,w,h)
	panel.add_theme_stylebox_override("panel",style(color))
	return panel

func label(parent,value,x,y,w,fs=15,color=CREAM):
	var l=put(parent,Label.new(),x,y,w,24)
	l.add_theme_font_size_override("font_size",fs)
	l.modulate=Color(color)
	l.text=value
	l.clip_text=true
	return l

func note(parent,value,x,y,w,h):
	var l=label(parent,value,x,y,w,14,"c6d6da")
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size.y=h
	l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	return l

func button(parent,title,x,y,w,action,accent=false):
	var b=put(parent,Button.new(),x,y,w,38)
	b.text=title
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_stylebox_override("normal",style("216959" if accent else "2c4551"))
	b.add_theme_stylebox_override("hover",style("398175"))
	b.pressed.connect(action)
	ui[title]=b
	return b

func choose(parent,key,x,y,w,entries):
	var box=put(parent,OptionButton.new(),x,y,w,36)
	box.fit_to_longest_item=false
	box.clip_text=true
	for entry in entries:box.add_item(entry)
	options[key]=box
	return box

func clear(parent):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func base():
	clear(self)
	ui={}
	options={}
	surface(self,0,0,1280,720,"101e28")
	label(self,"LUDOVARIUM    /    Construction Kit",22,15,400,19,MINT)
	status=note(self,"",24,668,1220,48)

func say(text,bad=false):
	status.text=text
	status.modulate=Color("ffab94" if bad else MINT)
	print("KIT ",text)

func _ready():
	get_tree().auto_accept_quit=false
	Engine.max_fps=60
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if not service.directory():get_tree().quit(1);return
	home()
	if "kit-smoke" in args:
		proof=load("res://town/workshop_proof.gd").new()
		proof.installed.call_deferred(self)
	if "kit-replay" in args and service.folder!="user://Workshop":
		proof=load("res://town/workshop_proof.gd").new()
		proof.run.call_deferred(self)

func home():
	base()
	pack=null
	label(self,"Make a place your own",72,100,800,36)
	label(self,"Choose a game, then add people and stories. The original stays untouched.",74,160,950,18)
	var left=surface(self,72,222,535,392,"1b303b")
	label(left,"01    START A MOD",30,25,440,15,GOLD)
	label(left,"Base game",30,74,400)
	games=choose(left,"Game",30,104,465,service.catalog.games.values().map(func(g):return g.name))
	label(left,"Mod name",30,164,440)
	title_input=put(left,LineEdit.new(),30,194,465,40)
	title_input.text="My first mod"
	title_input.max_length=48
	button(left,"New Mod",30,267,466,create_mod,true)
	note(left,"Start beside the player. Click a picture, then an open square.",30,326,465,55)
	var right=surface(self,640,222,568,392,"1b303b")
	label(right,"02    PLAY OR EDIT",30,25,440,15,GOLD)
	var active=service.active()
	current_name=label(right,"Enabled   /   "+(active.pack.get("title","Original game") if active else "Check installation"),30,65,510,18)
	button(right,"Launch game",30,110,244,func():launch(false),true)
	button(right,"Disable mod",289,110,244,disable_mod)
	button(right,"Open package…",30,173,503,browse)
	note(right,"Open a .ludomod file to edit it or enable it. Only one mod runs at a time. Each mod has separate saves.",30,235,490,75)
	button(right,"Show packages",30,321,173,func():OS.shell_open(ProjectSettings.globalize_path(service.folder)))
	var installed=OS.get_executable_path().get_base_dir()
	var examples=["NightShelf.ludomod","ReliefCrew.ludomod"]
	for i in examples.size():
		var path=installed+"/"+examples[i]
		if FileAccess.file_exists(path):
			button(right,["Try the inn","Try sci-fi"][i],213+165*i,321,154,open_package.bind(path))
	if not active:say(service.error,true)

func disable_mod():
	if not service.enable(""):say(service.error,true);return
	current_name.text="Enabled   /   Original game"
	say("Original game restored. Packages and saves are still available.")

func browse():
	var dialog=FileDialog.new()
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.filters=PackedStringArray(["*.ludomod ; Ludovarium mods"])
	add_child(dialog)
	dialog.current_dir=ProjectSettings.globalize_path(service.folder)
	dialog.file_selected.connect(open_package)
	dialog.popup_centered(Vector2i(820,520))

func open_package(path):
	var data=service.load_file(path)
	if not service.check(data):say(service.error,true);return
	package_path=path
	edit(data)

func create_mod():
	var data=service.start(service.catalog.games.keys()[games.selected],title_input.text)
	if not data or not service.check(data):say(service.error,true);return
	package_path=""
	edit(data)

func edit(data):
	base()
	pack=data
	allocator=service.compiled.allocation
	selected=""
	brush=""
	moving=false
	undo=[]
	redo=[]
	dirty=false
	label(self,pack.title,367,16,350,17,GOLD)
	button(self,"Home",725,8,85,leave)
	button(self,"Playtest",820,8,112,func():launch(true),true)
	button(self,"Package",942,8,112,package)
	button(self,"Install & enable",1064,8,196,install,true)
	var left=surface(self,16,64,220,586,"1a303d")
	label(left,"PLACE",14,14,200,15,GOLD)
	search=put(left,LineEdit.new(),12,48,196,36)
	search.placeholder_text="Find an asset"
	cards={}
	for i in Mods.TYPES.size():
		var asset=Mods.TYPES[i]
		var title=["Resident","Book","Terminal"][i]
		var b=button(left,title,12,102+i*108,196,select_asset.bind(asset))
		b.size.y=98
		b.alignment=HORIZONTAL_ALIGNMENT_RIGHT
		b.text=title+"    "
		var icon=put(b,Map.new(),4,4,88,89)
		icon.setup(service.original,asset)
		cards[title]=b
	search.text_changed.connect(filter)
	note(left,"Click a card, then the map. Click a placed name or its square to edit. Right-drag to pan. Scroll to zoom.",14,449,190,111)
	map=put(self,Map.new(),247,64,696,534)
	map.setup(service.original)
	map.picked.connect(pick)
	var pos=label(self,"1 square = 1 m",253,612,250,14)
	map.hovered.connect(func(p):pos.text="Ground   •   %.0f m east   %.0f m south"%[p.x,p.z])
	button(self,"Undo",576,609,106,history.bind(false))
	button(self,"Redo",691,609,106,history.bind(true))
	button(self,"Validate",807,609,136,validate_mod)
	inspector=surface(self,955,64,308,586,"1a303d")
	refresh()
	say("Click Resident or Book, then an empty square near Start. Playtest opens a separate window.")

func filter(term):
	var i=0
	for title in cards:
		var b=cards[title]
		b.visible=term.is_empty() or term.to_lower() in (title+" "+{"Resident":"npc person","Book":"ledger lore","Terminal":"computer"}[title]).to_lower()
		if b.visible:
			b.position.y=102+108*i
			i+=1

func select_asset(asset):
	if not ready_for_action():return
	brush=asset
	moving=false
	say("Click a clear square near Start to place "+("a resident" if asset==Mods.ACTOR else "a "+asset.to_lower())+".")

func find_row(data,id) -> Variant:
	for r in data.rows:
		if r.id==id:return r
	return null

func pick(point):
	if not ready_for_action():return
	var at=[roundi(point.x*100),0,roundi(point.z*100)]
	if not moving:
		for row in pack.rows:
			if row.at==at:
				selected=row.id
				brush=""
				refresh()
				return
	var next=pack.duplicate(true)
	if moving:
		find_row(next,selected).at=at
		if commit(next,selected):moving=false
	elif brush:
		var presets=service.profiles(pack)
		var profile=presets.keys().filter(func(k):return presets[k].asset==brush)[0]
		var id=allocator.mint(brush)
		if not id:say("No placement IDs remain.",true);return
		next.rows.append({"id":id,"profile":profile,"changes":{},"at":at,"event":"","link":""})
		if commit(next,id):brush=""
	else:say("Select an asset on the left first.")

func prepare(data):
	var present=service.source.design.rows.duplicate()
	var profiles=service.profiles(data)
	for row in data.rows:present.append({"id":row.id,"asset":profiles[row.profile].asset})
	data.allocation=allocator.snapshot(present)
	return service.check(data)

func commit(data,id):
	if not prepare(data):say(service.error+" Try another square or undo.",true);return false
	undo.append([pack,selected])
	if undo.size()>64:undo.pop_front()
	redo.clear()
	apply(data,id)
	return true

func apply(data,id):
	pack=data
	selected=id
	dirty=true
	package_path=""
	refresh()
	say("Draft updated. Playtest to try it, or Package to save this version.")

func history(forward):
	if not ready_for_action():return
	var source=redo if forward else undo
	if not source:return
	var pair=source.back()
	if not prepare(pair[0]):say(service.error,true);return
	source.pop_back()
	(undo if forward else redo).append([pack,selected])
	moving=false
	brush=""
	apply(pair[0],pair[1])

func refresh():
	map.paint(pack,service.profiles(pack),selected)
	ui.Undo.disabled=not undo
	ui.Redo.disabled=not redo
	clear(inspector)
	if not selected:
		label(inspector,"YOUR ADDITIONS",16,15,273,15,GOLD)
		note(inspector,"Every object starts ready to use. Choose a profile after placement to change its defaults.\n\nPlaytest opens a temporary game. Press F6 to come back.\n\nPackage saves a local copy. Install & enable makes this mod active.",16,58,274,275)
		return
	inspect_row()

var name_edit
var details
var preset_edit
var pending=false
var quest_menus={}

func changed():
	pending=true
	say("Apply changes to keep your edits, or cancel to restore the last values.")

func ready_for_action():
	if pending:say("Apply or cancel the edits on the right first.",true)
	return not pending

func inspect_row():
	var r=find_row(pack,selected)
	var presets=service.profiles(pack)
	var p=Mods.resolve(r,presets)
	var person=p.asset==Mods.ACTOR
	var types=presets.keys().filter(func(k):return presets[k].asset==p.asset)
	var panel=inspector
	label(panel,"PROFILE   /   "+("Resident" if person else p.asset),14,10,278,14,GOLD)
	var profile=choose(panel,"Profile",14,39,280,types)
	profile.select(types.find(r.profile))
	profile.item_selected.connect(func(i):
		if not ready_for_action():profile.select(types.find(r.profile));return
		var next=pack.duplicate(true)
		find_row(next,selected).profile=types[i]
		if not commit(next,selected):profile.select(types.find(r.profile)))
	var seed=presets[r.profile]
	var desc=service.original.templates[seed.routine].mind.role.capitalize()+" routine • hunger "+str(seed.hunger) if person else seed.text.left(20)+"…"
	var hint=note(panel,"Default: "+seed.label.left(18)+" / "+desc+"\nSwitching keeps your overrides.",14,81,280,62)
	hint.tooltip_text=seed.label+"\n"+(desc if person else seed.text)
	label(panel,"Display name"+("  • custom" if "label" in r.changes else ""),14,144,279,14)
	name_edit=put(panel,LineEdit.new(),14,170,280,34)
	name_edit.max_length=72
	name_edit.text=p.label
	name_edit.text_changed.connect(func(_s):changed())
	label(panel,("Starting hunger   /   0–100" if person else "Page text")+("  • custom" if ("hunger" if person else "text") in r.changes else ""),14,209,280,14)
	if person:
		details=put(panel,SpinBox.new(),14,236,280,38)
		details.max_value=100
		details.value=p.hunger
		details.value_changed.connect(func(_v):changed())
		note(panel,"Uses the game's animated worker. Hunger influences the search for food.",14,282,280,55)
	else:
		details=put(panel,TextEdit.new(),14,236,280,98)
		details.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
		details.text=p.text
		details.text_changed.connect(changed)
	button(panel,"Apply",14,343,133,customize,true)
	button(panel,"Cancel",155,343,139,func():pending=false;refresh())
	button(panel,"Move",14,390,133,func():
		if ready_for_action():moving=true;say("Click the new square. The same object will move."))
	button(panel,"Remove",155,390,139,func():
		if not ready_for_action():return
		var next=pack.duplicate(true)
		next.rows.erase(find_row(next,selected))
		commit(next,""))
	button(panel,"Advanced…",14,437,280,advanced)
	button(panel,"Restore profile defaults",14,484,280,func():
		if not ready_for_action():return
		var next=pack.duplicate(true)
		find_row(next,selected).changes={}
		commit(next,selected))
	label(panel,"Only this object changes. Undo is available.",14,538,282,12,MINT)

func customize():
	var next=pack.duplicate(true)
	var row=find_row(next,selected)
	var seed=service.profiles(pack)[row.profile]
	var fields={"label":name_edit.text}
	if seed.asset==Mods.ACTOR:fields.hunger=int(details.value)
	else:fields.text=details.text
	for k in fields:
		if fields[k]!=seed[k]:row.changes[k]=fields[k]
		else:row.changes.erase(k)
	if commit(next,selected):pending=false

func advanced():
	if not ready_for_action():return
	var dialog=ConfirmationDialog.new()
	dialog.title="Advanced   /   This placement only"
	dialog.ok_button_text="Apply to this object"
	dialog.min_size=Vector2i(550,440)
	add_child(dialog)
	var box=VBoxContainer.new()
	dialog.add_child(box)
	var next=pack.duplicate(true)
	var row=find_row(next,selected)
	var presets=service.profiles(pack)
	var person=presets[row.profile].asset==Mods.ACTOR
	var id=Label.new()
	id.text="Permanent identity    "+row.id+"\nPosition    %d m east, %d m south"%[row.at[0]/100,row.at[2]/100]
	box.add_child(id)
	if person:
		var keys=[""]+Array(service.original.routines())
		var menu=OptionButton.new()
		box.add_child(menu)
		menu.add_item("Follow profile routine")
		for key in keys.slice(1):
			var mind=service.original.templates[key].mind
			menu.add_item(mind.role.capitalize()+"   /   "+service.original.resolved.config.names.get(key,key))
		menu.select(keys.find(row.changes.get("routine","")))
		menu.item_selected.connect(func(i):
			if i:row.changes.routine=keys[i]
			else:row.changes.erase("routine"))
	else:
		for field in ["event","link"]:
			var menu=OptionButton.new()
			quest_menus[field]=menu
			box.add_child(menu)
			menu.add_item("Lore only • no quest credit" if field=="event" else "Always unlocked")
			var keys=[""]
			for node in service.source.story.nodes:
				if node.kind==5 or (field=="link" and node.kind==4):
					keys.append(node.id)
					var caption="Unlock after: "+node.title
					if field=="event":
						var bound=service.original.sim.readings.get(node.id)
						caption=("Transfer from "+bound.label+" • " if bound else "On read: ")+node.title
					menu.add_item(caption)
			menu.select(keys.find(row[field]))
			menu.item_selected.connect(func(i):row[field]=keys[i])
	var info=Label.new()
	info.text=("" if person else "Transfer makes the previous book lore only.\n")+"Optional: save these values as a reusable profile.\nA new name creates a copy. Other instances stay unchanged.\nQuest links always belong to the object."
	box.add_child(info)
	preset_edit=LineEdit.new()
	preset_edit.max_length=36
	preset_edit.placeholder_text="New profile name (optional)"
	box.add_child(preset_edit)
	dialog.confirmed.connect(func():
		var title=preset_edit.text.strip_edges()
		if title:
			if title in presets:say("That preset exists. Give the copy a new name.",true);return
			next.profiles[title]=Mods.resolve(row,presets)
			row.profile=title
			row.changes={}
		commit(next,selected))
	dialog.popup_centered()

func validate_mod():
	if not ready_for_action():return false
	if not service.check(pack):say(service.error,true);return false
	var warnings=service.compiled.warnings.filter(func(w):return w not in service.original.warnings)
	say("Ready to play • "+str(pack.rows.size())+" additions. "+("No new warnings." if not warnings else warnings[0]))
	return true

func package():
	if not validate_mod():return false
	package_path=service.package(pack)
	if not package_path:say(service.error,true);return false
	dirty=false
	say("Saved   /   "+ProjectSettings.globalize_path(package_path))
	return true

func install():
	if not package():return
	var active=service.active()
	if not active:say(service.error,true);return
	var dialog=ConfirmationDialog.new()
	dialog.title="Enable "+pack.title+"?"
	dialog.dialog_text="Replaces "+active.pack.get("title","the original game")+" as the active selection.\nOriginal files and other saves stay separate."
	dialog.ok_button_text="Enable"
	add_child(dialog)
	dialog.confirmed.connect(func():
		if not service.enable(package_path):say(service.error,true);return
		home()
		say("Enabled. Launch game to try it. Disable mod returns to the original."))
	dialog.popup_centered()

func leave():
	if not ready_for_action():return
	if not dirty:home();return
	var dialog=ConfirmationDialog.new()
	dialog.dialog_text="Leave without packaging this draft?"
	dialog.ok_button_text="Discard draft"
	dialog.confirmed.connect(home)
	add_child(dialog)
	dialog.popup_centered()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if pack and (dirty or pending):leave()
		else:get_tree().quit()

func launch(draft):
	if draft:
		if not validate_mod():return
		if not service.publish(service.folder+"/preview",pack):say(service.error,true);return
	var params=[]
	if OS.has_feature("editor"):params=["--path",ProjectSettings.globalize_path("res://"),"res://town.tscn"]
	if DisplayServer.get_name()=="headless":params.append_array(["--headless","--fixed-fps","60"])
	for arg in args:
		if arg.begins_with("kit-proof=") and service.folder!="user://Workshop":
			params.append_array(["--log-file",ProjectSettings.globalize_path(service.folder+"/run.log"),"--quit-after","145"])
	params.append_array(["--","mod-draft" if draft else "mod-play"])
	for arg in args:
		if arg.begins_with("kit-proof="):params.append_array([arg,"kit-interaction-test"])
	preview_pid=OS.create_process(OS.get_executable_path(),params)
	say("Draft running • F6 returns here. Saving is disabled." if draft else "Game launched.")
	if preview_pid<0:say("The game could not start.",true)
