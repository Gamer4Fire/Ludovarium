extends CanvasLayer
var host
var story
var speaker=""
var reading=false
func examine():
	var where=host.player.position
	var item=story.nearest(where)
	if not item:
		host.say("Move closer with a clear view.")
		return
	var issue=story.access(item,where)
	if issue:
		host.say(issue)
		return
	var status="Already read"
	if not item.event:status=""
	elif not story.done(item.event):
		status=story.attempt(item.event,where,true,item.id)
		if status=="Ready":status="Journal updated"
	reading=true
	header.text=item.label
	label.text=item.text+"\n\n"+status
	foot.text="Up / Down   Scroll     X or Esc   Close"
	scroll.scroll_vertical=0
	panel.show()

var book=false
var page=0
var panel=PanelContainer.new()
var label=Label.new()
var header=Label.new()
var foot=Label.new()
var scroll=ScrollContainer.new()
var next_refresh=0

func setup(h):
	host=h
	story=h.story
	var style=StyleBoxFlat.new()
	style.bg_color=Color("101d28ed")
	style.border_color=Color("dbb472")
	style.border_width_top=3
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel",style)
	panel.position=Vector2(288,104)
	panel.size=Vector2(704,492)
	add_child(panel)
	var box=VBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	panel.add_child(box)
	box.add_child(header)
	header.add_theme_font_size_override("font_size",23)
	header.modulate=Color("f4cb8b")
	box.add_child(scroll)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(label)
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",19)
	box.add_child(foot)
	foot.modulate=Color("96d9ca")
	close_panel()

func close_panel():
	reading=false
	panel.hide()
	speaker=""
	page=0
	book=false

func approach():
	var best=""
	var nearest=2.701
	for id in story.sim.ids:
		var distance=host.player.position.distance_to(story.point(id))
		if distance<nearest and story.choices(id):
			best=id
			nearest=distance
	return best

func display(id):
	var names=host.world.config.get("names",{})
	if id in names: return names[id]
	if id in story.ids: return story.rows()[story.ids.find(id)].title
	if id.ends_with(".bed"): return names.get(id.trim_suffix(".bed"),id)+" bed"
	return id.get_slice(":",1).capitalize()

func refresh(force=false):
	if not panel.visible: return
	if not force and Time.get_ticks_msec()<next_refresh: return
	next_refresh=Time.get_ticks_msec()+150
	if book:
		header.text="FIELD JOURNAL"
		label.text=story.journal(display)
		foot.text="Up / Down   Scroll      J or Esc   Close"
		return
	if host.player.position.distance_to(story.point(speaker))>2.7:
		close_panel()
		host.say("Conversation paused. Approach the speaker and press Q.")
		return
	header.text=host.world.config.get("names",{}).get(speaker,speaker.get_slice(":",1).capitalize())+"    /    "+story.draft.title
	var choices=story.choices(speaker)
	var lines=[story.note if story.note else (story.stage().body if story.draft.schema==1 else "What would you like to discuss?")]
	page=clampi(page,0,maxi(0,ceili(choices.size()/5.0)-1))
	for i in range(page*5,mini(page*5+5,choices.size())):
		var n=choices[i]
		var why=story.attempt(n.id,host.player.position)
		if n.ref.contains(":"): why=why.replace(n.ref,display(n.ref))
		lines.append(str(i%5+1)+"    "+n.title+("    ["+why+"]" if why!="Ready" else ""))
	if not choices: lines.append(story.stage().title+"   /   "+story.stage().body)
	label.text=lines[0]+"\n\n"+"\n".join(lines.slice(1))
	foot.text="1-5   Reply     Up / Down   Scroll     Q or Esc   Leave"+("     Left / Right   More" if choices.size()>5 else "")

func handle(code):
	if panel.visible and code in [KEY_ESCAPE,KEY_Q,KEY_J]:
		close_panel()
		return true
	if code in [KEY_Q,KEY_J]:
		book=code==KEY_J
		if not book:
			speaker=approach()
			if not speaker:
				host.say("No nearby lead. Check J for your next objective.")
				return true
			story.note=""
		scroll.scroll_vertical=0
		panel.show()
		refresh(true)
		return true
	if not panel.visible: return false
	if code in [KEY_UP,KEY_DOWN]:
		scroll.scroll_vertical+=100 if code==KEY_DOWN else -100
		return true
	if not book:
		var choices=story.choices(speaker)
		if code in [KEY_LEFT,KEY_RIGHT]:
			page=clampi(page+(1 if code==KEY_RIGHT else -1),0,maxi(0,ceili(choices.size()/5.0)-1))
		if code>=KEY_1 and code<=KEY_5:
			var slot=page*5+code-KEY_1
			if slot<choices.size():
				var result=story.attempt(choices[slot].id,host.player.position,true)
				if result!="Ready": host.say(result)
				page=0
				scroll.scroll_vertical=0
		refresh(true)
	return code not in [KEY_F5,KEY_F9,KEY_F10]
