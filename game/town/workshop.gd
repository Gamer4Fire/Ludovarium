extends Control
const Mods=preload("res://town/local_mod.gd")
const Map=preload("res://town/workshop_map.gd")
var service=Mods.new()
var pack
var allocator
var undo=[]
var redo=[]
var selected=""
var corner=null
var brush=""
var moving=false
var duplicate_id=""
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
	if "house-replay" in args and service.folder!="user://Workshop":
		proof=load("res://town/house_proof.gd").new()
		proof.run.call_deferred(self)
	if "kit-replay" in args and service.folder!="user://Workshop":
		proof=load("res://town/workshop_proof.gd").new()
		proof.run.call_deferred(self)

func home():
	base()
	pack=null
	label(self,"Make a place your own",72,100,800,36)
	label(self,"Choose a game, then add people and stories. The original stays untouched.",74,160,950,18)
	var left=surface(self,72,222,535,392,"1b303b")
	label(left,"01    SELECT GAME",30,25,440,15,GOLD)
	label(left,"Playing and editing",30,74,400)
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
	if active:
		games.select(service.catalog.games.keys().find(active.base))
		games.item_selected.connect(switch_game)
	current_name=label(right,active.pack.get("title","Unmodified") if active else "Check installation",30,65,510,18)
	current_name.tooltip_text=current_name.text
	button(right,"Launch game",30,110,244,func():launch(false),true)
	button(right,"Disable mod",289,110,244,disable_mod)
	button(right,"Open package…",30,173,244,browse)
	button(right,"Manage mods",289,173,244,manager,true)
	note(right,"Choose a game on the left. Each game remembers its enabled mods. Manage mods to combine packages or return to the original.",30,235,490,75)
	button(right,"Show packages",30,321,173,func():OS.shell_open(ProjectSettings.globalize_path(service.folder)))
	var installed=OS.get_executable_path().get_base_dir()
	if FileAccess.file_exists(installed+"/Cottage.ludomod"):
		button(self,"Try a cottage",982,98,223,open_package.bind(installed+"/Cottage.ludomod"))
	var examples=["NightShelf.ludomod","ReliefCrew.ludomod"]
	if FileAccess.file_exists(installed+"/MarketDay.ludomod"):
		button(self,"Try Market Day",982,154,223,open_package.bind(installed+"/MarketDay.ludomod"))
	for i in examples.size():
		var path=installed+"/"+examples[i]
		if FileAccess.file_exists(path):
			button(right,["Try the inn","Try sci-fi"][i],213+165*i,321,154,open_package.bind(path))
	if not active:say(service.error,true)

func disable_mod():
	if not service.enable(""):say(service.error,true);return
	current_name.text="Unmodified"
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
	allocator=service.allocators[pack.uid]
	selected=""
	brush=""
	corner=null
	moving=false
	undo=[]
	redo=[]
	dirty=false
	label(self,pack.title,363,16,188,17,GOLD)
	if pack.schema==2:button(self,"Requirements",562,8,150,requirements)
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
	note(left,"Pick a card, then a square. Right drag to pan.",14,477,190,54)
	if pack.schema==2:cards.House=button(left,"House",12,430,196,house_tool)
	if pack.schema==2:button(left,"Edit existing",12,532,196,base_inspector)
	map=put(self,Map.new(),247,64,696,534)
	map.setup(service.original)
	if pack.has("house"):
		var home_plan=service.compiled.buildings[pack.uid]
		map.center=home_plan.bounds.get_center()
		map.center.y=0
		map.refresh()
		selected="House"
	map.picked.connect(pick)
	var say_size=label(self,"",255,574,300,14,GOLD)
	say_size.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map.hovered.connect(func(point):
		if brush=="House" and corner!=null:
			var span=(point-corner).abs()
			map.outline(corner,point)
			say_size.text="%d x %d m   /   5-12 m sides"%[span.x,span.z]
		else:
			map.outline(null,null)
			say_size.text="")
	var pos=label(self,"1 square = 1 m",253,612,250,14)
	map.hovered.connect(func(p):pos.text="Ground   •   %.0f m east   %.0f m south"%[p.x,p.z])
	button(self,"Undo",576,609,106,history.bind(false))
	button(self,"Redo",691,609,106,history.bind(true))
	button(self,"Validate",807,609,136,validate_mod)
	inspector=surface(self,955,64,308,586,"1a303d")
	refresh()
	if selected=="House":say("House selected. Roof hidden for editing. Choose Show roof for the exterior.")
	else:say("Click Resident or Book, then an empty square near Start. Playtest opens a separate window.")

func filter(term):
	var i=0
	for title in cards:
		var b=cards[title]
		b.visible=term.is_empty() or term.to_lower() in (title+" "+{"Resident":"npc person","Book":"ledger lore","Terminal":"computer","House":"home building construction"}[title]).to_lower()
		if b.visible:
			b.position.y=102+108*i
			i+=1

func select_asset(asset):
	duplicate_id=""
	if not ready_for_action():return
	corner=null
	brush=asset
	moving=false
	say("Click a clear square near Start to place "+("a resident" if asset==Mods.ACTOR else "a "+asset.to_lower())+".")

func find_row(data,id) -> Variant:
	for r in data.rows:
		if r.id==id:return r
	return null

func pick(point):
	if not ready_for_action():return
	if brush=="House":
		if corner==null:
			corner=point
			say("Click the opposite corner. Both sides must be 5-12 m. Entrance faces south.")
			return
		var draft=pack.duplicate(true)
		draft.house=Construction.rectangle(corner,point)
		if commit(draft,"House"):
			brush=""
			corner=null
			map.outline(null,null)
		return
	var at=[roundi(point.x*100),0,roundi(point.z*100)]
	if not moving:
		for row in pack.rows:
			if row.at==at:
				selected=row.id
				brush=""
				refresh()
				return
	if not brush and not moving and not duplicate_id and pack.has("house"):
		if service.check(pack) and service.compiled.buildings[pack.uid].bounds.has_point(point):
			house_tool()
			return
	var next=pack.duplicate(true)
	if duplicate_id:
		var row=find_row(pack,duplicate_id).duplicate(true)
		row.id=allocator.mint(service.profiles(pack)[row.profile].asset)
		row.event=""
		row.at=at
		next.rows.append(row)
		if commit(next,row.id):duplicate_id=""
		return
	if moving and selected in service.base_options():
		if patch_field("at",at):moving=false
		return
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
	duplicate_id=""
	if not service.compiled:service.check(pack)
	map.paint(pack,service.profiles(pack),selected,service.compiled)
	ui.Undo.disabled=not undo
	ui.Redo.disabled=not redo
	clear(inspector)
	if not selected:
		label(inspector,"YOUR ADDITIONS",16,15,273,15,GOLD)
		note(inspector,"Every object starts ready to use. Choose a profile after placement to change its defaults.\n\nPlaytest opens a temporary game. Press F6 to come back.\n\nPackage saves a local copy. Install & enable makes this mod active.",16,58,274,275)
		return
	if selected=="House":inspect_house()
	elif selected in service.base_options():base_inspector()
	else:inspect_row()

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
	button(panel,"Advanced…",14,437,133,advanced)
	button(panel,"Duplicate",155,437,139,func():
		if not ready_for_action():return
		duplicate_id=selected
		moving=false
		say("Click a clear square. The copy gets a new identity and no quest credit."))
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
	dialog.dialog_text="Add or update this mod in "+service.catalog.games[pack.base].name+".\nConflicting changes will be rejected. Saves remain separate."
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
		if not service.preview(pack):say(service.error,true);return
		if not service.publish(service.folder+"/preview",pack):say(service.error,true);return
	var params=[]
	if OS.has_feature("editor"):params=["--path",ProjectSettings.globalize_path("res://"),"res://town.tscn"]
	if DisplayServer.get_name()=="headless":params.append_array(["--headless","--fixed-fps","60"])
	for arg in args:
		if arg.begins_with("kit-proof=") and service.folder!="user://Workshop":
			params.append_array(["--log-file",ProjectSettings.globalize_path(service.folder+"/run.log"),"--quit-after","1500" if "house-replay" in args else "145"])
	params.append_array(["--","mod-draft" if draft else "mod-play"])
	for arg in args:
		if arg.begins_with("kit-proof="):params.append_array([arg,"house-walk" if "house-replay" in args else "kit-interaction-test"])
	preview_pid=OS.create_process(OS.get_executable_path(),params)
	say("Draft running • F6 returns here. Saving is disabled." if draft else "Game launched.")
	if preview_pid<0:say("The game could not start.",true)

var checks={}
var require_boxes={}

func switch_game(i):
	var last=service.active()
	if not last:return
	var id=service.catalog.games.keys()[i]
	if not service.activate(id,last.games.get(id,service.empty_game()).enabled):
		games.select(service.catalog.games.keys().find(last.base))
		say(service.error,true)
		return
	home()

func manager():
	var a=service.active()
	if not a:say(service.error,true);return
	base()
	checks={}
	var g=a.games.get(a.base,service.empty_game())
	label(self,"Mod Manager   /   "+service.catalog.games[a.base].name,34,73,960,27)
	button(self,"Back",1110,62,126,home)
	label(self,"Tick the packages to use together, then apply. Untick all for the unmodified game.",36,127,1150)
	if not g.installed:label(self,"No mods installed yet. Open a package to get started.",36,213,840,18,GOLD)
	var y=170
	for uid in g.installed:
		var data=g.installed[uid]
		var box=put(self,CheckBox.new(),35,y,460,42)
		box.text=data.title
		box.clip_text=true
		box.button_pressed=uid in g.enabled
		checks[uid]=box
		var needs=data.get("dependencies",[]).map(func(dep):return g.installed.get(dep,{}).get("title","Missing"))
		var info=label(self,"Requires "+", ".join(needs) if needs else "Independent",510,y+9,380,15,MINT)
		info.tooltip_text=info.text
		button(self,"Inspect",905,y,132,inspect_package.bind(data))
		button(self,"Edit",1054,y,132,edit_package.bind(data))
		y+=49
	button(self,"Install package…",38,595,215,install_dialog)
	button(self,"Apply selection",976,595,220,apply_selection,true)

func inspect_package(data):
	var dialog=AcceptDialog.new()
	dialog.title=data.title
	var lines=["Version "+str(data.schema)+" format   •   "+str(data.rows.size())+" additions","Identity   "+data.uid]
	if data.has("house"):lines.append("House   %d x %d m   /   "%[data.house.width,data.house.depth]+Construction.CHOICES.wall[data.house.wall])
	for r in data.rows:lines.append(service.profiles(data)[r.profile].asset+"   "+Mods.resolve(r,service.profiles(data)).label)
	for e in data.get("edits",[]):lines.append(e.id+"   "+e.field+" → "+str(e.value))
	dialog.dialog_text="\n".join(lines.slice(0,17))
	add_child(dialog)
	dialog.popup_centered()

func edit_package(data):
	if not service.check(data):say(service.error,true);return
	edit(data.duplicate(true))

func install_dialog():
	var dialog=FileDialog.new()
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.filters=PackedStringArray(["*.ludomod ; Ludovarium mods"])
	add_child(dialog)
	dialog.current_dir=ProjectSettings.globalize_path(service.folder)
	dialog.file_selected.connect(install_only)
	dialog.popup_centered(Vector2i(820,520))

func install_only(path):
	var a=service.active()
	if not a:return
	var data=service.load_file(path)
	if not service.check(data):say(service.error,true);return
	if data.base!=a.base:say("Choose "+service.catalog.games[data.base].name+" first.",true);return
	var g=a.games.get(a.base,service.empty_game())
	if data.uid in g.enabled:say("Disable the installed version before replacing it here.",true);return
	if not service.activate(a.base,g.enabled,data):say(service.error,true);return
	manager()
	say("Installed. Tick the mod and apply when ready.")

func apply_selection():
	var a=service.active()
	if not a:return
	var chosen=checks.keys().filter(func(uid):return checks[uid].button_pressed)
	if not service.activate(a.base,chosen):say(service.error,true);return
	home()
	say("Active selection saved for this game.")

func requirements():
	if not ready_for_action():return
	var a=service.active()
	if not a:return
	var g=a.games.get(pack.base,service.empty_game())
	var dialog=ConfirmationDialog.new()
	dialog.title="Required mods"
	dialog.ok_button_text="Apply"
	var list=VBoxContainer.new()
	dialog.add_child(list)
	add_child(dialog)
	var info=Label.new()
	info.text="These packages must be enabled before yours.\nInstall them first in Manage mods."
	list.add_child(info)
	require_boxes={}
	var ids=g.installed.keys()
	for id in pack.dependencies:
		if id not in ids:ids.append(id)
	for id in ids:
		if id==pack.uid:continue
		var cb=CheckBox.new()
		cb.text=g.installed.get(id,{}).get("title","Unavailable "+id.left(8))
		cb.button_pressed=id in pack.dependencies
		list.add_child(cb)
		require_boxes[id]=cb
	dialog.confirmed.connect(func():
		var next=pack.duplicate(true)
		next.dependencies=require_boxes.keys().filter(func(uid):return require_boxes[uid].button_pressed)
		commit(next,selected))
	dialog.popup_centered(Vector2i(490,370))

func base_inspector():
	duplicate_id=""
	if not ready_for_action():return
	if not service.compiled:service.check(pack)
	clear(inspector)
	brush=""
	moving=false
	var ids=service.base_options().keys()
	if selected not in ids:selected=ids[0]
	var panel=inspector
	label(panel,"EXISTING PLACEMENT",14,14,278,14,GOLD)
	var menu=choose(panel,"Resident",14,55,280,ids.map(func(id):return service.base_options()[id]))
	menu.select(ids.find(selected))
	menu.item_selected.connect(func(i):
		if not ready_for_action():menu.select(ids.find(selected));return
		selected=ids[i]
		refresh())
	var loc=service.compiled
	map.paint(pack,service.profiles(pack),selected,loc)
	var base_row=find_row(service.bundle.design,selected)
	var at=Mods.S.origin(base_row)
	label(panel,"Name in this mod",14,118,278)
	name_edit=put(panel,LineEdit.new(),14,148,280,36)
	name_edit.max_length=32
	name_edit.text=base_row.label
	name_edit.text_changed.connect(func(_s):changed())
	button(panel,"Apply name",14,201,137,func():
		pending=false
		if not patch_field("label",name_edit.text):pending=true,true)
	button(panel,"Cancel",159,201,135,func():pending=false;refresh())
	label(panel,"%.0f E   %.0f S   •   %.0f m high"%[at.x,at.z,at.y],14,265,275)
	button(panel,"Move on ground",14,308,280,func():
		if ready_for_action():moving=true;say("Choose a clear ground square. This changes the start height to 0 m."))
	button(panel,"Clear my name edit",14,362,280,func():
		if ready_for_action():patch_field("label",null))
	button(panel,"Clear my move",14,414,280,func():
		if ready_for_action():patch_field("at",null))
	note(panel,"Edits change this game only while your mod is active. Naming and moving are separate changes.",14,477,280,95)

func patch_field(field,value):
	var next=pack.duplicate(true)
	next.edits=next.edits.filter(func(e):return e.id!=selected or e.field!=field)
	if value!=null:next.edits.append({"id":selected,"field":field,"value":value})
	return commit(next,selected)

const Construction=preload("res://town/construction.gd")
func house_tool():
	if not ready_for_action():return
	moving=false
	duplicate_id=""
	corner=null
	if pack.has("house"):
		brush=""
		selected="House"
		refresh()
		say("Roof hidden to show the interior. Choose Show roof to inspect it.")
	else:
		brush="House"
		say("Click the first corner on flat ground. Draw one house per mod.")

func house_field(key,value):
	var draft=pack.duplicate(true)
	draft.house[key]=value
	if not commit(draft,"House"):
		var reason=service.error
		refresh()
		say(reason,true)

func house_menu(key,caption,y,choices,offset=0):
	label(inspector,caption,12,y+6,102,14)
	var menu=put(inspector,OptionButton.new(),110,y,184,36)
	options[key]=menu
	for choice in choices:menu.add_item(choice)
	if key=="window":
		menu.select(0 if not pack.house.window else pack.house.window-1)
		menu.item_selected.connect(func(i):house_field("window",0 if i==0 else i+1))
		return
	menu.select(pack.house[key]-offset)
	menu.item_selected.connect(func(i):house_field(key,i+offset))

func inspect_house():
	var h=pack.house
	label(inspector,"HOUSE   /   %d x %d m"%[h.width,h.depth],12,10,180,16,GOLD)
	button(inspector,"Show roof",190,4,108,func():selected="";refresh())
	var y=48
	for k in Construction.CHOICES:
		house_menu(k,"Foundation" if k=="base" else k.capitalize(),y,Construction.CHOICES[k])
		y+=41
	var spans=range(5,13).map(func(i):return str(i)+" m")
	house_menu("width","East wall",y,spans,5)
	house_menu("depth","South wall",y+41,spans,5)
	var positions=range(2,h.width-1).map(func(i):return str(i)+" m from west")
	house_menu("door","Door (S)",y+82,positions,2)
	house_menu("window","Window (N)",y+123,["None"]+positions,0)
	label(inspector,"Material colours / this house only",12,341,290,14,MINT)
	for i in Construction.MATERIALS.size():
		var picker=put(inspector,ColorPickerButton.new(),12+i*48,371,44,31)
		picker.tooltip_text=Construction.MATERIALS[i]
		picker.color=Color(h.colors[i])
		picker.edit_alpha=false
		picker.popup_closed.connect(func():
			var palette=h.colors.duplicate()
			palette[i]=picker.color.to_html(false)
			house_field("colors",palette))
	button(inspector,"Density",12,407,107,edit_density)
	label(inspector,"%.2f kg total"%(service.compiled.buildings[pack.uid].mass_mg*.000001),128,412,177,15,GOLD)
	var rows=[]
	var bill=service.compiled.buildings[pack.uid].cubic_cm
	for material in bill:rows.append("%s   %.3f L"%[material,bill[material]*.001])
	note(inspector,"\n".join(rows),12,450,285,130)

var density_fields=[]
func edit_density():
	var dialog=ConfirmationDialog.new()
	dialog.title="Material estimates for this house"
	var list=VBoxContainer.new()
	dialog.add_child(list)
	add_child(dialog)
	density_fields=[]
	for i in Construction.MATERIALS.size():
		var field=SpinBox.new()
		field.min_value=1
		field.max_value=30000
		field.step=1
		field.value=pack.house.density[i]
		field.prefix=Construction.MATERIALS[i]
		field.suffix="kg / cubic metre"
		list.add_child(field)
		density_fields.append(field)
	dialog.confirmed.connect(func():
		house_field("density",density_fields.map(func(field):return int(field.value))))
	dialog.popup_centered(Vector2i(430,340))
