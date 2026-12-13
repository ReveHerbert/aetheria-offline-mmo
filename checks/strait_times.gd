extends SceneTree

var g
var a
var failures:=[]
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func route(p:Vector3,post:Vector3,hz:int)->int:
	for step in range(12*hz):
		if p.distance_to(post)<=a.crown.RADIUS:return step
		p=a._floor(p+a._path(p,post)*a.BOT_SPEED/float(hz))
	return -1

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	a.battleground(true)
	await process_frame
	if a.units.size()!=20 or a.size_mode!=10:quit(4);return
	for hz in [30,60,120]:
		var gap:=0
		var cover:=0
		var earliest:=99999
		var last:=0
		var mirrored:=0
		for i in 10:
			var p:Vector3=a.units[i].origin
			var q:Vector3=a.units[i+10].origin
			for j in 3:
				var post:Vector3=a.crown.POSTS[j]
				var other:Vector3=a.crown.POSTS[2-j]
				var f:=route(p,post,hz)
				var b:=route(q,other,hz)
				if f<0 or b<0 or absi(f-b)>1:failures.append([hz,i,j,f,b])
				if a._blocked(p,post)!=a._blocked(q,other):failures.append(["LOS",i,j])
				if a._blocked(p,post):cover+=1
				gap=maxi(gap,absi(f-b))
				earliest=mini(earliest,mini(f,b))
				last=maxi(last,maxi(f,b))
				mirrored+=1
		print("STRAIT travel Hz=",hz," pairs=",mirrored," min_s=",float(earliest)/hz," max_s=",float(last)/hz," max_gap_ticks=",gap," covered_pairs=",cover)
	a.leave()
	await process_frame
	print("STRAIT travel failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
