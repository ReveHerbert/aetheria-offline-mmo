extends CanvasLayer

class PlateFace extends Node2D:
	const TITLE = preload("res://art/cinzel.ttf")
	const TEXT = preload("res://art/sourcesans3.ttf")
	const INK = Color("#0c151df5")
	const EDGE = Color("#596b75")
	const SILVER = Color("#e0e7e8")
	const ICE = Color("#b5deef")
	const LATE = Color("#d6b49b")
	const MARGIN = 8.
	const MARKED_WIDTH = 230.

	var status_font := FontVariation.new()
	var target: Dictionary
	var panel_rect := Rect2()
	var marker := Vector2.ZERO
	var status_text := ""
	var shatter_state := ""
	var shatter_text := ""
	var timing_text := ""
	var flight_left := -1.
	var mark_fraction := 0.
	var launch_threshold := 0.

	func _init():
		status_font.base_font = TEXT
		status_font.variation_opentype = {0x77676874:620}

	static func seconds(left: float) -> String:
		return "%.1fs" % (ceilf(left*10.) / 10.)

	func clear_plate():
		hide()
		target = {}
		panel_rect = Rect2()
		status_text = ""
		set_shatter("", "")
		flight_left = -1.
		mark_fraction = 0.

	func set_shatter(state: String, caption: String, timing := ""):
		shatter_state = state
		shatter_text = caption
		timing_text = timing

	func update_mark(game):
		flight_left = -1.
		var effects := PackedStringArray()
		if target.frozen > 0.:
			effects.append("Frostbind %s" % seconds(target.frozen))
		if target.mark > 0.:
			effects.append("Marked %s" % seconds(target.mark))
		status_text = "   ·   ".join(effects)
		if target.mark <= 0.:
			set_shatter("", "")
			mark_fraction = 0.
			return

		mark_fraction = clampf(target.mark / game.FROSTBIND_MARK_TIME, 0., 1.)
		launch_threshold = game.FALLING_STAR_FLIGHT / game.FROSTBIND_MARK_TIME
		for star in game.meteors:
			if not is_same(star.get("target"), target):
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

	func arrange(anchor: Vector2, viewport_rect: Rect2):
		var inside := viewport_rect.grow(-MARGIN)
		marker = anchor.clamp(viewport_rect.position+Vector2(5., 8.), viewport_rect.end-Vector2(5., 2.))
		var panel_size := Vector2.ZERO
		if not target.boss:
			panel_size.x = maxf(110., TITLE.get_string_size(target.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 30.)
			panel_size.y += 32.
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
		panel_rect = Rect2(position, panel_size)
		marker -= position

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
			if not target.boss:
				draw_string(TITLE, Vector2(8., 20.), target.tag, HORIZONTAL_ALIGNMENT_CENTER, extent.x-16., 17, SILVER)
				var bar := Rect2(12., 25., extent.x-24., 3.)
				draw_rect(bar, Color("#413a3b"))
				bar.size.x *= clampf(target.hp/target.max_hp, 0., 1.)
				draw_rect(bar, Color("#b88076"))
				y += 32.
			if not status_text.is_empty():
				draw_string(status_font, Vector2(6., y+17.), status_text, HORIZONTAL_ALIGNMENT_CENTER, extent.x-12., 16, Color("#c1d5df"))
				y += 23.
			if not shatter_state.is_empty():
				draw_shatter(y, extent.x)
		draw_polyline(PackedVector2Array([tip+Vector2(-4.,-4.),tip,tip+Vector2(4.,-4.)]), SILVER, 1.5, true)

	func draw_shell(extent: Vector2):
		var w := extent.x
		var h := extent.y
		var outline := PackedVector2Array([
			Vector2(5., 0.), Vector2(w-5., 0.), Vector2(w, 5.), Vector2(w, h-5.),
			Vector2(w-5., h), Vector2(5., h), Vector2(0., h-5.), Vector2(0., 5.)
		])
		draw_colored_polygon(outline, INK)
		outline.append(outline[0])
		draw_polyline(outline, EDGE, 1., true)
		draw_line(Vector2(9., 2.), Vector2(w-9., 2.), Color("#899aa258"))
		draw_line(Vector2(9., h-2.), Vector2(w-9., h-2.), Color("#34424a"))

	func draw_shatter(y: float, width: float):
		var tint := Color("#bac4ca")
		if shatter_state in ["ready", "in_flight"]:
			tint = ICE
		elif shatter_state in ["too_late", "off_target", "flight_late"]:
			tint = LATE
		var rail := Rect2(10., y, width-20., 2.)
		draw_rect(rail, Color("#374650"))
		draw_rect(Rect2(rail.position, Vector2(rail.size.x*mark_fraction, rail.size.y)), tint.darkened(.13))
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
		draw_string(status_font, Vector2(key.position.x, y+22.), "3", HORIZONTAL_ALIGNMENT_CENTER, key.size.x, 17, tint)
		draw_string(status_font, Vector2(43., y+22.), shatter_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, tint)
		if not timing_text.is_empty():
			draw_string(status_font, Vector2(40., y+22.), timing_text, HORIZONTAL_ALIGNMENT_RIGHT, width-52., 16, SILVER)


var game
var face := PlateFace.new()

func setup(owner_game):
	game = owner_game
	layer = 0
	add_child(face)
	face.hide()

func _process(_dt):
	refresh()

func refresh():
	var target: Dictionary = game.selected_enemy
	if game.town or game.hud.page != "" or target.is_empty() or target.hp <= 0. or not is_instance_valid(target.node):
		face.clear_plate()
		return
	var anchor: Vector3 = target.node.global_position + Vector3.UP*(target.plate_height+.16)
	var camera: Camera3D = game.world.camera
	if camera.is_position_behind(anchor):
		face.clear_plate()
		return
	var screen := camera.unproject_position(anchor)
	var bounds := get_viewport().get_visible_rect()
	if not bounds.has_point(screen):
		face.clear_plate()
		return
	face.target = target
	face.update_mark(game)
	face.arrange(screen, bounds)
	face.show()
	face.queue_redraw()
