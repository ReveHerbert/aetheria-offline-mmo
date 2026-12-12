extends Node
var errors=[]
var captured=[]
var expected_capture_pixels := Vector2i.ZERO
var g
func check(ok:bool,what:String):
	if not ok:
		errors.append(what);push_error(what)
func key(code,down=true):
	var e=InputEventKey.new();e.physical_keycode=code;e.pressed=down
	g._unhandled_input(e)
func capture_path(label:String)->String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			return arg.trim_prefix("--capture=").path_join(label+".png")
	return ""
func save_frame(frame:Image,path:String):
	if expected_capture_pixels != Vector2i.ZERO and frame.get_size() != expected_capture_pixels:
		check(false, "%s rendered at %s, expected %s" % [path.get_file(), frame.get_size(), expected_capture_pixels])
		return
	check(frame.save_png(path)==OK,"Save "+path.get_file())
	captured.append(path)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path=capture_path(label)
	if path!="":
		save_frame(get_viewport().get_texture().get_image(),path)
func step(n:int):
	for i in n:g._physics_process(1./60)

func tab(reverse=false):
	var event=InputEventKey.new()
	event.physical_keycode=KEY_TAB;event.keycode=KEY_TAB;event.shift_pressed=reverse
	event.pressed=true;get_viewport().push_input(event,true)
	event.pressed=false;get_viewport().push_input(event,true)

func field_key(pressed:bool):
	var event=InputEventKey.new()
	event.physical_keycode=KEY_F
	event.keycode=KEY_F
	event.pressed=pressed
	get_viewport().push_input(event,true)

func start_rescue(ally:Dictionary):
	field_key(true)
	step(12)
	check(is_same(g.revive_ally,ally) and g.revive_elapsed>0,"Field revival starts on "+str(ally.tag))

func revive_trial():
	g.join(0)
	var zoom:float=g.world.distance
	g.world.distance=16.0
	var boss=g.boss_actor()
	var mender=g.companions[1]
	var invoker=g.companions[3]
	var injured_at=Vector3(.6,0,1.3)
	var bedside=injured_at+Vector3(-2.18,0,.72)
	var frames=ceili(g.REVIVE_TIME*60.)
	# Keep the entire pack in play, but isolate each scripted interruption
	# from both enemy attacks and automatic healing.
	boss.node.position=Vector3(4.35,0,-2.25)
	g.companions[0].node.position=boss.node.position+Vector3(-1.5,0,.4)
	for foe in g.enemies:foe.wait=1000.0
	for ally in g.companions:ally.wait=1000.0
	g.player.position=injured_at+Vector3(-4.2,0,.65)
	mender.node.position=injured_at
	g.hurt(injured_at,600.0,func(p):return p.distance_to(injured_at)<.25)
	step(10)
	g.world.follow(g.player.position,1.0,false)
	g.hud.refresh(0)
	check(mender.hp==0 and mender.node.is_visible_in_tree(),"A fallen Mender stays on the battlefield")
	check(g.revive_target().is_empty(),"No revival target beyond reach")
	field_key(true)
	step(2)
	check(g.revive_ally.is_empty(),"Holding F at a distance cannot begin a revival")
	field_key(false)
	await snap("Fallen-Companion")

	g.walk_target=bedside
	step(72)
	check(is_same(g.revive_target(),mender),"Walking to the fallen Mender enables a rescue")
	g.selected_enemy=boss
	g.auto_attack=true
	step(1)
	check(g.cast_time>0. and g.auto_attack and not g.bolts.is_empty(),"An automatic bolt is in flight before rescue")
	field_key(true)
	check(not g.auto_attack and is_same(g.revive_ally,mender) and not g.bolts.is_empty(),"F interrupts automatic fire immediately and preserves the launched bolt")
	step(roundi(frames*.55))
	check(is_same(g.revive_ally,mender) and g.revive_elapsed>g.REVIVE_TIME*.5 and g.revive_elapsed<g.REVIVE_TIME*.7 and mender.hp==0,"Physical F channels without granting health early")
	g.hud.refresh(0)
	await snap("Field-Revival")
	field_key(false)
	step(frames+1)
	check(mender.hp==0 and g.revive_ally.is_empty(),"Releasing F discards unfinished progress")

	var further=bedside+Vector3(-2.85,0,-.8)
	invoker.node.position=further
	g.hurt(further,600.0,func(p):return p.distance_to(further)<.2)
	check(invoker.hp==0 and is_same(g.revive_target(),mender),"The nearer of two fallen allies is selected")
	var player_hp:float=g.hp
	start_rescue(mender)
	g.hurt(g.player.position,18.0,func(p):return p.distance_to(g.player.position)<.2)
	step(frames+1)
	check(g.hp==player_hp-18.0 and mender.hp==0 and g.revive_ally.is_empty(),"Damage interrupts without restarting while F stays down")
	field_key(false)
	start_rescue(mender)
	g.walk_target=g.player.position+Vector3(0,0,.8)
	step(20)
	check(g.revive_ally.is_empty() and mender.hp==0,"Movement breaks the channel")
	field_key(false)
	g.player.position=bedside
	g.walk_target=null
	start_rescue(mender)
	key(KEY_2)
	check(g.cooldowns[2]>0 and g.revive_ally.is_empty(),"A successful spell takes priority over revival")
	field_key(false)
	step(36)
	start_rescue(mender)
	key(KEY_SPACE)
	check(g.dodge_time>0 and g.revive_ally.is_empty(),"Mist Step immediately cancels revival")
	field_key(false)
	step(36)
	g.player.position=bedside
	start_rescue(mender)
	g.player.position=injured_at+Vector3(-5,0,0)
	step(1)
	check(g.revive_ally.is_empty(),"Leaving reach breaks the channel")
	field_key(false)
	g.player.position=bedside
	start_rescue(mender)
	key(KEY_ESCAPE)
	step(frames+1)
	field_key(false)
	key(KEY_ESCAPE)
	step(frames+1)
	check(mender.hp==0 and g.revive_ally.is_empty(),"Opening a menu and releasing F cannot finish a rescue when play resumes")

	var clears=g.profile.clears.duplicate(true)
	var records=g.profile.tide_records.duplicate(true)
	field_key(true)
	step(frames+2)
	check(is_equal_approx(mender.hp,mender.max_hp*.45) and g.revive_ally.is_empty(),"Completing revival restores exactly 45 percent health")
	check(mender.figure.transform.is_equal_approx(Transform3D.IDENTITY),"The revived companion stands upright on its original rig")
	step(frames+1)
	check(invoker.hp==0 and g.revive_ally.is_empty(),"One held key cannot revive a second companion")
	check(is_equal_approx(mender.hp,mender.max_hp*.45 + g.mending.amount_for(mender.slot)),
			"The rescued Mender completes a Silver Current on their own wounds")
	check(g.profile.clears==clears and g.profile.tide_records==records,"Revival preserves expedition clear records")
	field_key(false)
	start_rescue(invoker)
	g.damage_player(g.hp)
	step(1)
	check(g.hud.page=="result" and g.revive_ally.is_empty(),"A defeat interrupts the remaining rescue")
	key(KEY_R)
	step(frames+1)
	check(not g.run_finished and g.revive_ally.is_empty() and g.revive_target().is_empty(),"A retry discards the old party's channel")
	field_key(false)
	var warden=g.companions[0]
	warden.node.position=g.player.position+Vector3.RIGHT
	g.damage_companion(warden,warden.max_hp)
	start_rescue(warden)
	var stage_id:int=g.world.stage.get_instance_id()
	for foe in g.enemies:g.hit(foe,foe.hp)
	step(1)
	check(g.run_finished and g.hp>0 and g.hud.page=="result" and g.world.stage.get_instance_id()==stage_id,"Victory is immediate on the same field")
	check(g.revive_ally.is_empty() and g.revive_target().is_empty(),"Victory interrupts the remaining rescue")
	key(KEY_N)
	step(frames+1)
	check(g.site==1 and not g.run_finished and g.revive_ally.is_empty() and g.revive_target().is_empty(),"Chaining fights with F held discards all stale fallen targets")
	field_key(false)
	g.city()
	field_key(true)
	step(3)
	check(g.revive_ally.is_empty(),"Revival stays unavailable in Lysmer")
	field_key(false)
	g.world.distance=zoom

func target_trial():
	g.join(0)
	var first=g.enemies.front();var second=g.enemies[1];var last=g.enemies.back()
	first.node.position=Vector3(-3.3,0,1.4)
	second.node.position=Vector3(1.0,0,-1.0)
	last.node.position=Vector3(5.5,0,1.2)
	g.player.position=Vector3(-1.7,0,2.1)
	g.world.follow(g.player.position,1.0,false)
	for ally in g.companions:ally.wait=100.0
	check(g.selected_enemy.is_empty(),"Target lock starts optional")
	tab();tab()
	check(is_same(g.selected_enemy,second),"Tab cycles over living enemies")
	tab(true);tab(true)
	check(is_same(g.selected_enemy,last),"Shift+Tab reverses and wraps")
	key(KEY_1);key(KEY_1,false)
	check(is_same(g.bolts.back().target,last),"Starbolt follows the selected distant enemy")
	key(KEY_2);step(8)
	g.target_plate.refresh()
	check(g.target_plate.face.visible and is_same(g.target_plate.face.target,last),"The living marked target has a projected plate")
	await snap("Target-Lock-Mark")
	key(KEY_3);key(KEY_4);key(KEY_5)
	check(last.mark>0 and first.mark==0 and g.meteors.back().pos.is_equal_approx(last.node.position),"Frostbind and Falling Star stay on target")
	check(is_equal_approx(last.max_hp-last.hp,47.+76.) and is_same(g.dragon_pass.target,last),"Chain Lightning and the initial Dragonsong bearing use the lock")
	var previous:Vector3=last.node.position
	last.node.position=g.world.camera.global_position+g.world.camera.global_basis.z*8.0
	g.target_plate.refresh()
	check(not g.target_plate.face.visible and is_same(g.selected_enemy,last),"An offscreen target keeps its lock and hides its plate")
	last.node.position=previous
	key(KEY_ESCAPE);tab();g.target_plate.refresh()
	check(not g.target_plate.face.visible and is_same(g.selected_enemy,last),"Tab and target plates respect modal focus")
	key(KEY_ESCAPE)
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_RIGHT;click.pressed=true
	click.position=g.world.camera.unproject_position(first.node.position+Vector3.UP*.40)
	g.cooldowns[1]=0.;g._unhandled_input(click)
	check(is_same(g.selected_enemy,first) and is_same(g.bolts.back().target,first),"Clicking the visible boss selects it and fires Starbolt")
	click.pressed=false;g._unhandled_input(click)
	var fired: int=g.bolts.size()
	g.cooldowns[1]=0.;step(1)
	check(g.auto_attack and g.bolts.size()==fired+1 and is_same(g.bolts.back().target,first),"Right-click continues firing after release")
	g.hit(first,first.hp);g.target_plate.refresh()
	check(not g.auto_attack,"The auto-attack ends with its target")
	check(g.selected_enemy.is_empty() and not g.target_plate.face.visible,"A defeated target immediately releases its lock")
	tab();check(is_same(g.selected_enemy,second),"Tab skips defeated enemies")
	g.damage_player(g.hp)
	step(1)
	check(g.hud.page=="result" and second.hp>0,"A defeat ends the fight with the selected enemy still alive")
	key(KEY_R)
	check(not g.run_finished and g.selected_enemy.is_empty() and not is_same(g.enemies[1],second),"A retry releases the previous target")

func bell_trial():
	g.join(0)
	g.chamber = g.route().rooms.size()-1
	g.enter_room()
	var boss=g.boss_actor()
	check(g.world.stage.scene_file_path.ends_with("/bellcrypt.scn"),"Dedicated belfry arena")
	check(boss.figure.scene_file_path.ends_with("/belldiver.scn"),"Dedicated Bell Diver")
	check(g.sfx.has("first_toll") and g.sfx.has("return_toll"),"Both bell recordings loaded")
	g.hud.refresh(0)
	await snap("Bell-Diver-Approach")
	var center:Vector3=boss.node.position
	var zoom=g.world.distance
	g.world.distance=16.8
	g.player.position=center+Vector3(-1,0,1.3)
	g.walk_target=center+Vector3(-4.5,0,1.4)
	for ally in g.companions:
		ally.node.position=center+Vector3.LEFT.rotated(Vector3.UP,ally.slot*1.3)*1.25
		ally.wait=100
	g.telegraph(boss)
	step(63)
	check(g.hazards.size()==1 and g.hazards[0].inner==0,"First toll covers the center")
	await snap("Bell-Diver-First-Toll")
	step(23)
	check(g.hp==320 and g.companions.all(func(a):return a.hp==a.max_hp),"Party can escape first fracture")
	check(g.hazards.size()==1 and g.hazards[0].inner>0 and g.hazards[0].pos.is_equal_approx(center),"Returning toll shares anchor")
	g.walk_target=center+Vector3(-2.75,0,1.05)
	step(41)
	await snap("Bell-Diver-Returning-Toll")
	step(29)
	check(g.hazards.is_empty() and g.hp==320,"Walking back inside avoids returning toll")
	check(g.companions.all(func(a):return a.hp==a.max_hp),"AI can find refuge on second toll")
	check(boss.shell_open_until>g.clock and boss.cast>0,"A clean out-and-back exposes the shell")
	g.hud.refresh(0)
	await snap("Bell-Diver-Exposed")
	var hp_before:float=boss.hp
	key(KEY_2);key(KEY_3);step(36)
	check(is_equal_approx(hp_before-boss.hp,47.0+318.0) and boss.mark==0,"Frostbind and Falling Star deal a 318-damage exposed shatter")
	boss.wait=100.0
	g.cooldowns[3]=0.;g.mana=100.
	hp_before=boss.hp
	key(KEY_3);step(36)
	check(is_equal_approx(hp_before-boss.hp,106.0),"An unmarked Falling Star has no exposure bonus")
	step(75)
	check(boss.shell_open_until<=g.clock,"The shell closes after 2.4 seconds")
	g.cooldowns[2]=0.;g.cooldowns[3]=0.;g.mana=100.
	hp_before=boss.hp
	key(KEY_2);key(KEY_3);step(36)
	check(is_equal_approx(hp_before-boss.hp,47.0+212.0),"A late marked Falling Star deals standard damage")
	boss.hp=boss.max_hp
	center=boss.node.position
	g.player.position=center
	g.walk_target=null
	boss.cycle=0
	g.telegraph(boss)
	step(86)
	check(g.hp==274,"First toll damages the occupied center")
	g.player.position=center+Vector3.LEFT*4.05
	step(69)
	check(g.hp==218,"Returning toll damages the occupied annulus")
	check(boss.shell_open_until<=g.clock,"Taking the tolls leaves the shell closed")
	g.player.position=center+Vector3.LEFT*7.0
	g.start_toll(boss,center,false)
	g.hazards_step(g.FIRST_TOLL_TIME+.01);g.hazards_step(g.RETURN_TOLL_TIME+.01)
	check(g.hp==218 and boss.shell_open_until<=g.clock,"Remaining out of range earns no counter")
	g.start_toll(boss,center,false)
	g.hazards_step(g.FIRST_TOLL_TIME+.01)
	g.player.position=center;g.hazards_step(g.RETURN_TOLL_TIME+.01)
	check(boss.shell_open_until<=g.clock,"Entering the refuge from an uncontested starting position earns no counter")
	g.player.position=center
	g.invulnerable=5.0
	g.start_toll(boss,center,false)
	g.hazards_step(g.FIRST_TOLL_TIME+.01);g.hazards_step(g.RETURN_TOLL_TIME+.01)
	check(g.hp==218 and boss.shell_open_until<=g.clock,"An invulnerable Wizard in the first impact cannot earn a counter")
	g.invulnerable=0.
	g.start_toll(boss,center,false)
	g.player.position=center+Vector3.LEFT*4.5
	g.hazards_step(g.FIRST_TOLL_TIME+.01)
	key(KEY_ESCAPE);key(KEY_ESCAPE)
	g.player.position=center;g.hazards_step(g.RETURN_TOLL_TIME+.01)
	check(boss.shell_open_until<=g.clock,"Resuming a suspended toll cannot open the shell")
	g.start_toll(boss,center,false)
	g.player.position=center+Vector3.LEFT*4.5;g.hazards_step(g.FIRST_TOLL_TIME+.01)
	g.player.position=center;g.hazards_step(g.RETURN_TOLL_TIME+.01)
	g.cooldowns[2]=0.;g.cooldowns[3]=0.;g.mana=100.
	var saved_focus=g.profile.focus
	g.profile.focus=2
	hp_before=boss.hp
	key(KEY_2);key(KEY_3);step(36)
	check(is_equal_approx(hp_before-boss.hp,47.0+397.5),"The Last Star stacks with an exposed shatter")
	g.profile.focus=saved_focus
	boss.cycle=0
	g.telegraph(boss)
	g.player.position=center+Vector3.LEFT*4.5
	step(86)
	var warning=g.hazards[0].marker
	check(g.hazards[0].counter_ready,"The first escape is armed before the killing blow")
	g.player.position=center
	g.hit(boss,boss.hp)
	step(1)
	check(g.hazards.is_empty() and not warning.visible and boss.shell_open_until<=g.clock,"Killing Bell Diver cancels the echo and counter")
	g.join(0);g.chamber=g.route().rooms.size()-1;g.enter_room()
	check(g.hazards.is_empty() and g.boss_actor().shell_open_until==0,"Retrying starts with a closed shell")
	g.world.distance=zoom

func run(game):
	g=game
	var layout_trial=preload("res://tests/layout_trial.gd").new(self)
	var layout_args=OS.get_cmdline_user_args()
	if "--first-light-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await preload("res://tests/first_light_trial.gd").new().run(self,layout_trial)
		print("FIRST_LIGHT_QA ",JSON.stringify({"captures":captured,"failures":errors}))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--party-frames-qa" in layout_args:
		var sample:Dictionary={}
		if await layout_trial.prepare_window(layout_args):
			var party=preload("res://tests/party_frame_trial.gd").new(self,layout_trial)
			sample=await party.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["renderer"]=RenderingServer.get_current_rendering_method()
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("PARTY_FRAMES_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--crusher-qa" in layout_args:
		var sample:Dictionary={}
		if await layout_trial.prepare_window(layout_args):
			var crusher=preload("res://tests/crusher_trial.gd").new(self,layout_trial)
			sample=await crusher.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["renderer"]=RenderingServer.get_current_rendering_method()
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("CRUSHER_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--constellation-qa" in layout_args:
		var sample:Dictionary={}
		if await layout_trial.prepare_window(layout_args):
			var constellation=preload("res://tests/constellation_trial.gd").new(self,layout_trial)
			sample=await constellation.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["renderer"]=RenderingServer.get_current_rendering_method()
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("CONSTELLATION_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--mourner-qa" in layout_args:
		var sample:Dictionary={}
		if await layout_trial.prepare_window(layout_args):
			var mourner=preload("res://tests/mourner_trial.gd").new(self,layout_trial)
			sample=await mourner.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["renderer"]=RenderingServer.get_current_rendering_method()
		sample["captures"]=captured
		sample["failures"]=errors
		print("MOURNER_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--paving-qa" in layout_args:
		var sample:Dictionary={}
		if await layout_trial.prepare_window(layout_args):
			var paving=preload("res://tests/ossuary_paving_trial.gd").new(self,layout_trial)
			sample=await paving.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("PAVING_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--warden-qa" in layout_args:
		var sample:Dictionary={}
		if await layout_trial.prepare_window(layout_args):
			var warden_trial=preload("res://tests/reef_warden_trial.gd").new(self,layout_trial)
			sample=await warden_trial.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("WARDEN_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--chain-qa" in layout_args:
		var chain_trial=preload("res://tests/chain_trial.gd").new(self,layout_trial)
		var sample:Dictionary={}
		if await layout_trial.prepare_window(layout_args):
			sample=await chain_trial.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("CHAIN_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--graphics-qa" in layout_args:
		var graphics_trial=preload("res://tests/graphics_trial.gd").new(self,layout_trial)
		var sample:Dictionary={}
		if await layout_trial.prepare_window(layout_args):
			sample=await graphics_trial.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("GRAPHICS_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--voyage-qa" in layout_args:
		var voyage=preload("res://tests/voyage_trial.gd").new(self,layout_trial)
		var window_args:PackedStringArray=layout_args.duplicate()
		if not Array(window_args).any(func(arg):return String(arg).begins_with("--layout-size=")):
			window_args.append("--layout-size=1280x720")
		var sample:Dictionary={}
		if await layout_trial.prepare_window(window_args):
			sample=await voyage.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["captures"]=captured
		sample["failures"]=errors
		print("VOYAGE_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	var atelier_trial=preload("res://tests/atelier_trial.gd").new(self,layout_trial)
	var spell_tip_trial=preload("res://tests/spell_tooltip_trial.gd").new(self,layout_trial)
	var shatter_trial=preload("res://tests/shatter_trial.gd").new(self,layout_trial)
	var rime_trial=preload("res://tests/rime_trial.gd").new(self,layout_trial)
	var rally_trial=preload("res://tests/rally_trial.gd").new(self,layout_trial)
	var mending_trial=preload("res://tests/mending_trial.gd").new(self,layout_trial)
	var crown_trial=preload("res://tests/velis_crown_trial.gd").new(self,layout_trial)
	var whiteout_trial=preload("res://tests/whiteout_trial.gd").new(self,layout_trial)
	var focus_order_trial=preload("res://tests/focus_order_trial.gd").new(self,layout_trial)
	var passage_trial=preload("res://tests/passage_trial.gd").new(self,layout_trial)
	var aurel_trial=preload("res://tests/aurel_trial.gd").new(self,layout_trial)
	var score_trial=preload("res://tests/score_trial.gd").new(self,layout_trial)
	if "--score-qa" in layout_args or "--score-live" in layout_args:
		var live:bool = "--score-live" in layout_args
		var sample:Dictionary = {}
		if await layout_trial.prepare_window(layout_args):
			sample = await score_trial.live() if live else await score_trial.run()
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("SCORE_LIVE " if live else "SCORE_QA ", JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	var aurel_modes := {"--aurel-qa":["all","AUREL_QA"],"--aurel-live":["live","AUREL_LIVE"],
			"--aurel-flight-qa":["flight","AUREL_FLIGHT_QA"],"--aurel-bell-qa":["bell","AUREL_BELL_QA"]}
	for arg in layout_args:
		if not aurel_modes.has(arg):continue
		var mode:Array = aurel_modes[arg]
		var sample:Dictionary = {}
		if await layout_trial.prepare_window(layout_args):
			sample = await aurel_trial.live() if mode[0]=="live" else await aurel_trial.run(mode[0])
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print(mode[1]," ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	for arg in layout_args:
		if arg=="--route-qa" or arg.begins_with("--route-qa="):
			await route_range_trial(arg, layout_args, layout_trial)
			g.end_session(0 if errors.is_empty() else 1)
			return
	if "--passage-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await passage_trial.run()
		var sample=passage_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("PASSAGE_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--focus-order-live" in layout_args:
		var sample := {}
		if await layout_trial.prepare_window(layout_args):
			sample = await focus_order_trial.live()
		sample["gpu"] = RenderingServer.get_video_adapter_name()
		sample["captures"] = captured
		sample["failures"] = errors
		print("FOCUS_LIVE ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--focus-order-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await focus_order_trial.run()
		var sample=focus_order_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("FOCUS_ORDER_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--whiteout-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await whiteout_trial.run("--whiteout-film" in layout_args)
		var sample=whiteout_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("WHITEOUT_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--crown-qa" in layout_args or "--crown-reference" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await crown_trial.run("--crown-reference" in layout_args)
		var sample=crown_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("CROWN_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--mending-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await mending_trial.run()
		var sample=mending_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("MENDING_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--rally-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await rally_trial.run()
			if "--rally-film" in layout_args:
				await rally_trial.film()
		var sample=rally_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("RALLY_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--rime-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await rime_trial.run()
			if "--rime-film" in layout_args:
				await rime_trial.film()
		var sample=rime_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("RIME_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--shatter-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await shatter_trial.run()
			if "--shatter-film" in layout_args:
				await shatter_trial.film()
		var sample=shatter_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("SHATTER_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--spell-tip-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await spell_tip_trial.run()
		var sample=spell_tip_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("SPELL_TIP_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--transmog-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await preload("res://tests/transmog_trial.gd").new().run(self,layout_trial)
		print("TRANSMOG_QA ",JSON.stringify({"captures":captured,"failures":errors}))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--rewards-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await preload("res://tests/chain_rewards_trial.gd").new().run(self,layout_trial)
		print("REWARDS_QA ",JSON.stringify({"captures":captured,"failures":errors}))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--atelier-qa" in layout_args:
		if await layout_trial.prepare_window(layout_args):
			await atelier_trial.run()
		var sample=atelier_trial.report
		sample["render_px"]=layout_trial.report.get("render_px")
		sample["gpu"]=RenderingServer.get_video_adapter_name()
		sample["captures"]=captured
		sample["failures"]=errors
		print("ATELIER_QA ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--layout-write" in layout_args or "--layout-read" in layout_args:
		var persistence=await layout_trial.launch_persistence("--layout-read" in layout_args)
		persistence["failures"]=errors
		print("LAYOUT_PROFILE ",JSON.stringify(persistence))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--layout-qa" in OS.get_cmdline_user_args():
		if await layout_trial.prepare_window(layout_args):
			await layout_trial.run()
		var layout_sample=layout_trial.report
		layout_sample["gpu"]=RenderingServer.get_video_adapter_name()
		layout_sample["captures"]=captured
		layout_sample["failures"]=errors
		print("LAYOUT_QA ",JSON.stringify(layout_sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	var pearl_trial=preload("res://tests/pearl_gaze_trial.gd").new(self)
	if "--gaze-live" in OS.get_cmdline_user_args():
		var sample=await pearl_trial.live()
		sample["failures"]=errors
		sample["captures"]=captured
		print("GAZE_LIVE ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--revive-live" in OS.get_cmdline_user_args():
		var sample=await revive_live()
		sample["failures"]=errors
		sample["captures"]=captured
		print("REVIVE_LIVE ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
		return
	var args = OS.get_cmdline_user_args()
	if "--whiteout-frames" in args:
		if await layout_trial.prepare_window(args):
			await measure_encounter(2,false,layout_trial)
		else:
			print("WHITEOUT_FRAME_SAMPLE ",JSON.stringify({"failures":errors}))
			g.end_session(1)
		return
	if "--bell-frames" in args or "--tide-frames" in args or "--gaze-frames" in args:
		await measure_encounter(1 if "--gaze-frames" in args else 0,"--tide-frames" in args)
		return
	g.set_physics_process(false)
	if "--gaze-qa" in OS.get_cmdline_user_args():
		await pearl_trial.regression()
		print("GAZE_QA ",JSON.stringify({"captures":captured,"failures":errors}))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--revive-qa" in OS.get_cmdline_user_args():
		await revive_trial()
		print("REVIVE_QA ",JSON.stringify({"captures":captured,"failures":errors}))
		g.end_session(0 if errors.is_empty() else 1)
		return
	if "--target-qa" in OS.get_cmdline_user_args():
		await target_trial()
		print("TARGET_QA ",JSON.stringify(errors))
		g.end_session(0 if errors.is_empty() else 1)
		return
	check(g.town and g.travelers.size()==12 and g.routes.size()==18,"Capital and routes")
	step(4);await snap("Lysmer")
	key(KEY_C);check(g.hud.page=="wizard","Appearance");g.equip("wizard",5);g.hud.close()
	preload("res://tests/mount_motion_trial.gd").new().run(self)
	key(KEY_I);check(g.hud.page=="equipment" and not g.owns("equipment",1),"Starting inventory")
	var inventory=g.hud.modal.find_child("FocusReliquary",true,false)
	inventory.inspect_focus(3)
	var equip_button=inventory.find_child("EquipFocus",true,false)
	check(equip_button.disabled and g.profile.focus==0 and inventory.find_child("FocusName",true,false).text=="Tideglass Prism","Inspecting a locked focus")
	g.hud.close()
	g.join(0,true)
	check(g.town and not g.high_tide,"Direct challenge entry requires a standard victory")
	var destination=g.world.ground_point(get_viewport().get_visible_rect().size*.54)
	if destination!=null:
		var click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true;click.position=get_viewport().get_visible_rect().size*.54
		var old=g.player.position;g._unhandled_input(click);step(20);check(g.player.position.distance_to(old)>.15,"Mouse navigation")
	key(KEY_J);check(g.hud.page=="finder","Group finder")
	var journal=g.hud.modal.find_child("ExpeditionJournal",true,false)
	check(journal!=null,"Expedition journal present")
	check(journal.find_child("HighTideToggle",true,false).disabled and not journal.selected_high_tide,"Fresh route is Standard")
	await snap("Expedition-Journal")
	journal.find_child("RaidTab",true,false).pressed.emit()
	check(journal.find_child("Destinations",true,false).item_count==8,"Eight raid destinations")
	journal.select_destination(17)
	check(journal.selected_id==17 and journal.find_child("DestinationName",true,false).text==g.routes[17].name,"Final raid selection")
	await snap("Raid-Journal")
	journal.find_child("DungeonTab",true,false).pressed.emit()
	check(journal.find_child("Destinations",true,false).item_count==10,"Ten dungeon destinations")
	journal.select_destination(0)
	journal.find_child("EnterExpedition",true,false).pressed.emit()
	check(g.companions.size()==4 and g.enemies.size()==3,"Five-person party")
	key(KEY_1);check(g.cooldowns[1]>0 and g.bolts.size()==1,"1 Starbolt");key(KEY_1,false);step(32)
	key(KEY_2);check(g.cooldowns[2]>0 and g.enemies.any(func(e):return e.mark>0),"2 Frostbind")
	key(KEY_3);check(g.meteors.size()==1,"3 Falling Star")
	key(KEY_4);check(g.cooldowns[4]>0,"4 Chain Lightning")
	key(KEY_5);check(not g.dragon_pass.is_empty(),"5 Dragonsong")
	step(21);await snap("Drowned-Belfry")
	key(KEY_SPACE);check(g.invulnerable>0,"Mist Step");step(12)
	g.hp=120;key(KEY_H);check(g.potions==1 and g.hp>120,"Crimson Tonic")
	await target_trial()
	await bell_trial()
	await revive_trial()
	await pearl_trial.regression()
	g.join(17);step(76);check(g.enemies.size()==1 and g.hazards.any(func(h):return h.kind=="breath"),"Vaelora breath")
	await snap("Vaelora-Inhale");step(58);await snap("Vaelora-White-Breath")
	var standard=await clear_expeditions(false)
	g.city();g.equip("equipment",1);check(g.profile.focus==1 and g.owns("equipment",2),"Foci recovered and equipped")
	await high_tide_trial()
	var challenges=await clear_expeditions(true)
	g.city()
	g.hud.open("equipment")
	inventory=g.hud.modal.find_child("FocusReliquary",true,false)
	inventory.inspect_focus(3)
	check(not inventory.find_child("EquipFocus",true,false).disabled and g.profile.focus==1,"Earned focus can be compared before equipping")
	await snap("Tideglass-Prism")
	inventory.find_child("EquipFocus",true,false).pressed.emit()
	check(g.profile.focus==3,"Tideglass Prism equipped from its comparison panel")
	g.hud.close()
	g.join(17,true)
	g.cast(6)
	step(13)
	check("Tideglass Prism" in g.hud.fight_hud.spell_detail(1).focus,"Frostbind tooltip reflects equipped focus")
	check(g.cooldowns[6]>0,"Mist Step spent")
	g.cast(2)
	check(g.cooldowns[6]==0,"Tideglass Prism recharges Mist Step on a Frostbind hit")
	g.cooldowns[6]=1.5
	g.cast(2)
	check(g.cooldowns[6]==1.5,"A rejected Frostbind does not recharge Mist Step")
	g.city()
	if not g.save_path.begins_with("user://"):
		g.profile.focus=0;g.profile.look=0;g.profile.tide_records={};g.load_profile()
		check(g.profile.focus==3 and g.profile.look==5 and g.profile.clears.size()==18 and g.profile.tide_records.size()==18,"Saved Wizard and High Tide records restored")
		legacy_profile_trial()
	check_tide_records()
	g.hud.open("settings");check(g.hud.page=="settings","Graphics menu")
	var scale_picker=g.hud.modal.find_child("CombatHudSize",true,false)
	scale_picker.item_selected.emit(2)
	check(is_equal_approx(g.hud.fight_hud.scale.x,1.15),"Large combat HUD")
	scale_picker.item_selected.emit(1);g.hud.close()
	g.join(17);g.hp=0;step(1);check(g.hud.page=="result","Defeat")
	g.join(17);check(g.hp==320 and g.enemies.size()==1,"Retry")
	await layout_trial.run()
	await atelier_trial.run()
	await spell_tip_trial.run()
	await shatter_trial.run()
	await rime_trial.run()
	await rally_trial.run()
	await mending_trial.run()
	await crown_trial.run()
	await whiteout_trial.run()
	await focus_order_trial.run()
	await passage_trial.run()
	await aurel_trial.run()
	await score_trial.run()
	print("NATIVE_QA ",JSON.stringify({"gpu":RenderingServer.get_video_adapter_name(),"rt_supported":g.world.rt_supported,"cleared":standard.routes,"rooms_checked":standard.rooms,"peak_clustered_elements":maxi(standard.peak_elements,challenges.peak_elements),"high_tide":challenges.routes,"high_tide_rooms":challenges.rooms,"routes_with_crossing":challenges.crossings,"captures":captured,"failures":errors}))
	g.end_session(0 if errors.is_empty() else 1)

func route_range_trial(arg: String, args: PackedStringArray, layout) -> void:
	var bounds := arg.trim_prefix("--route-qa=").split("-")
	var first := -1
	var last := -1
	if bounds.size()==2 and bounds[0].is_valid_int() and bounds[1].is_valid_int():
		first = bounds[0].to_int()
		last = bounds[1].to_int()
	check(first>=0 and last>=first and last<g.routes.size(),"Expected an inclusive --route-qa=FIRST-LAST range within 0–17")
	var renderer := RenderingServer.get_current_rendering_method()
	var driver := RenderingServer.get_current_rendering_driver_name()
	check(DisplayServer.get_name()!="headless" and driver.to_lower()=="vulkan" and renderer=="forward_plus",
		"Route chamber sampling requires a Vulkan Forward+ window")
	g.set_physics_process(false)
	var standard := {"routes": [], "rooms": 0, "details": []}
	var challenges: Dictionary = standard.duplicate(true)
	if errors.is_empty() and await layout.prepare_window(args):
		check(layout.report.get("render_px")==[1280,720],"Route playback renders at 1280 × 720")
		check(g.town and g.profile.clears.is_empty() and g.profile.tide_records.is_empty(),"Fresh Wizard starts in Lysmer")
		g.hud.open("pause")
		var labels: Array[Node] = g.hud.modal.find_children("*","Label",true,false)
		check(labels.any(func(label): return label.text=="Level 80 Wizard"),"The new character is a level 80 Wizard")
		g.hud.close()
		if errors.is_empty():
			standard = await clear_expeditions(false, first, last, true)
		if errors.is_empty():
			challenges = await clear_expeditions(true, first, last, true)
		var expected := range(first,last+1)
		var room_count := 0
		for id in expected: room_count += g.routes[id].rooms.size()
		check(standard.routes==expected and challenges.routes==expected and standard.rooms==room_count and challenges.rooms==room_count,
			"Every requested chamber and both difficulties reached victory")
	print("ROUTE_QA ", JSON.stringify({"first": first, "last": last, "cleared": standard.routes, "high_tide": challenges.routes,
		"rooms_checked": standard.rooms, "high_tide_rooms": challenges.rooms, "standard_chambers": standard.details,
		"high_tide_chambers": challenges.details, "gpu": RenderingServer.get_video_adapter_name(), "renderer": renderer,
		"driver": driver, "render_px": layout.report.get("render_px"), "failures": errors}))

func sample_route_chamber(id: int) -> Dictionary:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var camera: Camera3D = g.world.camera
	var party_ok: bool = g.companions.size()==(19 if id>=10 else 4) and g.companions.all(func(ally):
		return is_instance_valid(ally.node) and ally.node.is_inside_tree() and is_finite(ally.hp) and ally.hp>0.)
	var enemies_ok: bool = not g.enemies.is_empty() and g.enemies.all(func(enemy): return is_finite(enemy.hp) and enemy.hp>0.)
	check(camera.is_current() and party_ok and enemies_ok and is_finite(g.hp) and g.hp>0.,
		"Live camera and healthy five-person party in route %d, chamber %d" % [id, g.chamber+1])
	var image := get_viewport().get_texture().get_image()
	var pixels := Vector2i.ZERO
	var varied := false
	if image!=null and not image.is_empty():
		pixels = image.get_size()
		var center := image.get_pixelv(pixels/2)
		for point in [Vector2(.31,.43),Vector2(.57,.48),Vector2(.68,.57),Vector2(.42,.64)]:
			if image.get_pixelv(Vector2i(Vector2(pixels)*point)) != center:
				varied = true
				break
	check(varied and pixels==Vector2i(1280,720) and DisplayServer.window_get_size()==pixels,
		"Rendered chamber and OS window agree at 1280 × 720 on route %d, chamber %d" % [id, g.chamber+1])
	return {"id": id, "index": g.chamber, "stage": g.world.stage_asset, "companions": g.companions.size(),
		"hp": g.hp, "boss": g.room().get("name",""), "render_px": [pixels.x, pixels.y]}

func clustered_elements() -> int:
	var total := 0
	for kind in ["OmniLight3D", "SpotLight3D", "Decal", "ReflectionProbe"]:
		total += g.find_children("*",kind,true,false).size()
	return total

func clear_expeditions(challenge:bool,first:int=0,last:int=-1,inspect_chambers:bool=false)->Dictionary:
	var cleared=[]
	var rooms=0
	var routes_with_crossing=[]
	var details: Array[Dictionary] = []
	var cluster_limit := int(ProjectSettings.get_setting("rendering/limits/cluster_builder/max_clustered_elements"))
	var peak_elements := clustered_elements()
	var stop: int = g.routes.size() if last<0 else last+1
	for id in range(first,stop):
		if inspect_chambers:
			check(g.can_enter_high_tide(id)==challenge,"High Tide access is earned by this Wizard on route %d" % id)
			if not errors.is_empty(): break
		g.join(id,challenge)
		check(g.high_tide==challenge,"Expedition mode %d"%id)
		var verified_chamber=-1
		for frame in range(16000):
			if g.hud.page=="result":break
			if g.chamber!=verified_chamber:
				verified_chamber=g.chamber
				var ok=is_instance_valid(g.world.stage) and g.world.stage.is_inside_tree() and g.world.stage.get_child_count()>0
				check(ok,"Playable environment %d, chamber %d"%[id,g.chamber+1])
				if not ok:break
				rooms+=1
				peak_elements = maxi(peak_elements, clustered_elements())
				check(peak_elements <= cluster_limit, "All lights, decals and probes fit the Forward+ buffer")
				if inspect_chambers:
					details.append(await sample_route_chamber(id))
					if not errors.is_empty(): break
			if challenge and g.tide_wave.phase!=&"idle":
				g.walk_target=Vector3(g.tide_wave.gap_x,0,g.player.position.z)
				if g.tide_wave.phase==&"crossing" and id not in routes_with_crossing:
					routes_with_crossing.append(id)
			g.held_basic=true
			if frame%35==0:
				if g.mana>66:g.cast(2);g.cast(3)
				elif g.mana>40:g.cast(4)
				g.cast(5)
				if g.hp<175:g.cast(7)
			g._physics_process(1./60)
			if frame%(20 if inspect_chambers else 60)==0:await get_tree().process_frame
		var victory=g.hud.page=="result" and g.hp>0
		check(victory,"Expedition %d, challenge %s"%[id,challenge])
		if not victory:continue
		cleared.append(id)
		if inspect_chambers:
			var passage: Dictionary = g.passage_report()
			check(passage.rows.size()==g.route().rooms.size() and passage.rows.all(func(row): return row.state=="cleared" and row.duration_ms>0)
				and passage.elapsed_ms==g.passage_best_ms(id,challenge),"Final debrief preserves all chamber times on route %d" % id)
		if challenge:
			var record=g.tide_record(id)
			check(record.clears==1 and record.best_ms==roundi(g.run_clock*1000),"High Tide victory record %d"%id)
			check(int(g.profile.clears[str(id)])==1,"Separate Standard record %d"%id)
			g.fight(1.0/60)
			check(g.tide_record(id).clears==1,"One reward per clear %d"%id)
			if id==0:
				check("Tideglass Prism" in g.reward_note,"First challenge awards Tideglass Prism")
				await snap("High-Tide-Victory")
	return {"routes":cleared,"rooms":rooms,"crossings":routes_with_crossing,"details":details,"peak_elements":peak_elements}

func high_tide_trial():
	check(g.sfx.has("surge_draw") and g.sfx.has("surge_break"),"Both surge audio cues are in the build")
	g.hud.open("finder")
	var journal=g.hud.modal.find_child("ExpeditionJournal",true,false)
	journal.select_destination(0)
	var toggle=journal.find_child("HighTideToggle",true,false)
	check(not toggle.disabled and not toggle.button_pressed,"Standard victory unlocks High Tide")
	toggle.button_pressed=true
	journal.select_destination(1)
	check(not journal.selected_high_tide,"New destination starts on Standard")
	journal.select_destination(0)
	toggle.button_pressed=true
	await snap("High-Tide-Journal")
	journal.find_child("EnterExpedition",true,false).pressed.emit()
	check(g.high_tide,"Journal enters the selected challenge")
	var wave=g.tide_wave
	g.player.position=Vector3(0,0,1.0)
	for ally in g.companions:ally.wait=1000.
	for e in g.enemies:e.wait=1000.
	step(250)
	check(wave.phase==&"warning" and wave.direction==1,"First surge gives advance warning")
	var before:float=wave.remaining
	key(KEY_ESCAPE);step(20)
	check(is_equal_approx(wave.remaining,before),"Paused surge countdown")
	key(KEY_ESCAPE)
	g.hud.refresh(0)
	await snap("High-Tide-Warning")
	step(191)
	await snap("High-Tide-Crossing")
	step(91)
	check(g.hp==320-wave.DAMAGE,"Standing outside the break takes one hit")
	for i in 390:
		if wave.wave_index==2:break
		step(1)
	check(wave.phase==&"warning" and wave.direction==-1,"Return surge reverses direction")
	g.walk_target=Vector3(wave.gap_x,0,g.player.position.z)
	step(302)
	check(g.hp==320-wave.DAMAGE,"Walking through the return break avoids damage")
	g.hp=0;step(1)
	check(g.hud.page=="result" and not g.owns("equipment",3) and g.tide_record(0).clears==0,"Defeat grants no record or focus")
	g.hud.modal.find_child("RetryExpedition",true,false).pressed.emit()
	check(g.high_tide and g.hp==320 and wave.wave_index==0,"Retry resets the surge and keeps challenge mode")
	g.city()
	check(not g.high_tide and wave.phase==&"idle","Capital clears the challenge state")

func legacy_profile_trial():
	var backup=g.save_path
	g.save_path=backup.get_base_dir().path_join("disposable-before-high-tide.cfg")
	var legacy=ConfigFile.new()
	legacy.set_value("wizard","clears",{"0":2,"17":1})
	legacy.set_value("wizard","focus",2)
	legacy.set_value("wizard","look",4)
	check(legacy.save(g.save_path)==OK,"Created legacy save fixture")
	g.load_profile()
	check(g.profile.focus==2 and g.profile.look==4 and g.can_enter_high_tide(0) and not g.can_enter_high_tide(1),"Existing clears grant access and preserve legacy equipment")
	check(g.tide_record(0).clears==0 and not g.owns("equipment",3),"Legacy saves start without High Tide rewards")
	g.save_path=backup
	g.load_profile()

func check_tide_records():
	var previous:int=g.tide_record(17).best_ms
	for slower in [true,false]:
		g.join(17,true)
		# Put only the final blow on a controlled clock to exercise both PB paths.
		g.run_clock=previous/1000.+4.0 if slower else previous/2000.
		for enemy in g.enemies:g.hit(enemy,enemy.hp)
		step(62)
		var record=g.tide_record(17)
		var expected=previous if slower else roundi(g.run_clock*1000)
		check(record.clears==(2 if slower else 3) and record.best_ms==expected,"Faster time replaces best, slower time only adds a clear")
		check(("personal best" in g.reward_note)==(not slower),"Personal best notice reflects actual improvement")
	g.city()

func wait_live(condition:Callable,seconds:float,requirement:String)->bool:
	var deadline=Time.get_ticks_msec()+ceili(seconds*1000.)
	while not condition.call() and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	var reached:bool=condition.call()
	check(reached,requirement)
	return reached

func revive_live()->Dictionary:
	# Only the preconditions are staged. From the first toll onward the game
	# runs on its normal physics clock and receives player input via its viewport.
	g.join(0)
	g.chamber=g.route().rooms.size()-1
	g.enter_room()
	var sample={"gpu":RenderingServer.get_video_adapter_name(),"physics_hz":Engine.physics_ticks_per_second}
	var boss=g.boss_actor()
	var mender=g.companions[1]
	var center=Vector3(3.55,0,-1.85)
	g.world.distance=16.8
	boss.node.position=center
	boss.wait=10.0
	g.companions[0].node.position=center+Vector3(2.35,0,-.25)
	mender.node.position=center+Vector3(-1.7,0,.98)
	mender.hp=18.
	mender.wait=3.0
	g.player.position=center+Vector3(-7.5,0,1.75)
	g.world.follow(g.player.position,1.0,false)
	var effects
	for node in g.world.get_children():
		if node.get_script()==g.world.FieldRevival:effects=node
	check(effects!=null,"Field revival effects are installed in the native scene")
	if effects==null:return sample

	# Play the final part of the warning. Even at full evasion speed the Mender
	# cannot clear the fracture from this position before the bell strikes.
	g.start_toll(boss,center,false)
	g.hazards.back().left=.43
	if not await wait_live(func():return mender.hp==0 and effects.seals[mender.slot].visible,4.0,"First Toll knocks the Mender down and reveals the seal"):
		return sample
	check(mender.fallen_pose and mender.figure.is_visible_in_tree() and not effects.thread.visible,"The downed figure and seal are visible before channeling")
	if not await wait_live(func():return g.hazards.is_empty(),4.0,"Returning Toll resolves before crossing the floor"):
		return sample
	check(g.hp==320 and not g.boss_actor().is_empty(),"Wizard waits safely outside both live impacts")
	var origin:Vector3=g.player.position
	var stand:Vector3=mender.node.position+mender.node.position.direction_to(origin)*2.25
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.position=g.world.camera.unproject_position(stand)
	click.pressed=true
	get_viewport().push_input(click,true)
	click.pressed=false
	get_viewport().push_input(click,true)
	if not await wait_live(func():return g.walk_target==null and g.player.position.distance_to(stand)<.18,5.0,"Left-click navigates to the fallen companion"):
		return sample
	sample["walked_m"]=snappedf(origin.distance_to(g.player.position),.01)
	check(is_same(g.revive_target(),mender),"Live arrival selects the downed Mender")
	var started=Time.get_ticks_usec()
	var sim_start:float=g.run_clock
	field_key(true)
	if not await wait_live(func():return effects.thread.visible and g.revive_elapsed>=g.REVIVE_TIME*.55,4., "Holding F reveals a channel between both figures"):
		return sample
	check(effects.seals[mender.slot].visible and effects.thread_material.get_shader_parameter("progress")>.45,"Seal and connecting thread show live channel progress")
	# Save the render after timing the live channel. PNG compression would
	# otherwise stall the main thread while it is processing physics ticks.
	var capture=capture_path("Field-Revival-Live")
	var frame:Image
	if capture!="" and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		frame=get_viewport().get_texture().get_image()
	if not await wait_live(func():return mender.hp>0,5.0,"A sustained physical F revives the Mender during the Bell Diver fight"):
		return sample
	sample["held_wall_seconds"]=snappedf((Time.get_ticks_usec()-started)/1000000.,.001)
	sample["held_sim_seconds"]=snappedf(g.run_clock-sim_start,.001)
	sample["restored_hp"]=mender.hp
	check(sample.held_sim_seconds>=g.REVIVE_TIME-.02 and is_equal_approx(mender.hp,mender.max_hp*.45),"Live completion takes the full channel and restores 45 percent health")
	field_key(false)
	if not await wait_live(func():return not effects.seals[mender.slot].visible and not effects.thread.visible,2.0,"The seal and thread disappear when the ally rises"):
		return sample
	var restored:float=mender.hp
	if await wait_live(func():return mender.hp>restored,5.0,"The revived Mender resumes her healing role against the live boss"):
		sample["hp_after_heal"]=mender.hp
	if frame!=null:save_frame(frame,capture)
	return sample

func measure_encounter(route_id:int,challenge:bool,viewport_input=null):
	if challenge:g.profile.clears["0"]=1
	g.join(route_id,challenge)
	g.chamber=g.route().rooms.size()-1
	g.enter_room()
	g.walk_target=Vector3(.3,0,.4)
	var boss: Dictionary = g.boss_actor()
	if route_id == 1: boss.wait = 3.5
	var wizard_start := Vector3(.70,0.,2.52)
	var shelter := Vector3.ZERO
	var ground_click := false
	var charge_at_cast := 0.
	var counter: Dictionary = {}
	var hp_at_cast := 0.
	var resolved := false
	var landed := false
	if route_id == 2:
		g.walk_target = null
		g.player.position = wizard_start
		boss.node.position = Vector3(2.45,0.,-1.68)
		boss.wait = 3.5
		g.world.distance = 16.
		g.world.follow(g.player.position,1.,false)
		shelter = g.watchfire.CENTERS[0] + Vector3(.15,0.,1.96)
	await get_tree().create_timer(2.5).timeout
	var frame_ms=PackedFloat64Array()
	var physics_start := Engine.get_physics_frames()
	var start=Time.get_ticks_usec()
	var last=start
	while last-start<7000000:
		await get_tree().process_frame
		var now=Time.get_ticks_usec()
		frame_ms.append(float(now-last)/1000.0)
		last=now
		if route_id==1 and boss.gaze_breaks==0 and g.hud.fight_hud.spells[1].opportunity:
			key(KEY_2)
			key(KEY_3)
		if route_id == 2:
			if not ground_click and g.watchfire.mode == "warning" and g.watchfire.remaining < 2.65:
				check(g.watchfire.active_index == 0 and not g.watchfire.is_sheltered(g.player.position),
						"The timed opening sends the unsheltered Wizard west")
				viewport_input.click(g.world.camera.unproject_position(shelter),MOUSE_BUTTON_LEFT)
				ground_click = g.walk_target != null and g.walk_target.distance_to(shelter) < .05
				check(ground_click,"The live combat viewport accepts the ground click into shelter")
			if charge_at_cast == 0. and g.watchfire.charge_left > 0.:
				charge_at_cast = g.watchfire.charge_left
				hp_at_cast = boss.hp
				viewport_input.press_key(KEY_1)
				if not g.bolts.is_empty():
					var bolt: Dictionary = g.bolts.back()
					if is_same(bolt.target,boss) and is_equal_approx(bolt.get("bonus",0.),g.watchfire.BONUS_DAMAGE):
						counter = bolt
				check(not counter.is_empty() and g.watchfire.charge_left == 0.,"Physical 1 releases the live Cinderbolt at Harrow")
			if not resolved and not counter.is_empty() and not g.bolts.has(counter):
				resolved = true
				landed = hp_at_cast-boss.hp >= 31.+g.watchfire.BONUS_DAMAGE
	var physics_elapsed := Engine.get_physics_frames()-physics_start
	frame_ms.sort()
	var sample={"gpu":RenderingServer.get_video_adapter_name(),"rt":g.world.raytracing_active(),"rt_supported":g.world.rt_supported,
		"size":str(get_viewport().get_texture().get_size()),"window":str(DisplayServer.window_get_size()),
		"vsync":DisplayServer.window_get_vsync_mode(),
		"frames":frame_ms.size(),"seconds":float(last-start)/1000000.0,
		"fps":snappedf(frame_ms.size()*1000000.0/(last-start),.1),
		"median_ms":snappedf(frame_ms[frame_ms.size()/2],.01),
		"p95_ms":snappedf(frame_ms[ceili(.95*frame_ms.size())-1],.01)}
	if route_id == 2:
		sample.physics_hz = Engine.physics_ticks_per_second
		sample.physics_ticks = physics_elapsed
		sample.ground_click = ground_click
		sample.walked_m = snappedf(g.player.position.distance_to(wizard_start),.01)
		sample.charge_at_cast_s = snappedf(charge_at_cast,.001)
		sample.cast_bonus = counter.get("bonus",0.)
		sample.counter_landed = landed
		check(ground_click and charge_at_cast > 0. and landed,
				"The live sample includes movement into the watchfire and a landed empowered Starbolt")
		# GPU readback waits for the renderer. Keep it outside the frame-time sample.
		sample.render_px = null
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var frame: Image = get_viewport().get_texture().get_image()
			if frame != null and not frame.is_empty():
				var pixels := frame.get_size()
				sample.render_px = [pixels.x,pixels.y]
				check(expected_capture_pixels == Vector2i.ZERO or expected_capture_pixels == pixels,
						"The live trial reads back its requested pixel dimensions")
		check(sample.render_px != null,"The live performance sample requires a rendered game window")
		sample.failures = errors
		print("WHITEOUT_FRAME_SAMPLE ",JSON.stringify(sample))
		g.end_session(0 if errors.is_empty() else 1)
	elif route_id==1:
		sample.gaze_breaks=boss.gaze_breaks
		sample.failures=[] if boss.gaze_breaks>0 else ["Pearl Gaze did not open during sample"]
		print("VELIS_FRAME_SAMPLE ",JSON.stringify(sample))
		g.end_session(0 if boss.gaze_breaks>0 else 1)
	else:
		print("HIGH_TIDE_FRAME_SAMPLE " if challenge else "BELL_FRAME_SAMPLE ",JSON.stringify(sample))
		g.end_session()
