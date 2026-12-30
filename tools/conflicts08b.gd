extends SceneTree
const Sim=preload("res://life/sim.gd")
const Graph=preload("res://life/story.gd")
var sim=Sim.new()
var story=Graph.new()
var fail=0

func check(ok,label):
	if not ok:
		fail+=1
		printerr("FAIL ",label)
	else: print("PASS ",label)

func row(d,id):
	return d.nodes.filter(func(n): return n.id==id)[0]

func _initialize():
	var w=preload("res://town/records.gd").new()
	var d=Graph.read("res://stories/flux.json")
	check(not w.open("vale") and not sim.setup(w.find_pack("vale")) and not story.prepare(sim,d),"bind")
	var source=sim.position("vale:iris")
	var before=story.snapshot()
	for edit in ["cycle","dangling","ambiguous","reward chat","spliced","unknown owner","branch"]:
		var bad=d.duplicate(true)
		var first=row(bad,"flux:finish")
		match edit:
			"cycle":
				first.test=6
				first.ref="array:finish"
			"dangling": row(bad,"array:finish").ref="ghost:action"
			"ambiguous": row(bad,"array:accept").title=row(bad,"flux:accept").title
			"reward chat":
				var line=row(bad,"flux:gossip")
				line.effect=1
				line.amount=1
				line.target="vale:iris"
			"spliced": first.dest="array:end"
			"unknown owner": bad.quests.pop_back()
			"branch":
				first.test=6
				first.ref="flux:accept"
				first.source="flux:offer"
				var alt=first.duplicate()
				alt.source="flux:active"
				alt.id="flux:alt"
				alt.title="Other exit"
				bad.nodes.append(alt)
		var reason=story.prepare(sim,bad)
		check(reason!="" and story.snapshot()==before,edit+" / "+reason)
	for i in 10: check(story.attempt("flux:gossip",source,true)=="Ready" and story.snapshot()==before,"chat")
	check(story.attempt("flux:accept",source,true)=="Ready","first offer")
	check(story.attempt("array:accept",source,true)=="Ready","other offer")
	check(sim.inventory.transfer("player","player","vale:locker","vale:token",1),"store shared meter")
	check(story.attempt("flux:finish",source,true)!="Ready","requires item in hand")
	check(sim.inventory.transfer("player","vale:locker","player","vale:token",1),"retrieve")
	check(sim.inventory.transfer_balance("vale:iris","vale:iris","player","cash",2),"finite supply")
	check(story.attempt("flux:finish",source,true)=="Ready","last funded payment")
	var saved=story.snapshot()
	var hash_before=sim.digest()
	check(story.attempt("array:finish",source,true)!="Ready" and saved==story.snapshot() and hash_before==sim.digest(),"failed same-tick effect")
	check(sim.inventory.transfer_balance("player","player","vale:iris","cash",2),"fund")
	check(story.attempt("array:finish",source,true)=="Ready" and sim.state.rpg.wallet==6,"retry")
	var tamper=story.snapshot()
	tamper.log.reverse()
	check(story.candidate(tamper,0)==null,"reversed replay")
	print("CONFLICTS failures=",fail)
	quit(fail)
