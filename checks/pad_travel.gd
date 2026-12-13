extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/hubpad-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func axis(code:JoyAxis,v:float,pad:=33):
	var e:=InputEventJoypadMotion.new()
	e.device=pad
	e.axis=code
	e.axis_value=v
	root.push_input(e,true)

func button(code:JoyButton,down:bool,pad:=33):
	var e:=InputEventJoypadButton.new()
	e.device=pad
	e.button_index=code
	e.pressed=down
	root.push_input(e,true)

func tap(code:JoyButton,pad:=33):
	button(code,true,pad)
	button(code,false,pad)

func ticks(count:int,hz:=60.):
	for i in count:g._physics_process(1./hz)

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	var pad=g.harbor_pad
	expect(pad.active(g),"start")
	expect(g.profile.stick_zone==18 and pad.zone("12")==18 and pad.zone(400)==18,"clean zone")
	if g.riding:tap(JOY_BUTTON_Y)
	expect(not g.riding,"dismount")
	var origin:Vector3=g.player.position
	g.set_camera_view(false)
	for z in pad.ZONES:
		for i in 16:
			var d:=Vector2.from_angle(i*PI/8.)
			expect(pad.radial(d*(z*.01-.001),z*.01)==Vector2.ZERO,"drift")
			expect(pad.radial(d*((z*.01+1.)*.5),z*.01).is_equal_approx(d*.5),"half")
			expect(pad.radial(d*1.3,z*.01).is_equal_approx(d),"cap")
	axis(JOY_AXIS_LEFT_X,.10)
	axis(JOY_AXIS_LEFT_Y,.10)
	ticks(12)
	expect(origin.is_equal_approx(g.player.position),"noise")
	axis(JOY_AXIS_LEFT_Y,0.)
	axis(JOY_AXIS_LEFT_X,.59)
	ticks(12)
	var half:float=g.player.position.distance_to(origin)
	axis(JOY_AXIS_LEFT_X,1.)
	axis(JOY_AXIS_LEFT_Y,1.)
	var before:Vector3=g.player.position
	ticks(12)
	var full:float=before.distance_to(g.player.position)
	expect(full>.91 and full<1.10 and absf(half/full-.5)<.001,"walk %f / %f"%[half,full])
	axis(JOY_AXIS_LEFT_X,0.)
	axis(JOY_AXIS_LEFT_Y,0.)
	g.player.position=origin
	tap(JOY_BUTTON_A)
	expect(g.walk_target!=null,"find castle")
	axis(JOY_AXIS_LEFT_X,-.9)
	ticks(1)
	expect(g.walk_target==null,"override path")
	axis(JOY_AXIS_LEFT_X,0.)
	g.world.distance=20.
	axis(JOY_AXIS_RIGHT_Y,1.)
	ticks(12)
	expect(is_equal_approx(g.world.distance,22.2),"zoom")
	axis(JOY_AXIS_RIGHT_Y,0.)
	tap(JOY_BUTTON_RIGHT_STICK)
	expect(is_equal_approx(g.world.distance,20.),"reset zoom")
	g.set_camera_view(true)
	for hz in [30.,60.,120.]:
		var yaw:float=g.world.view.yaw
		axis(JOY_AXIS_RIGHT_X,1.)
		ticks(int(.5*hz),hz)
		expect(absf(angle_difference(yaw,g.world.view.yaw)-1.425)<.001,"orbit "+str(hz))
		axis(JOY_AXIS_RIGHT_X,0.)
		axis(JOY_AXIS_RIGHT_Y,1.)
		ticks(int(hz),hz)
		expect(is_equal_approx(g.world.view.pitch,1.01),"pitch clamp")
		axis(JOY_AXIS_RIGHT_Y,0.)
		tap(JOY_BUTTON_RIGHT_STICK)
		ticks(int(hz),hz)
		expect(absf(g.world.view.pitch-.14)<.01,"recenter")
	before=g.player.position
	var forward:Vector3=g.world.view_direction(Vector3.FORWARD)
	axis(JOY_AXIS_LEFT_Y,-1.)
	ticks(8)
	expect((g.player.position-before).normalized().dot(forward)>.99,"MMO heading")
	axis(JOY_AXIS_RIGHT_X,.8)
	tap(JOY_BUTTON_START)
	await process_frame
	await process_frame
	expect(g.hud.page=="pause","pause")
	before=g.player.position
	var stopped:float=g.world.view.yaw
	var setting=g.hud.find_child("StickZone",true,false)
	expect(is_instance_valid(setting),"stick control")
	if is_instance_valid(setting):
		for z in [24,30,12,18]:
			setting.pressed.emit()
			expect(g.profile.stick_zone==z and str(z) in setting.text,"zone "+str(z))
		# Reduce the dead zone while the controller is resting off-centre.
		for i in 2:setting.pressed.emit()
		axis(JOY_AXIS_LEFT_Y,.22)
		setting.pressed.emit()
		expect(g.profile.stick_zone==12,"change dead zone")
		for width in [1080,1440,1920]:
			root.size=Vector2i(width,810)
			await process_frame
			await process_frame
			var area:Rect2=g.hud.modal.get_global_rect()
			var view:Rect2=root.get_visible_rect()
			print("PAUSE ",width," ",area," ",view)
			expect(view.encloses(area.grow(6.)),"pause fits "+str(width))
			expect(area.encloses(setting.get_global_rect()),"zone control fits")
	tap(JOY_BUTTON_START)
	expect(g.hud.page=="","resume")
	ticks(12)
	expect(before==g.player.position and is_equal_approx(stopped,g.world.view.yaw),"rearm both")
	axis(JOY_AXIS_RIGHT_X,.03)
	axis(JOY_AXIS_LEFT_Y,.03)
	axis(JOY_AXIS_LEFT_X,1.)
	ticks(3)
	expect(before!=g.player.position,"neutral unlocks")
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	before=g.player.position
	ticks(3)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	ticks(3)
	expect(before==g.player.position,"regain focus")
	axis(JOY_AXIS_LEFT_X,0.)
	axis(JOY_AXIS_LEFT_X,-1.)
	ticks(2)
	expect(before!=g.player.position,"move after focus")
	Input.joy_connection_changed.emit(33,false)
	before=g.player.position
	ticks(3)
	expect(before==g.player.position,"disconnect")
	axis(JOY_AXIS_LEFT_X,1.,34)
	ticks(3)
	expect(before!=g.player.position,"second pad")
	axis(JOY_AXIS_LEFT_X,0.,34)
	g.player.position=origin
	button(JOY_BUTTON_X,true)
	Input.joy_connection_changed.emit(33,false)
	ticks(2)
	expect(g.leap.hub.cooldown==0. and g.player.position==origin,"cancel pending dash")
	tap(JOY_BUTTON_X)
	ticks(5)
	var gait=g.player.get_node("Figure").get_meta("footwork").gait
	expect(gait._surge.length()>.9,"dash posture")
	ticks(7)
	expect(g.leap.hub.cooldown>0. and g.player.position.distance_to(origin)>3.4,"dash")
	expect(gait._compression>0.,"dash landing")
	tap(JOY_BUTTON_X)
	ticks(8)
	expect(g.leap.height>.5,"jump on cooldown")
	ticks(34)
	expect(gait._compression>.85 and g.leap.height==0.,"jump landing")
	ticks(8)
	tap(JOY_BUTTON_Y)
	expect(gait._compression==0.,"mount resets landing")
	expect(g.riding,"mount")
	axis(JOY_AXIS_LEFT_Y,-.7)
	before=g.player.position
	ticks(36)
	expect(before.distance_to(g.player.position)>.35,"ride")
	axis(JOY_AXIS_LEFT_Y,0.)
	tap(JOY_BUTTON_Y)
	g.join(1,false)
	expect(not pad.active(g) and not g.town,"combat isolation")
	before=g.player.position
	axis(JOY_AXIS_LEFT_Y,-1.)
	tap(JOY_BUTTON_START)
	tap(JOY_BUTTON_X)
	ticks(4)
	expect(g.hud.page=="pause" and before==g.player.position and g.leap.hub.cooldown==0.,"pause isolates hub and battle")
	tap(JOY_BUTTON_START)
	expect(g.hud.page=="","resume combat")
	g.city()
	await process_frame
	before=g.player.position
	ticks(4)
	expect(before==g.player.position,"no movement on return")
	expect(not FileAccess.file_exists(g.save_path),"free flight writes nothing")
	print("PAD_TRAVEL checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
