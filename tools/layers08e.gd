extends SceneTree
const Loc=preload("res://town/location.gd")
var errors=0
func expect(result,label):
	print("PASS " if result else "FAIL ",label.strip_edges())
	if not result: errors+=1

func _initialize():
	for slug in ["kettle","relay"]:
		var bundle=Loc.Story.read(Loc.path(slug))
		var loc=Loc.new()
		var error=loc.compile_document(bundle.design,bundle.story)
		expect(not error,slug+" "+error)
		if error: continue
		for key in ["fraction","negative","oversize","rotation","landing","floating","height","scale","blocked","missing","excess","ceiling"]:
			var d=bundle.design.duplicate(true)
			var incline=d.rows.filter(func(r):return r.asset in ["Ramp","Stairs"])[0]
			var deck=d.rows.filter(func(r):return r.asset=="Deck")[0]
			var upper=d.rows.filter(func(r):return r.asset=="library:worker")[0]
			match key:
				"fraction": incline.at[2]=1400.125
				"negative": incline.at[1]=-300
				"oversize": incline.at[2]=9007199254740992
				"rotation": incline.turn=4
				"landing": incline.turn=2
				"floating": upper.at[1]=900
				"height": deck.at[1]=301
				"scale": incline.scale[1]=105
				"blocked":
					var wall=d.rows.filter(func(r):return r.asset in ["Alloy","Plaster"])[0]
					wall.at=incline.at.duplicate()
				"missing": deck.asset="Ceiling"
				"excess": deck.scale[2]=1201
				"ceiling": deck.scale[2]=345
			var problem=Loc.new().compile_document(d,bundle.story)
			expect(not problem.is_empty(),key+" "+problem)
		var sim=loc.sim
		var nav=sim.nav
		var staff=nav.posts.keys()[0]
		var gate=loc.gates.keys()[0]
		var source=sim.state.people[staff].pos
		var target=nav.posts[staff]
		expect(nav.route(source,target).is_empty(),"closed")
		expect(nav.door(sim,gate,true),"open")
		var path=nav.route(source,target)
		expect(path.size()>9 and nav.route(target,source).size()==path.size(),"bidirectional")
		for j in range(1,path.size()):
			var delta=nav.layers.physical(path[j])-nav.layers.physical(path[j-1])
			expect(delta.length()<1.13 and abs(delta.y)<=.5,"continuous "+str(delta))
		expect(nav.door(sim,gate,false) and nav.route(source,target).is_empty(),"reblocked")
		var bad=sim.state.duplicate(true)
		bad.steps[staff]=[source[0],source[1]+12800]
		var before=sim.digest()
		expect(not sim.restore(bad) and before==sim.digest(),"no floor jump or mutation")
		sim.advance(113)
		nav.door(sim,gate,true)
		var clone=Loc.new()
		expect(not clone.compile_document(bundle.design,bundle.story),"second process model")
		var crossed=false
		for i in 1400:
			sim.advance(1)
			if sim.position(staff).y>0 and sim.position(staff).y<3:
				var resume=JSON.parse_string(JSON.stringify(sim.state))
				expect(clone.sim.restore(resume) and clone.sim.position(staff).is_equal_approx(sim.position(staff)),"mid-incline restore")
				for j in 600: sim.advance(1)
				clone.sim.advance(600,false)
				expect(sim.digest()==clone.sim.digest(),"resident and offscreen continuation")
				crossed=true
				break
		expect(crossed,"clerk used link")
	print("LAYER CASES failures=",errors)
	quit(int(errors>0))
