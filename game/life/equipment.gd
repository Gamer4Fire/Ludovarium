@tool
extends RefCounted
const Sheets=preload("res://life/sheets.gd")
const Sim=preload("res://life/sim.gd")
const KINDS=["Anatomy profile","Slot","Archetype","Occupies slot","Stat bonus","Instance","Assign profile","Minimum earned stat"]
const SHAPES=["No attachment","Padded coat","Breastplate","Hood","Breathing pack","Visor","Belt"]
const BONES=["B-chest","B-head","B-spine","B-hips","B-neck"]
const RIGS=["Runner","Walker"]
const GROUND="storage:ground"
const RETIRED="storage:retired"
var core=OutfitRules.new()
var profiles={}
var slots={}
var items={}
var assigned={}
var labels={}
var fields=[]
var titles={}
var caps={}
var formulas=[]
var outputs=[]
var actors=[]
var max_bonus={}
var views={}
var serial=0
var rig_types={}
var anchors={}

func collect(sim,world):
	var inv=sim.inventory
	fields=inv.seed.actors.player.stats.keys()
	actors=inv.seed.actors.keys()
	for actor in actors:
		var scene=world.player_scene if actor=="player" else world.scenes[world.index.lookup(actor).definition]
		rig_types[actor]=scene.resource_path.get_file().get_basename()
		var rig=rig_types[actor]
		if rig in RIGS and not rig in anchors:
			var root=scene.instantiate()
			var nodes=root.find_children("*","Skeleton3D",true,false)
			anchors[rig]=BONES.filter(func(b):return nodes.size()==1 and nodes[0].find_bone(b)>=0)
			root.free()
	for key in fields:
		titles[key]=inv.display(key)
		caps[key]=1000
		labels[inv.stat_key(key)]=inv.growth.labels.get(inv.stat_key(key),key) if inv.growth else key
	if inv.growth:
		for r in inv.growth.source.rows:
			if r[0]==14: caps[inv.stat_name(r[1])]=r[3]
	outputs=inv.schema.derived.keys()
	for key in outputs:
		var formula=inv.schema.derived[key]
		var terms=[]
		for name in formula.terms: terms.append([fields.find(name),int(formula.terms[name])])
		formulas.append([[int(formula.base),int(key in inv.schema.pools)],terms])

func setup(sim,world,data):
	if not data is Dictionary or data.size()!=2 or data.get("version")!=1 or not data.get("rows") is Array or not data.rows or data.rows.size()>192 or not Sim.discrete(data): return "Equipment v1 expects 1–192 rows"
	var inv=sim.inventory
	collect(sim,world)
	var rows=Sim.integers(data.rows.duplicate(true))
	var seen={}
	for bag in [GROUND,RETIRED]:
		if bag in inv.bags: return "Reserved store "+bag
		inv.bags[bag]={"owner":"player","protected":false}
		inv.seed.supplies[bag]={"food":0,"cash":0}
	for r in rows:
		if not r is Array or r.size()<3 or not r[0] is int or r[0]<0 or r[0]>=KINDS.size() or r.size()!=[4,7,8,3,4,7,3,4][r[0]] or not r[1] is String or not r[2] is String: return "Malformed equipment row / "+str(r)
		if r[0] in [0,1,2,5]:
			var key=r[1]
			if not Sheets.key(key) or key.begins_with("split:") or key in seen or key in inv.bags or key in inv.definitions or key in inv.seed.stacks or key in labels or (inv.growth and key in inv.growth.keys) or (sim.society and key in sim.society.keys): return "Missing or duplicate equipment identity / "+key
			seen[key]=true
		if r[0] in [0,2]:
			if not r[2].strip_edges() or r[2].length()>48: return "Enter a display name for "+r[1]
			labels[r[1]]=r[2]
		match r[0]:
			0:
				if not Sheets.number(r[3],1,3) or profiles.size()>=32: return "Select compatible skeletons / "+r[1]
				profiles[r[1]]=r[3]
			2:
				if not Sheets.number(r[3]) or not Sheets.number(r[4]) or not Sheets.number(r[5],1) or not Sheets.number(r[6],0,SHAPES.size()-1) or not r[7] is String or r[7].length()!=6 or not Color.html_is_valid(r[7]): return "Invalid grams, value, stack limit or visual / "+r[1]
				var d={"name":r[2],"grams":r[3],"price":r[4],"limit":r[5],"shape":r[6],"color":r[7],"slots":[],"bonuses":{},"requires":{}}
				items[r[1]]=d
				inv.definitions[r[1]]=d
	for r in rows:
		if r[0]==1:
			if r[2] not in profiles or not Sheets.number(r[3],0,31) or not Sheets.number(r[4],0,7) or not Sheets.number(r[5],0,1) or not r[6] in BONES: return "Invalid anatomy, zone, layer or anchor / "+r[1]
			for bit in RIGS.size():
				var rig=RIGS[bit]
				if rig in anchors and profiles[r[2]] & (1<<bit) and r[6] not in anchors[rig]: return "Missing "+r[6]+" on "+rig
			for slot in slots.values():
				if slot.slice(2,5)==r.slice(2,5): return "Duplicate anatomy zone and layer / "+r[1]
			slots[r[1]]=r
		if r[0]==6:
			if not r[1] in actors or r[1] in assigned or not r[2] in profiles: return "Invalid profile assignment / "+r[1]
			var index=RIGS.find(rig_types[r[1]])
			if index<0 or not (profiles[r[2]] & (1<<index)): return "Incompatible rig / "+r[1]+" / "+rig_types[r[1]]
			assigned[r[1]]=r[2]
	for r in rows:
		var id=r[1]
		if r[0] in [3,4,7] and not id in items: return "Unknown archetype "+id
		match r[0]:
			3:
				var d=items[id]
				if not r[2] in slots or d.limit!=1 or r[2] in d.slots or d.slots.size()>=8: return "Choose unique slots and a non-stackable item / "+id
				var slot=slots[r[2]]
				for other in d.slots:
					var prior=slots[other]
					if prior[2]!=slot[2] or (prior[3]==slot[3] and (prior[5] or slot[5])): return "Contradictory slot combination / "+id
				d.slots.append(r[2])
			4,7:
				var name=inv.stat_name(r[2])
				var values=items[id].bonuses if r[0]==4 else items[id].requires
				if not name in fields or not r[2].contains(":") or name in values or values.size()>=32 or not Sheets.number(r[3],1,1000): return "Invalid stat, bonus or minimum / "+str(r)
				values[name]=r[3]
			5:
				if not r[2] in items or not r[3] is String or not r[3] in inv.bags or inv.bags[r[3]].protected or r[3] in [RETIRED,GROUND] or not Sheets.number(r[4],1,items[r[2]].limit) or not Sheets.number(r[5],0,10000) or not Sheets.number(r[6],0,1): return "Invalid owner, quantity, integrity or worn flag / "+id
				inv.seed.stacks[id]={"item":r[2],"bag":r[3],"count":r[4],"condition":r[5],"worn":r[6]}
	for id in items:
		var d=items[id]
		if not d.slots and (d.bonuses or d.requires): return "Choose an occupied slot before attaching a stat rule / "+id
		if d.slots and assigned.get("player")==slots[d.slots[0]][2]:
			for name in d.bonuses:
				var key=inv.stat_key(name)
				max_bonus[key]=max_bonus.get(key,0)+d.bonuses[name]
	var fresh={}
	if not inv.valid(inv.seed,fresh,true): return "Invalid starting equipment. Check owner, rig, overlapping layers, broken gear and capacity."
	inv.state.rpg=inv.seed.duplicate(true)
	bind(fresh)
	return ""

func project(r,actor,temporary=[]):
	var profile=profiles.keys().find(assigned.get(actor,""))+1
	var a=r.actors[actor]
	var stats=[]
	for key in fields: stats.append([int(a.stats[key]),caps[key],temporary[stats.size()] if temporary else 0])
	var kit=[]
	for uid in r.stacks:
		var row=r.stacks[uid]
		if row.bag!=actor or not row.item in items: continue
		var d=items[row.item]
		var occupied=[]
		var bonuses=[]
		for k in d.slots:
			var s=slots[k]
			occupied.append([profiles.keys().find(s[2])+1,s[3],s[4],s[5]])
		for key in d.bonuses: bonuses.append([fields.find(key),d.bonuses[key]])
		if row.worn:
			for key in d.requires:
				if a.stats[key]<d.requires[key]: return {}
		kit.append([[kit.size(),actors.find(actor),d.grams,d.price,int(row.count),d.limit,int(row.condition),int(row.worn)],occupied,bonuses])
	var v=core.resolve([actors.find(actor),profile],stats,formulas,kit)
	if not v: return {}
	v.stats={}
	v.maxima={}
	for i in fields.size(): v.stats[fields[i]]=v.effective[i]
	for i in outputs.size(): v.maxima[outputs[i]]=v.derived[i]
	return v

func bind(fresh):
	views=fresh
	serial+=1

func validate(r,fresh,clamp_current,projection={},effects=null):
	for id in actors:
		var temporary=projection.bonus[effects.people.find(id)] if effects else []
		var v=project(r,id,temporary)
		if not v: return false
		if effects:
			v.temporary=temporary
			v.due=projection.due
		for k in r.actors[id].current:
			if not k in v.maxima: return false
			if r.actors[id].current[k]>v.maxima[k]:
				if not clamp_current: return false
				r.actors[id].current[k]=v.maxima[k]
		fresh[id]=v
	return true

func summary(id):
	var d=items[id]
	var text="%d g   %d coins"%[d.grams,d.price]
	for k in d.bonuses: text+="   +%d %s"%[d.bonuses[k],titles[k]]
	for k in d.requires: text+="   requires %s %d"%[titles[k],d.requires[k]]
	return text
