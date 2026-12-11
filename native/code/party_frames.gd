extends Control

const PORTRAITS = preload("res://art/wizards.webp")
# Painted face crops follow the six Wizard appearances in the atelier.
const FACES = [
	Rect2(246,0,133,148), Rect2(722,0,133,148), Rect2(1253,0,133,148),
	Rect2(245,512,133,148), Rect2(737,512,133,148), Rect2(1263,512,133,148),
]
const ARCH = [
	Vector2(0,1), Vector2(0,.39), Vector2(.05,.25), Vector2(.2,.11),
	Vector2(.5,0), Vector2(.8,.11), Vector2(.95,.25), Vector2(1,.39), Vector2(1,1),
]
const INK = Color("#0b1014")
const IVORY = Color("#ebe3d2")
const SILVER = Color("#acb9bf")
const METAL = Color("#706e61")
const BRASS = Color("#b6a784")
const FALLEN = Color("#dfba9a")
const AID = Color("#addbd3")
const HEALTH = Color("#738f89")
const FIRST_ROW = 61.
const ROW_STEP = 48.
const GAZE_BADGE_CENTER := Vector2(148,30)
const GAZE_RIM := Color("#e8cca0")
const GAZE_IRIS := Color("#c1ede3")

var game
var heading: Font
var body: Font
var _portrait_uvs: Array[PackedVector2Array] = []
var _last_state: Array = []
var _candidate: Dictionary = {}
var _sample_party: Array = []
var _gaze_slots := 0
var _gaze_lid := PackedVector2Array()

func setup(realm, heading_font: Font, body_font: Font):
	game = realm
	heading = heading_font
	body = body_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for face in FACES:
		var coords := PackedVector2Array()
		for p in ARCH:
			coords.append((face.position+p*face.size)/PORTRAITS.get_size())
		_portrait_uvs.append(coords)
	for tip in [Vector2(-10,0),Vector2(-6,-4),Vector2(-2,-6),Vector2(2,-6),
			Vector2(6,-4),Vector2(10,0),Vector2(6,3),Vector2(2,5),Vector2(-2,5),Vector2(-6,3)]:
		_gaze_lid.append(GAZE_BADGE_CENTER + tip)

func set_layout_preview(on: bool) -> void:
	_sample_party.clear()
	if on and game.town:
		for i in game.ROLES.size():
			_sample_party.append({
				"tag":game.NAMES[4+i], "role":game.ROLES[i], "slot":i,
				"look":(game.profile.look+i+1) % FACES.size(),
				"hp":[82.,96.,63.,100.][i], "max_hp":100.
			})
	queue_redraw()

func ground_offset(ally: Dictionary) -> Vector3:
	var offset: Vector3 = ally.node.global_position-game.player.global_position
	return Vector3(offset.x,0.,offset.z)

func distance_in_tenths(offset: Vector3) -> int:
	# A companion just beyond 3.2 m should still read as out of reach.
	return ceili(offset.length() * 10.)

func screen_bearing(offset: Vector3) -> Vector2:
	if offset.length_squared()<.0025:
		return Vector2.ZERO
	var camera_axes: Basis = game.world.camera.global_transform.basis
	return Vector2(offset.dot(camera_axes.x),-offset.dot(camera_axes.y)).normalized()

func is_gaze_exposed(slot: int) -> bool:
	return (_gaze_slots & (1 << slot)) != 0

func refresh():
	_candidate = game.revive_target() if game.revive_ally.is_empty() else game.revive_ally
	_gaze_slots = 0
	for hazard in game.hazards:
		if hazard.kind != "pearl_gaze" or hazard.left <= 0. or hazard.e.hp <= 0.:
			continue
		for ally in game.companions:
			if ally.hp > 0. and game.inside_pearl_gaze(ally.node.position,hazard.pos):
				_gaze_slots |= 1 << int(ally.slot)
	var current := [game.profile.hero_name, game.profile.look, _candidate.get("slot",-1),
		game.revive_ally.get("slot",-1), roundi(game.revive_elapsed*100.), _gaze_slots]
	for ally in game.companions:
		current.append_array([ally.tag,ally.look,ceili(100.*ally.hp/ally.max_hp)])
		if ally.hp<=0.:
			var offset := ground_offset(ally)
			var bearing := screen_bearing(offset)
			current.append(distance_in_tenths(offset))
			current.append(roundi(rad_to_deg(bearing.angle())) if bearing!=Vector2.ZERO else 360)
	if current != _last_state:
		_last_state = current
		queue_redraw()

func inscription(font: Font, at: Vector2, width: float, words: String, height: int, tint: Color, align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font,at,words,align,width,height,3,Color("#090e13eb"))
	draw_string(font,at,words,align,width,height,tint)

func draw_portrait(box: Rect2, look: int, tint: Color, rim: Color):
	var border := PackedVector2Array()
	var inset := PackedVector2Array()
	var inside := box.grow(-2.2)
	for point in ARCH:
		border.append(box.position+box.size*point)
		inset.append(inside.position+inside.size*point)
	draw_colored_polygon(border,INK)
	draw_polygon(inset,PackedColorArray([tint]),_portrait_uvs[look],PORTRAITS)
	draw_polyline(border+PackedVector2Array([border[0]]),rim,1.3,true)
	draw_line(box.position+Vector2(1.,box.size.y+2.),box.end+Vector2(-1.,2.),rim.darkened(.3),1.)

func _draw():
	if game == null or (game.town and _sample_party.is_empty()) or _last_state.is_empty():
		return
	draw_portrait(Rect2(1,0,45,51),game.profile.look,Color.WHITE,BRASS)
	inscription(heading,Vector2(56,24),195.,game.profile.hero_name,22,IVORY)
	inscription(body,Vector2(57,44),166.,"Level 80 Wizard",15,SILVER)
	draw_line(Vector2(57,51),Vector2(173,51),Color("#8b8473ad"),1.)
	var any_fallen := false
	var party = _sample_party if not _sample_party.is_empty() else game.companions
	for ally in party:
		draw_set_transform(Vector2(0,FIRST_ROW+ROW_STEP*ally.slot))
		draw_companion(ally)
		any_fallen = any_fallen or ally.hp<=0.
	draw_set_transform(Vector2.ZERO)
	if any_fallen:
		draw_set_transform(Vector2(0,FIRST_ROW+ROW_STEP*party.size()+1.))
		draw_rescue()
		draw_set_transform(Vector2.ZERO)

func draw_companion(ally: Dictionary):
	var fallen: bool = ally.hp <= 0.
	var selected: bool = _candidate.get("slot",-1) == ally.slot
	var rim := AID if selected else FALLEN if fallen else METAL
	var plate := PackedVector2Array([Vector2(23,3),Vector2(200,3),Vector2(210,12),Vector2(210,39),Vector2(23,39)])
	draw_colored_polygon(plate,Color("#192528ed") if selected else Color("#10171be0"))
	draw_polyline(PackedVector2Array([plate[0],plate[1],plate[2],plate[3]]),rim.darkened(.33),1.,true)
	draw_line(plate[3],plate[4],Color("#0a0e12"),2.)
	draw_line(Vector2(41,5),Vector2(197,5),Color("#d1c8b32e"),1.)
	draw_portrait(Rect2(2,0,36,41),ally.look,Color("#91918e") if fallen else Color.WHITE,rim)
	inscription(body,Vector2(46,20),91.,ally.tag,17,IVORY)
	inscription(body,Vector2(132,20),69.,ally.role,14,SILVER,HORIZONTAL_ALIGNMENT_RIGHT)
	if fallen:
		var offset := ground_offset(ally)
		inscription(body,Vector2(46,36),93.,"Fallen",14,FALLEN)
		draw_needle(Vector2(143,30),screen_bearing(offset),rim)
		inscription(body,Vector2(154,36),47.,"%.1f m" % (distance_in_tenths(offset)*.1),14,rim,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	var fraction := clampf(ally.hp/ally.max_hp,0.,1.)
	var rail := Rect2(46,27,88,6)
	var fill := Rect2(rail.position,Vector2(rail.size.x*fraction,rail.size.y))
	var color := HEALTH if fraction>.3 else Color("#ac776f")
	draw_rect(rail.grow(1.),Color("#555b57"))
	draw_rect(rail,INK)
	draw_rect(fill,color.darkened(.23))
	draw_rect(Rect2(fill.position,Vector2(fill.size.x,2)),color)
	inscription(body,Vector2(155,35),46.,"%d%%" % ceili(fraction*100.),14,SILVER,HORIZONTAL_ALIGNMENT_RIGHT)
	if is_gaze_exposed(ally.slot):
		draw_gaze_badge()

func draw_gaze_badge() -> void:
	draw_colored_polygon(_gaze_lid,INK)
	draw_polyline(_gaze_lid + PackedVector2Array([_gaze_lid[0]]),GAZE_RIM,1.5,true)
	draw_circle(GAZE_BADGE_CENTER,3.8,GAZE_IRIS,true,-1.,true)
	draw_circle(GAZE_BADGE_CENTER,1.8,INK,true,-1.,true)
	draw_circle(GAZE_BADGE_CENTER+Vector2(-1.3,-1.7),.9,Color.WHITE,true,-1.,true)

func draw_needle(center: Vector2, bearing: Vector2, rim: Color):
	if bearing==Vector2.ZERO:
		return
	var crossbar := bearing.orthogonal()*2.9
	var tip := center+bearing*7.
	var tail := center-bearing*5.
	draw_arc(center,6.,0.,TAU,20,rim.darkened(.65),1.,true)
	draw_colored_polygon(PackedVector2Array([tip,center+crossbar,tail,center-crossbar]),rim.darkened(.48))
	draw_colored_polygon(PackedVector2Array([tip,center-crossbar,center+crossbar]),rim)

func draw_rescue():
	var rescuing: bool = not game.revive_ally.is_empty()
	var panel := Rect2(2,1,208,37 if rescuing else 29)
	draw_rect(panel,Color("#111b20eb"))
	draw_line(panel.position,Vector2(panel.position.x,panel.end.y),AID if rescuing else BRASS,2.)
	if _candidate.is_empty():
		inscription(body,Vector2(10,21),197.,"Approach a fallen companion",15,IVORY)
	elif not rescuing:
		draw_rect(Rect2(10,6,20,19),Color("#2b3333"))
		draw_rect(Rect2(10,6,20,19),BRASS,false,1.)
		inscription(heading,Vector2(10,21),20.,"F",15,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
		inscription(body,Vector2(38,21),169.,"Hold to revive "+str(_candidate.tag),15,IVORY)
	else:
		var left := maxf(0.,game.REVIVE_TIME-game.revive_elapsed)
		var progress := clampf(game.revive_elapsed/game.REVIVE_TIME,0.,1.)
		inscription(body,Vector2(10,20),148.,"Reviving "+str(_candidate.tag),16,IVORY)
		inscription(body,Vector2(158,20),43.,"%.1f s" % (ceilf(left*10.)/10.),15,AID,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(Rect2(10,27,191,4),INK)
		draw_rect(Rect2(10,27,191.*progress,4),AID.darkened(.22))
		if progress>0.:
			draw_line(Vector2(10,27),Vector2(10+191.*progress,27),AID,1.)
