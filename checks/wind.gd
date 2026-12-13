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
	for id in g.MOUNTS.size():
		g.profile.mount=id
		g.riding=true
		g.rebuild_player()
		var mount=g.mounted
		var wake=mount.get_node("Spindrift")
		expect(wake.id==id and not wake.visible,"rig %d"%id)
		g.player.position=Vector3(38.,11.,3.)
		g.player.rotation.y=PI
		m.flight_fraction=1.
		m.speed=7.
		var step:=1./60. if id%2==0 else 1./30.
		m._down=true
		for i in roundi(.67/step):
			m.advance(g,Vector3.FORWARD,step)
		m._down=false
		expect(wake.visible and m.glide>.7 and wake.pressure>.8 and m.beat_rate<1.,"descent %d"%id)
		expect(wake.port[0].distance_to(wake.port[21])>2.,"history %d"%id)
		var prev:Vector3=wake.port[8]
		var floor_y:float=g.player.position.y
		m.advance(g,Vector3.RIGHT,step)
		expect(wake.port.has(prev) and is_equal_approx(g.player.position.y,floor_y),"bank")
		for i in 150:m.advance(g,Vector3.ZERO,step)
		expect(not wake.visible and is_zero_approx(m.speed) and m.glide<.01,"fade %d"%id)
		m.stop_at_bank(g)
		expect(not wake.visible and g.player.position.y==0 and m.glide==0,"land")
		if id%3==0:await process_frame
	print("WIND rides=",g.MOUNTS.size()," checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
