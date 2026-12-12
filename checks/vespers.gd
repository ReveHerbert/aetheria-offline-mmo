extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/vespers-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func cross():
	for pressed in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.pressed=pressed
		e.device=34
		e.button_index=JOY_BUTTON_A
		root.push_input(e,true)

func step(n:int):
	for tick in n:g._physics_process(1./30.)

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if g.riding:g.toggle_mount()
	var total:=0
	for tag in ["ScallopFront","LanternDrums"]:
		var o:MeshInstance3D=g.world.stage.find_child(tag,true,false)
		expect(is_instance_valid(o),tag)
		if not o:continue
		expect(o.mesh.get_surface_count()==1 and o.mesh.surface_get_material(0) is ShaderMaterial,"material "+tag)
		var a:Array=o.mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var min_dist:=INF
		for i in range(0,indices.size(),3):
			var x:=vertices[indices[i]]
			var y:=vertices[indices[i+1]]
			var z:=vertices[indices[i+2]]
			# Closest point of any nondegenerate projected edge.
			for j in 3:
				var p:=Vector2(x.x,x.z)
				var q:=Vector2(y.x,y.z)
				var d:=p.length() if p==q else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,p,q).length()
				min_dist=minf(min_dist,d)
				var swap:=x
				x=y
				y=z
				z=swap
		expect(min_dist>g.College.RADIUS,"walkable disc "+tag)
		total+=indices.size()/3
		print("CARVING ",tag," clearance ",min_dist)
	for mode in [false,true]:
		g.set_camera_view(mode)
		expect(g.gates.action(g)=="Find the castle","approach")
		cross()
		step(140)
		expect(g.gates.action(g)=="Enter the castle","walk to gate")
		expect(g.walk_target==null,"walk completes")
		cross()
		step(18)
		expect(g.gates.current==g.gates.HALL and not g.world.stage.visible,"hall")
		g.gates.travel(g,g.gates.HOME)
		step(18)
		expect(g.gates.current==g.gates.HOME and g.world.stage.visible,"return")
		g.hud.open("pause")
		await process_frame
		expect(g.hud.modal.find_child("StickZone",true,false)!=null,"settings")
		g.hud.close()
	for site in [1,10,11,12,13,14,15,16,17,20]:
		g.join(site,false)
		var skyline:MeshInstance3D=g.world.stage.find_child("HorizonOfTheDrowned",true,false)
		expect(is_instance_valid(skyline)==(site>=10 and site<=17),"east shore "+str(site))
		if is_instance_valid(skyline):
			var aabb:AABB=skyline.global_transform*skyline.mesh.get_aabb()
			expect(aabb.position.x>37.,"range")
		# Entry deliberately leaves the enemy selection empty until Tab.
		for pressed in [true,false]:
			var key:=InputEventKey.new()
			key.physical_keycode=KEY_TAB
			key.keycode=KEY_TAB
			key.pressed=pressed
			root.push_input(key,true)
		expect(not g.town and g.valid_lock(),"target "+str(site))
		await process_frame
	expect(not FileAccess.file_exists(g.save_path),"free flight")
	print("VESPERS checks=",assertions," triangles=",total," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
