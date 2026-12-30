@tool
extends MeshInstance3D
@export_storage var stable_id:String
@export_storage var asset:String
@export var display_name:String
@export_storage var prerequisite:String
var choices:PackedStringArray

func _get_property_list() -> Array[Dictionary]:
	if asset!="Door": return []
	return [{"name":"unlock_after","type":TYPE_STRING,"hint":PROPERTY_HINT_ENUM,"hint_string":",".join(choices)}]

func _get(property):
	if property=="unlock_after": return prerequisite
	return null

func _set(property,value):
	if property=="unlock_after":
		prerequisite=value
		return true
	return false

func record():
	var p=position*100
	var s=scale*100
	var angle=roundi(rotation_degrees.y/90.0)
	var valid=basis.is_equal_approx(Basis(Vector3.UP,angle*PI*.5).scaled_local(scale))
	return {"id":stable_id,"asset":asset,"label":display_name,"at":[roundi(p.x),roundi(p.y),roundi(p.z)],"scale":[roundi(s.x),roundi(s.y),roundi(s.z)],"turn":posmod(angle,4) if valid else -1,"link":prerequisite}
