extends SceneTree
# Camera tests use a throwaway profile and real posed meshes. Never load a save.
var g
var checks:=0
var bad:=[]
var tried:=0
var hits:=0
var hero_clear:=0
var views:=0
var missed:={}
var view_size:Vector2

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		if bad.size()<12:print("FAIL ",msg)
		bad.append(msg)

func exposed(foe:Dictionary)->bool:
	var cam:Camera3D=g.world.camera
	var right:=cam.global_basis.x
	var margin:=.207 if g.companions.size()>=19 else .18
	for x:float in [0.,-.23,.23,-.53,.53,-.90,.90,-1.23,1.23]:
		for y:float in [.39,.53,.28,.66,.21,.76,.14,.085]:
			var p:=cam.unproject_position(foe.node.position+right*x+Vector3.UP*(foe.plate_height*y))
			var uv:=p/view_size
			if uv.y<.03 or uv.y>.95 or uv.x<.012 or uv.x>.988:continue
			if uv.x<margin and uv.y<.68 or uv.x>.8 and uv.y>.755:continue
			if uv.y<.135 and absf(uv.x-.5)<.242:continue
			if uv.y>.79 and absf(uv.x-.5)<.191:continue
			if is_same(g.pick_enemy(p),foe):return true
	return false

func room(id:int,dist:float):
	var w=g.world
	var cam:Camera3D=w.camera
	w.initialized=false
	w.distance=dist
	w.follow(g.player.position,0.,false)
	var pos:Vector3=g.player.position
	var center:=cam.unproject_position(pos+Vector3.UP*.9)/view_size
	var label:="%s/%s/%s"%[id,roundi(view_size.aspect()*100),dist]
	views+=1
	if center.x>.205 and center.x<.77 and center.y>.16 and center.y<.79:hero_clear+=1
	else:check(false,"hero on "+label+" "+str(center))
	for foe in g.enemies:
		tried+=1
		var ok:=exposed(foe)
		if ok:hits+=1
		else:
			var key:=str(id)+"/"+str(g.enemies.find(foe))
			missed[key]=missed.get(key,0)+1
			check(false,"no direct hit "+label+" "+key+" "+str(cam.unproject_position(foe.node.position+Vector3.UP)/view_size))
	for k in 8:
		var at:=pos+Vector3.RIGHT.rotated(Vector3.UP,k*PI*.25)*3.
		var actual=w.ground_point(cam.unproject_position(at))
		check(actual!=null and actual.distance_to(at)<.0008,"ground "+label)
	if w.get("diagonal"):
		var east:Vector3=w.view_direction(Vector3.RIGHT)
		check(east.is_equal_approx(cam.global_basis.x),"wrong right")
		check(w.view_direction(Vector3.FORWARD).dot(east)<.001,"wrong north")
		check(is_equal_approx(w.view_direction(Vector3(.5,0.,.5)).length_squared(),.5),"stick speed")

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.set_camera_view(false)
	for id in g.routes.size():
		g.direct_mode=true
		g.join(id,false,id==14)
		await process_frame
		check(not g.town and g.enemies.size()>=4,"join "+str(id))
		for width in [1440,1080,1920]:
			root.size=Vector2i(width,810)
			await process_frame
			view_size=root.get_visible_rect().size
			for r:float in [20.,12.8,25.]:room(id,r)
		g.set_camera_view(true)
		check(is_equal_approx(g.world.camera.fov,60.),"MMO")
		g.set_camera_view(false)
		g.city()
		await process_frame
	print("LENS hero=",hero_clear,"/",views," visible targets=",hits,"/",tried," checks=",checks," misses=",missed," errors=",bad.size())
	g.end_session(0 if bad.is_empty() else 1)
