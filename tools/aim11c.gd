extends SceneTree
const Location=preload("res://town/location.gd")
const Store=preload("res://store.gd")
var failures=0
func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func exercise(folder,read,index,heading):
	var loc=Location.new()
	var doc=loc.Story.read(loc.path("glade"))
	var a=doc.design
	if index:
		for n in 6:
			a.allocation.high+=1
			var id="harbor:glade_"+str(int(a.allocation.high))
			a.rows.append({"asset":"library:worker","id":id,"at":[(23+n*4)*100,0,1400],"label":"Tester "+str(n),"link":"","routine":"harbor:fen","scale":[100,100,100],"tint":"ffffff","turn":0})
			a.melee.append([1,"probe:test"+str(n),id,1,900,80,"briar:strike","glade:quick",2])
		a.melee[2][7]="glade:quick"
		if index!=1:a.melee[2][4]=10
	var graph=loc.Story.new()
	var issue=loc.compile_document(a,doc.story)
	if not issue:issue=graph.prepare(loc.sim,doc.story)
	check(not issue,issue)
	if issue:return
	var sim=loc.sim
	var m=sim.melee
	var i=index if index else 2
	var id=m.actors[i]
	var pos=sim.position(id)
	var at=pos+Vector3.FORWARD
	if not index:check(pos==Vector3(18,0,14) and id=="harbor:sol","Dot")
	var d=sim.state.duel
	var key=str(index)+"_"+str(heading)
	var bank=Store.new(folder+"/"+key,1,loc.resolved.signature)
	bank.simulation=sim
	bank.story=graph
	var ledger=WorldLedger.new()
	var sheet=sim.state.rpg.actors
	var life=sheet.player.current.Life
	var grace=sheet[id].current.Grace
	m.player_at=at
	if not read:
		d.aim=heading
		sim.placement.add(pos.x,0,pos.z-.5,2,2,.1,0,"")
		m.action(sim,i)
		sim.placement.solids.pop_back()
		check(d.turns[i][0]<0 and sheet[id].current.Grace==grace,"wall "+key)
		var link=m.roles[id]
		link[3]=0
		m.action(sim,i)
		link[3]=1
		check(d.turns[i][0]<0 and sheet[id].current.Grace==grace,"neutral")
		m.action(sim,i)
		print("charge ",key," ",id," ",pos," ",d.turns[i]," ",sheet[id].current.Grace)
		check(d.turns[i][0]==0 and sheet[id].current.Grace==grace-1,"cost "+key)
		if d.turns[i][0]<0:return
		check(bank.save_state(ledger,0,at),"write "+bank.reason)
	else:check(bank.read_state(ledger),"restore "+bank.reason)
	for j in range(1,20):
		if heading:m.player_at=at+Vector3.RIGHT*(j*.015)
		sim.advance(1,read)
		check(sim.state.rpg.actors.player.current.Life==life-(3 if j>=18 else 0),"impact "+key+" "+str(j))
	check(sim.state.rpg.actors[id].current.Grace==grace-1,"duplicate")
	print("FINAL ",key," ",sim.digest())

func _initialize():
	var args=OS.get_cmdline_user_args()
	for i in 9:
		for angle in [0,-18000,9000]:
			exercise(args[0],args[1]=="read",i,angle)
			if failures:break
		if failures:break
	print("AIM failures=",failures)
	quit(int(failures>0))
