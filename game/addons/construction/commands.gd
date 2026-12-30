@tool
extends RefCounted
var settings_path=OS.get_environment("LUDO_RECEIPTS")+"/controls.cfg" if Array(OS.get_cmdline_user_args()).any(func(a):return a in ["location-studio","asset-studio","id-studio"]) else "user://construction-controls.cfg"
const PROFILES=["Godot","Custom","Blender","Maya","3ds Max","DAZ","Unreal","Unity"]
var config=ConfigFile.new()
var active="Godot"
var handlers={}
var defaults={}
var capture=""
var listen
var notice
var scheme=OptionButton.new()
var mode=0
var drag=0
var pivot=Vector3.ZERO
var yaw=.55
var pitch=.58
var radius=14.0
var pinned=false

func navigate(event,cam):
	if mode==0: return false
	if event is InputEventMouseButton:
		if not event.pressed and drag:
			drag=0
			return true
		if not event.alt_pressed: return false
		if event.button_index in [1,2,3]:
			drag=event.button_index if mode==1 else [0,3,2,1][event.button_index]
			if not pinned: pivot=cam.position-cam.basis.z*radius
			pinned=true
			return true
		if event.button_index in [4,5]:
			radius=clampf(radius*(.85 if event.button_index==4 else 1.18),1,120)
			return true
	if drag and event is InputEventMouseMotion:
		match drag:
			1:
				yaw-=event.relative.x*.008
				pitch=clampf(pitch+event.relative.y*.008,-1.45,1.45)
			2: radius=clampf(radius+event.relative.y*.06,1,120)
			3: pivot+=(-cam.basis.x*event.relative.x+cam.basis.y*event.relative.y)*radius*.002
		return true
	return false

func update_camera(cam):
	if not pinned: return
	cam.position=pivot+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*radius
	cam.look_at(pivot)

func navigation(index):
	mode=index
	pinned=false
	drag=0
	scheme.select(index)
	config.set_value(active,"navigation",index)
	config.save(settings_path)


func register(title,key,callable):
	handlers[title]=callable
	defaults[title]=key

func invoke(title):
	if handlers.has(title): handlers[title].call()

func binding(title): return config.get_value(active,title,defaults[title])

func switch(name):
	if not name in PROFILES: return
	active=name
	navigation(config.get_value(active,"navigation",0))
	capture=""
	config.set_value("workspace","profile",name)
	config.save(settings_path)
	refresh()

func refresh():
	listen.clear()
	for title in handlers:
		listen.add_item(title+"   "+OS.get_keycode_string(binding(title)))

func bind(title,key):
	if not handlers.has(title) or not key: return false
	for other in handlers:
		if title!=other and binding(other)==key: return false
	config.set_value(active,title,key)
	if config.save(settings_path)!=OK: return false
	refresh()
	return true

func mount(box,callback):
	notice=callback
	config.load(settings_path)
	var profiles=OptionButton.new()
	for name in PROFILES: profiles.add_item(name)
	box.add_child(profiles)
	profiles.item_selected.connect(func(i): switch(PROFILES[i]))
	scheme.add_item("Native navigation")
	scheme.add_item("Alt orbit L / pan M / zoom R")
	scheme.add_item("Alt orbit M / pan L / zoom R")
	scheme.item_selected.connect(navigation)
	box.add_child(scheme)
	listen=OptionButton.new()
	box.add_child(listen)
	switch(config.get_value("workspace","profile","Godot"))
	profiles.select(PROFILES.find(active))
	var button=Button.new()
	button.text="Rebind selected command"
	box.add_child(button)
	button.pressed.connect(func():
		capture=handlers.keys()[listen.selected]
		notice.call("Press chord in viewport or Esc"))
	for title in handlers:
		var b=Button.new()
		b.text=title
		box.add_child(b)
		b.pressed.connect(invoke.bind(title))

func key(event):
	if not event is InputEventKey or not event.pressed or event.echo or event.keycode in [KEY_CTRL,KEY_SHIFT,KEY_META,KEY_ALT]: return false
	var code=event.get_keycode_with_modifiers()
	if capture:
		if event.keycode!=KEY_ESCAPE: notice.call("Saved" if bind(capture,code) else "Binding conflict")
		capture=""
		return true
	for title in handlers:
		if binding(title)==code:
			invoke(title)
			return true
	return false
