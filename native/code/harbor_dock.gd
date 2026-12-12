extends Control

const WIZARDS = preload("res://art/wizards.webp")
const MOUNTS = "res://art/abyss.webp"
const JOURNAL = "res://art/expedition_journal.png"
const FOCUS_ART = "res://art/arcane_foci.png"
const INK = Color("#0c1116")
const EDGE = Color("#817e70")
const HIGHLIGHT = Color("#baab8a")
const PAPER = Color("#e2dccf")
const MUTED = Color("#a7b3b6")

var game
var heading: Font
var body: Font
var items = []
var dock_width := 0.0
var wizard_look = -1
var mount_type = -1
var focus_id = -1
var hero_name = ""

func setup(realm, heading_font: Font, body_font: Font, select_page: Callable):
	game = realm
	heading = heading_font
	body = body_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var x := 0.0
	for spec in [
		["Expeditions","J","finder",164.,"Queue with your party for a dungeon or raid."],
		["Wizard","C","wizard",136.,"Choose your Wizard's name and appearance."],
		["Equipment","I","equipment",168.,"Inspect and equip an arcane focus."],
		["Stables","B","stable",144.,"Choose a mount and ride through Lysmer."],
	]:
		var item = DockAction.new()
		item.title = spec[0]
		item.binding = spec[1]
		item.heading = heading
		item.body = body
		item.tooltip_text = "%s  [%s]\n%s" % [spec[0],spec[1],spec[4]]
		item.focus_mode = Control.FOCUS_NONE
		item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		item.pressed.connect(select_page.bind(spec[2]))
		add_child(item)
		item.anchor_left=.5
		item.anchor_right=.5
		item.anchor_top=1.
		item.anchor_bottom=1.
		var title_width := ceilf(heading.get_string_size(item.title,HORIZONTAL_ALIGNMENT_LEFT,-1,DockAction.TITLE_SIZE).x)
		var width := maxf(spec[3],title_width+DockAction.TITLE_INSETS)
		item.offset_left=x
		item.offset_right=x+width
		item.offset_top=-69.
		item.offset_bottom=-23.
		items.append(item)
		x+=width
	dock_width=x
	for item in items:
		item.offset_left-=dock_width*.5
		item.offset_right-=dock_width*.5
	items[0].region=Rect2(312,10,295,295)

func refresh():
	if not game.town:
		if items[0].art != null:
			for item in items:
				item.art = null
				item.queue_redraw()
			wizard_look = -1
		return
	if not visible: return
	if items[0].art == null:
		items[0].art = load(JOURNAL)
		items[1].art = WIZARDS
		items[2].art = load(FOCUS_ART)
		items[3].art = load(MOUNTS)
	var look = int(game.profile.look)
	var mount = int(game.profile.mount)
	var focus = int(game.profile.focus)
	var name_now = str(game.profile.hero_name)
	if look==wizard_look and mount==mount_type and focus==focus_id and name_now==hero_name:return
	wizard_look=look
	mount_type=mount
	focus_id=focus
	hero_name=name_now
	var wizard_tile = Vector2((look%3)*512.,floori(look/3.)*512.)
	items[1].region=Rect2(wizard_tile+Vector2(185,0),Vector2(223,223))
	var cell=Vector2(items[2].art.get_size())*.5
	items[2].region=Rect2(cell*Vector2(focus%2,floori(focus/2.0)),cell)
	items[2].tooltip_text="Equipment  [I]\nEquipped: "+game.FOCI[focus]
	items[3].region=Rect2(Vector2((mount%3)*512.+170.,16.),Vector2(305,305))
	for item in items:item.queue_redraw()
	queue_redraw()

func inscription(font: Font, at: Vector2, width: float, caption: String, height: int, tint: Color, align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font,at,caption,align,width,height,3,Color("#090d12ea"))
	draw_string(font,at,caption,align,width,height,tint)

func _draw():
	if wizard_look < 0:return
	var tile=Vector2((wizard_look%3)*512.,floori(wizard_look/3.)*512.)
	var badge=Rect2(25.,20.,43.,48.)
	var bg=PackedVector2Array([Vector2(21,27),Vector2(27,17),Vector2(65,17),Vector2(73,25),Vector2(73,64),Vector2(62,72),Vector2(29,72),Vector2(21,65)])
	draw_colored_polygon(bg,Color("#111820ef"))
	draw_polyline(bg+PackedVector2Array([bg[0]]),EDGE,1.3,true)
	draw_texture_rect_region(WIZARDS,badge,Rect2(tile+Vector2(188,0),Vector2(218,244)))
	draw_line(Vector2(24,66),Vector2(69,66),Color("#8b8576aa"),1.)
	inscription(heading,Vector2(84.,41.),260.,hero_name,23,PAPER)
	inscription(body,Vector2(85.,63.),245.,"Level 80 Wizard",15,MUTED)
	draw_line(Vector2(84.,70.),Vector2(186.,70.),Color("#ada08578"),1.)

	var right=size.x-25.
	inscription(heading,Vector2(right-255.,40.),222.,"Lysmer",24,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	inscription(body,Vector2(right-265.,61.),232.,"Harbor of the Veil  ·  Capital",15,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	var center=Vector2(right-11.,42.)
	var compass=PackedVector2Array([center+Vector2(0,-14),center+Vector2(9,0),center+Vector2(0,14),center+Vector2(-9,0)])
	draw_colored_polygon(compass,Color("#14191ddf"))
	draw_polyline(compass+PackedVector2Array([compass[0]]),EDGE,1.,true)
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-11),center+Vector2(2.5,2),center+Vector2(-3,4)]),HIGHLIGHT)
	draw_line(center+Vector2(-5,0),center+Vector2(5,0),HIGHLIGHT,1.)
	draw_line(Vector2(right-137.,69.),Vector2(right-32.,69.),Color("#ada08578"),1.)

	draw_set_transform(Vector2(roundf(size.x*.5),size.y))
	var half=dock_width*.5
	var tip=half+18.
	var shoulder=half+5.
	var rail=half-15.
	var outline=PackedVector2Array([Vector2(-tip,-46),Vector2(-shoulder,-70),Vector2(-rail,-74),Vector2(rail,-74),Vector2(shoulder,-70),Vector2(tip,-46),Vector2(shoulder,-22),Vector2(rail,-18),Vector2(-rail,-18),Vector2(-shoulder,-22)])
	draw_colored_polygon(outline,Color("#10161bef"))
	draw_polyline(outline+PackedVector2Array([outline[0]]),EDGE,1.4,true)
	draw_line(Vector2(-half+5,-70),Vector2(half-5,-70),Color("#b09d78"),1.)
	draw_line(Vector2(-half+6,-21),Vector2(half-6,-21),Color("#5e645e"),1.)
	draw_line(Vector2(-rail+2,-19),Vector2(rail-2,-19),Color("#948770"),1.)
	for edge in [-half-1.,half+1.]:
		var s=signf(edge)
		draw_polyline(PackedVector2Array([Vector2(edge,-67),Vector2(edge+s*10,-46),Vector2(edge,-25)]),Color("#6c6d63"),1.4,true)
		var pin=Vector2(edge+s*7.,-46.)
		draw_circle(pin,2.4,Color("#242a2c"))
		draw_circle(pin,1.3,HIGHLIGHT)
	draw_set_transform(Vector2.ZERO)

class DockAction extends BaseButton:
	const TITLE_SIZE = 16
	const TITLE_INSETS = 84.0 # 52 for the illustration, 32 for the key and its gap.
	var title: String
	var binding: String
	var heading: Font
	var body: Font
	var art: Texture2D
	var region: Rect2

	func _ready():
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw():
		if art==null:return
		var w=size.x
		if is_hovered() or button_pressed:
			draw_rect(Rect2(1,1,w-2.,44),Color("#394146c2") if not button_pressed else Color("#4b4c43ce"))
			draw_line(Vector2(3,44),Vector2(w-3,44),HIGHLIGHT,1.3)
		if binding!="J":
			draw_line(Vector2(0,6),Vector2(0,40),Color("#4c504c"),1.)
			draw_line(Vector2(1,6),Vector2(1,40),Color("#080d11"),1.)
		var icon=Rect2(9,5,36,36)
		draw_rect(icon,Color("#151c22"))
		draw_texture_rect_region(art,icon,region)
		var corners=PackedVector2Array([Vector2(13,5),Vector2(41,5),Vector2(45,9),Vector2(45,37),Vector2(41,41),Vector2(13,41),Vector2(9,37),Vector2(9,9)])
		draw_polyline(corners+PackedVector2Array([corners[0]]),EDGE,1.,true)
		draw_string(heading,Vector2(52,29),title,HORIZONTAL_ALIGNMENT_LEFT,w-TITLE_INSETS,TITLE_SIZE,PAPER)
		var key=Rect2(w-26.,14.,17.,17.)
		draw_rect(key,INK)
		draw_rect(key,Color("#706d5f"),false,1.)
		draw_string(body,key.position+Vector2(0,13),binding,HORIZONTAL_ALIGNMENT_CENTER,key.size.x,14,HIGHLIGHT)
