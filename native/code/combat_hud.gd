extends Control

const VitalGlobe = preload("res://code/vital_globe.gd")
const WIZARD_ICONS = preload("res://art/wizard_spells.png")
const UTILITY_ICONS = preload("res://art/grimoire.webp")
const IVORY = Color("#e5decf")
const SILVER = Color("#a5b4b8")
const PEWTER = Color("#626d6e")
const BRASS = Color("#a18a62")
const SHADE = Color("#070c11")
const BINDINGS = ["1", "2", "3", "4", "5", "Space", "H"]
const DESCRIPTIONS = [
	"Launch a starbolt. Hold the key to keep casting.",
	"Freeze and mark enemies around the target.",
	"Call down a star at the target's position. Shatter a Frostbind mark for extra damage.",
	"Send lightning through nearby enemies.",
	"Summon Aurel for a flyby. Damage builds Dragonsong charge.",
	"Evade in your direction of travel.",
	"Drink a tonic to restore 160 health.",
]

var game
var title_font: Font
var body_font: Font
var globes = []
var spells = []
var boss = {}
var active_tell = {}
var tooltip_focus = -1

func place(control: Control, anchor_x: float, anchor_y: float, rect: Rect2):
	add_child(control)
	control.anchor_left = anchor_x
	control.anchor_right = anchor_x
	control.anchor_top = anchor_y
	control.anchor_bottom = anchor_y
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y

func setup(realm, heading: Font, body: Font):
	game = realm
	title_font = heading
	body_font = body
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# hud.gd sizes this root in logical pixels for the selected combat scale.
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	for i in 2:
		var globe = VitalGlobe.new()
		place(globe, .5, 1., Rect2(-333 if i == 0 else 207, -131, 126, 126))
		globe.configure(i == 1)
		globes.append(globe)
	for i in 7:
		var cell = SpellKey.new()
		var primary = i < 5
		var rect = Rect2(-149 + 61*i, -86, 54, 75) if primary else Rect2(-200 if i == 5 else 160, -67, 40, 56)
		place(cell, .5, 1., rect)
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
		cell.pressed.connect(game.cast.bind(i+1))
		spells.append(cell)
	refresh_tooltips()

func refresh_tooltips():
	tooltip_focus=game.profile.focus
	var attuned_spell:int=[0,3,2,1][tooltip_focus]
	for i in spells.size():
		var details=PackedStringArray([game.SPELLS[i]+"  ["+BINDINGS[i]+"]",DESCRIPTIONS[i]])
		if game.SPELL_COSTS[i+1]>0:details.append("%d mana"%game.SPELL_COSTS[i+1])
		if i==attuned_spell:
			details.append(game.FOCI[tooltip_focus]+"   ·   "+game.FOCUS_EFFECT[tooltip_focus])
		spells[i].tooltip_text="\n".join(details)

func refresh():
	if tooltip_focus!=game.profile.focus:refresh_tooltips()
	globes[0].set_value(game.hp, 320.)
	globes[1].set_value(game.mana, 100.)
	for i in spells.size():
		var locked = game.mana < game.SPELL_COSTS[i+1]
		var charge = -1
		var count = -1
		if i == 4:
			charge = floori(game.charge)
			locked = charge < 100
		if i == 6:
			count = game.potions
			locked = count <= 0 or game.hp >= 320.
		spells[i].update_state(game.cooldowns[i+1], game.SPELL_COOLDOWNS[i+1], locked, charge, count)
	boss = game.boss_actor()
	active_tell = {}
	if not boss.is_empty() and boss.cast > 0.:
		for hazard in game.hazards:
			if hazard.e.node == boss.node and hazard.left > 0.:
				active_tell = hazard
				break
	queue_redraw()

func lettering(font: Font, pos: Vector2, width: float, caption: String, height: int, color: Color, align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font, pos, caption, align, width, height, 3, Color("#080d11e8"))
	draw_string(font, pos, caption, align, width, height, color)

func rhomb(center: Vector2, half_width: float, half_height: float, tint: Color):
	draw_colored_polygon(PackedVector2Array([center+Vector2.UP*half_height, center+Vector2.RIGHT*half_width, center+Vector2.DOWN*half_height, center+Vector2.LEFT*half_width]), tint)

func _draw():
	if game == null or game.town:
		return
	draw_belt()
	draw_party()
	draw_location()
	if not boss.is_empty():
		draw_boss()

func draw_belt():
	var center = Vector2(roundf(size.x*.5), size.y)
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

func draw_party():
	var x = 25.
	var y = 33.
	lettering(title_font, Vector2(x,y), 236., game.profile.hero_name, 23, IVORY)
	lettering(body_font, Vector2(x,y+21.), 236., "Level 80 Wizard", 15, SILVER)
	draw_line(Vector2(x,y+31), Vector2(x+141,y+31), Color("#a396747e"),1.)
	rhomb(Vector2(x+144,y+31),2.6,2.,BRASS)
	for i in game.companions.size():
		var ally = game.companions[i]
		var top = y+42.+i*41.
		var hp = clampf(ally.hp/ally.max_hp,0.,1.)
		var accent = [Color("#8d9da1"),Color("#98aea1"),Color("#a8a2ba"),Color("#9aacc2")][i]
		var panel = PackedVector2Array([Vector2(x-5,top), Vector2(x+159,top), Vector2(x+169,top+9), Vector2(x+169,top+31), Vector2(x-5,top+31)])
		draw_colored_polygon(panel,Color("#0c1117bf"))
		draw_line(Vector2(x-5,top+1),Vector2(x-5,top+30),accent.darkened(.24),2.)
		var cap = Vector2(x+9,top+11)
		rhomb(cap,7.,8.,accent.darkened(.38))
		rhomb(cap,5.6,6.6,SHADE)
		# Four different incisions distinguish allied roles without relying on color.
		if i == 0:
			draw_polyline(PackedVector2Array([cap+Vector2(-3,-2),cap+Vector2(0,3),cap+Vector2(3,-2)]),accent,1.3,true)
		elif i == 1:
			draw_line(cap+Vector2.UP*3.5,cap+Vector2.DOWN*3.5,accent,1.4)
			draw_line(cap+Vector2.LEFT*2.7,cap+Vector2.RIGHT*2.7,accent,1.4)
		elif i == 2:
			draw_polyline(PackedVector2Array([cap+Vector2(-3,2),cap+Vector2(0,-3),cap+Vector2(3,2)]),accent,1.3,true)
		else:
			rhomb(cap,2.4,3.8,accent)
		lettering(body_font,Vector2(x+23,top+15),80.,ally.tag,17,IVORY if hp>0. else PEWTER)
		lettering(body_font,Vector2(x+94,top+15),66.,ally.role if hp>0. else "Fallen",14,SILVER,HORIZONTAL_ALIGNMENT_RIGHT)
		var rail = Rect2(x+23,top+21,137.,4.)
		draw_rect(rail.grow(1.),Color("#44494a"))
		draw_rect(rail,SHADE)
		if hp > 0.:
			draw_rect(Rect2(rail.position,Vector2(rail.size.x*hp,4.)),accent.darkened(.21))
			draw_line(rail.position,rail.position+Vector2(rail.size.x*hp,0),accent,1.)

func draw_location():
	var right = size.x-27.
	lettering(title_font,Vector2(right-295.,34.),295.,game.route().name,19,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	var chamber="Chamber %d of %d" % [game.chamber+1,game.route().rooms.size()]
	lettering(body_font,Vector2(right-250.,55.),250.,("High Tide   ·   " if game.high_tide else "")+chamber,15,SILVER,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(right-97.,65.),Vector2(right,65.),Color("#9d907378"),1.)
	if game.high_tide and game.tide_wave.phase==&"warning":
		lettering(body_font,Vector2(right-250.,87.),250.,"Incoming surge   %.1f s" % game.tide_wave.remaining,17,Color("#c6e5e9"),HORIZONTAL_ALIGNMENT_RIGHT)

func draw_boss():
	var half = clampf((size.x-740.)*.5,163.,257.)
	var w = 2.*half
	draw_set_transform(Vector2(roundf(size.x*.5),0))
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
	lettering(body_font,Vector2(-half+1.,76.),90.,"Phase "+["I","II","III"][boss.phase],15,SILVER)
	lettering(body_font,Vector2(half-67.,76.),66.,"%d%%" % ceili(fraction*100.),15,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	var exposed_left = boss.get("shell_open_until",0.) - game.clock
	if exposed_left > 0. or not active_tell.is_empty():
		var exposed = exposed_left > 0.
		var left = exposed_left if exposed else active_tell.left
		var fraction_left = left / (game.EXPOSED_SHELL_TIME if exposed else active_tell.max)
		var progress = clampf(fraction_left if exposed else 1.-fraction_left,0.,1.)
		var tint = Color("#a7d7d0") if exposed else Color("#e6bc9d")
		var caption = "%s   %.1f s" % [boss.attack,ceilf(left*10.)/10.]
		lettering(body_font,Vector2(-122.,77.),244.,caption,17,tint,HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(Rect2(-78.,82.,156.,2.),Color("#272a2c"))
		draw_rect(Rect2(-78.,82.,156.*progress,2.),tint)
		if exposed:
			rhomb(Vector2(-82.,83.),2.5,2.5,tint)
			rhomb(Vector2(82.,83.),2.5,2.5,tint)
	draw_set_transform(Vector2.ZERO)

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

	func _draw():
		if lettering == null or art == null:return
		var w = size.x
		var edge = Color("#bfa071") if is_hovered() or button_pressed else Color("#817e70") if primary else Color("#656664")
		var outer = PackedVector2Array([Vector2(3,0),Vector2(w-3,0),Vector2(w,3),Vector2(w,w-3),Vector2(w-3,w),Vector2(3,w),Vector2(0,w-3),Vector2(0,3)])
		draw_colored_polygon(outer,Color("#111519"))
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
		var plaque_w = 24. if primary else 37.
		var left = (w-plaque_w)*.5
		var y = w+1.
		var tab = PackedVector2Array([Vector2(left,y),Vector2(w-left,y),Vector2(w-left,y+11),Vector2(w*.5,y+16),Vector2(left,y+11)])
		draw_colored_polygon(tab,Color("#171a1d"))
		draw_polyline(tab+PackedVector2Array([tab[0]]),Color("#696553"),1.,true)
		centered(lettering if primary else figures,y+12.5,binding,17 if primary else 13,IVORY)
