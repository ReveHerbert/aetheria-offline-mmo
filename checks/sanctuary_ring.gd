extends SceneTree
var g
var failures:=[]
var checks:=0
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)
func key(code:Key):
	for pressed in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.physical_keycode=code
		k.pressed=pressed
		root.push_input(k,true)
func _start():
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	var a=g.arena
	a.battleground()
	await process_frame
	var c=a.crown
	expect(c.RADIUS>3.2 and c.POSTS[1].distance_to(c.POSTS[0])>c.RADIUS*2.,"distinct zones")
	expect(a._isle.get_node("Shore").scale.z>1.6,"extended masonry")
	for i in 3:
		var l=c.lamps[i]
		var floor_mesh=l.get_node("Tidepool")
		expect(l.position==c.POSTS[i] and is_equal_approx(floor_mesh.mesh.size.x,c.RADIUS*2.),"same radius")
		expect(l.get_node("Reliquary").mesh.get_faces().size()>1400,"carved")
		for u in a.units:u.node.position=Vector3(8.,0.,0.)
		for j in 128:
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/128.)
			var spot:Vector3=c.POSTS[i]+dir*c.RADIUS
			expect(spot.distance_to(a._floor(spot))<.001,"walkable %d"%i)
			c.pull=[0.,0.,0.]
			g.player.position=spot-dir*.008
			c.advance(a,.01)
			expect(c.pull[i]>.0,"inside")
			for k in 3:
				if k!=i:expect(c.pull[k]==0.,"overlap")
			var old:float=c.pull[i]
			g.player.position=spot+dir*.008
			c.advance(a,.01)
			expect(is_equal_approx(c.pull[i],old),"outside")
		g.set_camera_view(false)
		for zoom in [15.,21.3,24.]:
			a._zoom=zoom
			for j in 24:
				g.player.position=c.POSTS[i]+Vector3.RIGHT.rotated(Vector3.UP,TAU*j/24.)*c.RADIUS
				a._camera(.016)
				var p:Vector2=g.world.camera.unproject_position(g.player.position+Vector3.UP)
				expect(p.x>88. and p.x<1352. and p.y>88. and p.y<685.,"player outside %d %f"%[i,zoom])
		g.set_camera_view(true)
		g.player.position=c.POSTS[i]
		for j in 15:a._camera(.016)
		expect(not g.world.camera.is_position_behind(g.player.position+Vector3.UP),"third person")
	a.open()
	expect(not a.crown.active and a.PILLARS==a.Courts.LAYOUTS[0],"restore pillars")
	expect(a._isle.get_node("Shore").scale.z==1. and a._floor(Vector3(0,0,10.)).z<6.31,"restore floor")
	a.leave()
	await process_frame
	print("POOLS checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
