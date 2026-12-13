extends CanvasLayer

# Draw in the HUD plane so the mark follows a moving ally without adding
# selectable geometry or intercepting a click on the model.
class PatientSeal extends Node2D:
	var game
	func _draw():
		if game.town or game.hp<=0. or game.run_finished or game.hud.page!="" or game.arena.state!="" or game.profile.school!=6:return
		var id:int=game.heal_slot
		if id< -1 or id>=game.companions.size():return
		if id>=0 and game.companions[id].hp<=0.:return
		var body:Node3D=game.player if id<0 else game.companions[id].node
		if not is_instance_valid(body) or not body.is_visible_in_tree():return
		var camera:Camera3D=game.world.camera
		var heart:=body.global_position+Vector3.UP*(1.09*body.scale.y)
		if camera.is_position_behind(heart):return
		var screen:=camera.unproject_position(heart)
		var radius:=clampf(screen.distance_to(camera.unproject_position(heart+camera.global_basis.x*.47)),10.,32.)
		var sea:=Color("8affd6")
		var ink:=Color("092537ed")
		for i in 4:
			var start:=PI*.25+i*PI*.5
			draw_arc(screen,radius,start-.35,start+.35,10,ink,4.6,true)
			draw_arc(screen,radius,start-.35,start+.35,10,sea,1.9,true)
		var pin:=screen+Vector2(0,-radius)
		draw_colored_polygon(PackedVector2Array([pin+Vector2.UP*9,pin+Vector2.RIGHT*8,pin+Vector2.DOWN*9,pin+Vector2.LEFT*8]),ink)
		draw_line(pin-Vector2.UP*5,pin+Vector2.UP*5,sea,2.4,true)
		draw_line(pin-Vector2.RIGHT*4,pin+Vector2.RIGHT*4,sea,2.4,true)

class PlateFace extends Node2D:
	const Schools = preload("res://code/wizard_schools.gd")
	const TITLE = preload("res://art/cinzel.ttf")
	const TEXT = preload("res://art/sourcesans3.ttf")
	const INK = Color("#0c151df5")
	const EDGE = Color("#596b75")
	const SILVER = Color("#e0e7e8")
	const ICE = Color("#b5deef")
	const LATE = Color("#d6b49b")
	const STEEL = Color("#b6c8cf")
	const STEEL_EDGE = Color("#d8e3df")
	const MARGIN = 8.
	const MARKED_WIDTH = 230.

	var status_font := FontVariation.new()
	var target: Dictionary
	var panel_rect := Rect2()
	var marker := Vector2.ZERO
	var status_text := ""
	var shatter_state := ""
	var shatter_key:="3"
	var shatter_text := ""
	var timing_text := ""
	var flight_left := -1.
	var mark_fraction := 0.
	var launch_threshold := 0.
	var order_only := false
	var hovered := false
	var focus_text := ""
	var focus_seconds := 0.
	var focus_fraction := 0.
	var claw_cue: Dictionary = {}

	func _init():
		status_font.base_font = TEXT
		status_font.variation_opentype = {0x77676874:620}

	static func seconds(left: float) -> String:
		return "%.1fs" % (ceilf(left*10.) / 10.)

	func clear_plate():
		hide()
		target = {}
		hovered = false
		panel_rect = Rect2()
		status_text = ""
		claw_cue = {}
		set_shatter("", "")
		flight_left = -1.
		mark_fraction = 0.
		set_focus(0., 0.)

	func set_focus(left: float, fraction: float):
		focus_seconds = left
		focus_fraction = clampf(fraction, 0., 1.)
		focus_text = "Focus fire" if left > 0. else ""

	func set_shatter(state: String, caption: String, timing := ""):
		shatter_state = state
		shatter_text = caption
		timing_text = timing

	func update_mark(game):
		var pad=game.get("harbor_pad")
		shatter_key=pad.bindings()[2] if pad and pad.using_pad else "3"
		flight_left = -1.
		launch_threshold = 0.
		var arcane_mark: bool = game.profile.school == Schools.ARCANE and game.schools.aspect_for(Schools.ARCANE)==0 and target.mark > 0.
		var left: float = game.schools.resonance_left(target)
		var effects := PackedStringArray()
		if game.auto_attack and game.profile.school!=6:effects.append("Auto")
		if target.frozen > 0.:
			var control:String="Frostbind" if arcane_mark else "Bound"
			effects.append("%s %s" % [control,seconds(target.frozen)])
		if left > 0.:
			effects.append("%s %s" % [game.schools.mark_label(game.profile.school),seconds(left)])
		if arcane_mark:
			effects.append("Marked %s" % seconds(target.mark))
		status_text = "   ·   ".join(effects)
		if left > 0. and game.end_clock <= 0.:
			# These three spells hit immediately, even in the final fraction of a second.
			mark_fraction = clampf(left / Schools.RESONANCE_TIME, 0., 1.)
			var blocker: String = game.spell_blocker(3)
			if blocker.is_empty():
				var spell_name: String = game.schools.book(game.profile.school)[2].title
				set_shatter("ready", spell_name, game.schools.burst_label(true))
			elif game.cooldowns[3] > 0.:
				set_shatter("cooldown", "Recharging", seconds(game.cooldowns[3]))
			else:
				set_shatter("blocked", blocker)
			return
		if not arcane_mark:
			set_shatter("", "")
			mark_fraction = 0.
			return

		mark_fraction = clampf(target.mark / game.FROSTBIND_MARK_TIME, 0., 1.)
		launch_threshold = game.FALLING_STAR_FLIGHT / game.FROSTBIND_MARK_TIME
		for star in game.meteors:
			if not is_same(star.get("target"), target):
				if game.FallingStar.in_circle(game, target, star.pos):
					var fading: bool = target.mark < star.left
					set_shatter("flight_late" if fading else "in_blast",
							"Mark fades first" if fading else "Inside impact circle", seconds(star.left))
					return
				continue
			flight_left = star.left
			var arrival := seconds(flight_left)
			if target.node.position.distance_to(star.pos) >= game.FALLING_STAR_RADIUS:
				set_shatter("off_target", "Outside starfall", arrival)
			elif target.mark < flight_left:
				set_shatter("flight_late", "Mark fades first", arrival)
			else:
				set_shatter("in_flight", "Star in flight", arrival)
			return

		var cast_window: float = target.mark - game.FALLING_STAR_FLIGHT
		if cast_window <= 0.:
			set_shatter("too_late", "Too late to cast")
		elif game.hp <= 0.:
			set_shatter("down", "Wizard is down")
		elif game.cooldowns[3] > 0.:
			set_shatter("cooldown", "Recharging", seconds(game.cooldowns[3]))
		elif game.dodge_time > 0.:
			set_shatter("dodging", "Mist Step active")
		elif game.mana < game.SPELL_COSTS[3]:
			set_shatter("mana", "Need %d more mana" % ceili(game.SPELL_COSTS[3] - game.mana))
		else:
			# Round the available input window down. The star still needs time to fall.
			var remaining := "<0.1s" if cast_window < .1 else "%.1fs" % (floorf(cast_window*10.) / 10.)
			set_shatter("ready", "Shatter", "%s to cast" % remaining)

	func arrange(anchor: Vector2, viewport_rect: Rect2, reserved: Array[Rect2], selected_rect := Rect2()):
		var inside := viewport_rect.grow(-MARGIN)
		marker = anchor.clamp(viewport_rect.position+Vector2(5., 8.), viewport_rect.end-Vector2(5., 2.))
		var panel_size := Vector2.ZERO
		if show_name():
			panel_size.x = maxf(110., TITLE.get_string_size(target.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 30.)
			panel_size.y += name_row_height()
		if focus_seconds > 0.:
			panel_size.x = maxf(panel_size.x, 148.)
			panel_size.y += 23.
		if not claw_cue.is_empty():
			panel_size.x = maxf(panel_size.x, 184.)
			panel_size.y += 47.
		if not status_text.is_empty():
			panel_size.x = maxf(panel_size.x, status_font.get_string_size(status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 26.)
			panel_size.y += 23.
		if not shatter_state.is_empty():
			panel_size.x = maxf(panel_size.x, MARKED_WIDTH)
			panel_size.y += 32.
		panel_size = panel_size.ceil().min(inside.size)
		var origin := anchor - Vector2(panel_size.x*.5, panel_size.y+11.)
		if origin.y < inside.position.y:
			# Beside a high target, keep the plate clear of its face and retain the leader.
			var right_space := inside.end.x-anchor.x
			var left_space := anchor.x-inside.position.x
			origin.x = anchor.x + 52. if right_space >= left_space else anchor.x - 52. - panel_size.x
			origin.y = anchor.y - panel_size.y*.5
		position = origin.round().clamp(inside.position, inside.end-panel_size)
		if panel_size.y > 0.:
			position = avoid_frames(Rect2(position, panel_size), inside, reserved, selected_rect)
		panel_rect = Rect2(position, panel_size)
		marker -= position

	func show_name() -> bool:
		return not target.boss or focus_seconds > 0.

	func name_row_height() -> float:
		return 25. if order_only or target.boss else 32.

	# Stay as close to the creature as possible. Place a detached order outside
	# the selection first, then outside the fixed or player-positioned HUD.
	static func avoid_frames(home: Rect2, inside: Rect2, reserved: Array[Rect2], selected: Rect2) -> Vector2:
		var obstacles: Array[Rect2] = []
		if selected.has_area():
			obstacles.append(selected.grow(6.))
		obstacles.append_array(reserved)
		if not obstacles.any(func(box: Rect2): return box.intersects(home)):
			return home.position
		var candidates: Array[Vector2] = [home.position]
		for box in obstacles:
			candidates.append(Vector2(home.position.x, floorf(box.position.y-home.size.y)))
			candidates.append(Vector2(home.position.x, ceilf(box.end.y)))
			candidates.append(Vector2(floorf(box.position.x-home.size.x), home.position.y))
			candidates.append(Vector2(ceilf(box.end.x), home.position.y))
		var best := home.position
		var best_score := INF
		for at in candidates:
			var candidate := Rect2(at.clamp(inside.position, inside.end-home.size), home.size)
			var covered := 0.
			for box in obstacles:
				covered += candidate.intersection(box).get_area()
			# One covered pixel outweighs any on-screen movement. If no
			# position clears all HUD pieces, protect the selected name.
			var score := covered + candidate.position.distance_to(home.position) / (inside.size.length()+1.)
			if selected.has_area() and candidate.intersects(selected.grow(6.)):
				score += inside.get_area()
			if score < best_score:
				best = candidate.position
				best_score = score
		return best

	func _draw():
		if target.is_empty():
			return
		var extent := panel_rect.size
		var tip := marker - Vector2(0., 2.)
		if extent.y > 0.:
			var port := (tip-Vector2(0., 4.)).clamp(Vector2(4., 0.), extent-Vector2(4., 0.))
			draw_line(port, tip-Vector2(0., 3.), EDGE, 1., true)
			draw_shell(extent)
			var y := 0.
			if show_name():
				draw_string(TITLE, Vector2(8., 20.), target.tag, HORIZONTAL_ALIGNMENT_CENTER, extent.x-16., 17, SILVER)
				if not target.boss and not order_only:
					var bar := Rect2(12., 25., extent.x-24., 3.)
					draw_rect(bar, Color("#233339"))
					bar.size.x *= clampf(target.hp/target.max_hp, 0., 1.)
					draw_rect(bar, Color("#76b8b2"))
				y += name_row_height()
			if focus_seconds > 0.:
				draw_order(y, extent.x)
				y += 23.
			if not claw_cue.is_empty():
				draw_claw(y, extent.x)
				y += 47.
			if not status_text.is_empty():
				draw_string(status_font, Vector2(6., y+17.), status_text, HORIZONTAL_ALIGNMENT_CENTER, extent.x-12., 16, Color("#c1d5df"))
				y += 23.
			if not shatter_state.is_empty():
				draw_shatter(y, extent.x)
		if focus_seconds > 0.:
			if not Rect2(Vector2.ZERO,extent).grow(13.).has_point(tip):draw_spears(tip-Vector2(0., 4.))
		else:
			if extent.y>0. and Rect2(Vector2.ZERO,extent).grow(5.).has_point(tip):return
			draw_polyline(PackedVector2Array([tip+Vector2(-4.,-4.),tip,tip+Vector2(4.,-4.)]), SILVER, 1.5, true)

	func draw_claw(y: float, width: float):
		var tint := Color("#f8d9b8") if claw_cue.threat else Color("#c0e0df")
		draw_string(status_font, Vector2(11., y+15.), claw_cue.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, SILVER)
		draw_string(status_font, Vector2(11., y+15.), seconds(claw_cue.seconds), HORIZONTAL_ALIGNMENT_RIGHT, width-22., 15, SILVER)
		var rail := Rect2(11., y+20., width-22., 3.)
		draw_rect(rail, Color("#37444a"))
		rail.size.x *= claw_cue.progress
		draw_rect(rail, tint)
		draw_string(status_font, Vector2(11., y+40.), claw_cue.hint, HORIZONTAL_ALIGNMENT_LEFT, width-22., 16, tint)

	func draw_spears(center: Vector2):
		var point := center + Vector2(0., 5.)
		for shoulder in [Vector2(-6.,-3.), Vector2(0.,-7.), Vector2(6.,-3.)]:
			draw_line(center+shoulder, point, INK, 3.5, true)
			draw_line(center+shoulder, point, STEEL_EDGE, 1.5, true)

	func draw_order(y: float, width: float):
		draw_spears(Vector2(17.,y+8.))
		draw_string(status_font, Vector2(30., y+15.), focus_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STEEL)
		draw_string(status_font, Vector2(7., y+15.), seconds(focus_seconds), HORIZONTAL_ALIGNMENT_RIGHT, width-18., 16, SILVER)
		var rail := Rect2(12., y+18., width-24., 2.)
		draw_rect(rail, Color("#38474d"))
		rail.size.x *= focus_fraction
		draw_rect(rail, STEEL.darkened(.21))

	func draw_shell(extent: Vector2):
		var w := extent.x
		var h := extent.y
		var outline := PackedVector2Array([
			Vector2(5., 0.), Vector2(w-5., 0.), Vector2(w, 5.), Vector2(w, h-5.),
			Vector2(w-5., h), Vector2(5., h), Vector2(0., h-5.), Vector2(0., 5.)
		])
		draw_colored_polygon(outline, INK)
		outline.append(outline[0])
		draw_polyline(outline, STEEL_EDGE if hovered else EDGE, 1., true)
		draw_line(Vector2(9., 2.), Vector2(w-9., 2.), Color("#899aa258"))
		draw_line(Vector2(9., h-2.), Vector2(w-9., h-2.), Color("#34424a"))
		if hovered:
			draw_polyline(PackedVector2Array([Vector2(7.,10.),Vector2(11.,14.),Vector2(7.,18.)]), STEEL_EDGE, 1.5, true)

	func draw_shatter(y: float, width: float):
		var tint := Color("#bac4ca")
		if shatter_state in ["ready", "in_flight", "in_blast"]:
			tint = ICE
		elif shatter_state in ["too_late", "off_target", "flight_late"]:
			tint = LATE
		var rail := Rect2(10., y, width-20., 2.)
		draw_rect(rail, Color("#374650"))
		draw_rect(Rect2(rail.position, Vector2(rail.size.x*mark_fraction, rail.size.y)), tint.darkened(.13))
		if launch_threshold > 0.:
			var cutoff := rail.position + Vector2(rail.size.x*launch_threshold, 1.)
			draw_line(cutoff-Vector2(0., 2.), cutoff+Vector2(0., 2.), SILVER, 1.)
		var key := Rect2(10., y+6., 24., 20.)
		draw_rect(key, Color("#23343f"))
		# Two inset silver brackets frame the engraved binding.
		for side in [0, 1]:
			var x := key.position.x if side == 0 else key.end.x
			var inward := 4. if side == 0 else -4.
			draw_polyline(PackedVector2Array([Vector2(x+inward,key.position.y),Vector2(x,key.position.y),
				Vector2(x,key.end.y),Vector2(x+inward,key.end.y)]), tint.darkened(.18), 1., true)
		draw_string(status_font, Vector2(key.position.x, y+22.), shatter_key, HORIZONTAL_ALIGNMENT_CENTER, key.size.x, 14 if shatter_key=="Tri" else 17, tint)
		draw_string(status_font, Vector2(43., y+22.), shatter_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, tint)
		if not timing_text.is_empty():
			draw_string(status_font, Vector2(40., y+22.), timing_text, HORIZONTAL_ALIGNMENT_RIGHT, width-52., 16, SILVER)


var game
var face := PlateFace.new()
var order_face := PlateFace.new()
var patient_seal:=PatientSeal.new()

func setup(owner_game):
	game = owner_game
	layer = 0
	patient_seal.game=game
	add_child(patient_seal)
	order_face.order_only = true
	add_child(order_face)
	order_face.hide()
	add_child(face)
	face.hide()

func _process(_dt):
	refresh()

func refresh():
	patient_seal.visible=game.heal_slot>=-1 and not game.town and game.profile.school==6 and game.arena.state==""
	if patient_seal.visible:patient_seal.queue_redraw()
	if game.town or game.hp <= 0. or game.run_finished or game.hud.page != "":
		face.clear_plate()
		order_face.clear_plate()
		return
	var selected: Dictionary = game.selected_enemy
	var order = game.focus_order
	if selected.is_empty() and order.target.is_empty():
		face.clear_plate()
		order_face.clear_plate()
		return
	var reserved: Array[Rect2] = []
	var hud = game.hud.fight_hud
	if hud.visible:
		var to_view: Transform2D = hud.get_global_transform_with_canvas()
		for section in hud.REGIONS:
			if section == "boss" and hud.boss.is_empty():
				continue
			var region: Rect2 = to_view * hud.region_rect(section)
			reserved.append(region.grow(4.))
	for star in game.meteors:
		if is_instance_valid(star.body):
			var path: Rect2 = star.body.plate_clearance(game.world.camera)
			if path.has_area(): reserved.append(path)
	var same := not selected.is_empty() and is_same(selected, order.target)
	place_plate(face, selected, order.remaining if same else 0., reserved)
	if same:
		order_face.clear_plate()
	else:
		place_plate(order_face, order.target, order.remaining, reserved, face.panel_rect)
		var viewport := get_viewport()
		order_face.hovered = viewport.gui_get_hovered_control() == null and not ordered_target_at(viewport.get_mouse_position()).is_empty()

func ordered_target_at(screen: Vector2) -> Dictionary:
	if not order_face.is_visible_in_tree() or not order_face.panel_rect.has_point(screen):
		return {}
	if game.town or game.hp <= 0. or game.run_finished or game.hud.page != "" or game.rally.mode == "preview":
		return {}
	var target: Dictionary = game.focus_order.target
	if game.focus_order.remaining <= 0. or not is_same(target, order_face.target) or is_same(target, game.selected_enemy):
		return {}
	# The four chamfered corners and the leader line belong to the world
	# underneath. Only the drawn face of the detached plate reselects.
	var local := screen - order_face.panel_rect.position
	var other_edge := order_face.panel_rect.size - local
	if minf(local.x,other_edge.x) + minf(local.y,other_edge.y) < 5. or screen_anchor(target) == Vector2.INF:
		return {}
	return target

func screen_anchor(target: Dictionary) -> Vector2:
	if target.is_empty() or target.hp <= 0. or not is_instance_valid(target.node):
		return Vector2.INF
	var anchor: Vector3 = target.node.global_position + Vector3.UP*(target.plate_height+.16)
	var camera: Camera3D = game.world.camera
	if camera.is_position_behind(anchor):
		return Vector2.INF
	var screen := camera.unproject_position(anchor)
	return screen if get_viewport().get_visible_rect().has_point(screen) else Vector2.INF

func place_plate(plate: PlateFace, target: Dictionary, order_time: float, reserved: Array[Rect2], selected_rect := Rect2()):
	var screen := screen_anchor(target)
	if screen == Vector2.INF:
		plate.clear_plate()
		return
	plate.target = target
	plate.set_focus(order_time, order_time / game.focus_order.DURATION)
	if not plate.order_only:
		plate.update_mark(game)
		plate.claw_cue = game.EncounterScore.response(game, target) if not target.boss and target.kind == "C" and target.cast > 0. else {}
	plate.arrange(screen, get_viewport().get_visible_rect(), reserved, selected_rect)
	plate.show()
	plate.queue_redraw()
