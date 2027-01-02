extends SceneTree
const Mods=preload("res://town/local_mod.gd")

func resident(loc,key,label):
	var mind=loc.templates[key].mind
	return {"asset":Mods.ACTOR,"label":label,"routine":key,"hunger":int(mind.hunger)}

func _initialize():
	var result={"games":{}}
	for slug in ["nightbook","lifepod"]:
		var doc=Mods.S.read(Mods.L.path(slug))
		var loc=Mods.L.new()
		var problem=loc.compile_document(doc.design,doc.story)
		if problem:printerr(problem);quit(1);return
		var list={}
		list["Neighbour"]=resident(loc,"harbor:rob","Rowan")
		list["Tailor"]=resident(loc,"harbor:fen","Morgan")
		list["Porter"]=resident(loc,"harbor:sol","Ellis")
		list["Field journal"]={"asset":"Ledger","label":"Field journal","text":"Day one. Our first night here was quieter than expected."}
		list["Letter"]={"asset":"Ledger","label":"A folded letter","text":"Meet me by the steps when you arrive. I have news from home."}
		list["Station log"]={"asset":"Terminal","label":"Station log","text":"All systems are online. The night shift has signed in."}
		list["Notice"]={"asset":"Terminal","label":"Crew notice","text":"Shuttle service resumes at dawn."}
		var kit=Mods.new()
		kit.original=loc
		for item in list.values():
			if not kit.validate_profile(item):quit(1);return
		result.games[slug]={"name":doc.story.title,"profiles":list}
	FileAccess.open(Mods.CATALOG,FileAccess.WRITE).store_string(JSON.stringify(result,"  ",false)+"\n")
	print("STARTER PROFILES OK")
	quit()
