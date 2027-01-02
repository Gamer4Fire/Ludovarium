extends SceneTree
const Sim=preload("res://life/sim.gd")
const Store=preload("res://store.gd")
const A="vale:iris"
const B="vale:otto"
const D="vale:nella"
const Shop="vale:bakery"
const Other="vale:grocer"
const Mill="vale:loom"
const Bell="vale:bell"
const Vault="vale:archive"
var pack
var report={}
var errors=[]
var evidence={}
var start_money=0
var start_food=0
var folder=((((("res://../results/m12c/" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/") if OS.get_environment("LUDO_M07")=="1" else "res://../results/m06/") if OS.get_environment("LUDO_M06")=="1" else "res://../results/m05/") if OS.get_environment("LUDO_M05")=="1" else "res://../results/m04/"
var rate=60
var trial=0

func expect(condition,why):
	if not condition and not errors.has(why):
		errors.append(why)
		printerr("FAIL ",why)

func fixture(all=false):
	var sim=Sim.new()
	expect(sim.setup(pack)=="","fixture")
	if not all:
		for id in sim.ids:
			if id!=A:
				sim.state.people[id].wake=999999
				if id!=B: sim.state.people[id].goals=[]
				sim.state.people[id].known=[]
		sim.state.people[sim.state.sites[Other].staff].pos=sim.stations[sim.state.sites[Other].staff].duplicate()
		sim.state.sites[Other].open=false
		sim.state.people[A].observed[Other]=false
		sim.rules.travel_weight=0
	return sim

func record(n,sim):
	var x=sim.state.people[A]
	report[str(n)]={"hash":sim.digest(),"trace":sim.traces[A].duplicate(true),"commits":sim.commits.duplicate(true),"inventory":[x.food,x.cash]}
	print("CASE ",n," ",sim.digest().left(12)," commits=",sim.state.serial)

func choice(sim,id=A):
	return sim.traces[id][0].choice.get_slice("@",0)

func cases():
	var s=fixture()
	s.state.people[B].wake=1
	s.state.people[B].known=s.state.people[A].known.duplicate()
	s.state.people[B].pos=[2350,1100]
	s.advance(500)
	for id in [A,B]:
		var a=s.state.people[id]
		expect(a.hunger<35 and a.cash==4 and a.food==0 and choice(s,id)=="buy","01 open "+id)
	expect(s.state.sites[Shop].stock==16 and s.state.sites[Shop].cash==4 and s.state.eaten==2,"01 conservation")
	record(1,s)
	for swap in [false,true]:
		s=fixture()
		s.state.people[B].wake=1
		s.state.people[B].known=s.state.people[A].known.duplicate()
		if swap:
			for key in ["thrift","social"]:
				var temp=s.state.people[A][key]
				s.state.people[A][key]=s.state.people[B][key]
				s.state.people[B][key]=temp
		s.intervene("open",Shop,false)
		s.advance(1)
		expect(choice(s,A)==("request" if swap else "retrieve") and choice(s,B)==("retrieve" if swap else "request"),"02 trait swap")
		s.advance(510)
		expect(s.state.eaten>=2,"02 actual meals")
		record("2-swap" if swap else 2,s)
	s=fixture()
	s.state.people[A].food=1
	s.advance(100)
	expect(choice(s)=="eat" and s.state.eaten==1,"03 inventory")
	s=fixture()
	var a=s.state.people[A]
	a.known=[]
	s.advance(900)
	expect(choice(s)=="wait" and s.state.eaten==0 and s.counters.decisions<=4,"03 blocked")
	record(3,s)
	var renamed=JSON.parse_string(JSON.stringify(pack).replace(A,"vale:guest").replace(B,"vale:visitor"))
	var alternate=Sim.new()
	expect(alternate.setup(renamed)=="","02 renamed fixture")
	alternate.intervene("open",Shop,false)
	alternate.advance(2)
	expect(choice(alternate,"vale:guest")=="retrieve" and choice(alternate,"vale:visitor")=="request","02 rename invariance")
	evidence.renamed=[alternate.traces["vale:guest"][0],alternate.traces["vale:visitor"][0]]
	s=fixture()
	s.state.people[A].known=[Shop]
	s.intervene("open",Shop,false)
	s.intervene("open",Other,true)
	s.advance(2)
	expect(choice(s)=="wait","04 hidden")
	s.intervene("tell",A,Other)
	s.advance(2)
	expect(s.state.people[A].task.target==Other,"04 news")
	s.advance(1300)
	expect(s.state.eaten==1,"04 traveled")
	record(4,s)
	s=fixture()
	a=s.state.people[A]
	a.social=8
	a.trust[D]=10
	s.intervene("open",Shop,false)
	s.advance(1)
	expect(choice(s)=="retrieve","05 low trust")
	a.trust[D]=90
	s.interrupt(A,"trust")
	s.advance(1)
	expect(a.task.op=="request","05 restored")
	s.state.people[D].food=1
	s.advance(270)
	expect(s.counters.failed>0 and a.cool.has("request@"+D) and a.task.get("op")=="retrieve","05 refusal")
	record(5,s)
	s=fixture()
	a=s.state.people[A]
	a.cash=0
	a.known=[Mill,Shop]
	s.advance(1)
	expect(s.traces[A][0].get("plan")==["work@"+Mill,"buy@"+Shop,"eat@"+A],"06 chain")
	s.advance(1410)
	expect(s.state.eaten==1 and a.cash==1,"06 exact payment")
	record(6,s)
	s=fixture()
	a=s.state.people[A]
	a.cash=0
	a.known=[Mill,Shop]
	s.state.sites[Mill].cash=0
	s.advance(1)
	expect(choice(s)=="wait","06 insolvent")
	s=fixture()
	s.advance(10)
	s.intervene("silent",Shop,false)
	s.advance(180)
	expect(s.state.people[A].observed.get(Shop)==false and s.state.people[A].task.op=="retrieve" and s.state.people[A].cash==6,"07 stale")
	record(7,s)
	s=fixture()
	s.advance(12)
	s.intervene("displace",A,[2100,1200])
	s.advance(190)
	expect(s.state.people[A].cash==4,"08 relocated purchase")
	s.interrupt(A,"pause")
	s.advance(120)
	expect(s.state.eaten==1 and s.state.people[A].cash==4,"08 no duplicate debit")
	record(8,s)
	s=fixture()
	s.advance(208)
	a=s.state.people[A]
	a.food=0
	s.state.player_food+=1
	s.advance(100)
	expect(s.state.eaten==0 and s.counters.failed==1,"08 lost meal")
	s=fixture()
	a=s.state.people[A]
	a.hunger=10
	s.advance(5)
	expect(choice(s)=="work","09 shift")
	a.hunger=57
	s.advance(116)
	expect(a.task.op=="buy","09 hunger")
	a.hunger=20
	a.fatigue=99
	s.intervene("open",a.home,false)
	s.advance(60)
	expect(a.task.op=="sleep" and a.task.target!=a.home,"09 other bed")
	s.advance(1900)
	expect(a.fatigue<50,"09 rested")
	record(9,s)
	s=fixture()
	s.advance(160)
	expect(s.state.leases.has(Shop),"10 handoff")
	s.intervene("alarm")
	s.advance(5)
	expect(s.state.leases.is_empty() and s.state.people[A].task.op=="escape","10 interrupt")
	expect(not s.intervene("take",Vault) and not s.intervene("displace",D,[0,0]),"10 protected")
	s.advance(1500)
	expect(s.state.people[A].safe and s.state.sites[Vault].stock==1,"10 reached safety")
	s.intervene("alarm","",false)
	s.advance(2)
	expect(not s.state.people[A].safe and s.state.people[A].task.op!="escape","10 resume")
	record(10,s)
	s=fixture()
	s.intervene("open",Bell,false)
	s.intervene("alarm")
	s.advance(3)
	expect(choice(s)=="wait" and s.traces[A][0].rejected.has("escape@"+Bell),"10 no exit")
	var winner=""
	for reverse in [false,true]:
		s=fixture()
		s.state.people[B].wake=1
		s.state.people[B].known=s.state.people[A].known.duplicate()
		s.state.people[B].pos=s.state.people[A].pos.duplicate()
		s.state.sites[Shop].stock=1
		if reverse:
			var row=s.state.people[A]
			s.state.people.erase(A)
			s.state.people[A]=row
		s.advance(300)
		expect(s.state.sites[Shop].stock==0 and s.state.sites[Shop].cash==2 and s.state.people[A].cash+s.state.people[B].cash==10,"11 one debit")
		if reverse: expect(s.commits[0].id==winner,"11 order")
		winner=s.commits[0].id
	record(11,s)
	s=fixture()
	s.advance(160)
	s.state.leases[Shop].until=s.state.tick+1
	s.advance(1)
	expect(not s.state.leases.has(Shop) and s.state.people[A].cash==6,"11 expired")
	for fault in ["effect","owner","reference","duration"]:
		var bad=pack.duplicate(true)
		match fault:
			"effect": bad.rules.actions.eat.food=4
			"owner": bad.instances.append(bad.instances[0])
			"reference": bad.instances[0].mind.known.append("invalid")
			"duration": bad.rules.actions.sleep.duration=0
		expect(Sim.validate(bad)!="","12 "+fault)
	var loop=[]
	for i in 24: loop.append({"key":str(i),"effect":"work","cash":1,"food":0,"cost":1})
	var answer=LifePlanner.new().plan("eat",loop,0,0,24)
	expect(answer.path.is_empty() and answer.limited and answer.expanded<=24 and answer.checks<=576 and answer.peak<=64,"12 bounds")
	evidence.search=answer
	record(12,s)

func totals(s):
	var money=0
	var units=s.state.eaten+s.state.player_food
	for id in s.ids:
		var a=s.state.people[id]
		expect(a.cash>=0 and a.food>=0,"negative wallet")
		money+=a.cash
		units+=a.food
	for id in s.places:
		var site=s.state.sites[id]
		expect(site.cash>=0 and site.stock>=0,"negative facility")
		money+=site.cash
		units+=site.stock
	for lease in s.state.leases.values(): expect(lease.until>s.state.tick,"expired lease")
	expect(s.state.sites[Vault].stock==1,"protected stock")
	return [money,units]

func sustained():
	var hashes=[]
	var stream=[]
	var timings=[]
	for mode in ["near","far","mixed"]:
		var s=fixture(true)
		var money=totals(s)
		var hourly=[]
		var events=[]
		var serial=0
		for hour in 24:
			for minute in 60:
				var t=s.state.tick
				if t%7200==1800: s.intervene("open",Shop,false)
				if t%7200==3600: s.intervene("open",Shop,true)
				if t==5400: s.intervene("alarm")
				if t==6000: s.intervene("alarm","",false)
				if t==10800: s.intervene("displace",B,[4000,1200])
				if t==19200: s.intervene("take",Shop)
				if t==19320: s.intervene("gift",A)
				if mode=="near":
					for frame in rate:
						var steps=int((frame+1)*60/rate)-int(frame*60/rate)
						var before=Time.get_ticks_usec()
						s.advance(steps,true)
						if steps and rate==60 and t<10600: timings.append(Time.get_ticks_usec()-before)
				elif mode=="mixed":
					for j in 4: s.advance(15,((t/60+j)%2)==0)
				else: s.advance(60,false)
				expect(totals(s)==money,"13 conservation")
				if serial<s.state.serial:
					for entry in s.commits.slice(serial-s.state.serial): events.append(entry)
					serial=s.state.serial
			hourly.append(s.digest())
		if mode=="near":
			hashes=hourly
			stream=events
			expect(serial>40 and s.counters.max_age<=3,"13 sustained progress")
			evidence.day_events=events
		else:
			expect(hourly==hashes and stream==events,"13 parity "+mode)
		evidence[mode]={"hashes":hourly,"work":s.counters,"count":serial}
		expect(s.counters.expanded<=24 and s.counters.frontier<=64,"13 limits")
	expect(evidence.far.work.far<evidence.near.work.near,"13 reduced work")
	if not timings.is_empty() and trial==0:
		var f=FileAccess.open(folder+"ticks.csv",FileAccess.WRITE)
		f.store_line("tick,us")
		for i in timings.size(): f.store_line("%d,%d"%[i,timings[i]])
		f.close()
	var busy=pack.duplicate(true)
	for i in 56:
		var r=busy.instances[0].duplicate(true)
		r.id="vale:extra"+str(i)
		busy.instances.append(r)
	var load_sim=Sim.new()
	expect(load_sim.setup(busy)=="","64 setup")
	load_sim.advance(1800,false)
	evidence.saturation=load_sim.counters
	expect(load_sim.counters.max_age<32 and load_sim.state.serial>0,"64 progress")
	print("CASE 13 ",hashes.back()," commits=",stream.size()," callbacks=",evidence.near.work.near,"/",evidence.far.work.far)

func recovery():
	var signature={"world":"vale","packs":[{"id":"vale","version":1}]}
	for at in [180,208]:
		var s=fixture()
		s.advance(at)
		var path=ProjectSettings.globalize_path("user://life-probe-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec()))
		var file=Store.new(path,1,signature)
		file.simulation=s
		var ledger=WorldLedger.new()
		expect(file.save_state(ledger,at,Vector3.ZERO),"14 save")
		var other=fixture()
		file.simulation=other
		expect(file.read_state(ledger) and s.digest()==other.digest(),"14 load")
		var bad=Store.new(path,1,{"world":"other"})
		bad.simulation=other
		expect(not bad.read_state(ledger) and not bad.save_state(ledger),"14 signature")
		s.advance(330)
		other.advance(330,false)
		expect(s.digest()==other.digest() and s.state.eaten==1 and s.state.sites[Shop].cash==2,"14 replay")
		record("14-"+str(at),s)
		DirAccess.remove_absolute(path+".a")

func chaos():
	# Perturb live resources at non-aligned ticks, then replay with opposite batching.
	var rng=RandomNumberGenerator.new()
	rng.seed=945018
	var sequence=[]
	var expected=""
	for resident in [false,true]:
		var sim=fixture(true)
		var conserved=totals(sim)
		for i in 140:
			if not resident:
				var op=["alarm","take","gift","open","silent","displace","tell"][rng.randi_range(0,6)]
				var site=[Shop,Other,Bell,Mill,"vale:cot",Vault][rng.randi_range(0,5)]
				var id=sim.ids[rng.randi_range(0,sim.ids.size()-1)]
				var target=id if op in ["displace","gift","tell"] else site
				var value=true if rng.randi_range(0,1) else false
				if op=="displace": value=[rng.randi_range(300,9100),1200]
				if op=="tell": value=site
				sequence.append([rng.randi_range(1,423),op,target,value])
			var row=sequence[i]
			if resident:
				for step in row[0]: sim.advance(1,true)
			else: sim.advance(row[0],false)
			sim.intervene(row[1],row[2],row[3])
			expect(totals(sim)==conserved,"perturbation invariant")
		if resident: expect(sim.digest()==expected,"intervention replay")
		else: expected=sim.digest()
	evidence.perturbations={"seed":945018,"inputs":sequence,"hash":expected}

func bench():
	var result=[]
	for mode in ["idle","active","tracing"]:
		var sim=fixture(true)
		sim.tracing=mode=="tracing"
		if mode=="idle":
			for id in sim.ids: sim.state.people[id].goals=[]
		for i in 10600:
			var before=Time.get_ticks_usec()
			sim.advance(1)
			result.append("%s,%d,%d"%[mode,i,Time.get_ticks_usec()-before])
	var out=FileAccess.open(folder+"timings.csv",FileAccess.WRITE)
	out.store_line("mode,tick,us")
	out.store_line("\n".join(result))
	out.close()

func process_replay(write):
	for at in [180,208]:
		var sim=fixture()
		var path=ProjectSettings.globalize_path(folder+"isolated"+str(at)+".save")
		var slot=Store.new(path,1,{"world":"vale","packs":[{"id":"vale","version":1}]})
		slot.simulation=sim
		if write:
			sim.advance(at)
			expect(slot.save_state(WorldLedger.new(),at),"save stage")
		else:
			expect(slot.read_state(WorldLedger.new()),"fresh load")
		sim.advance(600-at,write)
		print("REPLAY ",at," ",sim.digest()," eaten=",sim.state.eaten)
		if not write:
			for bank in [".a",".b"]:
				if FileAccess.file_exists(path+bank): DirAccess.remove_absolute(path+bank)

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()>=2:
		rate=int(args[0])
		trial=int(args[1])
	pack=JSON.parse_string(FileAccess.get_file_as_string("res://packs/vale.json"))
	if "stage" in args or "resume" in args:
		process_replay("stage" in args)
		quit(errors.size())
		return
	cases()
	chaos()
	if rate==60 and trial==0: bench()
	sustained()
	recovery()
	evidence.cases=report
	evidence.errors=errors
	var file=FileAccess.open(folder+"life-%d-%d.json"%[rate,trial],FileAccess.WRITE)
	file.store_string(JSON.stringify(evidence,"  "))
	file.close()
	print("LIFE failures=",errors.size()," ",errors)
	quit(errors.size())
