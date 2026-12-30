@tool
extends Window
const Builder=preload("res://addons/construction/road_builder.gd")
const Records=preload("res://town/records.gd")
const MARKERS=["left","left_gate","stop","right_gate","right"]
const TITLES=["West plaza","West gate","Road barrier","East gate","East plaza"]
const COLORS=["edab65","ffd692","fa8977","89d1ef","53b8de"]
var fields={}
var palette=[]
var selected=0
var map=Control.new()
var status=Label.new()
var timeline=Label.new()
var past=[]
var future=[]
var state={}
var saved={}
var anchors={}
var updating=false
var owner_kit
var publish_button
var test_button
var connect_button
var undo_button
var redo_button
var last_error=""

func _init():
	title="Road studio   /   Two settlements"
	size=Vector2i(980,660)
	visible=false
	close_requested.connect(hide)
	var backdrop=ColorRect.new()
	backdrop.color=Color("202e39")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root=VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left=16
	root.offset_top=14
	root.offset_right=-16
	root.offset_bottom=-14
	root.add_theme_constant_override("separation",8)
	var top=line(root)
	input(top,"World ID","world","crossing")
	button(top,"New",reset)
	button(top,"Open selected world",open_selected)
	undo_button=button(top,"Undo",undo)
	redo_button=button(top,"Redo",redo)
	caption(root,"  1    Select a marker and click the map. Place plazas outside the gates. Move any marker by placing it again.")
	var row=line(root)
	for i in 5:
		var b=button(row,TITLES[i],select_marker.bind(i))
		b.toggle_mode=true
		palette.append(b)
	button(row,"-1 m",func(): nudge(-1))
	button(row,"+1 m",func(): nudge(1))
	connect_button=button(row,"Connect road",func(): edit("connected",true))
	map.custom_minimum_size.y=135
	map.mouse_default_cursor_shape=Control.CURSOR_CROSS
	root.add_child(map)
	map.draw.connect(draw_map)
	map.gui_input.connect(map_input)
	caption(root,"  2    Assign the two town posts. Shift and departure times are ticks after world start (60 ticks per second).")
	for i in 2:
		var suffix=["w","e"][i]
		var town=line(root)
		input(town,["West","East"][i],["west","east"][i],["Oakford","Slatebay"][i])
		options(town,"Roof","tint_"+suffix,["Clay","Slate","Moss"],i)
		input(town,"Merchant","who_"+suffix,["Rin","Teal"][i])
		number(town,"Shift","shift_"+suffix,120+60*i,1,86000)
	caption(root,"  3    Schedule a delivery. The other town's merchant buys the unique consignment at the plaza.")
	var people=line(root)
	input(people,"Courier","seller","Ash")
	options(people,"From","origin",["West","East"],0)
	number(people,"Start","start",1025,1,86000)
	number(people,"Service ticks","service",60,1,3600)
	var goods=line(root)
	input(goods,"Cargo","cargo","Amber lens")
	number(goods,"Price","price",7,1,100)
	number(goods,"Merchant coins","purse",24,1,100)
	root.add_child(timeline)
	root.add_child(status)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y=46
	var actions=line(root)
	button(actions,"Validate",validate_design)
	publish_button=button(actions,"Save world",publish)
	test_button=button(actions,"Save & play",play)
	caption(actions,"    E  Gate      T  Ask courier to wait      Tab  Journey log")
	reset()

func line(parent):
	var box=HBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	parent.add_child(box)
	return box

func caption(parent,text):
	var label=Label.new()
	label.text=text
	parent.add_child(label)

func button(parent,text,action):
	var b=Button.new()
	b.text=text
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func input(parent,title,key,value):
	caption(parent,"  "+title)
	var e=LineEdit.new()
	e.custom_minimum_size.x=134
	parent.add_child(e)
	e.text=value
	fields[key]=e
	e.text_changed.connect(func(v): edit(key,v))

func options(parent,title,key,items,index):
	caption(parent,title)
	var e=OptionButton.new()
	for text in items: e.add_item(text)
	e.select(index)
	parent.add_child(e)
	fields[key]=e
	e.item_selected.connect(func(v): edit(key,v))

func number(parent,title,key,value,lo,hi):
	caption(parent,title)
	var e=SpinBox.new()
	e.min_value=lo
	e.max_value=hi
	e.value=value
	e.custom_minimum_size.x=94
	parent.add_child(e)
	fields[key]=e
	e.value_changed.connect(func(v): edit(key,int(v)))

func reset():
	past.clear()
	future.clear()
	saved={}
	anchors={}
	fields.world.editable=true
	apply({"world":"crossing","west":"Oakford","east":"Slatebay","who_w":"Rin","who_e":"Teal",
		"shift_w":120,"shift_e":180,"origin":0,"start":1025,"service":60,"cargo":"Amber lens",
		"price":7,"purse":24,"seller":"Ash","tint_w":0,"tint_e":1,"connected":false,
		"left":-1,"left_gate":-1,"stop":-1,"right_gate":-1,"right":-1})
	select_marker(0)

func open_selected():
	var pack=owner_kit.source.find_pack(owner_kit.source.config.get("simulation",""))
	if not pack or not pack.has("road_design"): return report("Select a Road studio world in the Kit first.")
	if not preload("res://life/sim.gd").discrete(pack.road_design): return report("Invalid road measurements")
	var draft=preload("res://life/sim.gd").integers(pack.road_design.duplicate(true))
	var builder=Builder.new()
	builder.anchors=draft.duplicate()
	for role in Builder.ROLES:
		var id=draft.world+":"+draft[role].to_lower()
		draft[role]=owner_kit.source.config.get("names",{}).get(id,draft[role])
	var error=builder.build(draft)
	if error: return report(error)
	reset()
	anchors=builder.pack.road_design.duplicate()
	fields.world.editable=false
	saved=builder.files
	apply(draft)

func select_marker(index):
	selected=index
	for i in 5: palette[i].set_pressed_no_signal(i==selected)
	map.queue_redraw()

func edit(key,value):
	if updating or state.get(key)==value: return
	past.append(state.duplicate())
	if past.size()>256: past.pop_front()
	future.clear()
	state[key]=value
	refresh()

func apply(draft):
	updating=true
	state=draft.duplicate()
	for k in fields:
		var e=fields[k]
		if e is LineEdit: e.text=state[k]
		elif e is SpinBox: e.set_value_no_signal(state[k])
		else: e.select(state[k])
	updating=false
	refresh()

func undo():
	if not past: return
	future.append(state.duplicate())
	apply(past.pop_back())

func redo():
	if not future: return
	past.append(state.duplicate())
	apply(future.pop_back())

func refresh():
	undo_button.disabled=past.is_empty()
	redo_button.disabled=future.is_empty()
	for i in 5:
		var pos=state[MARKERS[i]]
		palette[i].text=TITLES[i]+("  "+str(pos)+" m" if pos>=0 else "  +")
	map.queue_redraw()
	timeline.text=""
	if state.connected:
		var start=state.left if state.origin==0 else state.right
		var end=state.right_gate if state.origin==0 else state.left_gate
		timeline.text="  Gate to gate   %d m       ETA tick   %d       Sale tick   %d"%[abs(state.right_gate-state.left_gate),state.start+25*abs(end-start),state.start+25*abs(state.left-state.right)+state.service]
	status.text="  Validate before saving. New worlds use a fresh ID." if state.connected else "  Place five markers, then connect the road."
	status.modulate=Color("c6d7ea")

func nudge(amount):
	var marker=MARKERS[selected]
	if state[marker]>=0: edit(marker,clampi(state[marker]+amount,0,191))

func map_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var meter=clampi(roundi(192*(event.position.x-24)/(map.size.x-48)),0,191)
		edit(MARKERS[selected],meter)
		if selected<4 and not state.connected: select_marker(selected+1)

func draw_map():
	var scale_x=(map.size.x-48)/192
	var font=ThemeDB.fallback_font
	map.draw_rect(Rect2(Vector2.ZERO,map.size),Color("192932"))
	for i in 9:
		var x=24+i*24*scale_x
		map.draw_line(Vector2(x,20),Vector2(x,113),Color("38525a"))
		map.draw_string(font,Vector2(x-12,130),str(i*24),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aec6cf"))
	map.draw_line(Vector2(24,64),Vector2(map.size.x-24,64),Color("47625b"),5)
	if state.connected: map.draw_line(Vector2(24+state.left*scale_x,64),Vector2(24+state.right*scale_x,64),Color("dfbd84"),7)
	for i in 5:
		var m=state[MARKERS[i]]
		if m<0: continue
		var x=24+m*scale_x
		var c=Color(COLORS[i])
		var town=i in [0,4]
		if town:
			for dx in [-16,3]:
				map.draw_rect(Rect2(x+dx,40,13,12),c)
				map.draw_rect(Rect2(x+dx,77,13,12),c)
		else: map.draw_rect(Rect2(x-3,48,6,32),c)
		map.draw_circle(Vector2(x,64),8 if selected==i else 5,c)
		var text=state.west if i==0 else state.east if i==4 else TITLES[i]
		map.draw_string(font,Vector2(clampf(x-65,0,map.size.x-130),24 if town else 107),text,HORIZONTAL_ALIGNMENT_CENTER,130,14,c)

func report(error):
	last_error=error
	status.text="  "+error
	status.modulate=Color("ffb388")

func validate_design():
	var builder=Builder.new()
	builder.anchors=anchors
	if not anchors and not FileAccess.file_exists("res://packs/"+state.world+".json"):
		for role in Builder.ROLES: builder.anchors[role]=role
	var issue=builder.build(state)
	if issue:
		report(issue)
		return null
	last_error=""
	status.text="  Valid   /   "+state.world+"   /   3 residents, 8 cells, swept routes clear"
	status.modulate=Color("a7eabb")
	return builder

func publish():
	var builder=validate_design()
	if not builder: return false
	var issue=builder.publish(saved)
	if issue:
		report(issue)
		return false
	anchors=builder.pack.road_design.duplicate()
	fields.world.editable=false
	saved=builder.files
	var check=Records.new()
	issue=check.open(state.world)
	if issue:
		report(issue)
		return false
	status.text="  Saved   /   "+state.world
	if not "kit-road" in OS.get_cmdline_user_args() and not "kit-network" in OS.get_cmdline_user_args():
		EditorInterface.get_resource_filesystem().scan()
		owner_kit.worlds.clear()
		for id in Records.names(): owner_kit.worlds.add_item(id)
		var idx=Records.names().find(state.world)
		owner_kit.worlds.select(idx)
		owner_kit.load_world(idx)
	return true

func play():
	if publish():
		hide()
		EditorInterface.play_custom_scene("res://"+state.world+".tscn")
