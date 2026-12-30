@tool
extends Window
const Builder=preload("res://addons/construction/network_builder.gd")
const Records=preload("res://town/records.gd")
const Sim=preload("res://life/sim.gd")
var kit
var map=Control.new()
var world=LineEdit.new()
var inspector=VBoxContainer.new()
var status=Label.new()
var buttons={}
var controls={}
var trips=OptionButton.new()
var draft={}
var saved={}
var past=[]
var future=[]
var tool_mode="Town"
var focus_id=-1
var anchor=-1
var trip=-1
var root=VBoxContainer.new()

func caption(parent,text):
	var l=Label.new()
	l.text=text
	parent.add_child(l)
	return l

func row(parent):
	var h=HBoxContainer.new()
	h.add_theme_constant_override("separation",6)
	parent.add_child(h)
	return h

func button(parent,text,callback):
	var b=Button.new()
	b.text=text
	parent.add_child(b)
	b.pressed.connect(callback)
	buttons[text]=b
	return b

func _init():
	title="Network studio   /   Markets, work & deliveries"
	size=Vector2i(1110,740)
	visible=false
	close_requested.connect(hide)
	var bg=ColorRect.new()
	bg.color=Color("1b2932")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left=16
	root.offset_right=-16
	root.offset_top=14
	root.offset_bottom=-12
	root.add_theme_constant_override("separation",9)
	var top=row(root)
	caption(top,"World ID")
	world.custom_minimum_size.x=168
	top.add_child(world)
	button(top,"New",reset)
	button(top,"Open Kit selection",reopen)
	button(top,"Undo",undo)
	button(top,"Redo",redo)
	button(top,"+ Delivery",add_trip)
	button(top,"+ Work",add_trip.bind(true))
	top.add_child(trips)
	trips.item_selected.connect(show_trip)
	var bar=row(root)
	for text in ["Select","Town","Junction","Move","Road","Closure","Remove road"]:
		var b=button(bar,text,choose.bind(text))
		b.toggle_mode=true
	caption(root,"Click empty cells to place towns or junctions. For roads and closures click both ends. Each square is 24 m.")
	var body=row(root)
	body.add_child(map)
	map.custom_minimum_size=Vector2(540,385)
	map.draw.connect(draw_map)
	map.gui_input.connect(on_click)
	map.mouse_default_cursor_shape=Control.CURSOR_CROSS
	body.add_child(inspector)
	inspector.custom_minimum_size.x=427
	caption(root,"World seconds from start   /   60 ticks per second   /   Day length 1,440 s   /   Red roads start closed")
	root.add_child(status)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y=44
	var bottom=row(root)
	button(bottom,"Validate & simulate",validate_design)
	button(bottom,"Save network",publish)
	button(bottom,"Save & play",play)
	caption(bottom,"    Tab   Residents and events      E   Inspect or operate a barrier")
	reset()

func reset():
	world.editable=true
	world.text="newroads"
	saved={}
	draft={"world":"","points":[],"posts":[],"edges":[],"orders":[],"labels":{},"service":1}
	past.clear()
	future.clear()
	focus_id=-1
	trip=-1
	choose("Town")
	refresh()

func report(text,ok=false):
	status.text=text
	status.modulate=Color("a2e8c1" if ok else "ffbf92")

func choose(text):
	anchor=-1
	tool_mode=text
	for t in buttons:
		if buttons[t].toggle_mode: buttons[t].set_pressed_no_signal(t==tool_mode)
	map.queue_redraw()

func checkpoint():
	past.append(draft.duplicate(true))
	if past.size()>256: past.pop_front()
	future.clear()
	status.text="Changes pending. Validate to preview the schedule."
	buttons.Undo.disabled=false
	buttons.Redo.disabled=true

func swap(src,dst):
	if not src: return
	dst.append(draft)
	draft=src.pop_back()
	anchor=-1
	if focus_id>=draft.points.size(): focus_id=-1
	if trip>=draft.orders.size(): trip=-1
	refresh()

func undo(): swap(past,future)
func redo(): swap(future,past)

func slot(prefix,i): return prefix+str(i+1)
func name_at(i): return draft.labels[slot("town",i)]
func pixel(c): return Vector2(c[0]*106+58,c[1]*94+49)

func draw_map():
	map.draw_rect(Rect2(Vector2.ZERO,map.size),Color("10202a"))
	for x in 5:
		for z in 4: map.draw_circle(pixel([x,z]),4,Color("506571"))
	for e in draft.edges:
		var a=pixel(draft.points[e[0]])
		var b=pixel(draft.points[e[1]])
		var tint=Color("ff786b" if e[2] else "dbb370")
		map.draw_line(a,b,tint,4,true)
		map.draw_rect(Rect2((a+b)/2-Vector2(6,6),Vector2(12,12)),tint)
	for i in draft.points.size():
		var p=pixel(draft.points[i])
		if i==anchor or (trip<0 and i==focus_id): map.draw_circle(p,20,Color.WHITE,false,2,true)
		map.draw_circle(p,13 if draft.posts[i] else 7,Color("66c7bd" if draft.posts[i] else "bcd1da"))
		map.draw_rect(Rect2(p+Vector2(-49,21),Vector2(98,22)),Color("10202a"))
		map.draw_string(ThemeDB.fallback_font,p+Vector2(-49,37),name_at(i),HORIZONTAL_ALIGNMENT_CENTER,98,14)

func on_click(event):
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	var cell=[floori(event.position.x/106),floori(event.position.y/94)]
	if cell[0] not in range(5) or cell[1] not in range(4): return
	var i=draft.points.find(cell)
	if tool_mode in ["Road","Closure","Remove road"]:
		if i<0: return report("Pick existing points.")
		if anchor<0:
			anchor=i
			map.queue_redraw()
			return report("Choose the other end from "+name_at(i),true)
		var a=mini(i,anchor)
		var b=maxi(i,anchor)
		anchor=-1
		map.queue_redraw()
		if a==b or (draft.points[a][0]!=draft.points[b][0] and draft.points[a][1]!=draft.points[b][1]): return report("Connect different points in one row or column. Use a junction to turn.")
		for e in draft.edges:
			if e[0]==a and e[1]==b:
				if tool_mode=="Road": return report("Already connected.")
				checkpoint()
				if tool_mode=="Closure": e[2]=not e[2]
				else: draft.edges.erase(e)
				refresh()
				return
		if tool_mode!="Road": return report("No road between these points.")
		checkpoint()
		draft.edges.append([a,b,false])
	elif i>=0:
		trip=-1
		focus_id=i
	elif tool_mode=="Move" and focus_id>=0:
		checkpoint()
		draft.points[focus_id]=cell
	elif tool_mode in ["Town","Junction"]:
		if draft.points.size()>=12: return report("Limit of 12 points.")
		checkpoint()
		trip=-1
		focus_id=draft.points.size()
		draft.points.append(cell)
		draft.labels[slot("town",focus_id)]=tool_mode+" "+str(focus_id+1)
		if tool_mode=="Town":
			draft.posts.append({"shift":3,"coins":35,"meals":2,"hunger":15,"fatigue":5})
			draft.labels[slot("post",focus_id)]="Keeper "+str(focus_id+1)
		else: draft.posts.append(null)
	else: return report("Choose Town or Junction to place a point.")
	refresh()

func towns():
	var ids=[]
	for i in draft.posts.size():
		if draft.posts[i]: ids.append(i)
	return ids

func add_trip(work=false):
	var ids=towns()
	if ids.size()<2 or draft.orders.size()>=6: return report("Place two towns first. Limit six assignments.")
	checkpoint()
	var i=draft.orders.size()
	draft.labels[slot("courier",i)]="Courier "+str(i+1)
	draft.orders.append({"src":ids[0],"dst":ids[1],"start":5,"price":7,"goods":"Parcel "+str(i+1),"meals":2,"hunger":15,"fatigue":5})
	if work:
		draft.orders[i].merge({"work":true,"finish":360})
		draft.labels[slot("courier",i)]="Worker "+str(i+1)
		draft.merge({"days":7,"pocket":5})
	show_trip(i)

func show_trip(i):
	trip=i
	refresh()

func change(value,data,k):
	if data[k]==value: return
	checkpoint()
	data[k]=value
	map.queue_redraw()

func field(label,data,k,lo=0,hi=100):
	var line=row(inspector)
	caption(line,label).custom_minimum_size.x=179
	var e
	if data[k] is String:
		e=LineEdit.new()
		e.text=data[k]
		e.max_length=30
		e.text_changed.connect(change.bind(data,k))
	elif k in ["src","dst"]:
		e=OptionButton.new()
		for i in towns(): e.add_item(name_at(i),i)
		e.select(e.get_item_index(data[k]))
		e.item_selected.connect(func(index): change(towns()[index],data,k))
	else:
		e=SpinBox.new()
		e.min_value=lo
		e.max_value=hi
		e.value=data[k]
		e.value_changed.connect(func(v): change(int(v),data,k))
	e.custom_minimum_size.x=205
	line.add_child(e)
	controls[k]=e

func refresh():
	buttons.Undo.disabled=past.is_empty()
	buttons.Redo.disabled=future.is_empty()
	status.text="Select any town to edit its market. Use + Delivery to schedule a courier."
	trips.clear()
	for i in draft.orders.size(): trips.add_item(("Work " if draft.orders[i].get("work",false) else "Delivery ")+str(i+1))
	trips.select(trip)
	trips.disabled=not draft.orders
	map.queue_redraw()
	for c in inspector.get_children():
		inspector.remove_child(c)
		c.queue_free()
	controls.clear()
	var actor
	if trip>=0:
		actor=draft.orders[trip]
		var key=slot("courier",trip)
		var work=actor.get("work",false)
		caption(inspector,("Daily work & return   /   " if work else "Contract   /   ")+key)
		field("Resident" if work else "Courier",draft.labels,key)
		field("Home" if work else "From",actor,"src")
		field("Workplace" if work else "Deliver to",actor,"dst")
		field("Start (s)",actor,"start",1,1439)
		if work: field("Finish by (s)",actor,"finish",2,1440)
		else: field("Unique cargo",actor,"goods")
		field("Wage" if work else "Price in coins",actor,"price",1)
		if work:
			var repeat=CheckBox.new()
			repeat.text="Continue daily after preview (all shifts)"
			repeat.button_pressed=draft.get("continuing",false)
			repeat.toggled.connect(set_continuing)
			inspector.add_child(repeat)
			controls.continuing=repeat
			field("Preview days" if repeat.button_pressed else "Days, all shifts",draft,"days",2,30)
	elif focus_id>=0:
		actor=draft.posts[focus_id]
		var key=slot("town",focus_id)
		caption(inspector,"Permanent ID   /   "+key)
		field("Place name",draft.labels,key)
		if actor:
			field("Market keeper",draft.labels,slot("post",focus_id))
			field("Open at (s)",actor,"shift",1,1439)
			field("Coins",actor,"coins")
			field("Service (s), all posts",draft,"service",1,60)
			if draft.has("days"): field("Player coins",draft,"pocket")
	else:
		caption(inspector,"Start with two towns on one row.")
		caption(inspector,"Connect them with Road, then add a delivery.")
	if actor:
		field("Meals",actor,"meals")
		field("Hunger",actor,"hunger")
		field("Fatigue",actor,"fatigue")

func set_continuing(enabled):
	checkpoint()
	if enabled: draft.continuing=true
	else: draft.erase("continuing")
	refresh()

func compile_draft():
	var input=draft.duplicate(true)
	input.world=world.text
	input.labels={}
	for k in draft.labels: input.labels[world.text+":"+k]=draft.labels[k]
	var builder=Builder.new()
	var error=builder.build(input)
	if error:
		report(error)
		return null
	return builder

func validate_design():
	var b=compile_draft()
	if not b: return null
	var sim=Sim.new()
	if sim.setup(b.pack,b.catalog): return null
	var events=[]
	if draft.get("continuing",false):
		for day in draft.days:
			sim.advance(86400,false)
			if sim.state.tick!=(day+1)*86400: return report("Cannot checkpoint this schedule")
			events.append_array(sim.state.region.history)
	else:
		sim.advance(86400*draft.get("days",1),false)
		events=sim.state.region.history
	if draft.has("days"):
		var counts=[]
		for k in ["wage","home","insufficient funds","missed shift","out of meals"]:
			counts.append(k+" "+str(events.filter(func(e): return e.event==k).size()))
		report(("Continuing" if draft.get("continuing",false) else "Valid")+"   /   %d days   /   "%draft.days+"    ".join(counts),true)
		return b
	var summary=[]
	for e in sim.state.region.history:
		if e.event in ["sale","detour","contention"]: summary.append("%s %s %.1fs"%[b.names[e.actor],e.event,e.tick/60.0])
	report("Valid   /   "+"    ".join(summary),true)
	return b

func reopen():
	var pack=kit.source.find_pack(kit.source.config.get("simulation",""))
	if not pack or not pack.has("network_design") or not Sim.discrete(pack.network_design): return report("Select a network in the Kit.")
	reset()
	draft=Sim.integers(pack.network_design.duplicate(true))
	world.text=draft.world
	world.editable=false
	draft.labels={}
	for key in kit.source.config.names: draft.labels[key.get_slice(":",1)]=kit.source.config.names[key]
	var b=compile_draft()
	if not b: return
	saved=b.files
	focus_id=0
	choose("Select")
	refresh()

func publish():
	var b=validate_design()
	if not b: return false
	var error=b.publish(saved)
	if error:
		report(error)
		return false
	saved=b.files
	world.editable=false
	var check=Records.new()
	error=check.open(world.text)
	if error:
		report(error)
		return false
	report("Saved   /   "+world.text,true)
	if not "kit-network" in OS.get_cmdline_user_args():
		EditorInterface.get_resource_filesystem().scan()
		kit.worlds.clear()
		for id in Records.names(): kit.worlds.add_item(id)
		var idx=Records.names().find(world.text)
		kit.worlds.select(idx)
		kit.load_world(idx)
	return true

func play():
	if publish():
		hide()
		EditorInterface.play_custom_scene("res://"+world.text+".tscn")
