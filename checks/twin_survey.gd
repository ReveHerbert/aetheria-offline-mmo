extends SceneTree
# No town, saves or desktop window. Drive the real overlay and its subviewport.
const Lights=preload("res://code/twin_lights.gd")
const SIZES:=[Vector2i(640,360),Vector2i(1024,768),Vector2i(1440,810),Vector2i(3440,1440),Vector2i(3840,2160)]
var checks:=0
var failures:=0
var t
var b
var o
var m

func _initialize():
	if DisplayServer.get_name()!="headless" or not OS.get_environment("APPDATA").replace("\\","/").contains("/work/checks/cypress-"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,what:String):
	checks+=1
	if not ok:
		if failures<10:print("FAIL ",what)
		failures+=1

func press(k):
	var action:=InputEventJoypadButton.new()
	action.button_index=k
	action.pressed=true
	t._input(action)
	action.pressed=false
	t._input(action)

func survey(dims:Vector2i,diagonal:bool):
	t.screen.size=dims
	m.size=dims
	o.diagonal=diagonal
	o.wide=false
	o._follow(0.)
	expect(o.camera.transform.is_equal_approx(o.listener.transform),"follow audio")
	press(JOY_BUTTON_DPAD_DOWN)
	await process_frame
	await process_frame
	expect(t.page=="battle" and t.using_pad and o.wide,"survey by controller")
	expect(not m.mapbox.intersects(m.zones["skill0"]) and m.canvas.y>=809.99,"clear chart")
	var rect:=Rect2(Vector2.ZERO,Vector2(dims))
	for xy in [Vector2(111,95),Vector2(111,-95),Vector2(-111,95),Vector2(-111,-95),Vector2(23,16),Vector2.ZERO]:
		var pixel:Vector2=o.project(xy)
		expect(rect.has_point(pixel) and o.ground(pixel).distance_to(xy)<.005,"whole field fits "+str(dims))
		expect(o.camera.is_position_in_frustum(Vector3(xy.x,0.,xy.y)),"far plane")
	for tower in b.towers:
		if tower.team==1:
			expect(o.enemy(o.project(tower.p,1.3))==tower.id,"tower selection "+str(dims))
	for i in 4:
		var well:Vector2=b.WELLS[i]
		var jewel:Node3D=o.chart.get_node("Tidewell"+str(i))
		expect(Vector2(jewel.position.x,jewel.position.z)==well,"jewel in reach")
		var spot:Vector2=m.mapbox.get_center()+well*m.mapbox.size/(2.*b.Paths.HALF)
		var tap:=InputEventScreenTouch.new()
		tap.position=(spot+Vector2.RIGHT*4.)*m.ratio
		tap.pressed=true
		t._input(tap)
		expect(b.destination==well,"touch on chart")
		b.clear_orders()
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=(m.pos(well)+Vector2.UP*4.)*m.ratio
		click.pressed=true
		t._input(click)
		expect(b.destination==well,"overview click on well "+str(dims))
	for p:Vector2 in [Vector2(-104,0),Vector2(0,68),Vector2(76,-55),Vector2(104,0)]:
		b.player.p=p
		o._follow(.016)
		var at:=Vector3(p.x,0.,p.y)
		expect(o.camera.position.distance_to(at)>150.,"distant overview")
		expect(o.listener.position.distance_to(at)<38. and o.listener.is_current(),"listener remains local")
		var dir:=Vector2(o.camera.basis.x.x,o.camera.basis.x.z)
		expect(o.screen_move(Vector2.RIGHT).is_equal_approx(dir),"screen-relative steering")
	press(JOY_BUTTON_DPAD_DOWN)
	expect(not o.wide and o.camera.transform.is_equal_approx(o.listener.transform),"follow restored")
	for z in [-100.,200.,-4.]:
		o.adjust(z)
		for p:Vector2 in [Vector2(111,-95),Vector2(-111,95),Vector2(-104,0),Vector2(0,68)]:
			b.player.p=p
			o._follow(.016)
			var pixel:Vector2=o.project(p)
			expect(rect.has_point(pixel) and o.ground(pixel).distance_to(p)<.005,"zoomed hit test")
			expect(o.camera.transform.is_equal_approx(o.listener.transform),"follow camera cut")

func _start():
	t=Lights.new()
	root.add_child(t)
	t.set_process(false)
	t.frame.stretch=false
	for fighter in 4:
		t.choice=fighter
		t._launch()
		o=t.ocean
		b=t.board
		m=t.marks
		await process_frame
		await process_frame
		expect(b.fighter==fighter and b.towers.size()==12 and b.units.size()==38,"full setup")
		expect(b.units.filter(func(u):return u.captain).size()==6,"six captains")
		expect(o.chart.find_children("SwardSaltFern*","MultiMeshInstance3D",true,false).size()==1,"salt ferns")
		if fighter==3:
			for diagonal in [true,false]:
				for dims in SIZES:await survey(dims,diagonal)
		for lane in b.LANES:
			var first=b.fort(1,lane)
			var second=b.towers.filter(func(u):return u.team==1 and u.tier==2 and u.lane==lane)[0]
			var seal=o.bodies[second.id].get_node("Seal")
			expect(seal.visible and b.locked(second),"seal present")
			b._hit(b.player,first,1.e6)
			o.update_view(.03,1.)
			t._collect()
			expect(not seal.visible and not b.locked(second),"open inner tower")
			expect(t.toast.contains(b.ROAD[lane+1]),"name of the open lane")
		expect(t.earned==0 and t.xp()==0,"no XP for structures")
		t._pause()
		await process_frame
		expect(t.page=="pause","pause")
		t._pause()
	t.exit_mode()
	await process_frame
	await process_frame
	expect(not paused and not is_instance_valid(t),"release host")
	print("SURVEY checks=",checks," errors=",failures)
	quit(0 if failures==0 else 1)
