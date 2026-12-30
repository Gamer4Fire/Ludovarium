extends SceneTree
func _initialize():
	var f=FileAccess.open("res://../dist/Godot-notices.txt",FileAccess.WRITE)
	f.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		f.store_line(JSON.stringify(component))
	var texts=Engine.get_license_info()
	for key in texts:
		f.store_line(key)
		f.store_line(texts[key])
	f.close()
	quit()
