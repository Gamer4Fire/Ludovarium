extends RefCounted
# World-space metres. A small skin covers Godot floor snap and capsule offset.
var solids=[]
var spawn
var size
var radius
var height
var limit=1.0
var slabs=[]
var slopes=[]

func configure(doc):
	size=doc.resolved.size*24
	if doc.sim.nav and doc.sim.nav.layers: slabs=doc.sim.nav.layers.slabs
	spawn=Vector3(doc.spawn.x,.06,doc.spawn.y)
	radius=doc.resolved.config.player.radius
	height=doc.resolved.config.player.height
	for box in doc.pack.rules.navigation.geometry:
		add(box[0],box[5],box[1],box[2],box[4],box[3],box[7]*.01 if box.size()==8 else 0,"")
	for r in doc.pack.instances:
		if r.has("mind"): continue
		var d=doc.resolved.index.catalog()[r.definition]
		add(r.x,doc.elevation(r.id),r.z,d.size[0],d.size[1],d.size[2],r.get("yaw",0),r.id if d.kind=="door" else "")
	for s in doc.slopes:
		var pose=Transform3D(Basis(Vector3.UP,s[3]*PI*.5),Vector3(s[0],s[2]*3,s[1]))
		slopes.append(pose.affine_inverse())
		for side in [-.96,.96]:
			var base=pose*Vector3(side,0,0)
			add(base.x,base.y,base.z,.1,4,6,s[3]*90,"")

func add(x,y,z,w,h,d,yaw,gate):
	var box=AABB(Vector3(-w*.5,0,-d*.5),Vector3(w,h,d))
	solids.append([Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),Vector3(x,y,z)).affine_inverse(),box,gate])
	limit=maxf(limit,y+h+1)

func allowed(p,flags):
	if not p.is_finite() or p.x<radius or p.z<radius or p.x>size.x-radius or p.z>size.y-radius or p.y<-.04 or p.y>limit: return false
	for r in solids:
		if r[2] and flags.get(r[2],false)==true: continue
		var local=r[0]*p
		var box=r[1]
		var dx=maxf(0,absf(local.x)-box.size.x*.5)
		var dz=maxf(0,absf(local.z)-box.size.z*.5)
		var dy=maxf(0,maxf(local.y+radius-box.size.y,-local.y-height+radius))
		if dx*dx+dy*dy+dz*dz<(radius-.04)*(radius-.04): return false
	for inv in slopes:
		var q=inv*p
		if absf(q.x)<1.0 and absf(q.z)<=3.0 and q.y<1.5-q.z*.5-.04 and q.y+height>1.5-q.z*.5-.12: return false
	return true

func supported(p,flags):
	if not allowed(p,flags): return false
	if absf(p.y)<=.18: return true
	for slab in slabs:
		if absf(p.y-slab[1]*3)<=.18 and slab[0].grow(.01).has_point(Vector2(p.x,p.z)): return true
	for inv in slopes:
		var local=inv*p
		if absf(local.x)<.96 and absf(local.z)<=3.05 and absf(local.y-1.5+local.z*.5)<=.18: return true
	return false

func reaches(observer,item,flags):
	return observer.is_finite() and item.is_finite() and observer.distance_squared_to(item)<=9 and supported(observer,flags) and sees(observer,item,flags)

func sees(observer,item,flags):
	var a=observer+Vector3.UP*1.4
	var b=item+Vector3.UP*1.1
	if absf(a.y-b.y)>1.5: return false
	return unobstructed(a,b,flags)

func volume_clear(p,anchor,flags):
	# A floor cuts the path only where its footprint exists. Incline openings
	# remain open. Cast separately from the interaction eye-height policy.
	var a=p+Vector3.UP*.12
	var b=anchor+Vector3.UP*.12
	for slab in slabs:
		var h=slab[1]*3.0
		if minf(a.y,b.y)<h and maxf(a.y,b.y)>=h:
			var q=a.lerp(b,(h-a.y)/(b.y-a.y))
			if slab[0].has_point(Vector2(q.x,q.z)): return false
	return unobstructed(a,b,flags)

func unobstructed(a,b,flags):
	for r in solids:
		if r[2] and flags.get(r[2],false)==true: continue
		if r[1].intersects_segment(r[0]*a,r[0]*b)!=null: return false
	return true
