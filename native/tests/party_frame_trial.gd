extends RefCounted

var trial
var input
var game
var combat
var frames
var report := {"rail_fill": [], "damage_ink": {}, "bindings": [], "states": []}

func _init(harness, viewport_input) -> void:
	trial = harness
	input = viewport_input
	game = trial.g
	combat = game.hud.fight_hud
	frames = combat.party_frames

func refresh() -> void:
	game.hud.refresh(0.)
	game.target_plate.refresh()

func bounds(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,control.size)

func capture(label: String) -> Image:
	if DisplayServer.get_name() == "headless": return null
	refresh()
	await trial.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame: Image = trial.get_viewport().get_texture().get_image()
	var path: String = trial.capture_path(label)
	if path != "": trial.save_frame(frame,path)
	return frame

func pixel_at(image: Image, slot: int, x: float, y: float) -> Color:
	if slot >= 0: y += frames.mend_button(slot).position.y
	var point: Vector2 = frames.get_global_transform_with_canvas() * Vector2(x,y)
	var scale: Vector2 = Vector2(image.get_size()) / trial.get_viewport().get_visible_rect().size
	var pixel := Vector2i(point*scale).clamp(Vector2i.ZERO,image.get_size()-Vector2i.ONE)
	return image.get_pixelv(pixel)

func difference(a: Color, b: Color) -> float:
	return maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))

func changed(before: Image, after: Image, slot: int, region: Rect2i) -> int:
	var count := 0
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			if difference(pixel_at(before,slot,x+.5,y+.5),pixel_at(after,slot,x+.5,y+.5))>.15:
				count += 1
	return count

func read_wounds(calm: Image, wounded: Image) -> void:
	if calm == null or wounded == null: return
	# All three rail fills are compared with the dark, unoccupied portion of the wounded Mender's rail.
	var empty := pixel_at(wounded,1,190.,30.)
	for slot in 3:
		var left := pixel_at(wounded,slot,53.,30.)
		var filled := 0
		for sample in 40:
			var color := pixel_at(wounded,slot,46.+153.*(sample+.5)/40.,30.)
			if difference(color,left)<difference(color,empty): filled += 1
		var amount := filled/40.
		var ally: Dictionary = game.companions[slot]
		report.rail_fill.append(amount)
		trial.check(difference(left,empty)>.12 and absf(amount-float(ally.hp)/ally.max_hp)<.06,
				"The %s rail shows its actual remaining health in the native render" % ally.role)
	var number := Rect2i(105,6,32,15)
	var warning := Rect2i(200,24,7,12)
	var unchanged := changed(calm,wounded,0,number)
	var partial := changed(calm,wounded,1,number)
	var low := changed(calm,wounded,2,number)
	var mender_mark := changed(calm,wounded,1,warning)
	var evoker_mark := changed(calm,wounded,2,warning)
	report.damage_ink = {"healthy":unchanged,"wounded":partial,"low":low,
			"above_half_mark":mender_mark,"below_half_mark":evoker_mark}
	trial.check(partial>unchanged+8 and low>unchanged+8,
			"Only wounded standing companions gain a readable number in the health column")
	trial.check(evoker_mark >= 4 and evoker_mark > mender_mark + 2,
			"Only the low-health companion gains the warning chevron beside the rail")

func check_controls() -> void:
	var viewport: Rect2 = trial.get_viewport().get_visible_rect()
	var rally: Rect2 = bounds(frames.rally_button)
	var focus: Rect2 = bounds(frames.focus_button)
	var previous: Rect2 = bounds(frames.mend_button(-1))
	for slot in 4:
		var button = frames.mend_button(slot)
		var rect := bounds(button)
		trial.check(button.is_visible_in_tree() and viewport.grow(1.).encloses(rect)
				and rect.position.y>=previous.end.y-.1, "The %s portrait has its own visible hit area" % game.companions[slot].role)
		previous = rect
	trial.check(not rally.intersects(focus) and absf(rally.position.y-focus.position.y)<1.
			and rally.position.y>=previous.end.y and viewport.encloses(rally) and viewport.encloses(focus),
			"The two party commands have separate side-by-side hit targets below all five portraits")
	for i in 5:
		var spell = combat.spells[i]
		trial.check(spell.is_visible_in_tree() and spell.binding==str(i+1) and not bounds(spell).intersects(rally)
				and not bounds(spell).intersects(focus),"The %d spell retains its visible, separate key cell" % (i+1))

func read_tooltip(button: Control, expected_title: String, expected_state: String, capture_label: String = "") -> void:
	var card = frames.mend_tip
	input.motion(input.center(button))
	refresh()
	var deadline := Time.get_ticks_msec()+1500
	while Time.get_ticks_msec()<deadline:
		if card.is_visible_in_tree() and card.details.get("title","")==expected_title: break
		await trial.get_tree().process_frame
		refresh()
	var lines := PackedStringArray()
	for block in card.text_blocks: lines.append(block.caption)
	var text := "\n".join(lines)
	trial.check(card.is_visible_in_tree() and expected_title in text and expected_state in text
			and trial.get_viewport().get_visible_rect().grow(1.).encloses(bounds(card))
			and not bounds(card).has_point(input.center(button)),
			"The hovered %s card renders the current state and leaves its control exposed" % expected_title)
	if capture_label!="": await capture(capture_label)
	input.motion(trial.get_viewport().get_visible_rect().size*Vector2(.71,.63))
	refresh()
	trial.check(not card.is_visible_in_tree(),"Moving back to the field dismisses the party tooltip")

func healing_request() -> void:
	var target: Dictionary = game.selected_enemy
	var bolts: int = game.bolts.size()
	var cooldowns: Array = game.cooldowns.duplicate()
	var button = frames.mend_button(2)
	await read_tooltip(button,game.companions[2].tag,"Request available")
	input.click(input.center(button))
	refresh()
	trial.check(game.mending.requested_slot==2 and button.requested and not game.auto_attack
			and is_same(target,game.selected_enemy) and bolts==game.bolts.size() and game.cooldowns==cooldowns,
			"The wounded Evoker's portrait queues a heal without casting a spell or changing targets")
	await read_tooltip(button,game.companions[2].tag,"Next heal requested","Party-Heal-Request")
	input.click(input.center(button))
	refresh()
	trial.check(game.mending.requested_slot == -2 and not button.requested,"Clicking the portrait again releases the request")
	input.motion(trial.get_viewport().get_visible_rect().get_center())

func order_ink(shown: Image, background: Image, region: Rect2i) -> int:
	var ink := 0
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x,2):
			var pixel := pixel_at(shown,-1,x+.5,y+.5)
			if pixel.get_luminance()>.33 and difference(pixel,pixel_at(background,-1,x+.5,y+.5))>.15:
				ink+=1
	return ink

func inspect_orders() -> void:
	var page := await capture("Party-Orders-Revival")
	if page == null: return
	frames.hide()
	await trial.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var background: Image = trial.get_viewport().get_texture().get_image()
	frames.show()
	var top := roundi(frames.rally_button.position.y + frames.rally_button.size.y)
	var rally := order_ink(page,background,Rect2i(16,top+2,180,15))
	var focus := order_ink(page,background,Rect2i(23,top+20,170,15))
	var rescue := order_ink(page,background,Rect2i(12,top+42,145,20))
	report["order_ink"] = {"rally":rally,"focus":focus,"revival":rescue}
	trial.check(mini(rally,mini(focus,rescue))>=8,
			"Both active orders and the concurrent revival caption have their own visible line in the native render")

func orders_and_rescue() -> void:
	var target: Dictionary = game.selected_enemy
	input.press_key(KEY_G)
	refresh()
	trial.check(game.rally.mode=="preview" and frames.rally_button.mode=="preview","G starts ground placement")
	var ground: Vector3 = game.player.position+Vector3(.85,0.,-.8)
	input.click(game.world.camera.unproject_position(ground))
	input.press_key(KEY_V)
	refresh()
	trial.check(game.rally.mode=="held" and game.rally.center.distance_to(ground)<.08
			and is_same(target,game.focus_order.target) and frames.rally_button.living==3
			and frames.focus_button.details.binding=="V" and target.tag in frames.focus_button.details.state,
			"Three living companions can hold a standard and focus a selected enemy simultaneously")
	await read_tooltip(frames.focus_button,"Focus fire",target.tag)
	var fallen: Dictionary = game.companions[3]
	trial.check(is_same(game.revive_target(),fallen) and fallen.fallen_pose,"The nearby fallen Invoker is eligible for field revival")
	trial.field_key(true)
	trial.step(22)
	refresh()
	report["channel_s"] = game.revive_elapsed
	trial.check(is_same(game.revive_ally,fallen) and game.revive_elapsed>.29 and game.revive_elapsed<game.REVIVE_TIME
			and is_same(game.focus_order.target,target) and game.rally.mode=="held",
			"Holding F advances field revival alongside both active party orders")
	await inspect_orders()
	trial.step(ceili(game.REVIVE_TIME*60.))
	trial.field_key(false)
	refresh()
	trial.check(not fallen.fallen_pose and is_equal_approx(fallen.hp,fallen.max_hp*game.REVIVE_HEALTH)
			and frames.rally_button.living==4 and not frames.mend_button(3).disabled,
			"The Invoker returns with normal revival health and becomes healable on the fourth portrait")
	input.click(input.center(frames.focus_button))
	refresh()
	trial.check(game.focus_order.target.is_empty() and game.rally.mode=="held","The focus button releases only the target order")
	input.click(input.center(frames.rally_button))
	refresh()
	trial.check(game.rally.mode=="" and game.focus_order.target.is_empty(),"The separate rally button releases the standard")

func raid_groups() -> void:
	var school:int=game.profile.school
	game.join(10)
	refresh()
	await input.settle()
	if game.companions.size()!=19:
		trial.check(false,"Raid frames require all nineteen companions")
		return
	var viewport:Rect2=trial.get_viewport().get_visible_rect()
	var regions:Array[Rect2]=[]
	var medics:=[]
	for slot in range(-1,19):
		var hit:BaseButton=frames.mend_button(slot)
		var rect:=bounds(hit)
		trial.check(hit.is_visible_in_tree() and rect.has_area() and viewport.encloses(rect)
				and not rect.intersects(bounds(frames.rally_button)) and not rect.intersects(bounds(frames.focus_button)),
				"Raid portrait %d is visible and clear of both commands"%slot)
		for earlier in regions:
			trial.check(not rect.intersects(earlier),"Raid portrait %d owns a separate hit target"%slot)
		if slot>=0:
			if game.companions[slot].role=="Mender":medics.append(slot)
			var previous:=regions.back() as Rect2
			if (slot+1)%5==0:
				trial.check(rect.position.x>=previous.end.x and is_equal_approx(rect.position.y,regions[0].position.y),"A new group begins in the next column")
			else:
				trial.check(rect.position.y>=previous.end.y and is_equal_approx(rect.position.x,previous.position.x),"Group members keep their own row")
		regions.append(rect)
	trial.check(medics==[1,6,11,16],"Arcane brings one Mender per group")
	var patient:Dictionary=game.companions[18]
	game.damage_companion(patient,112.)
	game.damage_companion(game.companions[4],150.)
	refresh()
	var final_cell:BaseButton=frames.mend_button(18)
	input.click(input.center(final_cell))
	refresh()
	trial.check(game.mending.requested_slot==18 and game.walk_target==null and not game.auto_attack,
			"The last group can request healing without sending a ground command")
	await capture("Raid-Groups")
	game.schools.choose(game.Schools.HEALER)
	refresh()
	medics.clear()
	for ally in game.companions:
		if ally.role=="Mender":medics.append(ally.slot)
	trial.check(medics==[6,11,16] and game.companions[1].role=="Seer" and game.mending.requested_slot==game.mending.NONE,
			"The player takes the first healer position without displacing other groups")
	var before:float=patient.hp
	var other:float=game.companions[4].hp
	input.click(input.center(final_cell))
	refresh()
	trial.check(is_equal_approx(patient.hp-before,84.) and game.companions[4].hp==other and game.cooldowns[2]>0.
			and game.walk_target==null and not game.auto_attack,"Direct healing reaches the clicked fourth group member ahead of a more wounded ally")
	report["raid_portraits"]=regions.size()
	report["support_menders"]=medics
	game.schools.choose(school)
	game.join(1)
	refresh()
	await input.settle()
	for slot in range(4,19):
		trial.check(not frames.mend_button(slot).is_visible_in_tree(),"Dungeon hides raid-only portrait %d"%slot)
	check_controls()

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	game.set_physics_process(false)
	game.join(1)
	game.chamber = game.route().rooms.size()-1
	game.enter_room()
	for enemy in game.enemies:
		enemy.wait=120.
		enemy.cast=120.
	for ally in game.companions: ally.wait=120.
	game.world.follow(game.player.position,1.,false)
	input.press_key(KEY_TAB)
	refresh()
	await input.settle()
	check_controls()
	var calm := await capture("Party-Ready")
	var mender: Dictionary = game.companions[1]
	var evoker: Dictionary = game.companions[2]
	var invoker: Dictionary = game.companions[3]
	game.damage_companion(mender,mender.max_hp*.28)
	game.damage_companion(evoker,evoker.max_hp*.56)
	game.damage_companion(invoker,invoker.max_hp)
	var percentages := [frames.health_percentage(mender.hp/mender.max_hp),frames.health_percentage(.501),
			frames.health_percentage(.5),frames.health_percentage(.00001),frames.health_percentage(.99999)]
	report["health_percentages"] = percentages
	trial.check(percentages==[72,51,50,1,99],
			"Party health reads 72% after a 28% wound, enters warning at half, and reserves 0 and 100 for true endpoints")
	refresh()
	for slot in 4: report.states.append(frames.mend_button(slot).details.state)
	trial.check(report.states==["Full health","Request available","Request available","Fallen"]
			and frames.mend_button(3).disabled,"Full, partially wounded, low and fallen portraits expose the proper actions")
	var injured := await capture("Party-Wounded")
	read_wounds(calm,injured)
	calm=null
	injured=null
	await healing_request()
	await orders_and_rescue()
	for slot in range(1,6):
		input.press_key(KEY_1+slot-1)
		trial.check(is_equal_approx(game.cooldowns[slot],game.SPELL_COOLDOWNS[slot]),
				"Physical %d casts its original spell after using the party controls" % slot)
		if game.cooldowns[slot]>0.: report.bindings.append(slot)
	trial.check(not game.dragon_pass.is_empty() and not game.held_basic and game.cast_time>0.,
			"The fifth spell starts the dragon flight and releasing 1 leaves primary fire idle")
	await raid_groups()
	game.set_physics_process(physics)
	return report
