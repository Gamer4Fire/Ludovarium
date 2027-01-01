@tool
extends Window
const Story=preload("res://life/story.gd")
const Sim=preload("res://life/sim.gd")
const Records=preload("res://town/records.gd")
const Writer=preload("res://addons/construction/road_builder.gd")
var graph=GraphEdit.new()
var inspector=VBoxContainer.new()
var status=Label.new()
var name_field=LineEdit.new()
var worlds=OptionButton.new()
var pick=OptionButton.new()
var document=OptionButton.new()
var buttons={}
var controls={}
var draft={}
var saved={}
var past=[]
var future=[]
var selected=""
var sim
var model=Story.new()
var playing=false
var paused=true
var position3=Vector3.ZERO
var elapsed=0.0
var clock
var quest_field=LineEdit.new()
var scope=""
var quest_pick=OptionButton.new()
var labels={}
var seeds={}
var child_pid=-1
var rendering=false

func line(parent):
	var box=HBoxContainer.new()
	parent.add_child(box)
	return box

func caption(parent,text):
	var l=Label.new()
	l.text=text
	parent.add_child(l)
	return l

func button(parent,text,fn):
	var b=Button.new()
	b.text=text
	b.pressed.connect(fn)
	parent.add_child(b)
	buttons[text]=b
	return b

func select(parent,values,current,fn):
	var e=OptionButton.new()
	for v in values: e.add_item(label_for(v) if str(v) else "-")
	e.fit_to_longest_item=false
	e.select(values.find(current))
	e.item_selected.connect(func(i): fn.call(values[i]))
	parent.add_child(e)
	e.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return e

func _init():
	title="Construction Kit   /   Dialogue & quests"
	size=Vector2i(1170,745)
	close_requested.connect(func(): paused=true; hide())
	var bg=ColorRect.new()
	bg.color=Color("202932")
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root=VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bar=line(root)
	bar.add_child(worlds)
	name_field.placeholder_text="adventure_id"
	name_field.custom_minimum_size.x=155
	bar.add_child(name_field)
	button(bar,"New",create)
	bar.add_child(document)
	button(bar,"Open",open_file)
	button(bar,"Undo",func(): swap(past,future))
	button(bar,"Redo",func(): swap(future,past))
	button(bar,"Validate",validate)
	button(bar,"Play draft",play)
	button(bar,"Publish",publish)
	var quests=line(root)
	quest_field.placeholder_text="new_quest_id"
	quest_field.custom_minimum_size.x=145
	quests.add_child(quest_field)
	button(quests,"+ Quest",func(): add_quest(quest_field.text))
	quest_pick.custom_minimum_size.x=235
	quests.add_child(quest_pick)
	quest_pick.item_selected.connect(func(i):
		scope=quest_pick.get_item_metadata(i)
		selected=""
		details())
	caption(quests,"Gold   stage to action     Teal   return     Violet   completed prerequisite")
	var tools=line(root)
	for k in Story.KINDS.size(): button(tools,"+ "+Story.KINDS[k],add.bind(k))
	button(tools,"Delete",erase)
	tools.add_child(pick)
	pick.item_selected.connect(func(i): focus(draft.nodes[i].id,true))
	pick.fit_to_longest_item=false
	pick.custom_minimum_size.x=145
	graph.connection_lines_curvature=0.45
	var area=line(root)
	area.size_flags_vertical=Control.SIZE_EXPAND_FILL
	graph.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	area.add_child(graph)
	graph.connection_request.connect(connect_ports.bind(false))
	graph.disconnection_request.connect(connect_ports.bind(true))
	graph.right_disconnects=true
	graph.node_selected.connect(func(n):
		if not rendering and not playing: focus(n.get_meta("id"),false))
	var scroll=ScrollContainer.new()
	scroll.custom_minimum_size.x=343
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	area.add_child(scroll)
	scroll.add_child(inspector)
	inspector.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	root.add_child(status)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y=46
	report("Choose a world and enter an ID, or open an adventure. Connect gold stage outputs to actions and teal returns to stages.")

func refresh_files():
	worlds.clear()
	for id in Records.names():
		var w=Records.read_json("res://worlds/"+id+".json")
		if w and w.has("simulation"):
			worlds.add_item(id)
			if id==draft.get("world"): worlds.select(worlds.item_count-1)
	document.clear()
	if DirAccess.dir_exists_absolute("res://stories"):
		for f in DirAccess.get_files_at("res://stories"):
			if f.ends_with(".json"):
				document.add_item(f.get_basename())
				if f.get_basename()==name_field.text: document.select(document.item_count-1)

func show_editor():
	refresh_files()
	popup_centered()

func report(text,bad=false):
	status.text=text
	status.modulate=Color("ffae97" if bad else "9be0ce")
	return false

func bind_world(id):
	var w=Records.new()
	if w.open(id) or not w.config.has("simulation"): return report("Choose a living world",true)
	var candidate=Sim.new()
	var problem=candidate.setup(w.find_pack(w.config.simulation))
	if problem: return report(problem,true)
	labels=w.config.get("names",{}).duplicate()
	for key in candidate.ids:
		if key not in labels: labels[key]=key.get_slice(":",1).capitalize()+" / "+candidate.state.people[key].role
	for key in candidate.places: labels[key]=key.get_slice(":",1).capitalize()+" / "+candidate.state.sites[key].kind
	for key in candidate.inventory.seed.stacks:
		labels[key]=candidate.inventory.definitions[candidate.inventory.seed.stacks[key].item].name
	sim=candidate
	position3=Vector3(w.config.spawn[0],0,w.config.spawn[1])
	model=Story.new()
	model.catalog(sim)
	return true

func create():
	if worlds.selected<0: return false
	return begin(worlds.get_item_text(worlds.selected),name_field.text)

func begin(world,id):
	if not id.is_valid_identifier() or id.to_lower()!=id or id.length()>32: return report("Choose a lowercase identifier of 1-32 characters",true)
	if not bind_world(world): return false
	scope=id
	name_field.text=id
	for i in worlds.item_count:
		if worlds.get_item_text(i)==world: worlds.select(i)
	playing=false
	paused=true
	draft={"schema":1,"world":world,"id":id+":quest","title":id.capitalize(),"nodes":[]}
	saved={}
	past=[]
	future=[]
	selected=""
	draw_graph()
	return true

func label_for(key):
	if key in labels: return labels[key]+"  ·  "+str(key)
	var item=find_node(key)
	return item.title+"  ·  "+str(key) if item else str(key)

func namespaces():
	var names=[draft.id.get_slice(":",0)]
	for q in draft.get("quests",[]): names.append(q.id.get_slice(":",0))
	return names

func add_quest(prefix):
	if not draft or playing or not prefix.is_valid_identifier() or prefix.length()>32 or prefix in namespaces() or namespaces().size()>=8:
		return report("Enter a distinct quest ID. Limit 8 quests.",true)
	remember()
	draft.schema=2
	if not draft.has("quests"): draft.quests=[]
	draft.quests.append({"id":prefix+":quest","title":prefix.capitalize()})
	scope=prefix
	selected=""
	draw_graph()
	validate()
	return true

func file_path():
	return "res://stories/"+draft.id.get_slice(":",0)+".json"

func open_file():
	if document.selected<0: return false
	var key=document.get_item_text(document.selected)
	var path="res://stories/"+key+".json"
	var d=Story.read(path)
	if not d is Dictionary or not d.get("world") is String or not d.world.is_valid_identifier(): return report("Invalid document",true)
	if not begin(d.world,key): return false
	var issue=model.prepare(sim,d)
	if issue and model.problems: report(issue,true)
	if (issue and not model.problems) or d.id!=draft.id: return report(issue if issue else "Mismatched ID",true)
	draft=Sim.integers(d.duplicate(true))
	saved[path]=FileAccess.get_file_as_string(path)
	selected=draft.nodes[0].id
	draw_graph()
	return validate()

func remember():
	past.append([draft.duplicate(true),selected])
	if past.size()>160: past.pop_front()
	future.clear()

func swap(src,dst):
	if not src or playing: return
	dst.append([draft.duplicate(true),selected])
	var old=src.pop_back()
	draft=old[0]
	selected=old[1]
	draw_graph()
	validate()

func find_node(id) -> Variant:
	for n in draft.get("nodes",[]):
		if n.id==id: return n
	return null

func add(kind):
	if not draft or playing: return
	var k=1
	while find_node(scope+":node"+str(k)): k+=1
	var p=(graph.scroll_offset+Vector2(70+35*(k%6),60+35*(k%5)))/graph.zoom
	author("node"+str(k),kind,maxi(0,int(p.x)),maxi(0,int(p.y)),{})
	draw_graph()
	validate()

func author(key,kind,x,y,fields):
	var id=scope+":"+key
	if playing or find_node(id) or id==draft.id or not Sim.Sheets.key(id) or draft.nodes.size()>=128: return false
	var n=Story.node(id,kind,x,y)
	for k in fields:
		if not n.has(k) or k in ["source","dest","id","kind"]: return false
		n[k]=fields[k]
	remember()
	draft.nodes.append(n)
	selected=id
	return true

func erase():
	if playing or not selected: return
	remember()
	draft.nodes.erase(find_node(selected))
	for n in draft.nodes:
		for k in ["source","dest","ref"]:
			if n[k]==selected: n[k]=""
	selected=""
	draw_graph()
	validate()

func link(a,b,remove=false):
	var src=find_node(a)
	var dst=find_node(b)
	if playing or not src or not dst or src.kind==6 or dst.kind==6 or a.get_slice(":",0)!=b.get_slice(":",0) or (src.kind>=4)==(dst.kind>=4) or src.kind==3: return false
	var action:Dictionary=src if src.kind>=4 else dst
	var field="dest" if src.kind>=4 else "source"
	var id=b if src.kind>=4 else a
	if remove and action[field]!=id: return false
	remember()
	action[field]="" if remove else id
	return true

func connect_ports(a,_ap,b,_bp,remove):
	if playing: return
	var left=graph.get_node(NodePath(a)).get_meta("id")
	var right=graph.get_node(NodePath(b)).get_meta("id")
	if _ap==1:
		var n=find_node(right)
		if left==right or n.kind<4: return
		remember()
		n.test=0 if remove else 6
		n.ref="" if remove else left
		n.threshold=0 if remove else 1
		draw_graph()
		validate()
	elif link(left,right,remove):
		draw_graph()
		validate()

func drag(_old,p,id):
	if playing: return
	var n=find_node(id)
	if not n: return
	remember()
	n.x=clampi(roundi(p.x),0,16000)
	n.y=clampi(roundi(p.y),0,16000)
	validate()

func focus(id,center):
	if playing: return
	selected=id
	var n=find_node(id)
	if not n: return
	scope=id.get_slice(":",0)
	quest_pick.select(namespaces().find(scope))
	pick.select(draft.nodes.find(n))
	if center: graph.scroll_offset=Vector2(n.x,n.y)*graph.zoom-Vector2(120,120)
	details()

func summary(n):
	return n.title.left(25)+("\n"+label_for(n.who)+"   "+("Repeat" if n.kind==6 else Story.MARKS[n.mark])+"\n"+Story.TESTS[n.test]+"  >  "+Story.EFFECTS[n.effect] if n.kind>=4 else "")

func draw_graph():
	rendering=true
	graph.clear_connections()
	for child in graph.get_children():
		if child is GraphNode:
			graph.remove_child(child)
			child.queue_free()
	quest_pick.clear()
	if scope not in namespaces(): scope=namespaces()[0]
	for key in namespaces():
		quest_pick.add_item(key+":quest")
		quest_pick.set_item_metadata(quest_pick.item_count-1,key)
	quest_pick.select(namespaces().find(scope))
	pick.clear()
	var map={}
	for n in draft.nodes:
		var g=GraphNode.new()
		g.name="card"+str(map.size())
		map[n.id]=g.name
		g.set_meta("id",n.id)
		g.title=Story.KINDS[n.kind]+"   /   "+n.id
		g.position_offset=Vector2(n.x,n.y)
		g.draggable=not playing
		g.dragged.connect(drag.bind(n.id))
		caption(g,summary(n))
		var gold=Color("ffc877")
		var teal=Color("70ded4")
		var action=n.kind>=4
		g.set_slot(0,n.kind!=6,int(action),gold if action else teal,n.kind not in [3,6],int(not action),teal if action else gold)
		if action:
			caption(g,"Needs "+n.ref if n.test==6 else ("Required before exit" if n.mark==1 else "Prerequisite"))
			g.set_slot(1,true,2,Color("ca99ff"),n.kind!=6,2,Color("ca99ff"))
		graph.add_child(g)
		g.selected=(n.id in model.stages()) if playing else n.id==selected
		pick.add_item(label_for(n.id))
		if n.id==selected: pick.select(pick.item_count-1)
	for n in draft.nodes:
		if n.source in map: graph.connect_node(map[n.source],0,map[n.id],0)
		if n.dest in map: graph.connect_node(map[n.id],0,map[n.dest],0)
		if n.test==6 and n.ref in map: graph.connect_node(map[n.ref],1,map[n.id],0 if n.kind==6 else 1)
	rendering=false
	if playing: sandbox()
	else: details()

func clear_panel():
	for child in inspector.get_children():
		inspector.remove_child(child)
		child.queue_free()
	controls={}

func number(parent,label,value,low,high,fn):
	var bar=line(parent)
	caption(bar,label)
	var edit=LineEdit.new()
	edit.text=str(value)
	edit.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.add_child(edit)
	edit.text_changed.connect(func(t):
		if not t.is_valid_int() or t.length()>6 or str(int(t))!=t or int(t)<low or int(t)>high:
			edit.text=edit.get_meta("prior")
			report("Use a whole number from "+str(low)+" to "+str(high),true)
			return
		edit.set_meta("prior",t)
		fn.call(int(t)))
	edit.set_meta("prior",edit.text)
	controls[label]=edit

func field(n,k,label):
	caption(inspector,label)
	var edit=LineEdit.new()
	edit.text=n[k]
	edit.text_changed.connect(func(v):
		if v.length()>(320 if k=="body" else (64 if n==draft else 96)):
			edit.text=n[k]
			report("Text exceeds the field limit",true)
			return
		remember()
		n[k]=v
		validate()
		for g in graph.get_children():
			if g is GraphNode and g.get_meta("id")==selected: g.get_child(0).text=summary(find_node(selected)))
	inspector.add_child(edit)
	controls[k]=edit

func set_option(n,k,v):
	if n[k]==v: return
	remember()
	n[k]=v
	if k=="test":
		n.ref=""
		n.threshold=0 if v==0 else 1
	if k=="effect" or k=="who" and n.effect==1:
		n.target=n.who if n.effect==1 else ""
		n.amount=1 if n.effect==1 else 0
	draw_graph()
	validate()

func option(n,k,title,values,enum_mode=false):
	var bar=line(inspector)
	caption(bar,title)
	var current=values[n[k]] if enum_mode else n[k]
	if enum_mode:
		controls[k]=select(bar,values,current,func(v): set_option(n,k,values.find(v)))
		return
	var choices=values.duplicate()
	var selector=select(bar,choices,current,func(v): set_option(n,k,v))
	controls[k]=selector
	var search=LineEdit.new()
	search.placeholder_text="Filter "+title.to_lower()+" by name or ID"
	inspector.add_child(search)
	controls["search_"+k]=search
	search.text_changed.connect(func(query):
		choices.clear()
		selector.clear()
		for v in values:
			if label_for(v).to_lower().contains(query.to_lower()):
				choices.append(v)
				selector.add_item(label_for(v))
		selector.select(choices.find(n[k])))


func details():
	clear_panel()
	if not draft: return
	var record=draft
	for quest in draft.get("quests",[]):
		if quest.id==scope+":quest": record=quest
	field(record,"title","Quest title   /   "+record.id)
	var n=find_node(selected)
	if not n: return
	caption(inspector,n.id)
	field(n,"title","Response or objective" if n.kind>=4 else "Stage title")
	field(n,"body","Speaker line or event result" if n.kind>=4 else "Journal guidance")
	if n.kind<4: return
	option(n,"who","Location" if n.kind==5 else "Speaker",model.options([1 if n.kind==5 else 0]))
	if n.kind!=6: option(n,"mark","Objective",Story.MARKS,true)
	option(n,"test","Condition",Story.TESTS,true)
	if n.test:
		var refs=draft.nodes.filter(func(v): return v.kind in [4,5] and v!=n).map(func(v): return v.id) if n.test==6 else (sim.ids.filter(func(id):return sim.melee and id in sim.melee.roles and sim.melee.roles[id][3]) if n.test==7 else model.options([[],[2],[3],[0,1],[0],[4]][n.test]))
		option(n,"ref","Reference",refs)
		if n.test in [1,2,4,5]: number(inspector,"Minimum units",n.threshold,1,100 if n.test==4 else 1000,func(v): remember(); n.threshold=v; validate())
	for i in [3,4]: controls.test.set_item_disabled(i,n.kind==5)
	if n.kind==6: return
	option(n,"effect","Effect",Story.EFFECTS,true)
	controls.effect.set_item_disabled(1,sim.region!=null or n.kind!=4)
	controls.effect.set_item_disabled(2,not sim.rules.has("network"))
	if n.effect==1: number(inspector,"Coins",n.amount,1,1000,func(v): remember(); n.amount=v; validate())
	if n.effect==2: option(n,"target","Road",model.options([5]))

func validate():
	if not draft: return report("Create or open a graph",true)
	var probe=Story.new()
	var error=probe.prepare(sim,draft)
	for g in graph.get_children():
		if not g is GraphNode: continue
		var id=g.get_meta("id")
		g.modulate=Color("ff7171") if id in probe.problems else Color.WHITE
		g.tooltip_text=error if id in probe.problems else id
	if error: return report(error,true)
	report("Valid   /   "+draft.id+"   /   "+str(draft.nodes.size())+" records")
	return true

func publish():
	if playing or not validate(): return false
	var writer=Writer.new()
	writer.files[file_path()]=JSON.stringify(draft,"  ",true)+"\n"
	var error=writer.publish(saved)
	if error: return report(error,true)
	saved=writer.files
	report("Published   /   -- story="+draft.id.get_slice(":",0))
	refresh_files()
	return true

func play():
	if not validate() or not bind_world(draft.world): return false
	var issue=model.prepare(sim,draft)
	if issue: return report(issue,true)
	seeds.clear()
	playing=true
	paused=true
	elapsed=0
	draw_graph()
	report("Disposable character. Select a spawn, inspect conditions and run an action.")
	return true

func leave():
	paused=true
	playing=false
	draw_graph()

func advance(ticks):
	sim.advance(ticks,false)
	model.trigger(position3)
	clock.text="Tick "+str(sim.state.tick)+"   /   "+model.stage().title

func _process(delta):
	if playing and visible and not paused:
		elapsed+=delta*60
		if elapsed>=1:
			advance(int(elapsed))
			elapsed-=int(elapsed)

func jump(id):
	position3=model.point(id)
	model.trigger(position3)
	draw_graph()

func try_action(id):
	var result=model.attempt(id,position3,true)
	report(id+"   /   "+result+"   "+model.note,result!="Ready")
	draw_graph()

func sandbox():
	clear_panel()
	button(inspector,"Walk draft in Godot",walk)
	var bar=line(inspector)
	button(bar,"Edit",leave)
	button(bar,"Reset",play)
	button(bar,"Run" if paused else "Pause",func():
		paused=not paused
		sandbox())
	button(bar,"+10 s",func():
		advance(600)
		draw_graph())
	clock=caption(inspector,"Tick "+str(sim.state.tick)+"   /   "+model.stage().title)
	caption(inspector,"Spawn at resident or destination")
	controls.spawn=select(inspector,sim.ids+sim.places,"",jump)
	caption(inspector,"Seed stage   /   clears draft history")
	var stages=draft.nodes.filter(func(n): return n.kind<4).map(func(n): return n.id)
	controls.stage=select(inspector,stages,model.stage().id,func(id):
		var start=seeds.duplicate()
		start[id.get_slice(":",0)]=id
		if not play(): return
		seeds=start
		for key in seeds.values(): model.core.preview(model.ids.find(key))
		draw_graph())
	for key in sim.state.rpg.actors.player.stats:
		number(inspector,key,sim.state.rpg.actors.player.stats[key],0,1000,func(v):
			var old=sim.state.rpg.actors.player.stats[key]
			if old!=v and not sim.inventory.change("player",key,v-old):
				controls[key].text=str(old)
				controls[key].set_meta("prior",str(old))
				report("Stat outside derived limits",true))
	for uid in sim.state.rpg.stacks:
		var stack=sim.state.rpg.stacks[uid]
		if sim.state.rpg.supplies and (stack.bag=="player" or stack.bag in sim.state.rpg.supplies):
			button(inspector,uid+"   /   "+stack.bag,func():
				var dst="player" if stack.bag!="player" else sim.state.rpg.supplies.keys()[0]
				if not sim.inventory.transfer("player",stack.bag,dst,uid,stack.count): report("Cannot move stack",true)
				sandbox())
	if sim.rules.has("network") and sim.region.daily:
		button(inspector,"Buy meal at spawn",func():
			for id in sim.ids:
				if sim.buy_meal(id,position3): return sandbox()
			report("Spawn next to a seller with stock",true))
	caption(inspector,"Coins "+str(sim.state.rpg.wallet)+"   Meals "+str(sim.state.player_food))
	button(inspector,"Inspect live conditions",sandbox)
	for n in model.rows():
		if model.active(n):
			var b=button(inspector,n.title.left(32)+"\n"+model.attempt(n.id,position3),try_action.bind(n.id))
			b.tooltip_text=n.who+"   "+Story.TESTS[n.test]+" "+n.ref
	var log=caption(inspector,model.journal())
	log.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func walk(design=null):
	if not playing or not validate(): return false
	paused=true
	var payload={"draft":draft,"state":sim.state,"seeds":seeds.values(),"log":model.snapshot(),"position":[roundi(position3.x*100),roundi(position3.z*100)]}
	if design!=null: payload.design=design
	var encoded=Marshalls.raw_to_base64(JSON.stringify(payload).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	if encoded.length()>27000: return report("Draft exceeds process argument budget. Reset the test character.",true)
	var args=["--path",ProjectSettings.globalize_path("res://"),"--resolution","1280x720","res://town.tscn","--","kit-preview="+encoded]
	if "coordinated-test" in OS.get_cmdline_user_args(): args.append("kit-walk-test")
	if design!=null and ("civic-studio" in OS.get_cmdline_user_args() or "growth-studio" in OS.get_cmdline_user_args() or "gear-studio" in OS.get_cmdline_user_args() or "effects-studio" in OS.get_cmdline_user_args() or "roster-studio" in OS.get_cmdline_user_args() or "duel-studio" in OS.get_cmdline_user_args() or "encounter-studio" in OS.get_cmdline_user_args()):
		args.append("location-test")
		args=["--quit-after","1200","--log-file",OS.get_environment("LUDO_RECEIPTS")+"/"+design.id+"-child.log"]+args
	if design!=null and ("location-studio" in OS.get_cmdline_user_args() or "asset-studio" in OS.get_cmdline_user_args() or "floor-studio" in OS.get_cmdline_user_args()):
		args.append("location-test")
		args=["--quit-after","1600","--log-file",OS.get_environment("LUDO_RECEIPTS")+"/"+design.id+"-child.log"]+args
	if design!=null and "contacts-studio" in OS.get_cmdline_user_args():
		args.append_array(["location-test","contacts-input"])
		args=["--quit-after","1650","--log-file",OS.get_environment("LUDO_RECEIPTS")+"/"+design.id+"-child.log"]+args
	if design!=null and "quest-studio" in OS.get_cmdline_user_args():
		args.append_array(["location-test","quest-input"])
		args=["--quit-after","1900","--log-file",OS.get_environment("LUDO_RECEIPTS")+"/"+design.id+"-child.log"]+args
	child_pid=OS.create_process(OS.get_executable_path(),args)
	if child_pid<0: return report("Could not launch Godot",true)
	report("Draft running in Godot. P pause, period single step, F4 reset, F6 close.")
	return true
