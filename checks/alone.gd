extends SceneTree
# Run unassisted fights and bridge travel, then separate fall/wipe fixtures.
var HZ:=30 if OS.get_environment("ALONE_HZ")=="30" else 60
var STEP:=1./HZ
var g
var trial:=""
var faults:={}
var checks:=0
var longest:=0.
var deadline:=0
var complete:=OS.get_environment("ALONE_FULL")=="1"
var frames:=0

func _initialize():
	var path:=OS.get_environment("APPDATA")
	var dir:=path.replace("\\","/").simplify_path()
	var suffix:=dir.get_file().trim_prefix("alone-")
	var user:=ProjectSettings.globalize_path("user://").replace("\\","/")
	if DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null or OS.get_environment("LOCALAPPDATA")!=path or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not dir.get_base_dir().ends_with("/work/checks") or not dir.get_file().begins_with("alone-") or suffix.length()!=32 or not suffix.is_valid_hex_number() or not user.begins_with(dir+"/") or FileAccess.file_exists("user://lysmer.cfg") or FileAccess.file_exists("user://free-flight.cfg"):
		printerr("ERROR: refused unisolated or nonempty profile")
		quit(11)
		return
	_start.call_deferred()

func ok(cond:bool,msg:String)->bool:
	checks+=1
	if cond:return true
	var tag:=trial+" "+msg
	if not faults.has(tag):
		print("FAIL ",tag," at=",g.player.position," order=",g.walk_target," leg=",g.voyage.leg," clock=",g.run_clock," page=",g.hud.page)
	faults[tag]=faults.get(tag,0)+1
	return false

func tap(k:Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)

func snapshot()->Array:
	var state:=[g.player.position,g.run_clock,g.voyage.leg,g.voyage.crossing,g.hp,g.season.xp]
	for a in g.companions:state.append([a.node.position,a.hp,a.wait,a.cast])
	for e in g.enemies:state.append([e.node.position,e.hp])
	return state

func pause_check():
	var frozen:=snapshot()
	tap(KEY_ESCAPE)
	if not ok(g.hud.page=="pause","pause opens"):return
	for j in 9:g._physics_process(STEP)
	ok(frozen==snapshot(),"pause freezes actors, progress and rewards")
	tap(KEY_ESCAPE)
	ok(g.hud.page=="","resume")

func begin(id:int):
	g.join(id,false)
	await process_frame
	ok(g.voyage.active and g.voyage.leg==0 and not g.endless.active and not g.high_tide,"regular expedition")
	ok(g.companions.size()==(4 if id<10 else 19),"party size")

func result(start:int,clears:int,won:bool):
	var gain:int=g.season.expedition_xp(g.site,false) if won else g.season.FINISH_XP
	for j in 5:
		g._physics_process(STEP)
		g.fight(STEP)
		g.record_victory()
	ok(g.run_finished and g.payout_granted and g.hud.page=="result","single result")
	ok(g.season.xp==start+gain and int(g.profile.clears.get(str(g.site),0))==clears+int(won),"single payout")

func party(id:int):
	trial="passive/"+str(id)
	g.set_camera_view(id==14)
	await begin(id)
	var xp:int=g.season.xp
	var clears:=int(g.profile.clears.get(str(id),0))
	var origin:Vector3=g.player.position
	var stage:Node3D=g.world.stage
	var hero:Node3D=g.player
	var allies:=[]
	var last:=[]
	var bridges:=[{},{}]
	var cleared:=[]
	var joins:=[]
	var paused:=false
	var boss:Dictionary={}
	var initial:=0.
	var contact:=-1.
	var range_seconds:=680 if complete else 170
	for f in HZ*range_seconds:
		if Time.get_ticks_msec()>deadline:break
		if f==HZ:pause_check()
		if g.voyage.crossing and not paused:
			pause_check()
			paused=true
		var lag:int=g.voyage.leg
		var crossing:bool=g.voyage.crossing
		if f==0:
			for a in g.companions:
				allies.append(a.node)
				last.append(a.node.position)
		g._physics_process(STEP)
		frames+=1
		ok(g.player==hero and g.world.stage==stage and g.companions.size()==allies.size(),"same scene")
		ok(origin.distance_to(hero.position)<.001 and g.walk_target==null,"no player movement")
		ok(g.world.camera.global_transform.is_finite(),"finite camera")
		if lag<2 and not crossing and g.voyage.crossing:cleared.append(g.run_clock)
		if g.voyage.leg!=lag:
			ok(crossing and g.voyage.leg==lag+1,"walked to next pack")
			joins.append(g.run_clock)
		for a in g.companions:
			var p:Vector3=a.node.position
			var prev:Vector3=last[a.slot]
			var stride:=p.distance_to(prev)
			longest=maxf(longest,stride)
			ok(p.is_finite() and a.node==allies[a.slot] and stride<=STEP*9.5+.003,"no party snaps")
			ok(g.voyage.limit(p).distance_to(p)<.008,"companion stays on passage")
			for b in 2:
				var gate:float=[-63.,-21.][b]
				if prev.x<gate and p.x>=gate:
					ok(absf(p.z)<=2.47 and a.hp>0.,"walk across bridge")
					bridges[b][a.slot]=true
			last[a.slot]=p
		if boss.is_empty() and g.voyage.leg==2 and not g.enemies.is_empty():
			boss=g.enemies[0]
			ok(boss.boss,"final boss encounter")
			initial=boss.hp
		if not boss.is_empty() and boss.hp<initial and contact<0.:contact=g.run_clock
		if g.run_finished:break
		ok(not g.payout_granted and g.season.xp==xp and g.hud.page=="","no early finish or XP")
		if contact>=0. and not complete and g.run_clock>contact+3.:break
		if f%180==179:await process_frame
	ok(cleared.size()==2 and joins.size()==2 and paused,"two autonomous clears")
	ok(bridges[0].size()>0 and bridges[1].size()>0,"walked over both bridges")
	ok(not boss.is_empty() and contact>0. and boss.hp<initial,"party damaged boss")
	ok(g.meter.actors[0].damage==0.,"no player attacks")
	var hurt:float=initial-boss.hp if not boss.is_empty() else 0.
	print("ALONE ",id," cleared=",cleared," joined=",joins," crossing counts=",bridges[0].size(),"/",bridges[1].size()," boss hit=",contact," damage=",hurt," player=",hero.position," end=",g.run_finished)
	if g.run_finished:
		var won:bool=not boss.is_empty() and boss.hp<=0. and g.enemies.all(func(e):return e.hp<=0.)
		if not won:ok(g.hp<=0. and g.companions.all(func(a):return a.hp<=0.),"loss only on total wipe")
		result(xp,clears,won)
	else:ok(not complete,"resolved before timeout")
	g.city()
	await process_frame

func fall():
	trial="fall"
	await begin(9)
	var xp:int=g.season.xp
	var origin:Vector3=g.player.position
	var enemies:Array=g.enemies.duplicate()
	g.damage_player(g.armour*100.)
	ok(g.hp<=0.,"fall setup")
	for j in HZ*42:
		g._physics_process(STEP)
		if g.run_finished or g.voyage.crossing:break
		if j%180==179:await process_frame
	ok(not g.run_finished and g.voyage.crossing and g.voyage.leg==0 and enemies.all(func(e):return e.hp<=0.),"survivors fight on")
	ok(g.hp>0. and g.player.position==origin and not g.payout_granted and g.season.xp==xp,"party recovers fallen player in place")
	print("FALL first patrol t=",g.run_clock," hp=",g.hp," crossing=",g.voyage.crossing)
	g.city()
	await process_frame
	# Remove the patrol only in this fixture, to guarantee a downed hero
	# exactly on the clear tick even if a field rescue normally succeeds.
	trial="clear recovery"
	await begin(9)
	g.damage_player(g.armour*100.)
	for e in g.enemies:g.hit(e,e.hp*100.,false)
	g._physics_process(STEP)
	ok(g.voyage.crossing and not g.run_finished and g.hp>0. and g.season.xp==xp,"recovery on clear")
	g.city()
	await process_frame
	trial="wipe"
	await begin(14)
	var clears:=int(g.profile.clears.get("14",0))
	g.damage_player(g.armour*100.)
	for a in g.companions:
		if a.slot>0:g.damage_companion(a,a.max_hp*100.)
	g._physics_process(STEP)
	ok(not g.run_finished and g.hp<=0. and g.companions[0].hp>0. and g.season.xp==xp,"one survivor keeps fight live")
	g.damage_companion(g.companions[0],g.companions[0].max_hp*100.)
	g._physics_process(STEP)
	ok(g.hp<=0. and g.companions.all(func(a):return a.hp<=0.),"wipe setup")
	result(xp,clears,false)
	print("WIPE xp=",g.season.xp-xp)

func _start():
	deadline=Time.get_ticks_msec()+(180000 if complete else 115000)
	root.size=Vector2i(1440,810)
	g=load("res://code/realm.gd").new()
	root.add_child(g)
	g.direct_mode=false
	g.set_physics_process(false)
	await process_frame
	ok(g.town and g.free_flight and not g.QA,"fresh start")
	for id in [9,14]:await party(id)
	await fall()
	ok(not FileAccess.file_exists("user://lysmer.cfg") and not FileAccess.file_exists("user://free-flight.cfg"),"session only")
	var voices:Array=g.release_audio()
	var timeout:=Time.get_ticks_msec()+2500
	while voices.any(func(voice):return voice.get_ref()!=null) and Time.get_ticks_msec()<timeout:await process_frame
	g.free()
	await process_frame
	print("ALONE hz=",HZ," frames=",frames," max_stride=",longest," checks=",checks," issues=",faults)
	quit(0 if faults.is_empty() else 22)
