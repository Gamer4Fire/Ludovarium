extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
var checks=0
var failed=0
var ledger=WorldLedger.new()
func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failed+=1

func possession():
	var doc=Story.read(OS.get_environment("LUDO_RECEIPTS")+"/carrying.json")
	var loc=Location.new()
	var graph=Story.new()
	var issue=loc.compile_document(doc.design,doc.story)
	check(not issue and not graph.prepare(loc.sim,doc.story),"Carrying "+issue)
	if issue: return
	var inv=loc.sim.inventory
	check(not inv.effects and not inv.state.rpg.has("fx"),"disabled")
	print("Disabled service absent and no saved effects")
	var pos=graph.point("harbor:lin")
	for leg in [["player","harbor:locker"],["harbor:locker","player"],["player",inv.equipment.GROUND],[inv.equipment.GROUND,"player"]]:
		check(graph.attempt("vellum:exam",pos)=="Ready" if leg[0]=="player" else graph.attempt("vellum:exam",pos)!="Ready",str(leg))
		check(inv.transfer("player",leg[0],leg[1],"vellum:b",1),"move")
		print("Carrying ",leg," ",graph.attempt("vellum:exam",pos))
	check(graph.attempt("vellum:exam",pos,true)=="Ready","recover")

func run_case(id,folder,read):
	var loc=Location.new()
	var graph=Story.new()
	var doc=Story.read(Location.path(id))
	var issue=loc.compile_document(doc.design,doc.story)
	check(not issue and not graph.prepare(loc.sim,doc.story),"compile "+issue)
	if issue: return
	var sim=loc.sim
	var inv=sim.inventory
	var fx=inv.effects
	var bank=Store.new(folder+"/"+id,1,loc.resolved.signature)
	bank.story=graph
	bank.simulation=sim
	var p="player"
	var npc="harbor:lin"
	var boost=fx.ids[1]
	var field=fx.stats[fx.rules[1][1]]
	var base=inv.effective(npc)[field]
	var delta=fx.rules[1][2]
	if not read:
		for edit in [[4,0,false],[4,1001,false],[4,-1001,false],[4,1000,true],[5,0,true],[5,-1,false],[5,1000000,true],[5,1000001,false],[5,1.5,false],[5,true,false],[6,1,false],[8,0,false],[8,17,false],[10,1000001,false],[9,"bad:ref",false]]:
			var variant=doc.design.duplicate(true)
			variant.effects.rows[4][edit[0]]=edit[1]
			issue=Location.new().compile_document(variant,doc.story)
			check(issue.is_empty()==edit[2],str(edit)+" "+issue)
			print(id," boundary ",edit," ",issue)
		var reduced=doc.design.duplicate(true)
		reduced.erase("equipment")
		reduced.effects.rows.remove_at(3)
		var independent=Location.new()
		var outcome=independent.compile_document(reduced,doc.story)
		check(not outcome,"effects without authored gear "+outcome)
		if not outcome:
			var plain=independent.sim.inventory
			check(plain.effects.request(plain,boost,p,p,1),"independent application")
			check(plain.effects.request(plain,boost,p,p,1,true),"independent cancellation")
		for amount in [0,10000,-1,10001]:
			var sample=doc.design.duplicate(true)
			sample.effects.rows[1][3]=amount
			var ok=Location.new().compile_document(sample,doc.story).is_empty()
			check(ok==(amount in [0,10000]),"resistance range")
		var raw=JSON.stringify(loc.Sim.integers(doc.duplicate(true)))
		var token=","+str(fx.rules[1][3])+",0,"
		check(token in raw and Story.Records.parse_source(raw.replace(token,",9.00000000000000001,0,"),"save")==null,"fractional token")
		var item=fx.origins[0]
		check(inv.dispose(item,"drop"),"drop supply")
		var empty=sim.digest()
		check(not fx.request(inv,fx.ids[0],p,p,1) and not fx.request(inv,fx.ids[2],p,p,1,false,Vector3(500,0,500)) and empty==sim.digest(),"item and site access")
		check(inv.transfer(p,inv.equipment.GROUND,p,item,inv.state.rpg.stacks[item].count),"recover supplies")
		check(fx.request(inv,boost,p,npc,1),"player source")
		check(fx.request(inv,boost,npc,npc,2),"npc source")
		check(inv.effective(npc)[field]==base+2*delta,"stack")
		var before=sim.digest()
		check(not fx.request(inv,boost,p,npc,2) and not fx.request(inv,boost,"missing",npc,3) and not fx.request(inv,boost,p,"missing",3),"bad targets")
		check(not fx.request(inv,boost,p,npc,2,true),"cancel other source")
		var immune=sim.state.sites[fx.origins[2]].pos
		check(not fx.request(inv,fx.ids[2],"harbor:bea","harbor:bea",3,false,Vector3(immune[0]*.01,0,immune[1]*.01)),"immunity")
		check(sim.digest()==before,"atomic rejection")
		check(fx.request(inv,boost,p,npc,1,true) and inv.effective(npc)[field]==base+delta,"cancel single source")
		sim.advance(60,false)
		check(fx.request(inv,boost,npc,npc,3),"refresh or stack")
		check(inv.effective(npc)[field]==base+(1 if fx.rules[1][5]==1 else 2)*delta,"stack policy")
		sim.advance(30,false)
		before=sim.digest()
		check(bank.save_state(ledger,90,sim.placement.spawn),"save "+bank.reason)
		for key in ["actors","rules"]:
			var stale=sim.state.duplicate(true)
			stale.rpg.fx[key].reverse()
			check(not sim.restore(stale) and sim.digest()==before,"stale ID table "+key)
		for k in [0,1,2,3,4]:
			var forged=sim.state.duplicate(true)
			forged.rpg.fx.entries[0][k]=1000001
			check(not sim.restore(forged) and sim.digest()==before,"corrupt entry "+str(k))
		bank.fault="partial"
		check(not bank.save_state(ledger,90,sim.placement.spawn) and sim.digest()==before,"partial")
		bank.fault="before_publish"
		check(not bank.save_state(ledger,90,sim.placement.spawn) and sim.digest()==before,"publication")
	else:
		check(bank.read_state(ledger),"fresh restore "+bank.reason)
	print("RESTORE ",id," ",sim.digest()," ",JSON.stringify(sim.state.rpg.fx))
	var cost=fx.pools[fx.rules[1][7]]
	var remaining=sim.state.rpg.actors[p].current[cost]
	check(inv.change(p,cost,-remaining),"deplete")
	var zero=sim.digest()
	check(not fx.request(inv,boost,p,p,4) and zero==sim.digest(),"insufficient cost")
	for i in (310 if read else 1): sim.advance(1 if read else 310,read)
	check(inv.effective(npc)[field]==base and sim.state.rpg.fx.entries.is_empty(),"offscreen expiration")
	print("FINAL ",id," ",sim.digest())

func _initialize():
	var a=OS.get_cmdline_user_args()
	if a[1]=="write": possession()
	for id in ["thorns","quarantine"]: run_case(id,a[0],a[1]=="read")
	print("EFFECT CASES failures=",failed," checks=",checks)
	quit(int(failed!=0))
