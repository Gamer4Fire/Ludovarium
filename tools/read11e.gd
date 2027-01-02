extends SceneTree
const Location=preload("res://town/location.gd")
const Store=preload("res://store.gd")
var failures=0
func verify(value,message):
	if not value:
		failures+=1
		printerr("FAIL ",message)

func test(name,folder,restore):
	var doc=Location.Story.read(Location.path(name))
	var item=doc.design.rows.filter(func(row):return row.has("event"))[0]
	var text=item.text
	for edit in [["text",""],["text","a".repeat(2049)],["text",32],["event",item.link],["event","bad:event"],["link","bad:event"],["link",item.event],["scale",[20,20,20]]]:
		var original=item[edit[0]]
		item[edit[0]]=edit[1]
		var issue=Location.new().compile_document(doc.design,doc.story)
		verify(issue!="","rejected "+edit[0])
		print(name," ",edit[0]," ",issue.left(100))
		item[edit[0]]=original
	if restore:
		item.text=text+"\nTranscribed."
		item.label+=" II"
	var loc=Location.new()
	var issue=loc.compile_document(doc.design,doc.story)
	verify(not issue,issue)
	if issue:return
	var sim=loc.sim
	var graph=Location.Story.new()
	verify(not graph.prepare(sim,doc.story),"prepare")
	var bank=Store.new(folder+"/"+name,1,loc.resolved.signature)
	bank.simulation=sim
	bank.story=graph
	var ledger=WorldLedger.new()
	var p=Location.Story.origin(item)+Vector3.RIGHT
	if restore:
		verify(bank.read_state(ledger) and graph.done(item.event),"restore cosmetic "+bank.reason)
	else:
		var spawn=sim.placement.spawn
		verify(graph.attempt(item.event,p,true,item.id).begins_with("Locked"),"premature")
		verify(graph.attempt(item.link,spawn,true)=="Ready","access")
		var before=graph.snapshot()
		verify(not graph.trigger(p) and graph.attempt(item.event,p,true)!="Ready","automatic")
		verify(graph.attempt(item.event,p,true,item.id+"x")!="Ready","wrong identity")
		verify(graph.attempt(item.event,p-Vector3.UP*3,true,item.id)!="Ready","floor")
		verify(graph.attempt(item.event,spawn,true,item.id)!="Ready","range")
		sim.placement.add(p.x-.5,3,p.z,.05,2,1,0,"")
		verify(graph.attempt(item.event,p,true,item.id)!="Ready","occluded")
		sim.placement.solids.pop_back()
		verify(before==graph.snapshot(),"failed attempt mutation")
		verify(bank.save_state(ledger,0,spawn),"before")
		verify(graph.attempt(item.event,p,true,item.id)=="Ready","read")
		verify(bank.save_state(ledger,0,spawn),"after "+bank.reason)
	var snapshot=graph.snapshot()
	verify(graph.attempt(item.event,p,true,item.id)!="Ready" and snapshot==graph.snapshot(),"once")
	print("ONCE ",name," ",item.id," ",snapshot)

func _initialize():
	var args=OS.get_cmdline_user_args()
	for name in ["nightbook","lifepod"]:test(name,args[0],args[1]=="read")
	if not failures:print("READ PASS")
	quit(int(failures>0))
