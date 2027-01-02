@tool
extends RefCounted
const LIMIT=65535
var prefix=""
var high=0
var issued={}
var retired={}

func read(doc,pack_name,templates):
	if not (doc.get("allocation") is Dictionary and doc.allocation.has("scopes")):return read_one(doc,pack_name,templates)
	var a=doc.allocation
	if a.size()!=3 or not a.has_all(["high","retired"]) or not a.scopes is Dictionary or a.scopes.size()>8:return "Invalid mod scopes"
	var rows=doc.rows.duplicate()
	for uid in a.scopes:
		if not uid is String or uid.length()!=32 or not uid.is_valid_hex_number():return "Invalid mod UID"
		var local=get_script().new()
		var scope="m"+uid
		var group=[]
		for r in rows.duplicate():
			if r is Dictionary and r.get("id") is String and r.id.begins_with(pack_name+":"+scope+"_"):
				group.append(r)
				rows.erase(r)
		var issue=local.read_one({"id":scope,"rows":group,"allocation":a.scopes[uid]},pack_name,{})
		if issue:return issue
		issued.merge(local.issued)
		retired.merge(local.retired)
	var own=get_script().new()
	var error=own.read_one({"id":doc.id,"rows":rows,"allocation":{"high":a.high,"retired":a.retired}},pack_name,templates)
	if error:return error
	prefix=own.prefix
	high=own.high
	issued.merge(own.issued)
	retired.merge(own.retired)
	return ""

func read_one(doc,pack_name,templates):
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
