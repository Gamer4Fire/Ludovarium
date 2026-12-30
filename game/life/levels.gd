@tool
extends RefCounted
# Navigation chart only. Positions in save files remain pairs of centimetres.
# The chart stride leaves a gap between floors. Only explicit edges cross it.
const STRIDE=128
const RISE=3
const LIMIT=5
var graph=AStar3D.new()
var support={}
var heights={}
var links={}
var floors={}
var points={}
var edges={}
var size
var slabs=[]
var spans=[]
var corridors={}

static func offset(level):
	return Vector2i(0,level*STRIDE)

static func level(p):
	return int(p.y/STRIDE)

func origin(id):
	return offset(floors.get(id,0))

func physical(p):
	return Vector3(p.x,heights.get(p,level(p)*RISE),p.y%STRIDE)

func grounded(node):
	return node.y<STRIDE*2 or support.has(node)

func setup(data,extent):
	size=extent
	if size.y>=STRIDE or size.x*size.y>4096: return "Layered locations need fewer than 128 m depth and at most 4096 square metres"
	if not data is Dictionary or data.size()!=3 or not data.get("floors") is Dictionary or not data.get("decks") is Array or not data.get("links") is Array or data.decks.size()>256 or data.links.size()>32 or data.floors.size()>256: return "Invalid layers / maximum 32 links"
	floors=data.floors
	for f in floors.values():
		if not f is int or f<0 or f>=LIMIT: return "Invalid floor"
	for b in data.decks:
		if not b is Array or b.size()!=5: return "Invalid floor surface"
		for n in b:
			if not n is int or n<1 or n>307200: return "Invalid deck dimensions"
		if b[4]>=LIMIT or b[2]>2300 or b[3]>2300 or 2*b[0]<b[2] or 2*b[1]<b[3] or 2*b[0]+b[2]>200*size.x or 2*b[1]+b[3]>200*size.y: return "Deck outside location"
		var rect=Rect2(Vector2(b[0],b[1])*.01-Vector2(b[2],b[3])*.005,Vector2(b[2],b[3])*.01)
		slabs.append([rect,b[4]])
		for x in range(ceili(rect.position.x*2),floori(rect.end.x*2)+1):
			for z in range(ceili(rect.position.y*2),floori(rect.end.y*2)+1):
				support[Vector2i(x,z)+offset(b[4])*2]=true
	spans=data.links
	return ""

func build(nav,geometry):
	for span in spans:
		if not span is Array or span.size()!=5 or not span[4] is String: return "Invalid link"
		for i in 4:
			if not span[i] is int or span[i]<0 or span[i]>3072: return "Invalid link fields"
		if span[2]>=LIMIT-1 or span[3]>3: return "Invalid link direction or storey"
		var dir=[Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT][span[3]]
		var across=Vector2i(dir.y,-dir.x)
		var low=Vector2i(span[0],span[1])+offset(span[2])-dir*3
		var high=low+dir*6+offset(1)
		if low.x<1 or low.x>=size.x or low.y%STRIDE>=size.y or high.x<1 or high.x>=size.x or high.y%STRIDE>=size.y: return "Link outside location "+span[4]
		if not nav.walkable(low-dir) or not nav.walkable(low) or not nav.walkable(high) or not nav.walkable(high+dir): return "Missing or obstructed landing "+span[4]
		var corridor=[low-dir,high,high+dir]
		for i in 6: corridor.append(low+dir*i)
		for v in corridor:
			if v in corridors: return "Overlapping link or approach "+span[4]
			corridors[v]=corridor
		for step in range(13):
			var node=low*2+dir*step
			var location=Vector2(node-offset(span[2])*2)*.5
			var altitude=span[2]*3+step*.25
			for box in geometry:
				if box[5]+box[4]<=altitude or box[5]>=altitude+1.95: continue
				var delta=location-Vector2(box[0],box[1])
				if box.size()==8: delta=delta.rotated(deg_to_rad(box[7]*.01))
				if absf(delta.x)<=box[2]*.5+.45 and absf(delta.y)<=box[3]*.5+.45: return "Insufficient link headroom "+span[4]
			for side in [-1,0,1]:
				var sample=node+across*side
				if sample in nav.fixed or sample+offset(1)*2 in nav.fixed: return "Obstructed incline "+span[4]
				for gate in nav.gates.values():
					if sample in gate or sample+offset(1)*2 in gate: return "Keep door clear of incline "+span[4]
				if step<12 and sample+offset(1)*2 in support: return "Cut a stairwell through the upper deck "+span[4]
		for i in range(1,6):
			var p=low+dir*i
			if p in heights: return "Crossing inclines "+span[4]
			heights[p]=level(low)*RISE+i*.5
			support[p*2]=true
			for side in [-1,1]:
				nav.fixed[p*2+across*side]=true
				nav.fixed[(p+across*side)*2]=true
		for i in 6:
			var a=low+dir*i
			var b=a+dir if i<5 else high
			links[[a,b]]=true
			links[[b,a]]=true
		nav.fixed[(low+dir*5)*2+dir]=true
	for f in LIMIT:
		if f and not slabs.any(func(s): return s[1]==f) and not spans.any(func(s): return s[2]==f): continue
		for x in range(1,size.x):
			for z in range(1,size.y):
				var p=Vector2i(x,z)+offset(f)
				if not grounded(p*2) or p*2 in nav.fixed: continue
				var id=points.size()
				points[p]=id
				edges[p]=[]
				graph.add_point(id,physical(p))
	for p in points:
		for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
			var q=p+dir
			if q in points and not p in heights and not q in heights and grounded(p+q) and not p+q in nav.fixed: connect_edge(p,q)
	for pair in links:
		if not pair[0] in points or not pair[1] in points: return "Invalid incline landing"
		if points[pair[0]]<points[pair[1]]: connect_edge(pair[0],pair[1])
	return ""

func connect_edge(p,q):
	graph.connect_points(points[p],points[q])
	edges[p].append(q)
	edges[q].append(p)

func sync(nav,flags):
	for id in nav.gates:
		for v in nav.gates[id]:
			if v.x%2==0 and v.y%2==0:
				if v/2 in points: graph.set_point_disabled(points[v/2],not nav.available(v,flags))
			else:
				var dir=Vector2i(v.x%2,v.y%2)
				var a=(v-dir)/2
				var b=a+dir
				if not a in points or not b in edges[a]: continue
				var connected=graph.are_points_connected(points[a],points[b])
				if connected!=nav.available(v,flags):
					if connected: graph.disconnect_points(points[a],points[b])
					else: graph.connect_points(points[a],points[b])

func route(a,b,blocked):
	if not a in points or not b in points: return []
	for p in blocked:
		if p in points: graph.set_point_disabled(points[p],true)
	var path=[]
	for id in graph.get_point_path(points[a],points[b]):
		path.append(Vector2i(roundi(id.x),roundi(id.z))+offset(floori(id.y/RISE)))
	for p in blocked:
		if p in points: graph.set_point_disabled(points[p],false)
	return path
