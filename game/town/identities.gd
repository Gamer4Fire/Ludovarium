@tool
extends RefCounted
const LIMIT=65535
var prefix=""
var high=0
var issued={}
var retired={}

func read(doc,pack_name,templates):
	prefix=pack_name+":"+doc.id+"_"
	for row in doc.rows:
		if not row is Dictionary or not row.get("id") is String or not row.get("asset") is String: return "Malformed placement"
		if row.id in templates: continue
		if row.id in issued: return "Duplicate placement "+row.id
		var n=ordinal(row.id)
		if n<1: return "Invalid placement identity "+row.id
		high=maxi(high,n)
		issued[row.id]=row.asset
	if doc.has("allocation"):
		var a=doc.allocation
		if not a is Dictionary or a.size()!=2 or not a.get("high") is int or a.high<high or a.high>LIMIT or not a.get("retired") is Dictionary: return "Invalid allocation high-water mark"
		high=a.high
		for key in a.retired:
			var n=ordinal(key)
			if n<1 or n>high or not a.retired[key] is String or a.retired[key].length()>96: return "Invalid retired identity"
			if key in issued: return "Retired placement "+key+" cannot be reused"
			retired[key]=a.retired[key]
		if high!=issued.size()+retired.size(): return "Incomplete allocation history"
	else:
		# Reserve gaps in older documents too. Never search for a free suffix.
		for i in range(1,high+1):
			var key=prefix+str(i)
			if not key in issued: retired[key]="legacy"
	return ""

func ordinal(key):
	if not key is String or not key.begins_with(prefix): return -1
	var suffix=key.trim_prefix(prefix)
	if suffix.length()>5 or not suffix.is_valid_int(): return -1
	var n=int(suffix)
	return n if str(n)==suffix and n<=LIMIT else -1

func mint(asset):
	if high>=LIMIT: return ""
	high+=1
	var key=prefix+str(high)
	issued[key]=asset
	return key

func snapshot(rows):
	var absent=retired.duplicate()
	absent.merge(issued)
	for row in rows:
		if issued.get(row.id)==row.asset: absent.erase(row.id)
	return {"high":high,"retired":absent}
