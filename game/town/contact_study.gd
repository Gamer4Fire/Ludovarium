extends RefCounted
var trace=[]
func xyz(p):
	return [p.x,p.y,p.z]
func before(body,live,delta,dir):
	trace.append({"origin":xyz(body.position),"velocity":xyz(body.velocity),"step":delta,"direction":xyz(dir),"floor":body.is_on_floor(),"cells":str(live.keys())})
func after(body):
	var row=trace.back()
	row.result=xyz(body.position)
	row.collisions=[]
	for i in body.get_slide_collision_count():
		var collision=body.get_slide_collision(i)
		for j in collision.get_collision_count():
			var node=collision.get_collider(j)
			row.collisions.append([xyz(node.global_position),xyz(collision.get_normal(j)),xyz(collision.get_position(j))])
func save(file):
	FileAccess.open(file+"-contacts.json",FileAccess.WRITE).store_string(JSON.stringify(trace,"",true,true))
