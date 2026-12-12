extends SceneTree

# Drive the live physics loop in a headless, disposable Free Flight session.
# Only player controls and standard spells can move a unit or deal damage.
const HZ:=30
const STEP:=1./HZ
const BOSSES:=[275000,93500,93500,320000,93500,93500,93500,93500,93500,93500,
	195000,195000,195000,195000,195000,195000,195000,390000,148000,165000,188000]
var g
var checks:=0
var issues:={}
var held:={}
var run:=""
var runs:=0
var victors:=0
var ticks:=0
var clicks:=0
var max_step:=0.
var max_ally_step:=0.
var max_eye_step:=0.
var deadline:=0
var spell_count:=0
var matrix:=OS.get_environment("VOYAGE_MATRIX")
var defeats:=[]
var blocked:=[]
var tide_frames:=[0,0,0]
var tide_hits:=[0,0,0]

func _initialize():
	var path:=OS.get_environment("APPDATA")
	var dir:=path.replace("\\","/").simplify_path()
	var suffix:=dir.get_file().trim_prefix("voyage-")
	var user:=ProjectSettings.globalize_path("user://").replace("\\","/")
	if DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null or OS.get_environment("LOCALAPPDATA")!=path or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not dir.get_base_dir().ends_with("/work/checks") or not dir.get_file().begins_with("voyage-") or suffix.length()!=32 or not suffix.is_valid_hex_number() or not user.begins_with(dir+"/") or FileAccess.file_exists("user://lysmer.cfg") or FileAccess.file_exists("user://free-flight.cfg"):
		printerr("ERROR: refused unisolated or nonempty profile")
		quit(11)
		return
	_start.call_deferred()

func expect(condition:bool,note:String):
	checks+=1
	if condition:return
	var key:=run+" "+note
	if not issues.has(key):print("ISSUE ",key," t=",snappedf(g.run_clock,.01)," at ",g.player.position)
	issues[key]=issues.get(key,0)+1

func hold(code:Key,down:bool):
	if held.get(code,false)==down:return
	held[code]=down
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func release_movement():
	for k in held.keys():hold(k,false)

func tap(code:Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e,true)

func order(p:Vector2):
	var motion:=InputEventMouseMotion.new()
	motion.position=p
	motion.global_position=p
	root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=p
		e.global_position=p
		e.button_index=MOUSE_BUTTON_LEFT
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		e.pressed=down
		root.push_input(e,true)

func advance_east(frame:int):
	var pos:Vector3=g.player.position
	if g.world.mmo:
		# Combat camera initially looks east. Keep a little steering margin
		# when returning to the bridge centre from the side of a court.
		var aim:=Vector3(1.,0.,clampf(-pos.z*2.,-1.,1.))
		var right:float=g.world.view_direction(Vector3.RIGHT).dot(aim)
		var ahead:float=g.world.view_direction(Vector3.FORWARD).dot(aim)
		hold(KEY_UP,ahead>.5)
		hold(KEY_DOWN,ahead<-.5)
		hold(KEY_RIGHT,right>.5)
		hold(KEY_LEFT,right<-.5)
		return
	if g.walk_target!=null and pos.distance_to(g.walk_target)>.35:return
	if frame%3!=0:return
	for reach in [4.1,3.2,2.4]:
		var aim:=Vector3(pos.x+reach,0.,0.)
		var p:Vector2=g.world.camera.unproject_position(aim)
		if not root.get_visible_rect().has_point(p):continue
		order(p)
		if g.walk_target!=null and g.walk_target.x>pos.x+.15:
			clicks+=1
			return

func cast():
	if not g.valid_lock():g.selected_enemy=g.nearest(g.player.position,g.enemies)
	if g.selected_enemy.is_empty():return
	for slot in [7,5,2,3,4,1]:
		if slot==7 and g.hp>g.armour*.55:continue
		if not g.spell_blocker(slot).is_empty():continue
		g.cast(slot,true)
		if g.cooldowns[slot]>0.:
			spell_count+=1
			return

func identity()->Array:
	var ids:=[g.player.get_instance_id(),g.world.camera.get_instance_id(),g.world.stage.get_instance_id()]
	for a in g.companions:ids.append(a.node.get_instance_id())
	return ids

func meter_total()->float:
	var n:=0.
	for row in g.meter.actors:n+=row.damage
	return n

func winter_probe():
	for h in g.hazards:
		if h.kind!="tide":continue
		var leg:int=g.voyage.leg
		var at:float=g.voyage.center()
		tide_frames[leg]+=1
		expect(h.get("island",999.)==at and absf(h.pos.x-at)<=(13.81 if leg<2 else 16.01),"Winter Tide local origin")
		var crest:MeshInstance3D=h.marker.marks[0]
		var guides:MeshInstance3D=h.marker.gap_guides
		expect(is_equal_approx(crest.global_position.x,h.pos.x) and is_equal_approx(guides.global_position.x,h.pos.x),"gaps line up with the live warning")
		expect(crest.scale.x>=18.39+absf(h.pos.x-at) and crest.scale.x<35.,"winter strip covers local deck")
		var front:float=g.EncounterScore.tide_front_z(h)
		if absf(front)>.9:continue
		tide_hits[leg]+=1
		var gap:=Vector3(h.pos.x,0.,front)
		var danger:=Vector3(at+(-5. if h.pos.x>=at else 5.),0.,front)
		expect(not g.EncounterScore.covers(gap,g,h),"Winter Tide gap safe")
		expect(g.EncounterScore.covers(danger,g,h),"Winter Tide active on deck")
		for offset:float in [-42.,-21.,21.,42.]:
			expect(not g.EncounterScore.covers(Vector3(at+offset,0.,front),g,h),"Winter Tide limited to its own court")

func observe(previous:Vector3,eye:Vector3,party:Array,ids:Array):
	winter_probe()
	var here:Vector3=g.player.position
	var lens:Camera3D=g.world.camera
	var step:=here.distance_to(previous)
	max_step=maxf(max_step,step)
	max_eye_step=maxf(max_eye_step,lens.global_position.distance_to(eye))
	expect(step<5.6*STEP+.002 and absf(here.y)<.02,"player crossed without a jump")
	expect(here.is_finite() and lens.global_transform.is_finite(),"finite coordinates")
	expect(identity()==ids,"same player, party, stage and camera")
	var center:=here+Vector3.UP
	expect(not lens.is_position_behind(center) and root.get_visible_rect().has_point(lens.unproject_position(center)),"player in frame")
	if party.size()==g.companions.size():
		for i in party.size():
			var a:Dictionary=g.companions[i]
			var d:float=a.node.position.distance_to(party[i])
			max_ally_step=maxf(max_ally_step,d)
			expect(d<.6,"no companion teleport")
			party[i]=a.node.position
	ticks+=1

func check_pause():
	var pos:Vector3=g.player.position
	var mark:float=g.run_clock
	var leg:int=g.voyage.leg
	tap(KEY_ESCAPE)
	expect(g.hud.page=="pause","pause between encounters")
	for i in 12:g._physics_process(STEP)
	expect(g.voyage.leg==leg and g.run_clock==mark and pos==g.player.position,"route frozen while paused")
	tap(KEY_ESCAPE)
	expect(g.hud.page=="","resume walk")

func test_shores():
	var w=load("res://code/high_tide.gd").new()
	w._crest=MeshInstance3D.new()
	w.add_child(w._crest)
	var actor:=Node3D.new()
	for origin:float in [-84.,-42.,0.]:
		w._crest.position.x=origin
		w.gap_x=origin
		for i in range(-60,61):
			for j in range(-24,25):
				var x:=i*.5
				var z:=j*.5
				var dx:=absf(x)
				var dz:=absf(z)
				var wet:=dx<18.4 and dz<11.45 and dx+dz<26.
				if origin!=0.:wet=dx<16. and dz<9.7 and dx*1.13+dz<21.
				actor.position=Vector3(origin+x,0.,z)
				w.wave_z=z+.6
				w._previous.clear()
				w._struck.clear()
				expect(w._touches(actor,z-.6)==(wet and dx>w.GAP_HALF),"shader bank matches contact")
				expect(not w._touches(actor,z-.6),"no repeat strike")
		for reverse in [false,true]:
			for early in [false,true]:
				w._struck.clear()
				var sign_z:float=-1. if reverse else 1.
				actor.position=Vector3(origin+13.,0.,0.)
				w._previous[actor.get_instance_id()]=Vector3(origin+23.,0.,0.)
				w.wave_z=sign_z*(8. if early else 1.)
				expect(w._touches(actor,-sign_z*(1. if early else 8.))!=early,"moving contact clipped to crossing time")
	actor.free()
	w.free()
	print("BANKS checks=",checks," issues=",issues)

func retreat():
	# Backpedal to the second bridge with the boss still engaged.
	# Compare the live wave's collision against the rendered plane extent.
	var seen:=false
	var struck:=false
	var on_deck:=false
	for tick in HZ*21:
		if g.run_finished:break
		hold(KEY_LEFT,tick<HZ*10 and g.player.position.x> -23.)
		hold(KEY_RIGHT,tick>=HZ*10 and g.player.position.x< -8.)
		var before:float=g.hp
		g._physics_process(STEP)
		var wave=g.tide_wave
		if wave.phase==&"crossing" and is_instance_valid(wave._crest):
			var half:float=wave._crest.mesh.size.x*.5
			var dx:float=absf(g.player.position.x-wave._crest.position.x)
			if dx>half and absf(wave.wave_z-g.player.position.z)<.7:seen=true
			if tick>=HZ*14 and dx<half and wave._struck.has(g.player.get_instance_id()):on_deck=true
			if dx>half and wave._struck.has(g.player.get_instance_id()) and not struck:
				struck=true
				print("OFFSHORE_STRIKE x=",g.player.position.x," z=",g.player.position.z," plane=",wave._crest.position.x," +/- ",half," wave_z=",wave.wave_z," gap=",wave.gap_x," hp=",before," -> ",g.hp)
		if tick%45==44:await process_frame
	release_movement()
	expect(seen,"bridge reached while crossing")
	expect(not struck,"no invisible damage off island")
	expect(on_deck,"second wave still strikes on deck")
	print("RETREAT seen=",seen," invisible_strike=",struck," on_deck=",on_deck)

func sample(id:int,mmo:bool,high:=false):
	run="%s/%d/%s"%["MMO" if mmo else "ARPG",id,"High" if high else "Normal"]
	g.set_camera_view(mmo)
	var variant:=int(OS.get_environment("VOYAGE_ASPECT"))
	if variant>0:g.schools.choose_class(variant)
	elif variant==-1:g.schools.choose_class(id%3+1)
	else:g.schools.choose(3)
	g.rng.seed=18021+id
	var xp:int=g.season.xp
	var cleared:int=g.profile.clears.get(str(id),0)
	var tides:int=g.tide_record(id).clears
	var clicked:=clicks
	g.join(id,high)
	await process_frame
	expect(g.voyage.active and g.voyage.leg==0 and not g.endless.active and not g.town,"voyage entered")
	expect(g.site==id and g.high_tide==high and g.route().rooms.size()==3,"correct chart and difficulty")
	expect(g.companions.size()==(19 if id in g.SeaRoutes.RAIDS else 4),"party size")
	expect(g.world.mmo==mmo and g.hud.page=="" and g.player.position.x< -75.,"western entrance")
	var ids:=identity()
	var party:=[]
	for a in g.companions:party.append(a.node.position)
	var entries:=[]
	var exits:=[]
	var rosters:=[]
	var recorded:=[]
	var leg:=-1
	var transit:=false
	var paused:=false
	var last_damage:=0.
	var prev_clock:float=g.run_clock
	var idle:=0
	var opened_at:=0.
	spell_count=0
	for f in HZ*720:
		if g.run_finished:break
		if Time.get_ticks_msec()>deadline:
			expect(false,"test watchdog reached")
			break
		var here:Vector3=g.player.position
		var eye:Vector3=g.world.camera.global_position
		var alive:bool=g.enemies.any(func(e):return e.hp>0.)
		if alive:
			if leg<0 or transit:
				release_movement()
				transit=false
				leg+=1
				opened_at=g.run_clock
				entries.append(snappedf(here.x,.01))
				rosters.append(g.enemies.size())
				recorded=g.enemies.duplicate()
				expect(g.voyage.leg==leg and leg<=2,"encounter order")
				expect(g.chamber==leg and not g.voyage.crossing and g.enemies.size()==g.room().roster.length(),"roster and chamber")
				expect(g.season.xp==xp and g.profile.clears.get(str(id),0)==cleared and g.tide_record(id).clears==tides,"no early XP or record")
				expect(g.enemies.filter(func(e):return e.boss).size()==int(leg==2),"boss only on final leg")
				if leg==2:
					var boss:Dictionary=g.enemies[0]
					expect(boss.boss and boss.max_hp==BOSSES[id] and g.room().name==g.historical_routes[id].rooms.back().name,"original boss and HP")
				print("PACK ",run," leg=",leg," x=",entries.back()," foes=",rosters.back()," t=",snappedf(g.run_clock,.01))
				if matrix=="shore" and leg==2:
					await retreat()
					g.city()
					await process_frame
					return
				if matrix=="winter" and leg==2:
					g.city()
					await process_frame
					return
			# Let the serpents finish their second natural attack in the
			# dedicated probe. Never edit their cycle, cooldowns or health.
			if f%5==0 and (matrix!="winter" or g.run_clock-opened_at>=13.):cast()
		else:
			if not transit and leg>=0:
				transit=true
				exits.append(snappedf(here.x,.01))
				expect(recorded.all(func(e):return e.hp<=0.),"patrol actually defeated")
				expect(leg<2 and not g.payout_granted and g.hud.page=="","uninterrupted walk")
				expect(g.voyage.crossing and g.enemies.is_empty() and g.hazards.is_empty() and g.selected_enemy.is_empty(),"clean passage")
			if not paused and leg==0 and here.x>float(exits[0])+4.:
				check_pause()
				paused=true
			advance_east(f)
		g._physics_process(STEP)
		observe(here,eye,party,ids)
		expect(g.run_clock>=prev_clock and g.world.mmo==mmo,"clock and perspective")
		prev_clock=g.run_clock
		var damage:=meter_total()
		expect(damage+.001>=last_damage,"cumulative damage")
		last_damage=damage
		if g.run_finished:break
		expect(not g.payout_granted and g.hud.page=="" and g.voyage.active,"no premature result")
		if transit and here.distance_to(g.player.position)<.001:idle+=1
		else:idle=0
		if idle>=HZ*4:
			expect(false,"movement stalled")
			break
		if f%180==179:await process_frame
	release_movement()
	var success:bool=g.run_finished and g.hp>0. and g.payout_granted and g.hud.page=="result"
	var loss:bool=g.run_finished and g.hp<=0. and g.payout_granted and g.hud.page=="result"
	if loss:defeats.append([id,leg,snappedf(g.run_clock,.01)])
	elif not success:blocked.append([id,leg,snappedf(g.run_clock,.01)])
	expect(success or (loss and not matrix.is_empty()),"result reached")
	if success:
		expect(leg==2 and recorded.all(func(e):return e.hp<=0.),"boss victory")
		var rows:Array=g.passage_report().rows
		expect(rows.size()==3 and rows.all(func(r):return r.state=="cleared" and r.duration_ms>0),"all splits recorded")
	if leg==2:
		expect(entries.size()==3 and exits.size()==2 and entries[1]>exits[0]+10. and entries[2]>exits[1]+10.,"two walked bridges")
		expect(spell_count>0 and paused and (clicks>clicked or mmo),"controls and pause exercised")
	expect(g.season.xp-xp==(g.season.expedition_xp(id,high) if success else 30),"one reward")
	expect(g.profile.clears.get(str(id),0)==cleared+int(success and not high) and g.tide_record(id).clears==tides+int(success and high),"correct clear counters")
	runs+=1
	if success:victors+=1
	print("VOYAGE ",run," win=",success," seconds=",snappedf(g.run_clock,.01)," entries=",entries," exits=",exits," sizes=",rosters," clicks=",clicks-clicked," XP=",g.season.xp-xp," damage=",roundi(last_damage)," casts=",spell_count)
	if success or loss:tap(KEY_ESCAPE)
	else:g.city()
	await process_frame
	expect(g.town and not g.voyage.active,"clean exit")

func endless():
	for size in [5,20]:
		run="Endless/"+str(size)
		g.endless.start(g,size)
		await process_frame
		expect(g.endless.active and not g.voyage.active and g.endless.wave==1 and g.player.position.x> -15.,"original starting position")
		for f in HZ*25:
			if g.endless.wave==2 or g.run_finished:break
			if f%5==0 and not g.enemies.is_empty():cast()
			g._physics_process(STEP)
			if f%45==44:await process_frame
		expect(g.endless.wave==2 and g.endless.cleared==1 and not g.voyage.active,"waves continue without bridges")
		g.city()
		await process_frame

func _start():
	deadline=Time.get_ticks_msec()+(780000 if not matrix.is_empty() else 145000)
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1440,810)
	g=load("res://code/realm.gd").new()
	root.add_child(g)
	g.direct_mode=false
	g.set_physics_process(false)
	await process_frame
	expect(g.town and g.free_flight and not g.QA,"fresh session")
	if g.get("voyage")==null:
		expect(false,"voyage is missing")
	elif matrix=="shore":
		test_shores()
		await sample(2,false,true)
	elif matrix=="winter":
		await sample(17,false,false)
		if tide_hits[0]==0 or tide_hits[1]==0:await sample(8,true,false)
		expect(tide_hits[0]>0 and tide_hits[1]>0,"natural Winter Tide observed in both patrols")
	elif not matrix.is_empty():
		var requested:=range(g.routes.size())
		if matrix!="all":
			requested=[]
			for s in matrix.split(","):
				if s.is_valid_int() and s.to_int() in range(g.routes.size()) and not requested.has(s.to_int()):requested.append(s.to_int())
		for id in requested:
			if Time.get_ticks_msec()>deadline:break
			await sample(id,id%2==1,id%4 in [1,2])
		expect(runs==requested.size() and runs>0 and Time.get_ticks_msec()<=deadline,"matrix coverage")
	else:
		for id in [4,10]:
			for mmo in [false,true]:
				if Time.get_ticks_msec()<=deadline:await sample(id,mmo)
		if Time.get_ticks_msec()<=deadline:await endless()
		expect(runs==4 and Time.get_ticks_msec()<=deadline,"coverage within 145 s")
	expect(not FileAccess.file_exists("user://lysmer.cfg") and not FileAccess.file_exists("user://free-flight.cfg"),"no profile changes")
	release_movement()
	var voices:Array=g.release_audio()
	var timeout:=Time.get_ticks_msec()+2500
	while voices.any(func(voice):return voice.get_ref()!=null) and Time.get_ticks_msec()<timeout:await process_frame
	g.free()
	await process_frame
	print("WINTER_TIDE frames=",tide_frames," midpoints=",tide_hits)
	print("VOYAGE_QA wins=",victors,"/",runs," deaths=",defeats," blocked=",blocked," frames=",ticks," max step=",snappedf(max_step,.001)," ally=",snappedf(max_ally_step,.001)," camera=",snappedf(max_eye_step,.001)," checks=",checks," issues=",issues)
	quit(0 if issues.is_empty() else 22)
