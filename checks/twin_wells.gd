extends SceneTree
# Exercise the deployed controller, map picking, font and simulation clock together.
const Lights=preload("res://code/twin_lights.gd")
const SIZES:=[Vector2i(640,360),Vector2i(1024,768),Vector2i(1440,810),Vector2i(3440,1440),Vector2i(3840,2160)]
var t
var b
var m
var count:=0
var widest:=0.
var errors:=[]

func _initialize():
	if DisplayServer.get_name()!="headless" or not OS.get_environment("APPDATA").replace("\\","/").contains("/work/checks/cypress-"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,reason:String):
	count+=1
	if not ok and reason not in errors:errors.append(reason)

func label(i:int,part:String):
	var text:String=m._chart_legend(b,i)
	widest=maxf(widest,m.solid.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)
	expect(widest<=m.mapbox.size.x-8.,"caption wider than map")
	expect(part in text,text+" expected "+part)

func frame():
	m.queue_redraw()
	await process_frame
	await process_frame
	expect(m.zones.has("skill5") and m.zones.has("chart_frame"),"action bar or chart missing")

func hover(point:Vector2):
	var motion:=InputEventMouseMotion.new()
	motion.position=point*m.ratio
	t._input(motion)
	await frame()

func test_well(i:int):
	b.clear_orders()
	var well:Vector2=b.WELLS[i]
	var map:Vector2=m.mapbox.get_center()+well*m.mapbox.size/(2.*b.Paths.HALF)
	var wide:Vector2=m.pos(well)
	b.well_ready[i]=b.elapsed
	for at in [map,wide]:
		await hover(at+Vector2.RIGHT*7.75)
		expect(m._well_focus(b)==i,"hover "+str(i))
		label(i,"+10% HP")
		label(i,"+35% speed for 8s")
		expect(m.well_at(at+Vector2.UP*8.15,at==wide)<0,"outside jewel")
		var click:=InputEventMouseButton.new()
		click.position=t.pointer
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=true
		t._input(click)
		expect(b.destination==well,"snap to well")
		b.clear_orders()
	b.move_to(well)
	await hover(Vector2(4,4))
	expect(m._well_focus(b)==i,"route after cursor leaves")
	# Drink on the far side before the player arrives.
	var rival=b.units.filter(func(u):return u.team==1 and u.captain)[0]
	var last:Vector2=rival.p
	rival.p=well
	b._tidewell(rival)
	rival.p=last
	expect(b.destination==well and m._well_focus(b)==i,"rival cannot change course")
	label(i,"Returns in 42s")
	var now:float=b.elapsed
	for seconds in [42.,41.9,21.,1.,.04,0.]:
		b.elapsed=b.well_ready[i]-seconds
		await frame()
		label(i,"Returns in %ds"%ceili(seconds) if seconds>0. else "+10% HP")
		expect(b.destination==well and b.well_ready[i]==now+42.,"HUD mutated simulation")
	b.elapsed=now
	b.clear_orders()
	var start:Vector2=b.player.p
	b.player.p=well+Vector2.UP*12.
	await hover(m.pos(b.WELLS[(i+1)%4]))
	expect(m._well_focus(b)==(i+1)%4,"explicit hover wins")
	var pad:=InputEventJoypadMotion.new()
	pad.axis=JOY_AXIS_LEFT_X
	pad.axis_value=.09
	t._input(pad)
	expect(not t.using_pad,"deadzone changed controls")
	pad.axis_value=.7
	t._input(pad)
	pad.axis_value=0.
	t._input(pad)
	await frame()
	expect(t.using_pad and m._well_focus(b)==i,"stick ignores parked mouse")
	b.player.p=start
	expect(m._well_focus(b)==-1,"approach cue cleared")
	label(-1,"D-pad down")
	b.well_ready[i]=now

func _start():
	t=Lights.new()
	root.add_child(t)
	t.set_process(false)
	t.frame.stretch=false
	t.choice=3
	t._launch()
	b=t.board
	m=t.marks
	await frame()
	for tick in range(0,18000,7):
		var start_time:float=tick*b.STEP
		for seconds in [42,41,20,1]:
			var left:float=start_time+42.-(tick+(42-seconds)*30)*b.STEP
			expect(m._well_seconds(left)==seconds,"timer boundary")
			expect(m._well_seconds(left+b.STEP)==seconds+1,"one tick before")
	b.elapsed=71.
	for angled in [false,true]:
		for dims in SIZES:
			t.screen.size=dims
			m.size=dims
			t.ocean.diagonal=angled
			t.ocean.wide=false
			t.ocean._follow(0.)
			await hover(Vector2(4,4))
			label(-1,"V   Overview")
			t.ocean.toggle_overview()
			await frame()
			label(-1,"V   Follow")
			for i in 4:await test_well(i)
	b.player.p=b.WELLS[0]
	b._tidewell(b.player)
	var left:float=b.well_ready[0]-b.elapsed
	t._pause()
	await process_frame
	t._process(.14)
	expect(b.well_ready[0]-b.elapsed==left and t.page=="pause","pause drift")
	t._pause()
	t._launch()
	expect(t.board.well_ready==[0.,0.,0.,0.] and t.xp()==0,"rematch")
	t.exit_mode()
	for i in 8:
		OS.delay_msec(10)
		await process_frame
	print("TIDEWELLS ",count," widest=",widest," failures=",errors)
	quit(0 if errors.is_empty() else 1)
