extends Control

const VitalGlobe = preload("res://code/vital_globe.gd")
const PartyFrames = preload("res://code/party_frames.gd")
const EncounterStrip = preload("res://code/encounter_strip.gd")
const WIZARD_ICONS = preload("res://art/wizard_spells.png")
const UTILITY_ICONS = preload("res://art/grimoire.webp")
const IVORY = Color("#e5decf")
const SILVER = Color("#a5b4b8")
const PEWTER = Color("#626d6e")
const BRASS = Color("#a18a62")
const SHADE = Color("#070c11")
const REGIONS = ["party", "boss", "objective", "belt"]
const BELT_SIZE = Vector2(666,131)
const BINDINGS = ["1", "2", "3", "4", "5", "Space", "H"]
const FOCUS_SLOTS = [0, 3, 2, 1]
const DESCRIPTIONS = [
	"Hit one enemy for 31 damage and recover %d mana on impact. Hold 1 to keep casting.",
	"Hit enemies around your target for 47 damage. Freeze them briefly and mark them for 3.5 s.",
	"Call down a star for 106 area damage. It consumes Frostbind marks to deal %s damage on impact.",
	"Strike your target for 76 damage. Lightning then jumps to the nearest unstruck enemy, hitting up to %d targets. Each jump deals 15%% less damage.",
	"Aurel sweeps a line of frost through your selected enemy, dealing %d damage to each enemy in its path once. With no target, press 5 to aim at the cursor or click this spell to aim at the nearest enemy. Party damage rebuilds charge.",
	"Dash in your direction of travel. You are immune to damage for 0.52 s.",
	"Drink a tonic to restore up to 160 health. You start each expedition with two tonics.",
]

var game
var title_font: Font
var body_font: Font
var globes = []
var spells = []
var party_frames = PartyFrames.new()
var belt = Control.new()
var layout_positions: Dictionary = {}
var layout_preview := false
var boss = {}
var active_tell = {}
var forecast_card: Dictionary = {}
var response_card: Dictionary = {}
var mourner_card: Dictionary = {}
var encounter_panel: StringName = &""
var score_display: StringName:
	get:
		return encounter_panel if encounter_panel in [&"forecast", &"response"] else &""
var bell_card: Dictionary = {}
var rime_card: Dictionary = {}
var watchfire_card: Dictionary = {}
var starfall_card: Dictionary = {}
var tooltip_focus = -1
var spell_facts: Array[Dictionary] = []

func default_region_rect(id: String) -> Rect2:
	match id:
		"party":
			# Both party orders and the revival channel travel with the portraits.
			return Rect2(19,15,254,383)
		"boss":
			var half := boss_half_width()+35.
			return Rect2(roundf(size.x*.5)-half,8.,half*2.,120.)
		"objective":
			return Rect2(size.x-325.,10.,300.,82.)
		"belt":
			return Rect2(Vector2((size.x-BELT_SIZE.x)*.5,size.y-BELT_SIZE.y),BELT_SIZE)
	return Rect2()

func boss_half_width() -> float:
	return clampf((size.x-740.)*.5,163.,257.)

func region_rect(id: String) -> Rect2:
	var rect := default_region_rect(id)
	if layout_positions.has(id):
		var travel := (size-rect.size).max(Vector2.ZERO)
		rect.position = (travel * Vector2(layout_positions[id])).round().min(travel)
	return rect

static func sanitize_layout(values: Variant) -> Dictionary:
	var valid := {}
	if values is Dictionary:
		for id in REGIONS:
			var p = values.get(id)
			if p is Vector2 and p.is_finite():
				valid[id] = p.clamp(Vector2.ZERO, Vector2.ONE)
	return valid

func set_layout(values: Dictionary) -> void:
	layout_positions = sanitize_layout(values)
	arrange_regions()

func set_region_origin(id: String, origin: Vector2) -> Vector2:
	if id not in REGIONS or not origin.is_finite():
		return Vector2.ZERO
	var travel := (size-default_region_rect(id).size).max(Vector2.ZERO)
	var p := origin.clamp(Vector2.ZERO, travel)
	var normalized := Vector2(p.x/travel.x if travel.x>0. else 0., p.y/travel.y if travel.y>0. else 0.)
	layout_positions[id] = normalized
	arrange_regions()
	return normalized

func arrange_regions() -> void:
	var party := region_rect("party")
	party_frames.position = party.position
	party_frames.size = party.size
	belt.position = region_rect("belt").position
	queue_redraw()

func add_to_belt(control: Control, rect: Rect2) -> void:
	belt.add_child(control)
	control.position = rect.position + Vector2(BELT_SIZE.x*.5,BELT_SIZE.y)
	control.size = rect.size

func setup(realm, heading: Font, body: Font):
	game = realm
	title_font = heading
	body_font = body
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# hud.gd sizes this root in logical pixels for the selected combat scale.
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	party_frames.name = "PartyFrames"
	add_child(party_frames)
	party_frames.setup(game,title_font,body_font)
	belt.name = "ActionBar"
	belt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	belt.size = BELT_SIZE
	add_child(belt)
	resized.connect(arrange_regions)
	arrange_regions()
	for i in 2:
		var globe = VitalGlobe.new()
		add_to_belt(globe, Rect2(-333 if i == 0 else 207, -131, 126, 126))
		globe.configure(i == 1)
		globes.append(globe)
	for i in 7:
		var cell = SpellKey.new()
		var primary = i < 5
		var rect = Rect2(-149 + 61*i, -86, 54, 75) if primary else Rect2(-200 if i == 5 else 160, -67, 40, 56)
		add_to_belt(cell, rect)
		cell.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		cell.lettering = title_font
		cell.figures = body_font
		cell.binding = BINDINGS[i]
		cell.primary = primary
		if primary:
			# Source rectangles exclude the atlas gutters and black letterbox.
			cell.art = WIZARD_ICONS
			cell.region = Rect2(31.+i*426.9,155.,401.,402.)
		else:
			var w = UTILITY_ICONS.get_width() / 4.
			var h = UTILITY_ICONS.get_height() / 2.
			var id = 4 if i == 5 else 6
			cell.art = UTILITY_ICONS
			cell.region = Rect2((id%4)*w, floori(id/4.)*h, w, h)
		cell.focus_mode = Control.FOCUS_NONE
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.pressed.connect(game.cast.bind(i+1,true))
		spells.append(cell)
	refresh_tooltips()

func set_layout_preview(on: bool) -> void:
	layout_preview = on
	party_frames.set_layout_preview(on)
	for cell in spells:
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	for globe in globes:
		globe.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_PASS
	refresh()

func refresh_tooltips():
	tooltip_focus = game.profile.focus
	var attuned_slot: int = FOCUS_SLOTS[tooltip_focus]
	spell_facts.clear()
	for i in spells.size():
		var description: String = DESCRIPTIONS[i]
		var cost := "%d mana" % game.SPELL_COSTS[i+1]
		match i:
			0: description = description % (5 if i == attuned_slot else 3)
			2: description = description % ("2.5×" if i == attuned_slot else "double")
			3: description = description % (5 if i == attuned_slot else 3)
			4:
				cost = "100% charge"
				description = description % game.AurelFlight.DAMAGE
			6: cost = "1 tonic"
		var focus := ""
		if i == attuned_slot:
			focus = "%s · %s" % [game.FOCI[tooltip_focus], game.FOCUS_EFFECT[tooltip_focus]]
		var recharge := str(game.SPELL_COOLDOWNS[i+1]).trim_suffix(".0") + " s"
		spell_facts.append({
			"title":game.SPELLS[i], "binding":BINDINGS[i], "description":description,
			"cost":cost, "recharge":recharge, "focus":focus,
		})
		var details := PackedStringArray(["%s  [%s]" % [game.SPELLS[i], BINDINGS[i]], description, cost])
		if not focus.is_empty():
			details.append(focus)
		spells[i].tooltip_text = "\n".join(details)
		spells[i].accessibility_name = details[0]
		spells[i].accessibility_description = "\n".join(details.slice(1))

func spell_detail(slot: int) -> Dictionary:
	if slot < 0 or slot >= spells.size():
		return {}
	if tooltip_focus != game.profile.focus:
		refresh_tooltips()
	var detail := spell_facts[slot].duplicate()
	var blocker := cast_blocker(slot)
	detail.ready = blocker.is_empty()
	var state := "Ready" if blocker.is_empty() else blocker
	if slot == 4:
		state += " · %d / 100%%" % floori(game.charge)
	if slot == 6 and blocker != "No tonics left":
		state += " · %d %s left" % [game.potions, "tonic" if game.potions == 1 else "tonics"]
	detail.state = state
	if slot == 2 and not starfall_card.is_empty():
		# Quantize the card timer so the tooltip only reshapes when a displayed
		# value changes. Round a casting window down and an arrival time up.
		var tenths := maxf(0.,float(starfall_card.remaining))*10.
		detail.starfall = {"state":starfall_card.state,"eligible":starfall_card.eligible,
			"marked":starfall_card.marked,"hits":starfall_card.hits,"bonus":starfall_card.bonus,
			"descent":game.FALLING_STAR_FLIGHT,
			"remaining":(ceilf(tenths) if starfall_card.state == "flight" else floorf(tenths))/10.,
			"reason":starfall_card.get("reason","")}
	if slot == 3 and not game.town:
		detail.chain_limit = game.chain_target_limit()
		detail.chain_count = game.chain_target_count(game.selected_enemy)
	if slot == 0 and not watchfire_card.is_empty():
		if watchfire_card.state == "charged":
			if blocker.is_empty():
				detail.state = "Cinderbolt ready"
			detail.description += " Cast within %.1f s to deal %d extra damage on impact." % [ceilf(watchfire_card.seconds*10.)/10., game.watchfire.BONUS_DAMAGE]
		else:
			detail.description += " Shelter at the lit watchfire when Whiteout lands to empower Starbolt."
	if boss.get("velis", false):
		if slot == 1 and active_tell.get("kind", "") == "pearl_gaze":
			if active_tell.open:
				detail.description += " Hit the open iris to interrupt Pearl Gaze."
			else:
				detail.description += " Wait for the iris to open to interrupt Pearl Gaze."
		if slot == 2 and boss.get("exposed_until", 0.) > game.clock and boss.get("mark", 0.) > 0.:
			detail.description += " Shattering the mark on the exposed iris deals 50% more damage."
	if slot == 3 and not rime_card.is_empty():
		match rime_card.state:
			"breath":
				if active_tell.get("rime_eligible", false):
					detail.description += " Leaving the breath lane before impact exposes Vaelora’s Rimeheart."
			"open":
				detail.description += " Hitting Vaelora’s exposed Rimeheart deals %d extra damage and grants %d Dragonsong charge." % [game.RIME_DAMAGE, game.RIME_CHARGE]
	return detail

func cast_blocker(slot: int, preview_layout := false) -> String:
	return game.spell_blocker(slot+1,preview_layout)

func refresh():
	party_frames.refresh()
	if tooltip_focus!=game.profile.focus:refresh_tooltips()
	var harbor_sample: bool = layout_preview and game.town
	globes[0].set_value(256. if harbor_sample else game.hp, 320.)
	globes[1].set_value(74. if harbor_sample else game.mana, 100.)
	for i in spells.size():
		var locked = game.mana < game.SPELL_COSTS[i+1]
		var cooldown: float = game.cooldowns[i+1]
		var charge = -1
		var count = -1
		if i == 4:
			charge = floori(game.charge)
			locked = charge < 100
		if i == 6:
			count = game.potions
			locked = count <= 0 or game.hp >= 320.
		if harbor_sample:
			cooldown = 1.6 if i == 3 else 0.
			charge = 71 if i == 4 else -1
			count = 2 if i == 6 else -1
			locked = i == 4
		spells[i].update_state(cooldown, game.SPELL_COOLDOWNS[i+1], locked, charge, count)
	boss = game.boss_actor()
	active_tell = {}
	if not boss.is_empty() and boss.cast > 0.:
		for hazard in game.hazards:
			if hazard.e.node == boss.node and hazard.left > 0.:
				active_tell = hazard
				break
	if layout_preview and boss.is_empty():
		boss = {"tag":game.routes[1].rooms.back().name,"hp":708.,"max_hp":935.,"phase":0,"velis":true}
		active_tell = {"kind":"pearl_gaze","open":true,"left":1.2}
	var open_eye: bool = active_tell.get("kind","")=="pearl_gaze" and active_tell.get("open",false)
	var can_break: bool = open_eye and (harbor_sample or (game.cooldowns[2]<=0. and game.mana>=game.SPELL_COSTS[2]))
	bell_card = bell_cue()
	spells[1].set_opportunity(can_break or bell_card.get("spell",0)==2)
	starfall_card = game.starfall_reading()
	spells[2].set_opportunity(bell_card.get("spell",0)==3 or starfall_card.get("state","")=="ready")
	spells[2].set_starfall(starfall_card.get("state",&""),starfall_card.get("eligible",0))
	rime_card = rime_cue()
	spells[3].set_opportunity(rime_card.get("actionable", false))
	watchfire_card = watchfire_cue()
	spells[0].set_opportunity(watchfire_card.get("actionable", false))
	refresh_encounter_panel()
	queue_redraw()

func refresh_encounter_panel() -> void:
	forecast_card = {}
	response_card = {}
	mourner_card = {}
	encounter_panel = &""
	if boss.is_empty():
		return
	if boss.has("node"):
		forecast_card = game.encounter_forecast(boss)
		response_card = game.encounter_response(boss)
		mourner_card = game.mourner_cue(boss)
	if not bell_card.is_empty():
		encounter_panel = &"bell"
	elif not watchfire_card.is_empty() and (watchfire_card.state == "warning" or active_tell.is_empty() and response_card.is_empty()):
		encounter_panel = &"watchfire"
	elif not rime_card.is_empty():
		encounter_panel = &"rime"
	elif boss.get("velis", false) and (boss.get("exposed_until", 0.) > game.clock or active_tell.get("kind", "") == "pearl_gaze"):
		encounter_panel = &"pearl"
	elif not mourner_card.is_empty():
		encounter_panel = &"mourner"
	elif not response_card.is_empty():
		encounter_panel = &"response"
	elif not forecast_card.is_empty():
		encounter_panel = &"forecast"

func watchfire_cue() -> Dictionary:
	if not boss.get("harrow", false):
		return {}
	var fire = game.watchfire
	if fire.mode == "warning":
		var side := "west" if fire.active_index == 0 else "east"
		var sheltered: bool = fire.is_sheltered(game.player.position)
		return {"state":"warning", "title":"Whiteout",
				"hint":"Sheltered · %s watchfire" % side.capitalize() if sheltered else "Reach the %s watchfire" % side,
				"seconds":fire.remaining, "progress":clampf(1. - fire.remaining/fire.CAST_TIME, 0., 1.), "actionable":false}
	if fire.charge_left > 0.:
		var blocker := cast_blocker(0, layout_preview)
		return {"state":"charged", "title":"Cinderbolt", "hint":"[1] Cast Starbolt" if blocker.is_empty() else blocker,
				"seconds":fire.charge_left, "progress":clampf(fire.charge_left/fire.CHARGE_TIME, 0., 1.), "actionable":blocker.is_empty()}
	return {}

func rime_cue() -> Dictionary:
	if not boss.get("vaelora", false):
		return {}
	var seconds: float = boss.get("rime_grounded_until", 0.) - game.clock
	if seconds > 0.:
		return {"state":"grounded", "title":"Rimeheart grounded", "hint":"+%d lightning damage" % game.RIME_DAMAGE,
				"seconds":seconds, "progress":1.0, "actionable":false}
	seconds = boss.get("rime_open_until", 0.) - game.clock
	if seconds > 0.:
		var blocker := cast_blocker(3, layout_preview)
		return {"state":"open", "title":"Rimeheart exposed", "hint":"[4] Chain Lightning" if blocker.is_empty() else blocker,
				"seconds":seconds, "progress":clampf(seconds/game.RIME_OPEN_TIME, 0., 1.), "actionable":blocker.is_empty()}
	if active_tell.get("kind", "") == "breath":
		var inside: bool = game.inside_breath(game.player.position, active_tell.pos, active_tell.aim, active_tell.r)
		return {"state":"breath", "title":"White Breath", "hint":"Leave the lane" if inside else "Stay clear of the lane",
				"seconds":active_tell.left, "progress":clampf(1. - active_tell.left/active_tell.max, 0., 1.), "actionable":false}
	return {}

func bell_cue() -> Dictionary:
	if not boss.get("bell_diver",false): return {}
	var exposure: float = boss.shell_open_until - game.clock
	if exposure > 0.:
		var hint := "Shell exposed"
		var spell := 0
		if exposure > game.FALLING_STAR_FLIGHT:
			if boss.mark > game.FALLING_STAR_FLIGHT and cast_blocker(2).is_empty():
				hint = "[3] Shatter the exposed shell"
				spell = 3
			elif boss.mark <= 0. and cast_blocker(1).is_empty():
				hint = "[2] Mark the exposed shell"
				spell = 2
		return {"state":"open", "title":"Toll reflected", "hint":hint, "seconds":exposure,
				"progress":exposure/game.EXPOSED_SHELL_TIME, "actionable":spell>0, "spell":spell}
	if active_tell.get("kind","") != "toll": return {}
	var distance_sq: float = game.player.position.distance_squared_to(active_tell.pos)
	var returning: bool = active_tell.inner > 0.
	var hint := "Leave the first circle" if distance_sq < active_tell.r*active_tell.r else "Stay outside until the strike"
	if returning:
		if active_tell.counter_ready:
			hint = "Hold inside the refuge" if distance_sq < active_tell.inner*active_tell.inner else "Step inside to reflect"
		else:
			hint = "Avoid the bronze ring"
	return {"state":"return" if returning else "first", "title":"Returning Toll" if returning else "First Toll",
			"hint":hint, "seconds":active_tell.left, "progress":1.-active_tell.left/active_tell.max, "actionable":false}

func lettering(font: Font, pos: Vector2, width: float, caption: String, height: int, color: Color, align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font, pos, caption, align, width, height, 3, Color("#080d11e8"))
	draw_string(font, pos, caption, align, width, height, color)

func rhomb(center: Vector2, half_width: float, half_height: float, tint: Color):
	draw_colored_polygon(PackedVector2Array([center+Vector2.UP*half_height, center+Vector2.RIGHT*half_width, center+Vector2.DOWN*half_height, center+Vector2.LEFT*half_width]), tint)

func _draw():
	if game == null or (game.town and not layout_preview):
		return
	draw_belt()
	draw_location()
	if not boss.is_empty():
		draw_boss()

func draw_belt():
	var center = belt.position + Vector2(BELT_SIZE.x*.5,BELT_SIZE.y)
	draw_set_transform(center)
	var outer = PackedVector2Array([Vector2(-259,-14),Vector2(-217,-57),Vector2(-156,-57),Vector2(-151,-78),Vector2(151,-78),Vector2(156,-57),Vector2(217,-57),Vector2(259,-14),Vector2(210,-9),Vector2(156,-11),Vector2(144,-5),Vector2(-144,-5),Vector2(-156,-11),Vector2(-210,-9)])
	draw_colored_polygon(outer, Color("#101519"))
	draw_polyline(outer + PackedVector2Array([outer[0]]), Color("#5c5b52"), 1.5, true)
	draw_line(Vector2(-152,-12), Vector2(152,-12), Color("#4b4d48"), 2.)
	draw_line(Vector2(-143,-8), Vector2(143,-8), Color("#797262"), 1.)
	for sign_x in [-1,1]:
		var offset = Vector2(sign_x*209.,0)
		draw_line(offset+Vector2(-5,-45),offset+Vector2(1,-19),Color("#81765e"),1.,true)
		rhomb(offset+Vector2(0,-16),2.,3.,BRASS)
	draw_set_transform(Vector2.ZERO)

func draw_location():
	var rect := region_rect("objective")
	draw_set_transform(rect.position - Vector2(0.,10.))
	var right := rect.size.x-2.
	var harbor_sample: bool = layout_preview and game.town
	var route: Dictionary = game.routes[1] if harbor_sample else game.route()
	lettering(title_font,Vector2(right-295.,34.),295.,route.name,19,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	var chamber="Chamber %d of %d" % [route.rooms.size() if harbor_sample else game.chamber+1,route.rooms.size()]
	lettering(body_font,Vector2(right-250.,55.),250.,("High Tide   ·   " if game.high_tide else "")+chamber,15,SILVER,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(right-97.,65.),Vector2(right,65.),Color("#9d907378"),1.)
	if game.high_tide and game.tide_wave.phase==&"warning":
		lettering(body_font,Vector2(right-250.,87.),250.,"Incoming surge   %.1f s" % game.tide_wave.remaining,17,Color("#c6e5e9"),HORIZONTAL_ALIGNMENT_RIGHT)
	draw_set_transform(Vector2.ZERO)

func draw_boss():
	var half = boss_half_width()
	var w = 2.*half
	var rect := region_rect("boss")
	draw_set_transform(rect.position+Vector2(rect.size.x*.5,-8.))
	lettering(title_font,Vector2(-half-35.,37.),w+70.,boss.tag,25,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	var outer = PackedVector2Array([Vector2(-half-9.,52.),Vector2(-half,46.),Vector2(half,46.),Vector2(half+9.,52.),Vector2(half,58.),Vector2(-half,58.)])
	draw_colored_polygon(outer,Color("#211f20"))
	draw_polyline(outer+PackedVector2Array([outer[0]]),Color("#847e6f"),1.4,true)
	var rail = Rect2(-half+2.,48.,w-4.,8.)
	draw_rect(rail,Color("#170f15"))
	var fraction = clampf(boss.hp/boss.max_hp,0.,1.)
	var fill = Rect2(rail.position,Vector2(rail.size.x*fraction,rail.size.y))
	draw_rect(fill,Color("#753b43"))
	draw_rect(Rect2(fill.position, Vector2(fill.size.x,2.)),Color("#b77571"))
	draw_rect(Rect2(fill.position+Vector2(0,5), Vector2(fill.size.x,3.)),Color("#512831"))
	for threshold in game.boss_phase_thresholds():
		var at = rail.position.x+rail.size.x*threshold
		draw_line(Vector2(at,48.),Vector2(at,56.),Color("#211b1b"),2.)
		rhomb(Vector2(at,47.),2.3,1.7,BRASS)
	rhomb(Vector2(-half-5.,52.),3.8,3.5,BRASS)
	rhomb(Vector2(half+5.,52.),3.8,3.5,BRASS)
	# Keep Phase III and the percentage outside the card at compact widths.
	var flank: float = maxf(half,190.) if encounter_panel != &"" else half
	lettering(body_font,Vector2(-flank+1.,76.),90.,"Phase "+["I","II","III"][boss.phase],15,SILVER)
	lettering(body_font,Vector2(flank-67.,76.),66.,"%d%%" % ceili(fraction*100.),15,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	match encounter_panel:
		&"bell": draw_bell_cast()
		&"watchfire": draw_watchfire_cast()
		&"rime": draw_rime_cast()
		&"pearl": draw_pearl_cast(boss.get("exposed_until", 0.) - game.clock)
		&"mourner": EncounterStrip.draw_mourner(self, mourner_card)
		&"forecast": EncounterStrip.draw_forecast(self, forecast_card)
		&"response": EncounterStrip.draw_response(self, response_card)
	draw_set_transform(Vector2.ZERO)

func pearl_followup(exposed_left: float) -> String:
	if boss.get("iris_shatter_until", 0.) > game.clock:
		return "Iris shattered"
	for star in game.meteors:
		if star.left < minf(exposed_left,boss.mark) and boss.node.position.distance_to(star.pos) < game.FALLING_STAR_RADIUS:
			return "Star in flight"
	if minf(exposed_left,boss.mark) > game.FALLING_STAR_FLIGHT and cast_blocker(2).is_empty():
		return "[3] Shatter the mark"
	return "Gaze interrupted"

func draw_cast_frame(edge: Color) -> void:
	var frame := PackedVector2Array([Vector2(-122,76),Vector2(-115,69),Vector2(112,69),Vector2(122,79),Vector2(122,117),Vector2(115,124),Vector2(-114,124),Vector2(-122,116)])
	draw_colored_polygon(frame,Color("#0c151bea"))
	draw_polyline(frame+PackedVector2Array([frame[0]]),edge,1.,true)

func draw_rime_cast() -> void:
	var casting: bool = rime_card.state == "breath"
	var grounded: bool = rime_card.state == "grounded"
	var frost := Color("#bed4e0")
	var tint := Color("#d8b8a0") if casting else frost
	draw_cast_frame(Color("#79858bbd"))
	# The two plates pull away from the core when the throat opens.
	var core := Vector2(-105,85)
	var gap := 2. if casting else 5.
	for side in [-1.,1.]:
		var shoulder := core + Vector2(side*gap,0.)
		var plate := PackedVector2Array([shoulder+Vector2(side*1.,-8.), shoulder+Vector2(side*5.,-5.),
				shoulder+Vector2(side*4.,1.), shoulder+Vector2(-side,6.)])
		draw_colored_polygon(plate, Color("#374651"))
		draw_polyline(plate, tint, 1.15, true)
	if grounded:
		draw_polyline(PackedVector2Array([core+Vector2(3,-9),core+Vector2(-2,0),core+Vector2(2,0),core+Vector2(-3,9)]), IVORY, 1.7, true)
	else:
		rhomb(core, 1.5 if casting else 3.2, 4.5 if casting else 6.0, tint)
	draw_timed_callout(rime_card, tint, grounded)

func draw_bell_cast() -> void:
	var reflected: bool = bell_card.state == "open"
	var tint := Color("#b5d7df") if reflected else Color("#d2b88e")
	draw_cast_frame(Color("#807866bd"))
	var bell := PackedVector2Array([Vector2(-113,90),Vector2(-111,87),Vector2(-110,81),
			Vector2(-108,78),Vector2(-105,77),Vector2(-102,79),Vector2(-101,82),Vector2(-100,87),Vector2(-98,90)])
	draw_colored_polygon(bell, Color("#455056"))
	draw_polyline(bell,tint,1.3,true)
	draw_line(bell[0],bell[-1],tint,1.2,true)
	draw_circle(Vector2(-105.5,91.5),1.6,tint,true,-1,true)
	if reflected:
		draw_arc(Vector2(-105.5,85),10.5,-.65,.65,9,tint,1.15,true)
		draw_arc(Vector2(-105.5,85),10.5,PI-.65,PI+.65,9,tint,1.15,true)
	draw_timed_callout(bell_card,tint,false)

func draw_watchfire_cast() -> void:
	var frost := Color("#b5cedc")
	var ember := Color("#e6bc89")
	draw_cast_frame(Color("#818584bd"))
	var rim := PackedVector2Array([Vector2(-114,85),Vector2(-110,90),Vector2(-102,90),Vector2(-98,85)])
	draw_colored_polygon(rim, Color("#4b4d50"))
	draw_polyline(rim, frost, 1.3, true)
	draw_line(Vector2(-106,90),Vector2(-106,93),BRASS,1.3,true)
	draw_line(Vector2(-110,93),Vector2(-102,93),BRASS,1.3,true)
	var flame := PackedVector2Array([Vector2(-110,84),Vector2(-109,80),Vector2(-107,81),Vector2(-104,73),Vector2(-103,80),Vector2(-101,79),Vector2(-102,84)])
	draw_colored_polygon(flame, ember)
	draw_timed_callout(watchfire_card, ember if watchfire_card.state == "charged" else frost)

func draw_timed_callout(card: Dictionary, tint: Color, hide_timer := false) -> void:
	var title_size := 15 if card.state == "open" else 16
	lettering(title_font,Vector2(-89,90),200. if hide_timer else 169.,card.title,title_size,IVORY)
	if not hide_timer:
		lettering(body_font,Vector2(80,90),31.,"%.1f s" % (ceilf(card.seconds*10.)/10.),15,tint,HORIZONTAL_ALIGNMENT_RIGHT)
	var rail := Rect2(-109,98,220,4)
	draw_rect(rail.grow(1.),Color("#526069"))
	draw_rect(rail,SHADE)
	var fill := Rect2(rail.position,Vector2(rail.size.x*card.progress,rail.size.y))
	draw_rect(fill,tint.darkened(.28))
	draw_line(fill.position, Vector2(fill.end.x,fill.position.y), tint, 1.)
	lettering(body_font,Vector2(-109,119),220.,card.hint,16,IVORY if card.actionable else tint,HORIZONTAL_ALIGNMENT_CENTER)

func draw_pearl_cast(exposed_left: float):
	var exposed := exposed_left > 0.
	var opened: bool = exposed or active_tell.get("open",false)
	var metal := Color("#b09a76")
	var sea := Color("#a3cbc8")
	var tint := sea if opened else metal
	draw_cast_frame(Color("#817b68bd"))
	# This lens shares its cast state with the 3D lids and bound spell.
	var lens_center := Vector2(-103,86)
	draw_arc(lens_center,9.,0.,TAU,32,tint.darkened(.24),1.2,true)
	var height := 4.7 if opened else 1.2
	var lens := PackedVector2Array([lens_center+Vector2(-7,0),lens_center+Vector2(-3,-height),lens_center+Vector2(3,-height),lens_center+Vector2(7,0),lens_center+Vector2(3,height),lens_center+Vector2(-3,height)])
	draw_polyline(lens+PackedVector2Array([lens[0]]),tint,1.3,true)
	if opened:
		draw_circle(lens_center,1.7,tint)
	var label := "Exposed Iris" if exposed else "Pearl Gaze"
	var seconds:float = exposed_left if exposed else active_tell.left
	lettering(title_font,Vector2(-84,90),144.,label,16,IVORY)
	lettering(body_font,Vector2(62,90),49.,"%.1f s" % (ceilf(seconds*10.)/10.),16,tint,HORIZONTAL_ALIGNMENT_RIGHT)
	var rail := Rect2(-109,98,220,4)
	draw_rect(rail.grow(1.),Color("#4b5051"))
	draw_rect(rail,SHADE)
	var progress:float = seconds/game.GAZE_EXPOSED_TIME if exposed else 1.-seconds/game.GAZE_TIME
	draw_rect(Rect2(rail.position,Vector2(rail.size.x*clampf(progress,0.,1.),4)),tint.darkened(.25))
	if not exposed:
		var latch:float = rail.position.x+rail.size.x*game.GAZE_OPEN_TIME_START/game.GAZE_TIME
		draw_line(Vector2(latch,95),Vector2(latch,104),IVORY,1.)
	var hint = "Iris sealed"
	if exposed:
		hint = pearl_followup(exposed_left)
	elif opened:
		hint = "[2] Frostbind to interrupt" if spells[1].opportunity else "Leave the circle"
	lettering(body_font,Vector2(-109,119),220.,hint,15,sea if opened else SILVER,HORIZONTAL_ALIGNMENT_CENTER)

class SpellKey extends BaseButton:
	var lettering: Font
	var figures: Font
	var art: Texture2D
	var region: Rect2
	var binding: String
	var primary = true
	var seconds = 0.
	var fraction = 0.
	var unavailable = false
	var charge = -1
	var count = -1
	var opportunity := false
	var starfall_state: StringName = &""
	var starfall_count := 0

	func _get_tooltip(_at_position: Vector2) -> String:
		# The combat overlay presents this button's live detail card.
		return ""

	func set_opportunity(on: bool):
		if opportunity != on:
			opportunity = on
			queue_redraw()

	func set_starfall(next_state: StringName, eligible: int) -> void:
		if starfall_state == next_state and starfall_count == eligible: return
		starfall_state = next_state
		starfall_count = eligible
		queue_redraw()

	func _ready():
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func update_state(left: float, duration: float, locked: bool, energy: int, charges: int):
		var next = clampf(left/duration,0.,1.)
		if seconds != left or unavailable != locked or charge != energy or count != charges:
			seconds = left
			fraction = next
			unavailable = locked
			charge = energy
			count = charges
			queue_redraw()

	func centered(font: Font, y: float, caption: String, font_size: int, tint: Color):
		draw_string_outline(font,Vector2(0,y),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,font_size,3,SHADE)
		draw_string(font,Vector2(0,y),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,font_size,tint)

	func shade_wedge(box: Rect2):
		var tint = Color("#08101acb")
		if fraction > .998:
			draw_rect(box,tint)
			return
		var angle = TAU*fraction
		var h = box.size.x*.5
		var points = PackedVector2Array([box.get_center(),box.get_center()+Vector2.UP*h])
		for corner in 4:
			var a = PI*.25+PI*.5*corner
			if a >= angle:break
			var v = Vector2(sin(a),-cos(a))
			points.append(box.get_center()+v*h/maxf(absf(v.x),absf(v.y)))
		var v = Vector2(sin(angle),-cos(angle))
		var edge = box.get_center()+v*h/maxf(absf(v.x),absf(v.y))
		points.append(edge)
		if fraction > .003:
			draw_colored_polygon(points,tint)
			draw_line(box.get_center(),edge,Color("#a3b6b88a"),1.,true)

	func starfall_badge_rect() -> Rect2:
		return Rect2(size.x-37.,size.x-17.,34.,14.)

	func draw_starfall() -> void:
		var box := starfall_badge_rect()
		var p := box.position
		var end := box.end
		var metal := Color("#b5d7dc")
		if starfall_state in [&"late",&"blocked"]: metal = Color("#99a6ae")
		elif starfall_state == &"spent": metal = Color("#c2bba4")
		var cut := PackedVector2Array([p+Vector2(5,0),Vector2(end.x,p.y),end,
			Vector2(p.x,end.y),p+Vector2(0,5)])
		draw_colored_polygon(cut,Color("#0c1a24f5"))
		draw_polyline(cut+PackedVector2Array([cut[0]]),metal.darkened(.37),1.,true)
		var s := p+Vector2(9,7)
		match starfall_state:
			&"flight":
				# The descending streak replaces the standing crystal while the star travels.
				draw_line(s+Vector2(-4,-5),s+Vector2(1,2),metal,1.5,true)
				draw_line(s+Vector2(0,-5),s+Vector2(4,1),metal,1.,true)
				draw_colored_polygon(PackedVector2Array([s+Vector2(1,-1),s+Vector2(5,2),
					s+Vector2(4,5),s+Vector2(0,3)]),metal)
			&"spent":
				draw_polyline(PackedVector2Array([s+Vector2(-2,-4),s+Vector2(-5,0),s+Vector2(-2,3)]),metal,1.5,true)
				draw_polyline(PackedVector2Array([s+Vector2(2,-3),s+Vector2(5,0),s+Vector2(2,4)]),metal,1.5,true)
			_:
				var stone := PackedVector2Array([s+Vector2(0,-5),s+Vector2(4,0),
					s+Vector2(0,5),s+Vector2(-4,0),s+Vector2(0,-5)])
				draw_polyline(stone,metal,1.45,true)
				if starfall_state == &"ready": draw_line(s+Vector2(0,-3),s+Vector2(0,3),metal,1.6,true)
				elif starfall_state == &"blocked": draw_line(s+Vector2(-5,0),s+Vector2(5,0),metal,1.5,true)
				else: draw_line(s+Vector2(-5,4),s+Vector2(5,-4),metal,1.35,true)
		draw_string(figures,p+Vector2(16,12.),str(starfall_count),HORIZONTAL_ALIGNMENT_CENTER,15.,15,IVORY)

	func _draw():
		if lettering == null or art == null:return
		var w = size.x
		var edge = Color("#b9e8e4") if opportunity else Color("#bfa071") if is_hovered() or button_pressed else Color("#817e70") if primary else Color("#656664")
		var outer = PackedVector2Array([Vector2(3,0),Vector2(w-3,0),Vector2(w,3),Vector2(w,w-3),Vector2(w-3,w),Vector2(3,w),Vector2(0,w-3),Vector2(0,3)])
		draw_colored_polygon(outer,Color("#111519"))
		if opportunity:
			draw_polyline(outer+PackedVector2Array([outer[0]]),Color("#8fcac4"),4.,true)
		draw_polyline(outer+PackedVector2Array([outer[0]]),edge,1.35,true)
		var image_rect = Rect2(3,3,w-6,w-6)
		draw_texture_rect_region(art,image_rect,region,Color("#8a9297") if unavailable else Color.WHITE)
		draw_rect(image_rect,Color("#121a20"),false,1.)
		draw_line(Vector2(4,2),Vector2(w-4,2),Color("#b1a58b96"),1.)
		if seconds > .01:
			shade_wedge(image_rect)
			centered(figures,w*.5+7., "%.1f" % (ceilf(seconds*10.)/10.),19 if primary else 16,IVORY)
		elif charge >= 0 and charge < 100:
			draw_rect(Rect2(3,w*.5-10,w-6,20),Color("#0b1119bb"))
			centered(figures,w*.5+5.,str(charge)+"%",15,IVORY)
		if charge >= 0 and charge < 100:
			draw_rect(Rect2(3,w-5,w-6,2.),SHADE)
			draw_rect(Rect2(3,w-5,(w-6)*charge/100.,2.),Color("#afc3cf"))
		if count >= 0:
			draw_rect(Rect2(w-17,w-18,14,15),Color("#0c1016d9"))
			draw_string(figures,Vector2(w-17,w-5),str(count),HORIZONTAL_ALIGNMENT_CENTER,14.,14,IVORY)
		if not starfall_state.is_empty(): draw_starfall()
		var plaque_w = 24. if primary else 37.
		var left = (w-plaque_w)*.5
		var y = w+1.
		var tab = PackedVector2Array([Vector2(left,y),Vector2(w-left,y),Vector2(w-left,y+11),Vector2(w*.5,y+16),Vector2(left,y+11)])
		draw_colored_polygon(tab,Color("#171a1d"))
		draw_polyline(tab+PackedVector2Array([tab[0]]),Color("#696553"),1.,true)
		centered(lettering if primary else figures,y+12.5,binding,17 if primary else 13,IVORY)
