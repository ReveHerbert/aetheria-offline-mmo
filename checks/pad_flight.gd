extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/padfly-") or OS.get_cmdline_user_args() not in [PackedStringArray(["--free-flight"]),PackedStringArray(["--study"])] or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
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

const UP:=JOY_AXIS_TRIGGER_RIGHT
const DOWN:=JOY_AXIS_TRIGGER_LEFT

func key(code:Key,down:bool):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=down
	root.push_input(event,true)

func altitude()->float:
	return g.player.position.y

func level(where:String):
	var h:=altitude()
	ticks(14)
	expect(altitude()==h,where)

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	var pad=g.harbor_pad
	expect(pad.active(g),"start")
	if g.free_flight:
		expect("Space to climb" in g.hud.notice_label.text,"keyboard intro")
		axis(UP,.15)
		g.hud.refresh(.01)
		expect("RT to climb" in g.hud.notice_label.text,"controller intro")
		axis(UP,0.)
	if g.riding:tap(JOY_BUTTON_Y)
	axis(UP,1.)
	tap(JOY_BUTTON_Y)
	expect(g.riding,"mount")
	level("held while mounting")
	expect("LT to descend" in g.hud.notice_label.text,"flight card")
	key(KEY_CTRL,true)
	key(KEY_CTRL,false)
	ticks(1)
	expect("Ctrl to descend" in g.hud.notice_label.text,"keyboard card")
	g.hud.toast("Quest",1.)
	tap(JOY_BUTTON_RIGHT_STICK)
	ticks(2)
	expect(g.hud.notice_label.text=="Quest","game notices win")
	axis(UP,0.)
	for drift in [-1.,0.,.08,.1]:
		axis(UP,drift)
		level("trigger drift")
		expect(pad.lift()==0.,"neutral")
	axis(UP,0.)
	for mmo in [false,true]:
		g.set_camera_view(mmo)
		for hz in [30,60,120]:
			axis(UP,.55)
			ticks(hz/2,hz)
			var start:=altitude()
			ticks(hz/2,hz)
			expect(absf(altitude()-start-.975)<.001,"trim rate %d"%hz)
			axis(DOWN,.55)
			level("both triggers cancel")
			axis(DOWN,0.)
			axis(UP,1.)
			ticks(hz/2,hz)
			start=altitude()
			axis(DOWN,1.,34)
			tap(JOY_BUTTON_Y,34)
			ticks(hz/2,hz)
			expect(absf(altitude()-start-2.6)<.001,"climb and ownership %d"%hz)
			ticks(hz*2,hz)
			expect(altitude()==14.,"ceiling")
			axis(UP,0.)
			level("hover")
			axis(DOWN,1.)
			ticks(hz/2,hz)
			start=altitude()
			ticks(hz/2,hz)
			expect(absf(start-altitude()-4.32)<.001,"dive rate %d"%hz)
			axis(DOWN,0.)
			level("brake")
			axis(DOWN,.55)
			ticks(hz/2,hz)
			start=altitude()
			ticks(hz/2,hz)
			expect(absf(start-altitude()-1.62)<.001,"trim descent %d"%hz)
			axis(DOWN,1.)
			ticks(hz,hz)
			axis(DOWN,0.)
			expect(g.riding and altitude()==0.,"land on feet of mount")
		axis(UP,1.)
		axis(JOY_AXIS_LEFT_Y,-.75)
		var origin:Vector3=g.player.position
		ticks(46)
		expect(altitude()>3. and g.player.position.slide(Vector3.UP).distance_to(origin)>1.,"steer aloft")
		axis(JOY_AXIS_LEFT_Y,0.)
		ticks(18)
		tap(JOY_BUTTON_START)
		expect(g.hud.page=="pause","pause")
		tap(JOY_BUTTON_START)
		level("pause barrier")
		axis(UP,0.)
		axis(UP,1.)
		tap(JOY_BUTTON_DPAD_UP)
		expect(g.hud.harbor_dock.pad_item!=null,"command shelf")
		tap(JOY_BUTTON_B)
		level("shelf barrier")
		axis(UP,0.)
		axis(UP,1.)
		pad.focus(false)
		pad.focus(true)
		axis(UP,.8)
		level("focus barrier")
		axis(UP,0.)
		axis(UP,1.)
		Input.joy_connection_changed.emit(33,false)
		level("unplug")
		axis(UP,1.)
		ticks(18)
		var before:=altitude()
		key(KEY_CTRL,true)
		ticks(12)
		key(KEY_CTRL,false)
		expect(altitude()<before,"keyboard override")
		level("keyboard release")
		axis(UP,0.)
		axis(UP,1.)
		ticks(10)
		expect(g.hud.harbor_dock._flight_hint.begins_with("RT"),"trigger hint")
		var press:=InputEventMouseButton.new()
		press.pressed=true
		press.button_index=MOUSE_BUTTON_LEFT
		press.double_click=true
		press.position=Vector2(720,394)
		g.world.view.handle(g,press)
		var move:=InputEventMouseMotion.new()
		move.relative=Vector2(0,125)
		move.screen_relative=move.relative
		g.world.view.handle(g,move)
		before=altitude()
		ticks(12)
		expect(altitude()<before,"dive with mouse")
		press.pressed=false
		g.world.view.handle(g,press)
		level("dive release")
		axis(UP,0.)
		axis(UP,1.)
		ticks(20)
		tap(JOY_BUTTON_Y)
		before=altitude()
		ticks(15)
		expect(g.mount_motion.landing and altitude()<before,"land wins over held climb")
		axis(UP,0.)
		axis(UP,1.)
		before=altitude()
		ticks(15)
		expect(not g.mount_motion.landing and altitude()>before,"go around")
		tap(JOY_BUTTON_Y)
		ticks(180)
		expect(not g.riding and altitude()==0.,"dismount")
		axis(UP,0.)
		tap(JOY_BUTTON_Y)
	if g.free_flight:
		axis(UP,1.)
		ticks(30)
		for action in [KEY_F7,KEY_F8]:
			var h:=altitude()
			var previous:int=g.profile.mount if action==KEY_F7 else g.profile.transmog.mount
			key(action,true)
			key(action,false)
			ticks(12)
			var next:int=g.profile.mount if action==KEY_F7 else g.profile.transmog.mount
			expect(next!=previous and g.riding and absf(altitude()-h-1.04)<.001,"swap without losing lift")
		axis(UP,0.)
		level("after swap")
	pad._sony=true
	axis(UP,.6)
	ticks(2)
	expect(g.hud.harbor_dock._flight_hint.contains("L2") and pad.flight_keys()==["R2","L2","Tri"],"PS prompts")
	axis(UP,0.)
	key(KEY_SPACE,true)
	axis(DOWN,1.)
	var original:=altitude()
	ticks(12)
	key(KEY_SPACE,false)
	expect(altitude()>original,"space priority")
	level("held descent suppressed")
	axis(DOWN,0.)
	axis(UP,1.)
	g.gates.travel(g,g.gates.HALL)
	ticks(30)
	expect(g.gates.current==g.gates.HALL,"indoor")
	level("gate barrier")
	axis(UP,0.)
	axis(UP,1.)
	ticks(90)
	expect(absf(altitude()-4.2)<.001,"ceiling under the vault")
	axis(UP,0.)
	g.gates.travel(g,g.gates.HOME)
	ticks(30)
	g.player.position=g.gates.Airspace.LAKE+Vector3.UP*3.
	axis(DOWN,1.)
	ticks(55)
	expect(absf(altitude()-g.gates.Airspace.SKIM)<.001,"water clearance")
	axis(DOWN,0.)
	tap(JOY_BUTTON_Y)
	ticks(230)
	expect(not g.riding and altitude()==0.,"safe bank")
	print("PAD_FLIGHT checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
