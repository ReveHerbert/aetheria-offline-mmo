extends RefCounted

const EncounterScore = preload("res://code/encounter_score.gd")
const INK := Color("#0c171ff2")
const STEEL := Color("#536877")
const SILVER := Color("#b5cdd7")
const IVORY := Color("#eee8d8")
const BRONZE := Color("#dbad86")
const GLACIER := Color("#aed7db")
const TIMELINE_SECONDS := 6.0

# Each die is drawn as a single silhouette with separate interior cuts. The
# forecast and the live warning carry the same mark when the cast begins.
const DIES := {
	"B":[[Vector2(-10,-5),Vector2(-4,-5),Vector2(-7,-10),Vector2(1,-6),Vector2(7,-3),Vector2(10,0),Vector2(3,0),Vector2(-1,4),Vector2(-6,4)],
		 [Vector2(2,3),Vector2(8,5)], [Vector2(0,6),Vector2(7,9)]],
	"T":[[Vector2(-9,6),Vector2(-6,1),Vector2(-5,-5),Vector2(-2,-8),Vector2(2,-8),Vector2(5,-5),Vector2(6,1),Vector2(9,6),Vector2(-9,6)],
		 [Vector2(-2,8),Vector2(0,10),Vector2(2,8)]],
	"W":[[Vector2(-10,6),Vector2(-5,5),Vector2(0,-2),Vector2(3,-7),Vector2(7,-8),Vector2(10,-6),Vector2(7,-5),Vector2(6,-2),Vector2(8,1)],
		 [Vector2(-6,9),Vector2(-2,8),Vector2(2,4),Vector2(6,3),Vector2(10,4)]],
	"K":[[Vector2(-8,-9),Vector2(-3,-6),Vector2(-5,0),Vector2(-9,5),Vector2(-9,-2),Vector2(-8,-9)],
		 [Vector2(9,-9),Vector2(9,-2),Vector2(5,5),Vector2(-2,9),Vector2(3,2),Vector2(4,-4),Vector2(9,-9)]],
	"U":[[Vector2(-10,1),Vector2(-7,-5),Vector2(-1,-8),Vector2(5,-7),Vector2(9,-3),Vector2(9,2),Vector2(6,6),Vector2(1,7),Vector2(-3,4),Vector2(-3,1),Vector2(0,-2),Vector2(3,-1),Vector2(4,1)],
		 [Vector2(-9,5),Vector2(-7,8),Vector2(-2,10)]],
	"O":[[Vector2(0,-10),Vector2(2,-2),Vector2(10,0),Vector2(2,2),Vector2(0,10),Vector2(-2,2),Vector2(-10,0),Vector2(-2,-2),Vector2(0,-10)],
		 [Vector2(-7,-7),Vector2(-4,-4)], [Vector2(7,7),Vector2(4,4)],
		 [Vector2(7,-7),Vector2(4,-4)], [Vector2(-7,7),Vector2(-4,4)]],
	"F":[[Vector2(-1,-10),Vector2(2,-4),Vector2(-1,7),Vector2(-3,-3),Vector2(-1,-10)],
		 [Vector2(4,8),Vector2(9,-7),Vector2(4,-2)], [Vector2(-5,5),Vector2(-10,-6),Vector2(-9,1)]],
	"X":[[Vector2(-9,6),Vector2(-9,-3),Vector2(-6,-6),Vector2(-4,-3),Vector2(-4,6)],
		 [Vector2(-2,1),Vector2(-2,-7),Vector2(1,-10),Vector2(4,-7),Vector2(4,1)],
		 [Vector2(6,6),Vector2(6,-3),Vector2(8,-5),Vector2(10,-3),Vector2(10,6)],
		 [Vector2(-5,9),Vector2(0,6),Vector2(5,9)]],
	"I":[[Vector2(-9,8),Vector2(9,8)], [Vector2(-5,5),Vector2(-7,1),Vector2(-4,-5),Vector2(-3,-1),Vector2(2,-10),Vector2(3,-4),Vector2(7,0),Vector2(6,4),Vector2(4,5)],
		 [Vector2(-2,5),Vector2(1,0),Vector2(3,4)]],
	"G":[[Vector2(-10,0),Vector2(-5,-4),Vector2(0,-6),Vector2(5,-4),Vector2(10,0),Vector2(5,4),Vector2(0,6),Vector2(-5,4),Vector2(-10,0)],
		 [Vector2(0,-4),Vector2(2,0),Vector2(0,4),Vector2(-2,0),Vector2(0,-4)]],
}

static func die(hud, center: Vector2, code: String, tint: Color) -> void:
	var place := Transform2D(0., center)
	var bevel := Transform2D(0., center + Vector2(0,1))
	for line in DIES[code]:
		var cut := PackedVector2Array(line)
		hud.draw_polyline(bevel * cut, Color("#030a0f"), 2.5, true)
		hud.draw_polyline(place * cut, tint, 1.45, true)

static func plate(hud, top: float, bottom: float, edge: Color) -> void:
	var corners := PackedVector2Array([Vector2(-140,top+7),Vector2(-133,top),
			Vector2(131,top),Vector2(140,top+9),Vector2(140,bottom-5),Vector2(135,bottom),
			Vector2(-134,bottom),Vector2(-140,bottom-6)])
	hud.draw_colored_polygon(corners, INK)
	hud.draw_polyline(corners + PackedVector2Array([corners[0]]), edge, 1.15, true)
	hud.draw_line(Vector2(-129,top+2),Vector2(128,top+2),Color("#8da7af40"),1.)

static func time_text(value: float) -> String:
	return "%.1f s" % (ceilf(maxf(0.,value)*10.)/10.)

static func draw_forecast(hud, card: Dictionary) -> void:
	plate(hud, 72., 108., STEEL)
	die(hud,Vector2(-123,89),card.code,SILVER)
	hud.draw_line(Vector2(-106,78),Vector2(-106,97),STEEL.darkened(.25),1.)
	hud.lettering(hud.body_font, Vector2(-97,92), 31., "Next", 15, SILVER)
	hud.lettering(hud.title_font, Vector2(-60,92), 138., card.name, 16, IVORY)
	hud.lettering(hud.body_font, Vector2(78,92), 50., time_text(card.seconds), 17, SILVER, HORIZONTAL_ALIGNMENT_RIGHT)
	# The needle approaches the right-hand strike on a fixed six-second scale.
	var zero := 127.
	var start := -97.
	var y := 100.
	hud.draw_line(Vector2(start,y),Vector2(zero,y),STEEL,1.)
	for second in 7:
		var tick := lerpf(zero,start,second/TIMELINE_SECONDS)
		hud.draw_line(Vector2(tick,y-2.),Vector2(tick,y+2.),STEEL,1.)
	var needle := lerpf(zero, start, clampf(card.seconds/TIMELINE_SECONDS,0.,1.))
	hud.rhomb(Vector2(needle,y),3.7,2.7,SILVER)

static func draw_response(hud, card: Dictionary) -> void:
	var tint := BRONZE if card.threat else GLACIER
	plate(hud, 69., 124., tint.darkened(.43))
	die(hud,Vector2(-122,85),EncounterScore.KINDS.find_key(card.kind),tint)
	draw_cast_details(hud, card, tint)

static func draw_mourner(hud, card: Dictionary) -> void:
	var tint := SILVER
	if card.state == "strike":
		tint = BRONZE if card.threat else GLACIER
	elif card.state == "stagger" or card.primed:
		tint = GLACIER
	plate(hud,69.,124.,tint.darkened(.43))
	var center := Vector2(-122,85)
	var split: bool = card.state == "stagger"
	# The black pearl rests in a silver setting. Its two halves separate on impact.
	for side: float in [-1.,1.]:
		var origin := center + Vector2(3.1*side if split else 0.,1.3 if split and side>0. else 0.)
		var rim := PackedVector2Array([origin+Vector2(0,-7),origin+Vector2(4.5*side,-6),
			origin+Vector2(7*side,-2),origin+Vector2(7*side,2),origin+Vector2(4*side,5.5),origin+Vector2(0,6.6)])
		var silhouette := rim.duplicate()
		if split: silhouette.append_array(PackedVector2Array([origin+Vector2(1.9,-1),origin+Vector2(-.9,-2)]))
		hud.draw_colored_polygon(silhouette,Color("#41545d") if side<0. else Color("#263840"))
		hud.draw_polyline(rim,tint,1.3,true)
		if split:
			hud.draw_polyline(PackedVector2Array([rim[-1],origin+Vector2(1.9,-1),origin+Vector2(-.9,-2),rim[0]]), IVORY,1.,true)
		hud.draw_polyline(PackedVector2Array([center+Vector2(10*side,2),center+Vector2(7*side,8),center+Vector2(2*side,10)]),STEEL,1.5,true)
	if not split:
		hud.draw_line(center+Vector2(-4,-2),center+Vector2(-1,-5),IVORY,1.4,true)
	draw_cast_details(hud,card,tint)
	if card.has("launch_at"):
		# The fixed tooth marks release; the moving reflection crosses it when the wave leaves the claw.
		var release_x := -128. + 256.*float(card.launch_at)
		var tooth := PackedVector2Array([Vector2(release_x-3.,95.),Vector2(release_x+3.,95.),Vector2(release_x,99.)])
		hud.draw_colored_polygon(tooth,GLACIER if card.travelling else SILVER)
		var cursor_x := -128. + 256.*float(card.progress)
		if card.travelling:
			hud.draw_line(Vector2(release_x,99.),Vector2(cursor_x,99.),GLACIER,2.,true)
			hud.draw_line(Vector2(cursor_x,96.),Vector2(cursor_x,102.),IVORY,1.6,true)

static func draw_cast_details(hud, card: Dictionary, tint: Color) -> void:
	hud.lettering(hud.title_font, Vector2(-101,91), 170., card.name, 17, IVORY)
	hud.lettering(hud.body_font, Vector2(76,91), 52., time_text(card.seconds), 17, tint, HORIZONTAL_ALIGNMENT_RIGHT)
	var rail := Rect2(-128.,98.,256.,3.)
	hud.draw_rect(rail,STEEL.darkened(.38))
	var width := rail.size.x * clampf(card.progress,0.,1.)
	if width > 0.:
		hud.draw_rect(Rect2(rail.position,Vector2(width,rail.size.y)),tint.darkened(.18))
		hud.draw_line(rail.position,rail.position+Vector2(width,0),tint,1.)
	hud.lettering(hud.body_font,Vector2(-132,119),264.,card.hint,16,IVORY if card.threat else tint,HORIZONTAL_ALIGNMENT_CENTER)
