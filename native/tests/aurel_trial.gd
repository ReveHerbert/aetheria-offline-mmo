extends RefCounted

var trial
var game
var input
var report := {}

func _init(harness, viewport_input) -> void:
	trial = harness
	game = trial.g
	input = viewport_input

func walk_to(point: Vector3) -> void:
	input.click(game.world.camera.unproject_position(game.bound(point)),MOUSE_BUTTON_RIGHT)

func snap(label: String) -> void:
	game.target_plate.refresh()
	game.hud.refresh(0.)
	await trial.snap(label)

func flight_pack() -> Array:
	# All have 256 health in Choir of Salt, enough to observe one 249-point hit.
	# All four survive the sweep. Reuse those actors for the target-death case.
	game.selected_enemy = {}
	game.walk_target = null
	game.charge = 100.
	game.cooldowns[5] = 0.
	var origin := Vector3(-2.8,0.,1.30)
	var aim := Vector3(.94,0.,-.34).normalized()
	var side := Vector3(-aim.z,0.,aim.x)
	var positions := [origin+aim*5.25,origin+aim*4.+side*1.83,
			origin+aim*7.7-side*1.56,origin-aim*1.75]
	game.player.position = origin
	game.face(game.player,aim)
	for slot in game.enemies.size():
		var foe: Dictionary = game.enemies[slot]
		foe.hp = foe.max_hp
		foe.node.position = positions[slot]
		foe.cast = 120.
		foe.wait = 120.
		game.face(foe.node,-aim)
	for ally in game.companions:ally.wait = 120.
	game.world.distance = 20.5
	game.world.follow(origin,1.,false)
	game.hud.refresh(0.)
	await input.settle()
	return game.enemies.duplicate()

func sweep() -> void:
	game.join(3)
	var pack: Array = await flight_pack()
	var lock: Dictionary = pack[0]
	var flank: Dictionary = pack[1]
	var edge: Dictionary = pack[2]
	var rear: Dictionary = pack[3]
	var full_hp: float = lock.hp
	var origin: Vector3 = game.player.position
	var aim: Vector3 = origin.direction_to(lock.node.position)
	var side := Vector3(-aim.z,0.,aim.x)
	input.press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy,lock),"Tab locks the front creature")
	game.charge = 99.
	input.press_key(KEY_5)
	trial.check(game.dragon_pass.is_empty() and game.charge == 99. and game.cooldowns[5]==0.,
			"Physical 5 requires full charge and a failed cast spends nothing")
	game.charge = 100.
	var before_mana: float = game.mana
	input.press_key(KEY_5)
	var d: Dictionary = game.dragon_pass
	trial.check(not d.is_empty() and game.charge == 0. and game.mana == before_mana and game.cooldowns[5]>0.,
			"Physical 5 launches Aurel once, spends the charge and keeps mana")
	if d.is_empty():return
	trial.check(d.origin.distance_to(origin)<.02 and d.direction.dot(aim)>.999 and d.finish.distance_to(origin+aim*22.)<.02,
			"The locked target sets the start, direction and end of the 22-meter pass")
	var fx = game.magic.aurel
	trial.check(is_instance_valid(fx) and fx.lane.visible,"The attack has a visible lane from cast start")
	if not is_instance_valid(fx):return
	var floor_start: Vector3 = fx.lane.to_global(Vector3(0.,0.,-1.)).slide(Vector3.UP)
	var floor_end: Vector3 = fx.lane.to_global(Vector3(0.,0.,1.)).slide(Vector3.UP)
	trial.check(floor_start.distance_to(origin)<.02 and floor_end.distance_to(d.finish)<.02
			and is_equal_approx(fx.lane.global_basis.x.length(),1.65),"The rendered strip covers the same world coordinates and width as the attack")
	# Last complete physics sample before the .42-second windup ends. The head
	# clears the party portraits while the frost jet has yet to open.
	trial.step(25)
	await snap("Aurel-Approach")
	trial.check(is_equal_approx(full_hp,lock.hp) and not fx.plume.visible,"The approach deals no early damage")
	var flight_clock: float = d.elapsed
	var flight_pose: Transform3D = d.node.transform
	var wing_pose: Transform3D = d.wings[0].transform
	trial.check(is_instance_valid(d.body.get_node_or_null("HornboundChamfron")) and d.wings.size()==2,
			"Aurel wears the forged chamfron and both wings are articulated")
	input.press_key(KEY_ESCAPE)
	trial.step(30)
	trial.check(game.hud.page=="pause" and is_equal_approx(d.elapsed,flight_clock)
			and d.node.transform.is_equal_approx(flight_pose) and d.wings[0].transform.is_equal_approx(wing_pose),
			"Pause freezes the pass, the airborne dragon and its wingbeat")
	input.press_key(KEY_ESCAPE)
	input.press_key(KEY_TAB)
	# Change lock and move the original target along the lane. The original course persists.
	lock.node.position += aim*.44
	var under: Vector3 = origin+aim*2.-side*2.7
	walk_to(under)
	trial.step(18)
	trial.check(is_same(game.selected_enemy,flank) and d.origin.distance_to(origin)<.001 and d.direction.dot(aim)>.999
			and game.player.position.distance_to(origin)>.65,"Walking and retargeting leave the committed flight line fixed")
	trial.check(is_equal_approx(full_hp-lock.hp,249.) and is_equal_approx(edge.hp,full_hp) and fx.plume.visible,
			"The visible front hits the nearer creature before the farther one")
	await snap("Aurel-Breath")
	var front_m: float = fx.coverage*22.
	var rendered_strike: Vector3 = fx.plume.to_global(Vector3(0.,0.,1.)).slide(Vector3.UP)
	trial.check(rendered_strike.distance_to(origin+aim*front_m)<.02 and rendered_strike.distance_to(lock.node.position)<1.2,
			"The world-space jet tip matches the moving damage front")
	# Cross the finished part of the strip. A stale front would hit the flanker.
	flank.node.position = origin+aim*2.9
	trial.step(13)
	trial.check(is_equal_approx(flank.hp,full_hp) and is_equal_approx(full_hp-edge.hp,249.)
			and is_equal_approx(rear.hp,full_hp),"A creature moving in behind the front and a creature behind the Wizard both survive")
	lock.node.position = origin+aim*12.
	flank.node.position = origin+aim*5.+side*2.1
	trial.step(37)
	trial.check(is_equal_approx(full_hp-lock.hp,249.) and d.hit_ids.size()==2,
			"A creature moved into the advancing front a second time takes damage only once")
	await snap("Aurel-Flank")
	trial.step(64)
	trial.check(game.dragon_pass.is_empty() and is_equal_approx(game.charge,2.*249.*.042),
			"The finished pass clears and only its two actual hits refill charge")
	report["sweep"] = {"front_at_breath_m":front_m,"half_width_m":1.65,"inner_offset_m":1.56,
			"outer_offset_m":1.83,"near_damage":full_hp-lock.hp,"far_damage":full_hp-edge.hp,
			"flank_damage":full_hp-flank.hp,"rear_damage":full_hp-rear.hp,"unique_hits":d.hit_ids.size()}

func death_and_retry() -> void:
	var pack: Array = await flight_pack()
	input.press_key(KEY_TAB)
	input.press_key(KEY_5)
	var d: Dictionary = game.dragon_pass
	if d.is_empty():
		trial.check(false,"Fresh pack permits a new pass")
		return
	var fixed_aim: Vector3 = d.direction
	var target: Dictionary = pack[0]
	game.hit(target,target.hp)
	input.press_key(KEY_TAB)
	trial.step(55)
	trial.check(d.direction.is_equal_approx(fixed_aim) and not is_same(target,game.selected_enemy)
			and is_equal_approx(pack[2].max_hp-pack[2].hp,249.),"A locked creature dying does not cancel or redirect the other hits")
	game.damage_player(600.)
	trial.step(1)
	trial.check(game.hud.page=="result" and game.dragon_pass.is_empty() and game.magic.aurel==null,
			"Defeat clears the active pass and its effects")
	game.join(3)
	game.hud.refresh(0.)
	await input.settle()
	var cursor_at: Vector3 = game.player.position+Vector3(1.,0.,4.)
	input.motion(game.world.camera.unproject_position(cursor_at))
	input.press_key(KEY_5)
	d = game.dragon_pass
	trial.check(not d.is_empty() and game.selected_enemy.is_empty() and
			d.direction.dot(game.player.position.direction_to(cursor_at))>.999,
			"With no lock the Wizard commits to the projected ground cursor")
	game.chamber += 1
	game.enter_room()
	trial.check(game.dragon_pass.is_empty() and game.magic.aurel==null,"A chamber transition removes the airborne actor and strip")
	game.charge = 100.
	game.cooldowns[5] = 0.
	game.hud.refresh(0.)
	await input.settle()
	var nearest: Dictionary = game.nearest(game.player.position,game.enemies)
	input.click(input.center(game.hud.fight_hud.spells[4]))
	d = game.dragon_pass
	trial.check(not d.is_empty() and d.direction.dot(game.player.position.direction_to(nearest.node.position))>.999,
			"Clicking 5 on the belt aims at the nearest living creature when no target is locked")

func toll() -> Dictionary:
	for h in game.hazards:
		if h.kind=="toll":return h
	return {}

func escape_direction(center: Vector3) -> Vector3:
	var radial: Vector3 = center.direction_to(game.player.position)
	if radial.length_squared()<.01:radial = Vector3.RIGHT
	return radial

func bell(answer: bool) -> void:
	# Enter the boss arena directly. The live test covers queueing and the two
	# preceding chambers. Each response still gets a freshly spawned boss and AI.
	game.site = 0
	game.town = false
	game.high_tide = false
	game.riding = false
	game.run_finished = false
	game.hp = 320.
	game.mana = 100.
	game.charge = 100.
	game.cooldowns.fill(0.)
	game.chamber = game.route().rooms.size()-1
	game.world.distance = 20.5
	game.enter_room()
	var boss: Dictionary = game.boss_actor()
	var start_hp: float = boss.hp
	trial.check(is_equal_approx(start_hp,2750.) and game.companions.size()==4,
			"The normal Bell Diver spawns at full health with four active companions")
	await input.settle()
	var entry: Vector3 = game.player.position
	for tick in 100:
		trial.step(1)
		if not toll().is_empty():break
	var ring := toll()
	trial.check(not ring.is_empty() and ring.inner==0. and is_equal_approx(ring.max,1.4),
			"The untouched boss opens with its own First Toll")
	if ring.is_empty():return
	var center: Vector3 = ring.pos
	trial.check(center.distance_to(entry)<.02 and ring.counter_ready,"The first toll reaches the distant Wizard at the actual spawn")
	var radial := escape_direction(center)
	walk_to(center+radial*(4.7 if answer else 7.3))
	for tick in 96:
		trial.step(1)
		ring = toll()
		if not ring.is_empty() and ring.inner>0.:break
	trial.check(not ring.is_empty() and ring.inner>0. and ring.counter_ready
			and ring.pos.distance_to(center)<.001 and is_equal_approx(ring.max,1.12),
			"Walking out prevents the first hit and preserves the same anchor for the return")
	if ring.is_empty():return
	var first_distance: float = game.player.position.distance_to(center)
	if answer:walk_to(center+radial*1.7)
	var hp_before_impact: float = boss.hp
	for tick in 77:
		hp_before_impact = boss.hp
		trial.step(1)
		if toll().is_empty():break
	var returned: bool = boss.shell_open_until>game.clock
	var drop: float = hp_before_impact-boss.hp
	trial.check(returned==answer and is_equal_approx(game.hp,320.) and boss.hp>0.,
			"Both responses survive the complete double toll while only stepping back exposes the shell")
	trial.check(drop>=460. and drop<545. if answer else drop>=0. and drop<85.,
			"Only an answered toll returns the 460-point impact alongside any simultaneous party strikes")
	if answer:
		trial.step(5)
		await snap("Belfry-Answer")
	var label := "answered_bell" if answer else "stayed_out"
	report[label] = {"spawn_hp":start_hp,"first_escape_m":first_distance,"return_m":game.player.position.distance_to(center),
			"last_tick_boss_damage":drop,"shell_open":returned,"wizard_hp":game.hp}

func run(section: String = "all") -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var old_profile: Dictionary = game.profile.duplicate(true)
	var old_path: String = game.save_path
	var zoom: float = game.world.distance
	report = {"section":section}
	game.set_physics_process(false)
	game.save_path = "user://disposable-aurel-test.cfg"
	game.profile.focus = 0
	game.profile.look = 0
	game.profile.hero_name = "Aster"
	game.profile.hud_scale = 1
	game.profile.hud_layout = {}
	game.hud.fight_hud.set_layout({})
	game.hud.apply_combat_scale()
	if section in ["all","flight"]:
		await sweep()
		await death_and_retry()
	if section in ["all","bell"]:
		await bell(false)
		await bell(true)
	game.profile = old_profile
	game.save_path = old_path
	game.world.distance = zoom
	game.hud.fight_hud.set_layout(old_profile.hud_layout)
	game.hud.apply_combat_scale()
	# All callers end the QA process here. Reloading the populated capital
	# would transiently allocate its twelve residents and three mounts at exit.
	game.set_physics_process(physics)
	return report

func fight_live() -> void:
	if game.selected_enemy.is_empty():input.press_key(KEY_TAB)
	if game.selected_enemy.is_empty():return
	if game.charge>=100. and game.cooldowns[5]<=0.:input.press_key(KEY_5)
	if game.cooldowns[2]<=0. and game.cooldowns[3]<=0. and game.mana>=68.:
		input.press_key(KEY_2)
		input.press_key(KEY_3)
	if game.cooldowns[4]<=0. and game.mana>=48.:input.press_key(KEY_4)
	if game.cooldowns[1]<=0.:input.press_key(KEY_1)
	if game.hp<155. and game.potions>0:input.press_key(KEY_H)

func live() -> Dictionary:
	var sample := {"chambers_entered":[], "live_dragon_hits":0,"answered_tolls":0,"recoil_damage":0.}
	input.press_key(KEY_J)
	await input.settle()
	var journal = game.hud.modal.find_child("ExpeditionJournal",true,false)
	trial.check(is_instance_valid(journal),"J opens the expedition journal in the capital")
	if not is_instance_valid(journal):return sample
	journal.select_destination(0)
	if not input.click_control(game.hud.modal,"EnterExpedition"):return sample
	await input.settle()
	trial.check(not game.town and game.site==0 and game.chamber==0 and game.companions.size()==4,
			"The journal queues the Wizard and four AI companions into the Drowned Belfry")
	if game.town:return sample
	var started := Time.get_ticks_msec()
	var deadline := started + 180000
	var chamber := -1
	var bell_state := "waiting"
	var anchor := Vector3.ZERO
	var radial := Vector3.RIGHT
	var hp_last_tick := 0.
	var opening_pass := {}
	var next_attack := 0.
	while Time.get_ticks_msec()<deadline and not game.run_finished:
		await trial.get_tree().physics_frame
		if game.run_finished:break
		if game.chamber!=chamber:
			chamber = game.chamber
			sample.chambers_entered.append(chamber+1)
			trial.check(game.companions.size()==4,"Four companions enter chamber "+str(chamber+1))
		if game.end_clock>0.:continue
		if chamber==0 and opening_pass.is_empty():
			if game.selected_enemy.is_empty():input.press_key(KEY_TAB)
			input.press_key(KEY_5)
			opening_pass = game.dragon_pass
			trial.check(not opening_pass.is_empty(),"A physical 5 launches Dragonsong in the live opening pack")
			if opening_pass.is_empty():break
		if not opening_pass.is_empty():
			sample.live_dragon_hits = maxi(sample.live_dragon_hits,opening_pass.hit_ids.size())
			if not game.dragon_pass.is_empty() and is_same(game.dragon_pass,opening_pass):continue
		var boss: Dictionary = game.boss_actor()
		if chamber==game.route().rooms.size()-1 and not boss.is_empty():
			var ring := toll()
			if not ring.is_empty() and ring.inner==0. and bell_state in ["waiting","fighting"]:
				anchor = ring.pos
				radial = escape_direction(anchor)
				if bell_state=="waiting":
					sample["first_toll_distance_m"] = game.player.position.distance_to(anchor)
					trial.check(ring.counter_ready and game.player.position.distance_to(anchor)<.08,
							"The unmodified live boss casts its opening note on the distant Wizard")
				walk_to(anchor+radial*4.7)
				bell_state = "out"
			elif not ring.is_empty() and ring.inner>0. and bell_state=="out":
				var outside: float = game.player.position.distance_to(anchor)
				if sample.answered_tolls==0:
					sample["first_escape_m"] = outside
					trial.check(outside>=4.2 and ring.counter_ready and ring.pos.distance_to(anchor)<.02,
							"The live right-click escapes the first note and leaves the return armed")
				walk_to(anchor+radial*1.7)
				bell_state = "in"
			elif ring.is_empty() and bell_state=="in":
				var impact: float = hp_last_tick-boss.hp
				if boss.shell_open_until>game.clock:
					sample.answered_tolls += 1
					if sample.answered_tolls==1:
						sample.recoil_damage = impact
						sample["first_return_m"] = game.player.position.distance_to(anchor)
						trial.check(impact>=460. and impact<545. and sample.first_return_m<3.2,
								"The first live return recoils after the Wizard walks back inside")
				bell_state = "fighting"
			hp_last_tick = boss.hp
			if bell_state!="fighting":continue
		if game.clock>=next_attack:
			fight_live()
			next_attack = game.clock+.12
	sample["wall_s"] = snappedf((Time.get_ticks_msec()-started)*.001,.001)
	sample["combat_clock_s"] = snappedf(game.run_clock,.001)
	sample["wizard_hp"] = game.hp
	sample["cleared"] = game.run_finished and game.hp>0. and game.hud.page=="result"
	trial.check(sample.live_dragon_hits>=1,"Dragonsong catches a moving creature in the real-time opening encounter")
	trial.check(sample.answered_tolls>=1,"The live Wizard completes a real double toll")
	trial.check(sample.cleared and sample.chambers_entered.size()==3,"The real-time party clears all three chambers through to the debrief")
	return sample
