extends SceneTree
# Synthetic adversarial inputs only. Ordinary content is authored by Network studio.
const R=preload("res://town/records.gd")
const S=preload("res://life/sim.gd")
const Store=preload("res://store.gd")
var failures=0
var checks=0

func expect(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
	checks+=1

func put(path,raw):
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(raw)
	f.close()

func pair(text): return JSON.stringify([text,text.sha256_text()])
func hashes(p): return FileAccess.get_sha256(p+".a")+" "+FileAccess.get_sha256(p+".b")

func _initialize():
	var path=OS.get_cmdline_user_args()[0]
	var w=R.new()
	for k in R.names(): expect(not w.open(k),"legacy content "+k)
	var original=FileAccess.get_file_as_string("res://packs/saltway.json")
	expect(not w.open("saltway"),"open baseline")
	var signature=w.signature.duplicate(true)
	var price='"price": 9,'
	expect(original.contains(price),"original price token")
	for text in ["9.00000000000000001","9.5","9e-999","9007199254740992","1e309"]:
		put(path+".json",original.replace(price,'"price": '+text+','))
		expect(R.read_json(path+".json")==null,"import price "+text)
	var sample=JSON.stringify(w.find_pack("saltway"))
	var marker='"saltway:post2",9.0,4.0'
	expect(sample.contains(marker),"compiled assignment price token")
	put(path+".json",sample.replace(marker,'"saltway:post2",9.00000000000000001,4.0'))
	expect(R.read_json(path+".json")==null,"compiled assignment precision")
	var extra=original.replace(price,price+' "pr\\u0069ce": 9,')
	put(path+".json",extra)
	expect(not R.read_json(path+".json"),"escaped duplicate price")
	expect(not R.parse_source('{"x":1,"x":1}'),"duplicate raw key")
	expect(not R.parse_source('{"a":true,}'),"trailing comma")
	expect(R.parse_source('{"definitions":[{"size":[1.25,1.4e-1,3]}],"instances":[{"x":0.125,"z":1.75}],"version":1.00}')!=null,"fractional geometry, exact legacy numbers")
	var pack=w.find_pack("saltway").duplicate(true)
	pack.rules.network.assign[3][3]="saltway:absent"
	expect(w.open("saltway",{"saltway":pack})!="" and w.signature==signature,"bad reference cannot swap world")
	pack=w.find_pack("saltway").duplicate(true)
	pack.rules.network.unexpected=1
	expect(w.open("saltway",{"saltway":pack})!="" and w.signature==signature,"unknown network field")
	var s=S.new()
	expect(not s.setup(w.find_pack("saltway")),"setup")
	s.advance(1800)
	var ledger=WorldLedger.new()
	var f=Store.new(path,1,w.signature)
	f.simulation=s
	expect(f.save_state(ledger,1800,Vector3(12.125,0,15.75)),"first valid bank")
	s.advance(200)
	expect(f.save_state(ledger,2000),"second valid bank")
	var clean=FileAccess.get_file_as_string(path+".b")
	var raw=JSON.parse_string(clean)[0]
	expect(f.read_state(ledger),"positive read")
	var cases={
		"generation 2.5":raw.replace('"generation":2','"generation":2.5'),
		"schema 4.5":raw.replace('"schema":4','"schema":4.5'),
		"position":raw.replace('"position":[]','"position":[1000001,0,0]'),
		"position exact":raw.replace('"position":[]','"position":[1000000.00000000000001,0,0]'),
		"unknown":raw.insert(1,'"future":true,'),
		"duplicate":raw.insert(1,'"generation":1,'),
		"duplicate escaped":raw.insert(1,'"t\\u0069cks":2000,'),
		"wrong shape":"[]",
		"truncated signed":raw.left(100),
		"missing header":raw.replace('"generation":2,',''),
		"negative":raw.replace('"generation":2','"generation":-1'),
		"overflow":raw.replace('"ticks":2000','"ticks":9007199254740993'),
		"fractional ticks":raw.replace('"ticks":2000','"ticks":2000.00000000000000001'),
		"reference":raw.replace('"saltway:post2"','"saltway:missing"'),
		"future schema":raw.replace('"schema":4','"schema":5'),
		"boolean tick":raw.replace('"ticks":2000','"ticks":true')}
	for label in cases:
		var invalid=cases[label]
		expect(invalid!=raw,"mutated "+label)
		put(path+".b",pair(invalid))
		s.advance(1)
		var baseline=s.digest()
		var before=hashes(path)
		expect(not f.read_state(ledger) and not f.save_state(ledger,s.state.tick) and before==hashes(path) and baseline==s.digest(),"refused both "+label)
		expect(f.recover(ledger) and s.state.tick==1800 and f.recovered_from==".a" and before==hashes(path) and not f.save_state(ledger,1800),"explicit recovery "+label)
		put(path+".b",clean)
		expect(f.read_state(ledger),"restore positive "+label)
	put(path+".b","[")
	expect(f.read_state(ledger) and s.state.tick==1800,"interrupted write fallback")
	put(path+".b",JSON.stringify([raw,"bad checksum"]))
	expect(f.read_state(ledger) and s.state.tick==1800,"bad checksum fallback")
	put(path+".b",clean)
	var before=hashes(path)
	for fault in ["partial","before_publish"]:
		f.fault=fault
		expect(not f.save_state(ledger,1800) and before==hashes(path),"failed write "+fault)
	expect(f.read_state(ledger) and f.recovered_from==".a.stage","recover fully staged bank")
	print("CODEC failures=",failures," checks=",checks)
	quit(failures)
