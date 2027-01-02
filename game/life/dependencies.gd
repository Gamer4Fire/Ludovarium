@tool
extends RefCounted
# One callback per bounded StoryGraph history. Never union mutually exclusive grants.
var nodes
var social=[]
var growth
var errors={}
var work=0
var locks={}

func validate(graph,sim):
	nodes=graph.rows()
	for item in sim.readings.values():
		if item.event and item.link:locks[item.event]=item
	if sim.society: social=sim.society.source.rows
	growth=sim.inventory.growth
	var code=graph.core.audit(blocked)
	if code==0: return ""
	if code==-5: return "Dependency validation budget exceeded. Split the quest graph."
	var ids=graph.core.issues().map(func(i):return nodes[i].id)
	var details=[]
	for id in ids:
		if id in errors: details.append(id+" / "+errors[id])
	return "Impossible prerequisite / "+", ".join(ids)+" / "+" / ".join(details)

func blocked(done):
	work+=(social.size()+nodes.size()+1)*(1+(growth.source.rows.size() if growth else 0))
	if work>4000000: return null
	var grants={}
	for i in done: grants[nodes[i].id]=true
	var ranks={}
	var enemies={}
	for r in social:
		if (r[0]==1 and r[1]=="player") or (r[0]==12 and r[1] in grants):
			ranks[r[2]]=maxi(ranks.get(r[2],0),r[3])
	# Relations can precede membership rows.
	for r in social:
		if r[0]==2 and r[3]==-100:
			if r[1] in ranks: enemies[r[2]]=r[1]
			if r[2] in ranks: enemies[r[1]]=r[2]
	var reasons={}
	for event in locks:
		var item=locks[event]
		if item.link not in grants:reasons[event]=item.label+" ("+item.id+") unlocks after "+item.link
	var pending={}
	for r in social:
		if r[0]==8 and ranks.get(r[2],0)<r[3]:
			reasons[r[1]]="needs rank %d in %s before this reply"%[r[3],r[2]]
		if r[0]==12:
			if r[2] in enemies: reasons[r[1]]="membership conflict "+r[2]+" with "+enemies[r[2]]
			if not r[1] in pending: pending[r[1]]=[]
			pending[r[1]].append(r[2])
	for r in social:
		if r[0]==2 and r[3]==-100:
			for id in pending:
				if r[1] in pending[id] and r[2] in pending[id]: reasons[id]="conflicting grants "+r[1]+" / "+r[2]
	if growth: growth.constraints(nodes,grants,reasons)
	var result=[]
	for i in nodes.size():
		var id=nodes[i].id
		if id in reasons:
			result.append(i)
			errors[id]=reasons[id]
	return result
