@tool
extends RefCounted
const MATERIALS=["Brick","Mortar","Timber","Stone","Slate","Clay"]
const COLORS=["ac5039","c8b694","935c34","807d75","394960","b64b29"]
const DENSITY=[1800,2000,550,2600,2750,1900]
const CHOICES={"wall":["Brick + mortar","Timber"],"roof":["Slate + wood","Clay + wood"],"base":["Stone + mortar","Brick + mortar"]}

static func rectangle(a:Vector3,b:Vector3)->Dictionary:
	return {"version":1,"x":roundi(minf(a.x,b.x)),"z":roundi(minf(a.z,b.z)),
		"width":roundi(absf(a.x-b.x)),"depth":roundi(absf(a.z-b.z)),
		"door":2,"window":0,"wall":0,"roof":0,"base":0,"colors":COLORS.duplicate(),"density":DENSITY.duplicate()}

var pieces={}
var paints=[]
var solids=[]
var cubic_cm={}
var mass_mg:int=0
var entry
var bounds
func bake(d,nav,boxes)->String:
	var fields=["version","x","z","width","depth","door","window","wall","roof","base","colors","density"]
	if not d is Dictionary or d.size()!=fields.size() or not d.has_all(fields):return "Incomplete building record."
	for key in fields:
		if key not in ["colors","density"] and (not d[key] is int or d[key]<0 or d[key]>3072):return "Invalid building "+key
	if d.version!=1 or not d.colors is Array or d.colors.size()!=6:return "Check building version and palette."
	if not d.density is Array or d.density.size()!=6:return "Choose six material densities."
	for n in d.density:
		if not n is int or n<1 or n>30000:return "Use a density of 1-30000 kg per cubic metre."
	for c in d.colors:
		if not c is String or c.length()!=6 or not Color.html_is_valid(c):return "Choose a solid material colour."
	if d.x<1 or d.z<1 or d.x+d.width>=nav.extent[0]*24 or d.z+d.depth+1>=nav.extent[1]*24:return "Keep the house and entrance inside the map."
	var plan=WorldLedger.new().construction_plan(PackedInt32Array([d.width,d.depth,d.door,d.window,d.wall,d.roof,d.base]))
	if not plan:return "Use 5-12 m sides, valid profiles and openings at least 2 m from corners."
	bounds=AABB(Vector3(d.x-.3,0,d.z-.3),Vector3(d.width+.6,3.3,d.depth+.6))
	entry=Vector2i(d.x+d.door,d.z+d.depth)
	for id in boxes:
		if bounds.intersects(boxes[id]) and (boxes[id].position.y>0 or boxes[id].end.y>3):return "Use flat open ground away from "+id
	var volumes=plan.pop_front()
	for i in MATERIALS.size():
		mass_mg+=volumes[i]*d.density[i]
		if volumes[i]:cubic_cm[MATERIALS[i]]=volumes[i]
	for part in plan:
		var x=d.x+part[1]*.01
		var z=d.z+part[2]*.01
		var w=part[3]*.01
		var h=part[5]*.01
		var depth=part[4]*.01
		var y=part[6]*.01
		var color=d.colors[part[7]]
		var shape=AABB(Vector3(x-w*.5,y,z-depth*.5),Vector3(w,h,depth))
		if part[0]!=0:
			for id in boxes:
				if shape.grow(.02).intersects(boxes[id]):return "Building collides with "+id+". Move the wall or object."
			solids.append([nav.geometry.size(),color])
			nav.geometry.append([x,z,w,depth,h,y,"ffffff"])
		else:
			paints.append([nav.paint.size(),color])
			nav.paint.append([x,z,w,depth,"ffffff"])
		pieces[part[0]]=[shape,color]
	return ""

# The pack fingerprint includes structural boxes. Attach swatches only after
# resolving it, so presentation edits cannot invalidate a saved position.
func decorate(nav):
	for pair in solids:nav.geometry[pair[0]][6]=pair[1]
	for pair in paints:nav.paint[pair[0]][4]=pair[1]
