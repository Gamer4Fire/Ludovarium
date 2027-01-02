extends RefCounted
const LIMIT=3
var live={}
var pending={}
var ready_cells={}
var wanted=[]
var inserted=0
var evicted=0
var discarded=0
var errors=0
var peak=0
var attached_us=0
var spent_us=0
var unloaded_us=0
var study=0
var center=Vector2i(-1,-1)
var parent:Node3D
var index
var directory:String
var bounds:Rect2i
var failed={}

func _init(host,db):
	directory=host.world.config.cells
	bounds=Rect2i(Vector2i.ZERO,host.world.size)
	parent=host
	index=db

func request(position):
	var next=Vector2i(floori(position.x/24),floori(position.z/24))
	if center==next: return
	center=next
	wanted.clear()
	for c in index.around(position,1):
		if bounds.has_point(c): wanted.append(c)
	if study:
		wanted.sort()
		if study<0:wanted.reverse()
	for c in ready_cells.keys():
		if not wanted.has(c):
			ready_cells.erase(c)
			discarded+=1

func pump(position):
	var start=Time.get_ticks_usec()
	attached_us=0
	unloaded_us=0
	request(position)
	for c in pending.keys():
		var path=pending[c]
		var status=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		pending.erase(c)
		if status!=ResourceLoader.THREAD_LOAD_LOADED:
			errors+=1
			failed[c]=path
			continue
		var resource=ResourceLoader.load_threaded_get(path)
		if wanted.has(c): ready_cells[c]=resource
		else: discarded+=1
	for c in wanted:
		if pending.size()>=LIMIT: break
		if failed.has(c) or live.has(c) or pending.has(c) or ready_cells.has(c): continue
		var path=directory+"/%d_%d.tscn"%[c.x,c.y]
		if ResourceLoader.load_threaded_request(path,"PackedScene")==OK: pending[c]=path
		else:
			errors+=1
			failed[c]=path
	# One removal and one insertion at most, with no blocking get.
	for c in live.keys():
		if not wanted.has(c):
			var then=Time.get_ticks_usec()
			parent.detach(c,live[c])
			live.erase(c)
			evicted+=1
			unloaded_us=Time.get_ticks_usec()-then
			break
	if live.size()<9 and Time.get_ticks_usec()-start<2500:
		for c in wanted:
			if not ready_cells.has(c):
				if study and not live.has(c):break
				continue
			var then=Time.get_ticks_usec()
			var node=ready_cells[c].instantiate()
			ready_cells.erase(c)
			node.position=Vector3(c.x*24,0,c.y*24)
			parent.add_child(node)
			live[c]=node
			parent.attach(c,node)
			inserted+=1
			attached_us=Time.get_ticks_usec()-then
			break
	peak=maxi(peak,live.size())
	spent_us=Time.get_ticks_usec()-start

func settled():
	if wanted.is_empty() or not pending.is_empty() or not ready_cells.is_empty() or live.size()!=wanted.size(): return false
	for key in wanted:
		if not live.has(key): return false
	return true

func drain():
	for path in pending.values():
		ResourceLoader.load_threaded_get(path)
	pending.clear()
