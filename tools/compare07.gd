extends SceneTree
# Drive unmodified historical scenes with one external sampling clock.
var host
var clock
var target
var renders=0
func _initialize():
	var args=OS.get_cmdline_user_args()
	clock=load(args[1]).new()
	target=args[2]
	print("CATALOG ",FileAccess.file_exists("res://packs/harbor.rpg.json")," cap=",Engine.max_fps)
	host=load("res://town.tscn").instantiate()
	root.add_child(host)
	host.set_process(false)
	host.set_physics_process(false)
	process_frame.connect(render)

func render():
	# _ready may reenable automatic processing after SceneTree initialization.
	# Ensure exactly one pump per render, including warm-up.
	host.set_process(false)
	host.set_physics_process(false)
	if host.frame!=renders:
		printerr("FAIL duplicate driver ",host.frame," ",renders)
		quit(1)
		return
	renders+=1
	if not clock.begin(host,Time.get_ticks_usec(),target): return
	# Bypass only the old frame-indexed driver. Run the scene's real render,
	# streaming, actor and camera path with the same extra collision query.
	host.stress=false
	var dt=host.get_process_delta_time()
	host._process(dt)
	host.stress=true
	host.player.test_move(host.player.global_transform,Vector3.DOWN*.4)
	host.animation.advance(dt)
	clock.record(host)
