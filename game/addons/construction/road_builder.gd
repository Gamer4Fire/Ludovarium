@tool
extends RefCounted
const Records=preload("res://town/records.gd")
const Sim=preload("res://life/sim.gd")
var files={}
var pack
var catalog
var ns
var nav

func identifier(name):
	return ns+":"+name.to_lower()

func house(x,z,roof,face):
	# A row of timber storefronts facing the road.
	var sign_z=1 if z<12 else -1
	var front=z+2.02*sign_z
	nav.geometry.append_array([[x,z,5,4,3.8,0,face],[x,z,5.6,4.6,.55,3.8,roof],
		[x,z,4.5,3.6,.42,4.35,roof],[x+1.3,z, .65,.7,1.45,3.8,"675248"],
		[x,front,1,.14,2.5,0,"5d4032"],[x,front,5.15,.24,.18,2.85,"684734"]])
	for dx in [-1.55,1.55]:
		nav.geometry.append([x+dx,front,1.05,.16,1.2,1.04,"ffcd76"])
	for dx in [-2.38,-.6,.6,2.38]:
		nav.geometry.append([x+dx,front,.16,.25,3.8,0,"614137"])

func gate(x,id,roof):
	pack.instances.append({"id":id,"definition":identifier("gate"),"x":x,"z":12,"yaw":90})
	for z in [10.4,13.6]:
		nav.geometry.append([x,z,1,.8,4,0,"736756"])
		nav.geometry.append([x,z,1.35,1.15,.36,4,roof])
	nav.geometry.append([x,12,1.2,4,.42,3.45,roof])

func resident(name,x,z,home,job,coins,known,shift):
	var mind={"role":job,"food":2,"cash":coins,"thrift":1,"social":4,"hunger":15,"fatigue":5,
		"reserve":1,"trust":{},"known":known,"shift":[shift,86400],"goals":[],"essential":false,
		"home":home,"employer":""}
	for id in known: mind.trust[id]=75
	pack.instances.append({"id":name,"definition":identifier("person"),"x":x,"z":z,"mind":mind})

const ROLES=["west","east","who_w","who_e","seller"]
var anchors={}

func build(input):
	var m=input.duplicate(true)
	var labels_by_id={}
	for role in ROLES:
		var label=input[role]
		if not label is String or label.strip_edges()=="" or label.length()>32: return "Enter a display name (1-32 characters)."
		if anchors.has(role): m[role]=anchors[role]
		elif not label.is_valid_identifier() or label.length()>24: m[role]=role
		labels_by_id[m.world+":"+m[role].to_lower()]=label
	if labels_by_id.size()!=5: return "Use distinct permanent keys for settlements and residents."
	files={}
	ns=m.world
	for name in [ns,m.west,m.east,m.seller,m.who_w,m.who_e]:
		if name.length()>24 or not name.is_valid_identifier() or not name.left(1).to_lower() in "abcdefghijklmnopqrstuvwxyz": return "Use names starting with a letter, up to 24 letters, digits or underscores."
	if ns!=ns.to_lower(): return "World ID must be lowercase."
	if m.west.to_lower()==m.east.to_lower(): return "Give the towns different names."
	if m.cargo.strip_edges().is_empty(): return "Name the unique cargo."
	if not m.connected: return "Place both towns and gates, then connect the road."
	if m.left<10 or m.right>181 or m.left_gate<m.left+6 or m.right_gate>m.right-6 or m.stop<m.left_gate+5 or m.stop>m.right_gate-5: return "Order the markers from west to east. Leave 6 m by each plaza and 5 m by the barrier."
	var base=Records.read_json("res://addons/construction/road_base.json")
	var d={"schema":1,"road":identifier("road"),"barrier":identifier("barrier"),"towns":[],
		"origin":m.origin,"traveler":identifier(m.seller),"start":m.start,"price":m.price,
		"cargo":identifier("consignment"),"service":m.service}
	nav={"extent":[8,1],"ground":"899b68","geometry":[],"paint":[]}
	pack={"schema":1,"version":1,"id":ns,"requires":["core"],"instances":[],"definitions":base.definitions,
		"rules":base.rules,"road_design":m.duplicate(true)}
	pack.rules.navigation=nav
	pack.rules.journey=d
	for definition in pack.definitions:
		definition.id=identifier(definition.id)
		if definition.kind=="door": definition.label="Road gate"
	var labels=[]
	for i in 8:
		var cx=i*24+12
		labels.append(input.west if cx<=m.left_gate else input.east if cx>=m.right_gate else "Open road")
		nav.paint.append([cx,12,24,4.5,"bfaa80"])
		for z in [10.3,13.7]: nav.paint.append([cx,z,24,.14,"d6bf8f"])
		if cx>m.left_gate+6 and cx<m.right_gate-6:
			for x in [cx-7,cx+5]:
				for z in [3,21]:
					nav.geometry.append([x,z,.6,.6,2.4,0,"684833"])
					nav.geometry.append([x,z,2.6,2.6,3,1.8,"486b4c"])
					nav.geometry.append([x,z,1.6,1.6,1.6,4.8,"547a52"])
	for i in 2:
		var title=[m.west,m.east][i]
		var x=[m.left,m.right][i]
		var entrance=[m.left_gate,m.right_gate][i]
		var shopkeeper=identifier([m.who_w,m.who_e][i])
		var id=identifier(title)
		var bed=id+".bed"
		var shift=[m.shift_w,m.shift_e][i]
		var roof=["9f5440","365366","567150"][[m.tint_w,m.tint_e][i]]
		d.towns.append({"id":id,"x":x,"gate":id+".gate","resident":shopkeeper,"shift":shift})
		gate(entrance,id+".gate",roof)
		nav.paint.append([x,12,12,12,"cbb991"])
		for dx in [-3,3]:
			for z in [4,20]: house(x+dx,z,roof,"e2cb9c")
		pack.instances.append({"id":bed,"definition":identifier("bed"),"x":x,"z":7,"use":[x,9],
			"site":{"kind":"bed","stock":0,"cash":0,"open":true,"protected":false,"owner":"","staff":"","hours":[0,86400]}})
		resident(shopkeeper,x,16,bed,"merchant",m.purse,[d.traveler],shift)
	gate(m.stop,d.barrier,"59443c")
	var home=d.towns[m.origin]
	resident(d.traveler,home.x,12,home.id+".bed","courier",3,[d.towns[1-m.origin].resident],d.start)
	var world={"schema":1,"id":ns,"title":m.west+" to "+m.east,"span":24,"extent":[8,1],"labels":[labels],
		"spawn":[home.x+(-4 if m.origin==0 else 4),14.5],"player":base.player,"sky":"acd6eb","ambient":"ede5ce","fog":"d0e3df"}
	catalog=preload("res://life/sheets.gd").read("builtin_road_defaults")
	catalog.title=world.title
	catalog.layers.append({"id":ns,"version":1,"items":[{"id":identifier("goods"),"name":m.cargo,"limit":1}]})
	catalog.instances[d.cargo]={"bag":d.traveler,"item":identifier("goods"),"count":1}
	for role in ROLES:
		if m[role]!=input[role]:
			world.names=labels_by_id
			world.title=input.west+" to "+input.east
	var issue=WorldIndex.new().load_packs([Records.read_json("res://packs/core.json"),pack],24,Vector2i(8,1))
	if issue: return issue
	issue=Sim.new().setup(pack,catalog)
	if issue: return issue
	if m.price>m.purse: return "Buyer needs enough coins for the sale."
	files=preload("res://addons/construction/settlement.gd").compile_recipe({"world":world,"pack":pack,"rooms":[]})
	files["res://packs/"+ns+".rpg.json"]=JSON.stringify(catalog,"  ",false)+"\n"
	return ""

func publish(previous):
	if not files: return "Validate the design first."
	var changed=[]
	for path in files:
		if FileAccess.file_exists(path):
			var existing=FileAccess.get_file_as_string(path)
			if existing==files[path]: continue
			if previous.get(path)!=existing: return "Existing edits protected. Use a new world ID or reopen this design."
		elif previous.has(path): return "A source file was removed. Reopen this design."
		changed.append(path)
	for path in changed:
		var target=ProjectSettings.globalize_path(path)
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		var f=FileAccess.open(target+".pending",FileAccess.WRITE)
		if not f: return "Could not stage "+path
		f.store_string(files[path])
		f.close()
		if FileAccess.get_file_as_string(target+".pending")!=files[path]: return "Stage check failed."
	for path in changed:
		var target=ProjectSettings.globalize_path(path)
		if not SaveCommit.new().publish(target+".pending",target): return "Publish failed at "+path
	return ""
