extends RefCounted
# The external comparison loads this same file for historical packs.
const CYCLE=10000000
const WARM=2000000
const POINTS=[Vector3(12,0,12),Vector3(108,0,12),Vector3(108,0,108),Vector3(12,0,108),Vector3(12,0,12),Vector3(60,0,60)]
var origin=-1
var last=-1
var rows=[]
var duration=2*CYCLE

static func position_at(us):
	var t=us%CYCLE
	# Six distinct 100 ms holds. Even 30 Hz samples all six teleports.
	if t>=9400000: return POINTS[((t-9400000)/100000)%2*2]
	var leg=t*6/CYCLE
	return POINTS[leg].lerp(POINTS[(leg+1)%6],float(t*6%CYCLE)/CYCLE)

func begin(host,now,path):
	if origin<0: origin=now+WARM
	var us=now-origin
	if last>=0:
		rows.back().append(now-last)
		rows.back().append(mini(now,origin+duration)-last)
	if us>=duration:
		var f=FileAccess.open(path,FileAccess.WRITE)
		if not f:
			printerr("FAIL timed route output")
			host.get_tree().quit(1)
			return false
		f.store_line("time_us,x,z,center_ready,stream_us,attach_us,detach_us,live,pending,insertions,stale,frame_us,covered_us")
		for row in rows: f.store_csv_line(PackedStringArray(row))
		f.close()
		print("TIMED frames=",rows.size()," duration_us=",duration," errors=",host.grid.errors)
		host.get_tree().quit(int(host.grid.errors!=0 or host.grid.peak>9))
		return false
	if us>=0 and last<0:
		origin=now
		us=0
	host.player.position=position_at(maxi(us,0))
	if us>=0: last=now
	return true

func record(host):
	if last<0: return
	var g=host.grid
	var p=host.player.position
	rows.append([last-origin,p.x,p.z,int(g.live.has(g.center)),g.spent_us,g.attached_us,g.unloaded_us,g.live.size(),g.pending.size(),g.inserted,g.discarded])
