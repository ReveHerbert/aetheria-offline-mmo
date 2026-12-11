extends Node
var errors=[]
var captured=[]
var g
func check(ok:bool,what:String):
	if not ok:
		errors.append(what);push_error(what)
func key(code,down=true):
	var e=InputEventKey.new();e.physical_keycode=code;e.pressed=down
	g._unhandled_input(e)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var where=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):where=arg.trim_prefix("--capture=")
	if where!="":
		var path=where.path_join(label+".png")
		check(get_viewport().get_texture().get_image().save_png(path)==OK,"Save "+label)
		captured.append(path)
func step(n:int):
	for i in n:g._physics_process(1./60)

func tab(reverse=false):
	var event=InputEventKey.new()
	event.physical_keycode=KEY_TAB;event.keycode=KEY_TAB;event.shift_pressed=reverse
	event.pressed=true;get_viewport().push_input(event,true)
	event.pressed=false;get_viewport().push_input(event,true)

func target_trial():
	g.join(0)
	var first=g.enemies[0];var second=g.enemies[1];var third=g.enemies[2]
	first.node.position=Vector3(-3.3,0,1.4)
	second.node.position=Vector3(1.0,0,-1.0)
	third.node.position=Vector3(5.5,0,1.2)
	g.player.position=Vector3(-1.7,0,2.1)
	g.world.follow(g.player.position,1.0,false)
	for ally in g.companions:ally.wait=100.0
	check(g.selected_enemy.is_empty(),"Target lock starts optional")
	tab();tab()
	check(is_same(g.selected_enemy,second),"Tab cycles over living enemies")
	tab(true);tab(true)
	check(is_same(g.selected_enemy,third),"Shift+Tab reverses and wraps")
	key(KEY_1);key(KEY_1,false)
	check(is_same(g.bolts.back().target,third),"Starbolt follows the selected distant enemy")
	key(KEY_2);step(8)
	g.target_plate.refresh()
	check(g.target_plate.face.visible and is_same(g.target_plate.face.target,third),"The living marked target has a projected plate")
	await snap("Target-Lock-Mark")
	key(KEY_3);key(KEY_4);key(KEY_5)
	check(third.mark>0 and first.mark==0 and g.meteors.back().pos.is_equal_approx(third.node.position),"Frostbind and Falling Star stay on target")
	check(is_equal_approx(third.max_hp-third.hp,47.+76.) and is_same(g.dragon_pass.target,third),"Chain Lightning starts on the lock and Dragonsong tracks it")
	var previous:Vector3=third.node.position
	third.node.position=g.world.camera.global_position+g.world.camera.global_basis.z*8.0
	g.target_plate.refresh()
	check(not g.target_plate.face.visible and is_same(g.selected_enemy,third),"An offscreen target keeps its lock and hides its plate")
	third.node.position=previous
	key(KEY_ESCAPE);tab();g.target_plate.refresh()
	check(not g.target_plate.face.visible and is_same(g.selected_enemy,third),"Tab and target plates respect modal focus")
	key(KEY_ESCAPE)
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true
	click.position=g.world.camera.unproject_position(first.node.position+Vector3.UP*.40)
	g.cooldowns[1]=0.;g._unhandled_input(click)
	check(is_same(g.selected_enemy,first) and is_same(g.bolts.back().target,first),"Clicking the visible crab selects it and fires Starbolt")
	click.pressed=false;g._unhandled_input(click)
	g.hit(first,first.hp);g.target_plate.refresh()
	check(g.selected_enemy.is_empty() and not g.target_plate.face.visible,"A defeated target immediately releases its lock")
	tab();check(is_same(g.selected_enemy,second),"Tab skips defeated enemies")
	g.chamber+=1;g.enter_room()
	check(g.selected_enemy.is_empty(),"A chamber transition releases the previous target")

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
	if "--bell-frames" in OS.get_cmdline_user_args() or "--tide-frames" in OS.get_cmdline_user_args():
		await measure_belfry("--tide-frames" in OS.get_cmdline_user_args())
		return
	g.set_physics_process(false)
	if "--target-qa" in OS.get_cmdline_user_args():
		await target_trial()
		print("TARGET_QA ",JSON.stringify(errors))
		g.end_session(0 if errors.is_empty() else 1)
		return
	check(g.town and g.travelers.size()==12 and g.routes.size()==18,"Capital and routes")
	step(4);await snap("Lysmer")
	key(KEY_C);check(g.hud.page=="wizard","Appearance");g.equip("wizard",5);g.hud.close()
	key(KEY_M);check(g.riding,"Mount");key(KEY_M)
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
		var click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_RIGHT;click.pressed=true;click.position=get_viewport().get_visible_rect().size*.54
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
	check("Tideglass Prism" in g.hud.fight_hud.spells[1].tooltip_text,"Frostbind tooltip reflects equipped focus")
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
	print("NATIVE_QA ",JSON.stringify({"gpu":RenderingServer.get_video_adapter_name(),"rt_supported":g.world.rt_supported,"cleared":standard.routes,"rooms_checked":standard.rooms,"high_tide":challenges.routes,"high_tide_rooms":challenges.rooms,"routes_with_crossing":challenges.crossings,"captures":captured,"failures":errors}))
	g.end_session(0 if errors.is_empty() else 1)

func clear_expeditions(challenge:bool)->Dictionary:
	var cleared=[]
	var rooms=0
	var routes_with_crossing=[]
	for id in g.routes.size():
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
			if frame%60==0:await get_tree().process_frame
		var victory=g.hud.page=="result" and g.hp>0
		check(victory,"Expedition %d, challenge %s"%[id,challenge])
		if not victory:continue
		cleared.append(id)
		if challenge:
			var record=g.tide_record(id)
			check(record.clears==1 and record.best_ms==roundi(g.run_clock*1000),"High Tide victory record %d"%id)
			check(int(g.profile.clears[str(id)])==1,"Separate Standard record %d"%id)
			g.fight(1.0/60)
			check(g.tide_record(id).clears==1,"One reward per clear %d"%id)
			if id==0:
				check("Tideglass Prism" in g.reward_note,"First challenge awards Tideglass Prism")
				await snap("High-Tide-Victory")
	return {"routes":cleared,"rooms":rooms,"crossings":routes_with_crossing}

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

func measure_belfry(challenge:bool):
	if challenge:g.profile.clears["0"]=1
	g.join(0,challenge)
	g.chamber=g.route().rooms.size()-1
	g.enter_room()
	g.walk_target=Vector3(.3,0,.4)
	await get_tree().create_timer(2.5).timeout
	var frame_ms=PackedFloat64Array()
	var start=Time.get_ticks_usec()
	var last=start
	while last-start<7000000:
		await get_tree().process_frame
		var now=Time.get_ticks_usec()
		frame_ms.append(float(now-last)/1000.0)
		last=now
	frame_ms.sort()
	var sample={"gpu":RenderingServer.get_video_adapter_name(),"rt":bool(g.world.rt_effect),
		"size":str(get_viewport().get_texture().get_size()),"vsync":DisplayServer.window_get_vsync_mode(),
		"frames":frame_ms.size(),"seconds":float(last-start)/1000000.0,
		"fps":snappedf(frame_ms.size()*1000000.0/(last-start),.1),
		"median_ms":snappedf(frame_ms[frame_ms.size()/2],.01),
		"p95_ms":snappedf(frame_ms[ceili(.95*frame_ms.size())-1],.01)}
	print("HIGH_TIDE_FRAME_SAMPLE " if challenge else "BELL_FRAME_SAMPLE ",JSON.stringify(sample))
	g.end_session()
