@tool
extends "res://addons/construction/road_builder.gd"
# Stable append-only slots. Labels live outside the save-compatible pack.
const GRID=[5,4]
var names={}
var plan
var design

func key(prefix,i):
	return identifier(prefix+str(i+1))

func centre(i):
	var cell=design.points[i]
	return Vector2i(12+24*cell[0],12+24*cell[1])

func town(i):
	var p=centre(i)
	var id=key("town",i)
	var buyer=key("post",i)
	var post=design.posts[i]
	var bed=id+".bed"
	for dx in [-6,6]:
		for dz in [-7,7]:
			house(p.x+dx,p.y+dz,["99452e","395a6d","436345"][i%3],"efce9e")
	nav.paint.append([p.x,p.y,10,11,"dbbb8a"])
	pack.instances.append({"id":bed,"definition":identifier("bed"),"x":p.x+3,"z":p.y+3,"use":[p.x+1,p.y+3],
		"site":{"kind":"bed","stock":0,"cash":0,"open":true,"protected":false,"owner":"","staff":"","hours":[0,86400]}})
	resident(buyer,p.x+1,p.y+3,bed,"merchant",post.coins,[],post.shift*60)
	var mind=pack.instances.back().mind
	mind.hunger=post.hunger
	mind.fatigue=post.fatigue
	mind.food=post.meals
	plan.assign.append([buyer,id,id,"",0,3,""])

func link(e):
	var a=centre(e[0])
	var b=centre(e[1])
	var gate_id=identifier("road_%d_%d"%[e[0],e[1]])
	var along=a.y==b.y
	var mid=(a+b)/2
	plan.links.append([gate_id,key("town",e[0]),key("town",e[1]),not e[2]])
	pack.instances.append({"id":gate_id,"definition":identifier("gate"),"x":mid.x,"z":mid.y,"yaw":90 if along else 0})
	for sign_value in [-1,1]:
		var pier=mid+(Vector2i.DOWN if along else Vector2i.RIGHT)*sign_value*2
		nav.geometry.append([pier.x,pier.y,1,1,3.8,0,"685649"])
	var segments=(absi(a.x-b.x)+absi(a.y-b.y))/12
	for j in segments:
		var p=a+(b-a).sign()*(j*12+6)
		nav.paint.append([p.x,p.y,12 if along else 4,4 if along else 12,"c8af84"])

func delivery(i):
	var order=design.orders[i]
	var p=centre(order.src)
	var id=key("courier",i)
	var target=key("post",order.dst)
	var cargo_id=key("parcel",i)
	var work=order.get("work",false)
	var slot=4+i
	var origin=key("town",order.src)
	resident(id,p.x+1,p.y+slot,origin+".bed","worker" if work else "courier",3,[target],order.start*60)
	var mind=pack.instances.back().mind
	mind.food=order.meals
	mind.hunger=order.hunger
	mind.fatigue=order.fatigue
	if work:
		mind.shift[1]=order.finish*60
		mind.goals=["eat","sleep","work"]
		plan.workers.append(id)
		plan.assign.append([id,origin,key("town",order.dst),target,order.price,slot,""])
		return
	plan.assign.append([id,origin,key("town",order.dst),target,order.price,slot,cargo_id])
	var goods=key("goods",i)
	catalog.layers.back().items.append({"id":goods,"name":order.goods,"limit":1})
	catalog.instances[cargo_id]={"bag":id,"item":goods,"count":1}

func build(input):
	files={}
	if not Sim.discrete(input): return "Use whole seconds, coordinates and quantities"
	design=input.duplicate(true)
	ns=design.world
	if not ns.is_valid_identifier() or ns!=ns.to_lower() or ns.length()>24 or not ns.left(1) in "abcdefghijklmnopqrstuvwxyz": return "World ID must start with a lowercase letter"
	names=design.labels
	design.erase("labels")
	if design.points.size()<2 or design.points.size()>12 or design.orders.is_empty() or design.orders.size()>6: return "Place 2-12 points and assign 1-6 deliveries"
	if not Sim.valid_int(design.service,1,60): return "Choose 1-60 seconds per exchange"
	for label in names.values():
		if not label is String or label.strip_edges().is_empty() or label.length()>30: return "Use display names of 1-30 characters"
	var base=Records.read_json("res://addons/construction/road_base.json")
	nav={"extent":GRID,"ground":"829864","geometry":[],"paint":[]}
	plan={"schema":1,"nodes":[],"links":[],"assign":[],"service":60*design.service}
	if design.has("days"):
		plan.merge({"workers":[],"days":design.days,"pocket":design.pocket})
		plan.schema=2
		if design.has("continuing"):
			if design.continuing!=true or not design.continuing is bool or not Sim.valid_int(design.days,2,30): return "Check schedule mode and preview length"
			plan.schema=3
			plan.erase("days")
			plan.locker=identifier("locker")
	pack={"schema":1,"version":1,"id":ns,"requires":["core"],"instances":[],"definitions":base.definitions,
		"rules":base.rules,"network_design":design}
	pack.rules.navigation=nav
	pack.rules.network=plan
	for definition in pack.definitions:
		definition.id=identifier(definition.id)
		if definition.kind=="door": definition.label="Road barrier"
	catalog=preload("res://life/sheets.gd").read("builtin_road_defaults")
	if plan.schema==3: catalog.containers[plan.locker]={"owner":"player","capacity":16}
	catalog.layers.append({"id":ns,"version":1,"items":[]})
	var labels=[]
	for z in GRID[1]: labels.append(["Wilds","Wilds","Wilds","Wilds","Wilds"])
	var first=-1
	for i in design.points.size():
		var c=design.points[i]
		if not Sim.valid_int(c[0],0,4) or not Sim.valid_int(c[1],0,3): return "Place each point on the map"
		var p=centre(i)
		var id=key("town",i)
		plan.nodes.append([id,p.x,p.y])
		if design.posts[i]!=null:
			if first<0: first=i
			town(i)
		labels[c[1]][c[0]]=names[id]
	for e in design.edges:
		if not Sim.valid_int(e[0],0,design.points.size()-1) or not Sim.valid_int(e[1],e[0]+1,design.points.size()-1) or not e[2] is bool: return "Select two distinct points"
		link(e)
	for i in design.orders.size():
		var job=design.orders[i]
		for k in ["src","dst"]:
			if not Sim.valid_int(job[k],0,design.points.size()-1) or design.posts[job[k]]==null: return "Choose towns at both ends of delivery "+str(i+1)
		if job.src==job.dst and not job.get("work",false): return "Select a different destination for delivery "+str(i+1)
		if job.get("work",false) and (not plan.has("workers") or job.start>=job.finish): return "End the work window after departure"
		if job.goods.strip_edges()=="": return "Name the parcel"
		delivery(i)
	var spawn=centre(design.orders[0].src)
	var world={"schema":1,"id":ns,"title":names[key("town",first)]+"  /  Trade roads","names":names,"span":24,"extent":GRID,"labels":labels,
		"spawn":[spawn.x-3,spawn.y+3],"player":base.player,"sky":"acd6eb","ambient":"ede5ce","fog":"d0e3df"}
	var issue=WorldIndex.new().load_packs([Records.read_json("res://packs/core.json"),pack],24,Vector2i(5,4))
	if issue: return issue
	var sim=Sim.new()
	issue=sim.setup(pack,catalog)
	if issue: return issue
	sim.advance(86400,false)
	if plan.schema>=2:
		for id in plan.workers:
			if not sim.state.region.history.any(func(e): return e.actor==id and e.event=="wage"): return "No paid visit on day one for "+names[id]+". Check path, funds and hours."
			if not sim.state.region.history.any(func(e): return e.actor==id and e.event=="home"): return "Allow time to return home before midnight."
	if sim.state.region.sales!=sim.region.spec.cargo_ids.size(): return "Delivery cannot finish. Check closures, shift times and connections."
	files=preload("res://addons/construction/settlement.gd").compile_recipe({"world":world,"pack":pack,"rooms":[]})
	files["res://packs/"+ns+".rpg.json"]=JSON.stringify(catalog,"  ",false)+"\n"
	return ""
