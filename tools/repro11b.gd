extends SceneTree
const Location=preload("res://town/location.gd")
const Store=preload("res://store.gd")
func _initialize():
	for mode in ["neutral","victory","regen"]:
		var loc=Location.new()
		var doc=loc.Story.read(loc.path("briar"))
		if mode=="neutral":doc.design.melee[2][3]=0
		if mode=="regen":
			doc.design.effects.rows[-2][4]=-1000000
			doc.design.effects.rows.append([2,"test:heal","Restore","thorns:Life",5,0,0,0,1,"",0,"",4,""])
			doc.design.volumes=[["test:field","test:heal",1,5,[1700,0,1300],[200,200,200]]]
		var g=loc.Story.new()
		var err=loc.compile_document(doc.design,doc.story)
		if err or g.prepare(loc.sim,doc.story):printerr(err);quit(1);return
		var s=loc.sim
		var m=s.melee
		var at=s.position(m.foe)+Vector3.BACK
		m.player_at=at
		if mode!="neutral":
			m.action(s,0,1)
			s.advance(16,false)
			if mode=="victory":
				s.advance(44,false)
				m.action(s,0,1)
				s.advance(16,false)
			else:s.advance(4,false)
		var bank=Store.new(OS.get_cmdline_user_args()[0]+"/"+mode,1,loc.resolved.signature)
		bank.story=g
		bank.simulation=s
		print(mode," tick ",s.state.tick," hp ",s.state.rpg.actors[m.foe].current.Life," turns ",s.state.duel.turns," valid ",s.restore(s.state.duplicate(true),true)," published ",bank.save_state(WorldLedger.new(),s.state.tick,at)," ",bank.reason)
	quit()
