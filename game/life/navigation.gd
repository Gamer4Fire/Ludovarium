@tool
extends RefCounted
# Centimetres in the simulation. One graph vertex per metre. No scene queries.
const STEP=25
const Levels=preload("res://life/levels.gd")
var layers

func plane(id):
	return layers.origin(id) if layers else Vector2i.ZERO

func edge(a,b,flags):
	if layers:
		if not a in layers.points or not b in layers.edges[a]: return false
		if [a,b] in layers.links: return true
	return a.distance_to(b)==1 and available(a+b,flags)
var actions=LifePlanner.new()
var grid=AStarGrid2D.new()
var doors={}
var blocks=[]
var walls=[]
var footprint={}
var posts={}
var units={}
var dirty=0
var stats={"moves":0,"detours":0,"waits":0,"invalidations":0,"searches":0}

static func tile(pos):
	return Vector2i(roundi(pos[0]*.01),roundi(pos[1]*.01))

static func cm(point):
	return [point.x*100,point.y*100]

static func point(p):
	return p is Array and p.size()==2 and (p[0] is float or p[0] is int) and (p[1] is float or p[1] is int) and p[0]==floor(p[0]) and p[1]==floor(p[1])

# Even coordinates are vertices. Odd/even and even/odd are whole swept
# edges. Odd/odd is forbidden so a search cannot turn midway through a step.
var fixed={}
var gates={}
func block(x,z,w,d,gate=""):
	var cells=[]
	var low=Vector2(x-w*.5-.33,z-d*.5-.33)*2
	var high=Vector2(x+w*.5+.33,z+d*.5+.33)*2
	for i in range(maxi(2,ceili(low.x)-1),mini(grid.region.end.x,floori(high.x)+2)):
		for j in range(maxi(2,ceili(low.y)-1),mini(grid.region.end.y,floori(high.y)+2)):
			if i%2 and j%2: continue
			# Intersect the entire segment [centre-half, centre+half] with
			# the expanded obstacle, including tangencies and both endpoints.
			if i+i%2<low.x or i-i%2>high.x or j+j%2<low.y or j-j%2>high.y: continue
			var node=Vector2i(i,j)
			grid.set_point_solid(node,true)
			if gate=="":
				fixed[node]=true
			else:
				gates[gate][node]=true
				if not i%2 and not j%2: cells.append(node/2)
	return cells

# Test both grid vertices and the entire one-metre edge in box-local space.
func rotated(x,z,w,d,yaw):
	var basis=Basis(Vector3.UP,deg_to_rad(yaw)).inverse()
	var span=ceili(sqrt(w*w+d*d)*.5)+2
	var box=AABB(Vector3(-w*.5-.33,-1,-d*.5-.33),Vector3(w+.66,2,d+.66))
	for i in range(maxi(2,(floori(x)-span)*2),mini(grid.region.end.x,(ceili(x)+span)*2+1)):
		for j in range(maxi(2,(floori(z)-span)*2),mini(grid.region.end.y,(ceili(z)+span)*2+1)):
			if i%2 and j%2: continue
			var mid=Vector3(i*.5-x,0,j*.5-z)
			var half=Vector3(i%2*.5,0,j%2*.5)
			if box.grow(.00001).has_point(basis*mid) or box.intersects_segment(basis*(mid-half),basis*(mid+half))!=null:
				var v=Vector2i(i,j)
				grid.set_point_solid(v,true)
				fixed[v]=true

func available(node,flags):
	if not grid.region.has_point(node) or node in fixed: return false
	for id in gates:
		if node in gates[id] and not flags.get(id,true): return false
	return true

func configure(pack):
	var data=pack.rules.navigation
	if not data is Dictionary or not point(data.get("extent")): return "Grid extent required"
	var size=Vector2i(data.extent[0],data.extent[1])*24
	if size.x<24 or size.y<24 or size.x*size.y>16384: return "Invalid navigation bounds"
	var extent=size
	if data.has("layers"):
		layers=Levels.new()
		var issue=layers.setup(data.layers,size)
		if issue: return issue
		size.y+=Levels.STRIDE*(Levels.LIMIT-1)
	grid.region=Rect2i(Vector2i.ONE*2,size*2-Vector2i.ONE*3)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_MANHATTAN
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_MANHATTAN
	grid.update()
	for i in range(3,grid.region.end.x,2):
		for j in range(3,grid.region.end.y,2): grid.set_point_solid(Vector2i(i,j),true)
	if not data.get("geometry") is Array or data.geometry.size()>512: return "Invalid geometry"
	for box in data.geometry:
		if not box is Array or box.size() not in [7,8]: return "Expected x,z,width,depth,height,base,colour"
		for i in 6:
			if not (box[i] is float or box[i] is int) or not is_finite(box[i]) or box[i]<0 or box[i]>1024: return "Invalid box dimension"
		if box[2]<=0 or box[3]<=0 or box[4]<=0 or not box[6] is String or not Color.html_is_valid(box[6]): return "Invalid block"
		if box.size()==8:
			if not box[7] is int or box[7]<0 or box[7]>=36000 or box[2]>24 or box[3]>24: return "Invalid oriented collider"
		for f in (Levels.LIMIT if layers else 1):
			if box[5]>=f*3+1.9 or box[5]+box[4]<=f*3: continue
			var z=box[1]+Levels.STRIDE*f
			if box.size()==8: rotated(box[0],z,box[2],box[3],box[7]*.01)
			else: block(box[0],z,box[2],box[3])
	var defs={}
	for d in pack.definitions: defs[d.id]=d
	var starts={}
	for row in pack.instances:
		if not point([row.x,row.z]): return row.id+" needs metre coordinates"
		var off=plane(row.id)
		var cell=Vector2i(row.x,row.z)+off
		if not grid.region.has_point(cell*2): return row.id+" outside navigation bounds"
		if row.has("mind"):
			if cell in starts: return "Duplicate start"
			starts[cell]=row.id
			continue
		if not defs.has(row.definition): return "Navigation needs local collider definitions"
		var def=defs[row.definition]
		if not def.has("size") or def.size.size()!=3 or int(row.get("yaw",0))%90!=0: return "Expected axis aligned box"
		var w=def.size[0]
		var d=def.size[2]
		if int(row.get("yaw",0))%180!=0:
			w=def.size[2]
			d=def.size[0]
		if def.kind=="door":
			doors[row.id]=[row.x,row.z+off.y,w,d]
			continue
		block(row.x,row.z+off.y,w,d)
		if row.has("site"):
			if not point(row.get("use")) or cell.distance_to(Vector2i(row.use[0],row.use[1])+off)>2.5: return row.id+" invalid interaction anchor"
			footprint[row.id]=cm(Vector2i(row.use[0],row.use[1])+off)
			if row.site.staff!="":
				if not point(row.get("post")) or cell.distance_to(Vector2i(row.post[0],row.post[1])+off)>3: return "Invalid staff station"
				if row.site.staff in posts: return "Duplicate staff assignment"
				posts[row.site.staff]=cm(Vector2i(row.post[0],row.post[1])+off)
				units[row.site.staff]=row.id
	for id in doors:
		var b=doors[id]
		gates[id]={}
		var cells=block(b[0],b[1],b[2],b[3],id)
		doors[id]=cells
	if layers:
		var issue=layers.build(self,data.geometry)
		if issue: return issue
	for at in starts:
		if not walkable(at): return "Blocked resident "+starts[at]
	for p in footprint.values()+posts.values():
		if not walkable(tile(p)): return "Blocked service anchor "+str(p)
	sync({})
	return ""

func walkable(at):
	return grid.region.has_point(at*2) and (not layers or (at.y%Levels.STRIDE>0 and at.y%Levels.STRIDE<layers.size.y and layers.grounded(at*2) and not at*2 in fixed)) and not grid.is_point_solid(at*2)

func sync(flags):
	if layers: layers.sync(self,flags)
	for id in doors:
		for node in gates[id]: grid.set_point_solid(node,not available(node,flags))

func door(sim,id,opened):
	var state=sim.state
	if not doors.has(id) or state.gates[id]==opened: return false
	if not opened:
		for person in sim.ids:
			var p=tile(state.people[person].pos)
			var q=tile(state.steps.get(person,state.people[person].pos))
			if p+q in gates[id]: return false
	state.gates[id]=opened
	state.revision+=1
	stats.invalidations+=1
	sync(state.gates)
	for person in sim.ids:
		var a=state.people[person]
		if a.task.is_empty():
			a.cool.clear()
			a.wake=state.tick+1
		elif not a.task.end:
			sim.trace(person,{"event":"route invalidated","door":id,"revision":state.revision})
	return true

func route(start,finish,occupied={}):
	var src=tile(start)
	var dest=tile(finish)
	if not walkable(src) or not walkable(dest) or dest in occupied: return []
	var blocked=[]
	for at in occupied:
		if at!=src and walkable(at):
			grid.set_point_solid(at*2,true)
			blocked.append(at)
	stats.searches+=1
	var path=[]
	if layers: path=layers.route(src,dest,blocked)
	else:
		var raw=grid.get_id_path(src*2,dest*2)
		for i in range(0,raw.size(),2): path.append(raw[i]/2)
	for at in blocked: grid.set_point_solid(at*2,false)
	return path

func approach(sim,id,op,target):
	if op=="eat": return sim.state.people[id].pos
	if op=="staff": return posts[id]
	if op=="request":
		var at=tile(sim.location(target))
		var best=[]
		var length=100000
		for adj in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var p=cm(at+adj)
			var path=route(sim.state.people[id].pos,p)
			if path and path.size()<length:
				best=p
				length=path.size()
		return best
	return footprint[target]

func interpolate(state,id):
	var p=state.people[id].pos
	if not state.steps.has(id): return p
	var q=state.steps[id]
	var f=state.tick%STEP
	if layers and absi(q[1]-p[1])>100: return p if f*2<STEP else q
	return [actions.motion(p[0],q[0],f),actions.motion(p[1],q[1],f)]

func arrive(sim):
	for id in sim.state.steps:
		sim.state.people[id].pos=sim.state.steps[id]
	sim.state.steps.clear()

func dispatch(sim):
	var s=sim.state
	var occupied={}
	for id in sim.ids: occupied[tile(s.people[id].pos)]=id
	for id in s.steps: occupied[tile(s.steps[id])]=id
	var order=sim.ids.duplicate()
	# Rotate priority at each synchronized movement boundary.
	for i in (s.tick/STEP)%order.size(): order.append(order.pop_front())
	for id in order:
		var a=s.people[id]
		var t=a.task
		if t.is_empty() or t.end or t.dest==a.pos: continue
		var path=[]
		if t.get("topology",-1)==s.revision and t.get("route",[]):
			path.append(tile(a.pos))
			for q in t.route: path.append(tile(q))
		else: path=route(a.pos,t.dest)
		if path.is_empty():
			sim.fail(id,"no route")
			continue
		if path.size()==1: continue
		if layers and path[1] in layers.corridors and not path[0] in layers.corridors[path[1]]:
			var busy=layers.corridors[path[1]].any(func(v):return v in occupied and occupied[v]!=id)
			if actions.claim(s.tick,STEP,true,busy)<0:
				stats.waits+=1
				t.wait+=1
				if t.wait>=24: sim.fail(id,"busy incline")
				continue
		if path[1] in occupied:
			var obstruction=occupied[path[1]]
			var resting=s.people[obstruction]
			if (not sim.melee or not sim.melee.holds(sim,obstruction)) and resting.task.is_empty() and not s.steps.has(obstruction) and not posts.has(obstruction) and not resting.essential:
				for dir in [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]:
					var aside=path[1]+dir
					if (not layers or not aside in layers.corridors) and walkable(aside) and edge(path[1],aside,s.gates) and not occupied.has(aside):
						s.steps[obstruction]=cm(aside)
						occupied[aside]=obstruction
						stats.detours+=1
						break
			path=route(a.pos,t.dest,occupied)
			if path.is_empty():
				stats.waits+=1
				t.wait+=1
				if t.wait>=8: sim.fail(id,"congestion")
				continue
			stats.detours+=1
		t.route=[]
		t.topology=s.revision
		for j in range(2,path.size()): t.route.append(cm(path[j]))
		t.wait=0
		stats.moves+=1
		occupied[path[1]]=id
		s.steps[id]=cm(path[1])

static func sim_count(n,limit):
	return (n is int or n is float) and n>=0 and n<=limit and n==floor(n)

func valid_state(data):
	if layers and (not sim_count(data.get("revision"),9007199254740990) or data.get("steps") is Dictionary and data.steps.values().any(func(v):return not point(v))): return false
	if not data.get("steps") is Dictionary or not data.get("gates") is Dictionary or not data.has("revision"): return false
	if data.gates.size()!=doors.size(): return false
	for id in doors:
		if not data.gates.get(id) is bool: return false
	var occupied={}
	for id in data.people:
		var a=data.people[id]
		var p=tile(a.pos)
		if p in occupied or (layers and not p in layers.points) or not available(p*2,data.gates) or not point(a.pos) or a.pos[0]!=p.x*100 or a.pos[1]!=p.y*100: return false
		occupied[p]=id
		if a.task:
			if not a.task.has("wait") or not a.task.get("route",[]) is Array: return false
			if layers and (not tile(a.task.dest) in layers.points or a.task.get("route",[]).size()>layers.points.size() or not sim_count(a.task.wait,24)): return false
			var last=tile(data.steps.get(id,a.pos))
			for pt in a.task.get("route",[]):
				if not point(pt) or (last.distance_to(tile(pt))!=1 and (not layers or not [last,tile(pt)] in layers.links)) or not grid.region.has_point(tile(pt)*2) or pt[0]!=tile(pt).x*100 or pt[1]!=tile(pt).y*100: return false
				if a.task.get("topology")==data.revision and not edge(last,tile(pt),data.gates): return false
				last=tile(pt)
	for id in data.steps:
		var q=data.steps[id]
		if not point(q) or not data.people.has(id) or q[0]!=tile(q).x*100 or q[1]!=tile(q).y*100 or tile(q) in occupied: return false
		var src=tile(data.people[id].pos)
		if not edge(src,tile(q),data.gates): return false
		occupied[tile(q)]=id
	return true
