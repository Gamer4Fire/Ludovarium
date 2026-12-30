extends SceneTree
const Sim=preload("res://life/sim.gd")
const Records=preload("res://town/records.gd")

func _initialize():
	var args=OS.get_cmdline_user_args()
	var pack=Records.read_json("res://packs/"+args[0]+".json")
	var s=Sim.new()
	var b=OS.get_static_memory_usage()
	var init=Time.get_ticks_usec()
	var issue=s.setup(pack)
	if issue:
		printerr(issue)
		quit(1)
		return
	var time_init=Time.get_ticks_usec()-init
	var start=OS.get_static_memory_usage()
	var trials=[]
	var days=[]
	if args[0]=="harbor":
		if s.region!=null or s.state.has("region"):
			quit(1)
			return
		s.advance(86400,false)
		print("LOCAL ",JSON.stringify({"tick":s.state.tick,"region":s.region!=null,"regional_fields":s.state.has("region"),"local_commits":s.state.serial}))
		quit()
		return
	var block=int(args[1])
	var step_count=0
	var elapsed=0
	for day in 7:
		var target=(day+1)*86400
		var begin=Time.get_ticks_usec()
		while s.state.tick<target:
			s.advance(mini(target-s.state.tick,block),step_count%2==0)
			step_count+=1
		var us=Time.get_ticks_usec()-begin
		elapsed+=us
		days.append({"tick":s.state.tick,"hash":s.digest(),"elapsed_us":us,"events":s.state.region.history.size(),"memory_bytes":OS.get_static_memory_usage()})
	var duration=Time.get_ticks_usec()
	var valid=s.restore(s.state,true)
	trials.append(Time.get_ticks_usec()-duration)
	print("WEEK ",JSON.stringify({"world":args[0],"cpu":OS.get_processor_name(),"block":block,"calls":step_count,"init_us":time_init,"elapsed_us":elapsed,"validation_us":trials[0],"init_delta_bytes":start-b,"memory_start_bytes":start,"peak_static_bytes":OS.get_static_memory_peak_usage(),"snapshot_bytes":JSON.stringify(s.state).to_utf8_buffer().size(),"days":days,"valid":valid}))
	quit(int(not valid))
