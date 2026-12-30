extends SceneTree
# Use actual fixed-physics gameplay and the mouse / WASD path, independently
# of the observation harness that samples exact event boundaries.
var h
var failures=0
func _initialize():
	h=load("res://highroad.tscn").instantiate()
	root.add_child(h)
	run.call_deferred()

func run():
	while h.loading: await physics_frame
	h.controls.synthetic=true
	h.controls.capture(true)
	var s=h.living.sim
	var input=h.input_test
	input.host=h
	input.look(h.controls.yaw/h.controls.sensitivity,0)
	var start=s.state.tick
	input.key(KEY_W)
	while h.player.position.z>12.02 and s.state.tick<180: await physics_frame
	input.key(KEY_W,false)
	input.look(PI/2/h.controls.sensitivity,0)
	input.key(KEY_SHIFT)
	input.key(KEY_W)
	var missing=0
	var seen=[]
	var crossings=0
	var last=1
	var first=-1
	var views=[]
	while s.state.tick<4800:
		await physics_frame
		var x=h.player.position.x
		var tile=floori(x/24)
		if not h.grid.live.has(Vector2i(tile,0)): missing+=1
		if tile!=last:
			crossings+=1
			last=tile
		if x>=161 and first<0:
			first=s.state.tick
			input.key(KEY_W,false)
			input.key(KEY_SHIFT,false)
		if s.state.tick in [1200,2100,4199,4200,4435,4800]:
			seen.append(s.digest())
			print("PLAY ",s.state.tick," x=",x," npc=",s.position(s.region.spec.traveler)," ",s.digest())
	if first<0 or first>4199 or missing or crossings!=5 or s.state.tick!=4800 or not s.state.region.sold: failures+=1
	print("TRAVERSE first=",first," seams=",crossings," missing=",missing," final=",s.digest()," failures=",failures)
	quit(failures)
