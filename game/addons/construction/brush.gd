@tool
extends MeshInstance3D
@export_storage var stable_id:String
@export_storage var asset:String
@export var display_name:String
@export var tint:Color=Color.WHITE
@export_storage var interactive=false
@export_storage var prerequisite:String
@export_storage var contents="A page from a traveller’s journal."
@export_storage var event=""
var visits:PackedStringArray
var choices:PackedStringArray
@export_storage var routine=""
var routines:PackedStringArray

func _get_property_list() -> Array[Dictionary]:
	if asset in ["Ledger","Terminal"]:
		return [{"name":"read_text","type":TYPE_STRING,"hint":PROPERTY_HINT_MULTILINE_TEXT},{"name":"visit_event","type":TYPE_STRING,"hint":PROPERTY_HINT_ENUM,"hint_string":",".join(visits)},{"name":"unlock_after","type":TYPE_STRING,"hint":PROPERTY_HINT_ENUM,"hint_string":",".join(choices)}]
	if routines.size(): return [{"name":"routine_template","type":TYPE_STRING,"hint":PROPERTY_HINT_ENUM,"hint_string":",".join(routines)}]
	if asset!="Door" and not interactive: return []
	return [{"name":"unlock_after","type":TYPE_STRING,"hint":PROPERTY_HINT_ENUM,"hint_string":",".join(choices)}]

func _get(property):
	if property=="read_text":return contents
	if property=="visit_event":return event
	if property=="routine_template": return routine
	if property=="unlock_after": return prerequisite
	return null

func _set(property,value):
	if property=="read_text":
		contents=value
		return true
	if property=="visit_event":
		event=value
		return true
	if property=="routine_template":
		routine=value
		return true
	if property=="unlock_after":
		prerequisite=value
		return true
	return false

func record():
	var p=position*100
	var s=scale*100
	if not transform.is_finite() or scale.length()>100 or position.length()>10000: return {}
	var imported=asset.begins_with("library:")
	var angle=roundi(rotation_degrees.y*100) if imported else roundi(rotation_degrees.y/90.0)
	var valid=basis.is_equal_approx(Basis(Vector3.UP,deg_to_rad(angle*.01) if imported else angle*PI*.5).scaled_local(scale))
	var row={"id":stable_id,"asset":asset,"label":display_name,"at":[roundi(p.x),roundi(p.y),roundi(p.z)],"scale":[roundi(s.x),roundi(s.y),roundi(s.z)],"turn":posmod(angle,4) if valid else -1,"link":prerequisite}
	if asset in ["Ledger","Terminal"]:
		row.text=contents
		row.event=event
	if imported:
		row.turn=posmod(angle,36000) if valid else -1
		row.tint=tint.to_html(false)
		if routine: row.routine=routine
	return row
