@tool
extends RefCounted
# Data-only additive rules. Neither formulas nor overrides execute scripts.
const PLAYER="player"
var state
var reserved={}
var managed_slots={}
var regional=false
var storage=Callable()
var postings=LifePlanner.new()
var schema
var definitions={}
var bags={}
var roles={}
var signature=""
var seed={}

static func number(n,low=0,high=1000000):
	return (n is int or n is float) and n>=low and n<=high and n==floor(n)

static func key(id):
	return id is String and id.length()<96 and id.get_slice_count(":")==2 and id.get_slice(":",0).is_valid_identifier() and id.get_slice(":",1).is_valid_identifier()

static func read(id):
	var path="res://packs/"+id+".rpg.json"
	if FileAccess.file_exists(path):
		var text=FileAccess.get_file_as_string(path)
		return JSON.parse_string(text) if LifePlanner.new().validate_source(text,"content") else null
	# Unextended settlements still use the same food and currency transactions.
	return {"schema":1,"title":"Settlement","attributes":{"Endurance":5},"skills":{"Trade":1},
		"derived":{"Health":{"base":10,"terms":{"Endurance":2}}},"pools":["Health"],
		"actors":{},"containers":{},"instances":{},"layers":[{"id":"base","version":1,"items":[
		{"id":"base:meal","name":"Meals","slot":"food","limit":1000000},
		{"id":"base:coin","name":"Coins","slot":"cash","limit":1000000}]}]}

func configure(s,data):
	if state!=null: return "Inventory already bound"
	state=s
	if not data is Dictionary or data.get("schema")!=1 or not data.get("title") is String: return "Missing RPG schema"
	if data.keys().any(func(k): return k not in ["schema","instances","attributes","actors","derived","title","pools","layers","skills","containers"]): return "Unknown RPG field"
	for field in ["attributes","skills","derived","actors","containers","instances"]:
		if not data.get(field) is Dictionary or data[field].size()>256: return "Invalid "+field
	if not data.get("layers") is Array or data.layers.size()>32 or not data.get("pools") is Array: return "Expected RPG layers and pools"
	schema=data
	signature=JSON.stringify(data,"",true,true).sha256_text()
	var layers=[]
	for layer in data.layers:
		if not layer is Dictionary or not layer.get("id") is String or not layer.id.is_valid_identifier() or layer.id in layers or not number(layer.get("version"),1) or not layer.get("items") is Array: return "Invalid layer"
		layers.append(layer.id)
		var seen={}
		for item in layer.items:
			if not item is Dictionary or not key(item.get("id")) or item.id.begins_with("split:") or item.id in seen or not item.get("name") is String or item.name.is_empty() or not number(item.get("limit"),1): return "Invalid item"
			seen[item.id]=true
			if not item.get("override",false) is bool or item.get("override",false)!=definitions.has(item.id): return "Explicit override required for "+item.id
			if item.id in definitions:
				if item.get("slot")!=definitions[item.id].get("slot") or (item.limit==1)!=(definitions[item.id].limit==1): return "Incompatible item override"
			elif item.id.get_slice(":",0)!=layer.id: return "Wrong item namespace"
			definitions[item.id]=item
	if definitions.size()>512: return "Too many items"
	for id in definitions:
		var d=definitions[id]
		if d.has("slot"):
			if d.slot not in ["food","cash"] or d.slot in roles or d.limit!=1000000: return "Invalid fixed stack"
			roles[d.slot]=id
	if roles.size()!=2: return "Missing food or currency"
	var defaults={}
	for group in [data.attributes,data.skills]:
		for name in group:
			if not name.is_valid_identifier() or name in defaults or not number(group[name],0,1000): return "Invalid stat "+name
			defaults[name]=int(group[name])
	for name in data.derived:
		var rule=data.derived[name]
		if name in defaults or not name.is_valid_identifier() or not rule is Dictionary or not number(rule.get("base"),-100000) or not rule.get("terms") is Dictionary: return "Invalid formula"
		for stat in rule.terms:
			if stat not in defaults or not number(rule.terms[stat],-100,100): return "Invalid formula term "+stat
	for name in data.pools:
		if not name in data.derived or data.pools.count(name)!=1: return "Invalid pool"
	seed={"schema":1,"signature":signature,"serial":0,"actors":{},"stacks":{},"wallet":0,"supplies":{}}
	for id in [PLAYER]+s.people.keys():
		bags[id]={"owner":id,"protected":false}
		var stats=defaults.duplicate()
		var edits=data.actors.get(id,{})
		if not edits is Dictionary: return "Invalid actor"
		for name in edits:
			if name not in defaults or not number(edits[name],0,1000): return "Unknown stat "+name
			stats[name]=int(edits[name])
		var actor={"stats":stats,"current":{}}
		var values=derive(stats)
		for name in data.pools:
			if values[name]<1 or values[name]>1000000: return "Invalid pool maximum"
			actor.current[name]=values[name]
		seed.actors[id]=actor
	for id in data.actors:
		if id not in seed.actors: return "Unknown actor "+id
	for id in s.sites:
		bags[id]={"owner":s.sites[id].owner,"protected":s.sites[id].protected}
	for id in data.containers:
		var c=data.containers[id]
		if not key(id) or id in bags or not c is Dictionary or c.get("owner") not in seed.actors or not number(c.get("capacity"),1,256): return "Invalid container "+id
		bags[id]={"owner":c.owner,"protected":false,"capacity":int(c.capacity)}
		seed.supplies[id]={"food":0,"cash":0}
	for uid in data.instances:
		var row=data.instances[uid]
		if not key(uid) or uid in definitions or uid.begins_with("split:") or not row is Dictionary or not row.has_all(["item","bag","count"]) or not number(row.count,1): return "Invalid instance "+uid
		seed.stacks[uid]={"item":row.item,"bag":row.bag,"count":int(row.count)}
	if not valid(seed): return "Invalid instance, stack limit or capacity"
	state.rpg=seed.duplicate(true)
	return ""

func derive(stats):
	var values={}
	for k in schema.derived:
		var rule=schema.derived[k]
		var value=int(rule.base)
		for stat in rule.terms: value+=int(stats[stat])*int(rule.terms[stat])
		values[k]=value
	return values

func valid(r,fresh={},clamp_current=false,at=-1):
	if not r is Dictionary or r.get("schema")!=1 or r.get("signature")!=signature or not number(r.get("serial"),0,9007199254740000) or not number(r.get("wallet")): return false
	for field in ["actors","supplies","stacks"]:
		if not r.get(field) is Dictionary: return false
	for field in ["actors","supplies"]:
		if r[field].size()!=seed[field].size() or not r[field].has_all(seed[field].keys()): return false
	for id in r.supplies:
		var b=r.supplies[id]
		if not b is Dictionary or b.size()!=2 or not number(b.get("food")) or not number(b.get("cash")): return false
		if equipment and id in [equipment.GROUND,equipment.RETIRED] and (b.food!=0 or b.cash!=0): return false
	for id in r.actors:
		var a=r.actors[id]
		if not a is Dictionary or a.size()!=2 or not a.get("stats") is Dictionary or not a.get("current") is Dictionary or a.stats.size()!=seed.actors[id].stats.size() or not a.stats.has_all(seed.actors[id].stats.keys()) or a.current.size()!=schema.pools.size(): return false
		for v in a.stats.values():
			if not number(v,0,1000): return false
		var values=derive(a.stats)
		for name in schema.pools:
			if not number(values[name],1) or not number(a.current.get(name),0,1000000 if equipment else values[name]): return false
	if growth and not growth.evaluate(r): return false
	var totals={}
	var used={}
	if r.stacks.size()>1024: return false
	for uid in r.stacks:
		if not uid is String or uid in definitions: return false
		var row=r.stacks[uid]
		if not row is Dictionary or not row.get("item") in definitions or not row.get("bag") in bags: return false
		if equipment and row.item in equipment.items:
			if row.size()!=5 or not number(row.get("condition"),0,10000) or not number(row.get("worn"),0,1) or (row.worn and not row.bag in equipment.assigned): return false
			if uid in seed.stacks and seed.stacks[uid].condition!=row.condition: return false
		elif row.size()!=3 or (equipment and row.bag in [equipment.GROUND,equipment.RETIRED]): return false
		var d=definitions[row.item]
		if d.has("slot") or not number(row.get("count"),1,d.limit): return false
		if uid in seed.stacks:
			if row.item!=seed.stacks[uid].item: return false
		elif d.limit==1 or not uid.begins_with("split:") or not uid.substr(6).is_valid_int() or uid!="split:"+str(int(uid.substr(6))) or int(uid.substr(6))>r.serial or int(uid.substr(6))<1: return false
		var category=row.item+"#"+str(int(row.get("condition",0)))
		totals[category]=totals.get(category,0)+int(row.count)
		used[row.bag]=used.get(row.bag,0)+1
		if used[row.bag]>bags[row.bag].get("capacity",1024): return false
	for uid in seed.stacks:
		var row=seed.stacks[uid]
		if definitions[row.item].limit==1 and uid not in r.stacks: return false
		var category=row.item+"#"+str(int(row.get("condition",0)))
		totals[category]=totals.get(category,0)-int(row.count)
	if seed.has("used"):
		if not r.get("used") is Dictionary or r.used.size()>seed.stacks.size(): return false
		for key in r.used:
			if not key in totals or not number(r.used[key],1,1024000000) or not key.get_slice("#",0) in effects.consumables: return false
			totals[key]+=int(r.used[key])
	elif r.has("used"): return false
	for n in totals.values():
		if n!=0: return false
	var projection={}
	if effects:
		var t=state.tick if at==-1 else at
		projection=effects.evaluate(r,t,t,[0,0,0,0,0])
		if not projection: return false
	return equipment.validate(r,fresh,clamp_current,projection,effects) if equipment else true

func change(id,name,delta):
	if not id in state.rpg.actors or not number(delta,-1000000) or delta==0: return false
	var a=state.rpg.actors[id]
	if name in a.current:
		var v=a.current[name]+int(delta)
		if not number(v,0,(equipment.views[id].maxima if equipment else derive(a.stats))[name]): return false
		if effects and id in effects.protection and effects.pools[effects.health_index]==name:
			if (effects.protection[id]==1 and not a.current[name]) or (effects.protection[id]==3 and not v):return false
			a.current[name]=v
			var sim=effects.spatial.get_ref()
			sim.melee.reconcile(sim)
		else:a.current[name]=v
	elif name in a.stats:
		if equipment or (growth and id==PLAYER): return false
		var v=a.stats[name]+int(delta)
		if not number(v,0,1000): return false
		var candidate=a.stats.duplicate()
		candidate[name]=v
		var values=derive(candidate)
		for pool in schema.pools:
			if not number(values[pool],1): return false
		a.stats=candidate
		for pool in schema.pools: a.current[pool]=mini(a.current[pool],values[pool])
	else: return false
	return true

# Fixed stacks have one address per container, including in legacy saves.
# Return the actual dictionary and field. There are no replicated balances.
func _slot(bag,role):
	if bag==PLAYER: return [state,"player_food"] if role=="food" else [state.rpg,"wallet"]
	if bag in state.people: return [state.people[bag],role]
	if bag in state.sites: return [state.sites[bag],"stock" if role=="food" else "cash"]
	return [state.rpg.supplies[bag],role]

func balance(bag,role):
	if bag not in bags or role not in roles: return null
	var ref=_slot(bag,role)
	return ref[0][ref[1]]

func inspect(bag):
	if not bag in bags: return {}
	var result={"owner":bags[bag].owner,"instances":{},"balances":{}}
	if bag in state.rpg.actors:
		var a=state.rpg.actors[bag]
		result.stats=a.stats.duplicate()
		result.derived=derive(a.stats)
		if equipment:
			result.earned=result.stats
			result.stats=equipment.views[bag].stats.duplicate()
			result.derived=equipment.views[bag].maxima.duplicate()
			result.grams=equipment.views[bag].grams
		result.current=a.current.duplicate()
	for role in roles:
		result.balances[role]={"definition":roles[role],"count":balance(bag,role)}
	for uid in state.rpg.stacks:
		var row=state.rpg.stacks[uid]
		if row.bag==bag: result.instances[uid]=row.duplicate()
	return result

func _authorized(actor,src,dst,n):
	if effects and effects.protection:
		var sim=effects.spatial.get_ref()
		for id in [actor,src,dst]:
			if sim.melee.down(sim,id):return false
	if not actor in state.rpg.actors or not src in bags or not dst in bags or src==dst or not number(n,1): return false
	if bags[src].owner!=actor or bags[src].protected or bags[dst].protected: return false
	for id in [src,dst]:
		if id in state.sites and not state.sites[id].open: return false
	return true

# Slot names and instance IDs have separate entry points. A definition
# only describes an item and can never select a stack for transfer.
func transfer_balance(actor,src,dst,role,n):
	if equipment and (src in [equipment.RETIRED,equipment.GROUND] or dst in [equipment.RETIRED,equipment.GROUND]): return false
	if not role is String or not role in roles or not _authorized(actor,src,dst,n): return false
	if regional:
		return storage.is_valid() and storage.call(state,actor,src,dst,role,int(n))
	return _exchange([[src,dst,role,n]])

func transfer(actor,src,dst,uid,n):
	if not uid is String or uid in reserved or uid in definitions or not _authorized(actor,src,dst,n): return false
	if equipment:
		if src==equipment.RETIRED or dst==equipment.RETIRED: return false
		if equipment.GROUND in [src,dst] and state.rpg.stacks.get(uid,{}).get("item") not in equipment.items: return false
	return _move(src,dst,uid,n)

func _move(src,dst,uid,n,sale=0):
	if regional and (src in managed_slots or dst in managed_slots): return false
	var r=state.rpg.duplicate(true)
	var row=r.stacks.get(uid)
	if not row or row.bag!=src or n>row.count: return false
	if row.has("worn"): row.worn=0
	var left=int(n)
	var limit=definitions[row.item].limit
	for other in r.stacks.values():
		if other.bag!=dst or other.item!=row.item or other.get("condition")!=row.get("condition"):  continue
		var amount=mini(left,limit-other.count)
		other.count+=amount
		left-=amount
		if not left: break
	row.count-=int(n)
	if not row.count: r.stacks.erase(uid)
	if left:
		if row.count:
			r.serial+=1
			uid="split:"+str(r.serial)
		r.stacks[uid]=row.duplicate()
		r.stacks[uid].bag=dst
		r.stacks[uid].count=left
	var funds=[]
	if sale:
		funds=postings.posting(balance(dst,"cash"),r.wallet,sale,false)
		if not funds: return false
		r.wallet=funds[1]
	if not commit_items(r): return false
	if sale: state.people[dst].cash=funds[0]
	touch(src,dst)
	return true

func commit_items(r):
	var fresh={}
	if not valid(r,fresh,true): return false
	state.rpg=r
	if equipment: equipment.bind(fresh)
	return true

func wear(actor,uid,on,replace=""):
	if not equipment or actor not in equipment.assigned or not on is bool or not uid is String or not replace is String: return false
	var r=state.rpg.duplicate(true)
	var row=r.stacks.get(uid)
	if not row or row.bag!=actor or not row.has("worn") or row.worn==int(on): return false
	if replace:
		var old=r.stacks.get(replace)
		if not on or not old or old.bag!=actor or not old.get("worn",0): return false
		old.worn=0
	row.worn=int(on)
	return commit_items(r)

func dispose(uid,mode,buyer=""):
	if not equipment or not uid is String or uid in reserved: return false
	var row=state.rpg.stacks.get(uid)
	if not row or row.bag!=PLAYER or row.item not in equipment.items: return false
	match mode:
		"drop": return transfer(PLAYER,PLAYER,equipment.GROUND,uid,row.count)
		"retire": return _move(PLAYER,equipment.RETIRED,uid,row.count)
		"sell":
			if buyer not in state.people or not _authorized(PLAYER,PLAYER,buyer,row.count): return false
			var price=equipment.items[row.item].price*row.count
			if price<1 or price>1000000 or balance(buyer,"cash")<price or state.rpg.wallet>1000000-price: return false
			return _move(PLAYER,buyer,uid,row.count,price)
	return false

func touch(src,dst):
	for id in [src,dst]:
		if id in state.people: state.people[id].rev+=1
		elif id in state.sites: state.sites[id].rev+=1

# Called by the simulation only after lease, access and interaction checks.
var growth
var equipment
var old_location=""
var prior_mod=""
var custom={}
var declared_items=[]
var effects

func fungible():
	var values=[]
	for id in definitions:
		if definitions[id].limit>1 and not definitions[id].has("slot"): values.append(id)
	return values

# Legacy stack references describe their original archetype even after merging.
func item_reference(key):
	if key in seed.stacks:
		var id=seed.stacks[key].item
		return id if definitions[id].limit>1 else key
	return key

func consume(r,owner,item,n):
	if not effects or item not in effects.consumables or not n is int: return false
	var ids=[]
	for uid in r.stacks:
		var row=r.stacks[uid]
		if row.bag==owner and row.item==item and not uid in reserved and not row.get("worn",0): ids.append(uid)
	ids.sort()
	var plan=effects.core.debit(ids.map(func(uid):return r.stacks[uid].count),n)
	if not plan: return false
	for i in plan.size():
		if not plan[i]: continue
		var row=r.stacks[ids[i]]
		var key=item+"#"+str(int(row.get("condition",0)))
		r.used[key]=r.used.get(key,0)+plan[i]
		row.count-=plan[i]
		if not row.count: r.stacks.erase(ids[i])
	return true

func quantity(owner,ref):
	# Raw instance queries never follow retired stacks. Legacy content is bound at compile time.
	var total=0
	for uid in state.rpg.stacks:
		var row=state.rpg.stacks[uid]
		if row.bag==owner and (row.item==ref or uid==ref): total+=int(row.count)
	return total

func display(key):
	if key in definitions: return definitions[key].name
	var row=seed.stacks.get(key)
	if row: return definitions[row.item].name
	if growth:
		var id=growth.names.find_key(key)
		if id: return growth.labels[id]
		if growth.labels.has(key): return growth.labels[key]
	return key

func stat_key(name):
	return custom.get(name,["sheet:"+name,0])[0]

func stat_name(key):
	if not key.contains(":"): return key
	var name=key.get_slice(":",1)
	return name if stat_key(name)==key else ""

func effective(id):
	var a=state.rpg.actors[id]
	return equipment.views[id].stats if equipment else a.stats

var policy
func settle(actor,target,food,cash):
	if policy and actor==PLAYER and (target in policy.properties or not policy.allowed(target)): return false
	if not actor in state.rpg.actors or not target in bags: return false
	if target in state.sites and bags[target].owner not in ["",actor]: return false
	if target not in state.sites and (cash or target not in state.people): return false
	var legs=[]
	if food>0: legs.append([target,actor,"food",food])
	if food<0: legs.append([actor,"","food",-food])
	if cash>0: legs.append([target,actor,"cash",cash])
	if cash<0: legs.append([actor,target,"cash",-cash])
	return _exchange(legs)

func _exchange(legs):
	if regional: return false
	var writes=[]
	var seen={}
	for leg in legs:
		var src=leg[0]
		var dst=leg[1]
		var role=leg[2]
		var n=leg[3]
		if src in managed_slots or dst in managed_slots: return false
		if role in seen or role not in roles or src==dst or src not in bags or bags[src].protected or not number(n,1): return false
		seen[role]=true
		if dst!="" and (dst not in bags or bags[dst].protected): return false
		var leg_result=postings.posting(balance(src,role),balance(dst,role) if dst!="" else 0,int(n),dst=="")
		if leg_result.is_empty(): return false
		writes.append(_slot(src,role)+[leg_result[0]])
		if dst!="": writes.append(_slot(dst,role)+[leg_result[1]])
	for write in writes: write[0][write[1]]=write[2]
	if legs: touch(legs[0][0],legs[0][1])
	return true

# Authored local payments share the same two-sided posting and revision path.
func reward(payer,amount):
	if regional or payer not in state.people or not number(amount,1,1000): return false
	return _exchange([[payer,PLAYER,"cash",int(amount)]])
