extends SceneTree
const Nav=preload("res://life/navigation.gd")
func _initialize():
	var failures=0
	for box in [[10.5,4,.1,2],[10.58,4.29,.03,.02],[10.28,4.47,.04,.06],[10.5,4.35,.08,.02]]:
		var pack=JSON.parse_string(FileAccess.get_file_as_string("res://packs/harbor.json"))
		pack.rules.navigation.geometry.append(box+[2,0,"777777"])
		var n=Nav.new()
		var vertical=box[2]==.04
		var a=Vector2i(10,4)
		var b=a+(Vector2i.DOWN if vertical else Vector2i.RIGHT)
		var clear=box[2]==.08
		var problem=n.configure(pack)
		var path=n.route(n.cm(a),n.cm(b))
		var back=n.route(n.cm(b),n.cm(a))
		# Separate geometric oracle over the actual segments returned by A*.
		for route in [path,back]:
			for i in range(1,route.size()):
				var m=route[i-1]
				var n2=route[i]
				var dx=maxf(0,maxf(mini(m.x,n2.x)-box[0],box[0]-maxi(m.x,n2.x))-box[2]/2)
				var dz=maxf(0,maxf(mini(m.y,n2.y)-box[1],box[1]-maxi(m.y,n2.y))-box[3]/2)
				if m.distance_to(n2)!=1 or dx*dx+dz*dz<=.33*.33: failures+=1
		var saved={"steps":{"npc":n.cm(b)},"people":{"npc":{"pos":n.cm(a),"task":{}}},"gates":{},"revision":0}
		for id in n.doors: saved.gates[id]=true
		if n.valid_state(saved)!=clear: failures+=1
		saved.steps.clear()
		saved.people.npc.task={"wait":0,"route":[n.cm(b)],"topology":0}
		if n.valid_state(saved)!=clear: failures+=1
		print("EDGE ",box," ",path," return ",back)
		if problem or path.size()<2 or back.size()<2 or (path.size()==2)!=clear or (back.size()==2)!=clear: failures+=1
	print("EDGE failures=",failures)
	quit(failures)
