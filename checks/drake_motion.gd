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
	var m=g.mount_motion
	var legs=load("res://code/spectral_legs.gd").LEGS
	for id in [0,2,12,13,14,15,16]:
		var trace=[]
		for pick in [0,1,2]:
			g.profile.mount=id
			g.profile.mount_sizes={str(id):pick}
			g.riding=true
			g.rebuild_player()
			var mesh:Node3D=g.mounted
			var chest:=mesh.get_node("Joint0/Joint1") as Node3D
			var tail=chest.get_node("Joint16" if id<5 else "Legend/tail")
			var gait=m.GAITS[2 if id==2 else 0]
			var forearms=[]
			mesh.rotation=Vector3.ZERO
			mesh.position=Vector3.ZERO
			var origin=[]
			var palms=[]
			if id<5:
				for path in legs:
					var arm=chest.get_node(path)
					var paw=arm.get_node("Carpus")
					paw.flex()
					expect(arm.scale.x>1.36 and arm.scale.y>1.12 and arm.scale.z>1.41,"load-bearing bone")
					forearms.append(arm)
					origin.append(arm.transform)
					palms.append(paw.transform)
					if id==2:
						var pivot=chest.to_local(arm.global_position)
						expect(absf(pivot.z-(1.731 if pivot.z>0 else -2.053))<.002,"girdle %s %s"%[path,pivot])
			else:
				var limbs=0
				for node in chest.get_node("Legend").get_children():
					if node.name.begins_with("leg_"):
						limbs+=1
						expect(node.scale.x>1.5 and node.scale.y>1.12 and node.scale.z>1.44,"broad foot")
				expect(limbs==(2 if id==15 else 4),"limb count %d"%id)
			m.reset()
			g.player.position=Vector3(38.,11.,3.)
			var dt:float=1./[30.,60.,120.][pick]
			var count:=roundi(1./dt)
			m.speed=gait.speed
			var i:=0
			for turn in [1.,-1.]:
				var delay:=false
				for f in count:
					m.flight_fraction=smoothstep(0.,.26,f*dt) if i==0 else 1.
					m._stroke=fposmod((i+f+1)*dt*TAU,TAU)
					m._pose(g,0,gait,turn*gait.turn,0.,dt)
					var pose:Vector4=m.rudder.bend
					expect(pose.is_finite() and pose.length()<1.47,"bounded %d"%id)
					if turn<0. and m.rudder.base_turn>0. and m.rudder.tip_turn<0.:delay=true
					for arm in forearms:
						var paw=arm.get_node("Carpus")
						var before=arm.transform
						var carpus=paw.transform
						paw.flex()
						expect(arm.transform.is_equal_approx(before) and paw.transform.is_equal_approx(carpus),"repeated mixer %d"%id)
				i+=count
				expect(m.rudder.tip_turn*turn<-.8,"bend %d"%id)
				if turn<0.:expect(delay,"lag %d"%id)
				for arm in forearms:
					var paw=arm.get_node("Carpus")
					expect(paw.folded and paw.rotation.x>.73 and arm.rotation.x>.54,"fold %d"%id)
			trace.append(m.rudder.bend)
			expect(tail.extra_cull_margin>=2.4,"bound expansion %d"%id)
			m.stop_at_bank(g)
			expect(m.rudder.bend==Vector4.ZERO and g.player.position.y==0.,"land %d"%id)
			for j in forearms.size():
				var arm=forearms[j]
				var paw=arm.get_node("Carpus")
				expect(arm.transform.is_equal_approx(origin[j]) and paw.transform.is_equal_approx(palms[j]),"recover contact %d %d"%[id,j])
			await process_frame
		expect(trace[0].distance_to(trace[2])<.025,"rate stability %d"%id)
	print("DRAKE rigs=7 sizes=3 checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
