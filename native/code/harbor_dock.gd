extends Control

const Enamel=preload("res://code/mariner_ui.gd")
const Portraits = preload("res://code/wizard_portraits.gd")
const MOUNTS = "res://art/abyss.webp"
const JOURNAL = "res://art/expedition_journal.png"
const FOCUS_ART = "res://art/arcane_foci.png"
const INK = Enamel.INK
const EDGE = Enamel.BRASS
const HIGHLIGHT = Enamel.LIGHT
const PAPER = Enamel.IVORY
const MUTED = Enamel.SILVER
const FLIGHT_KEYS := "Space  ·  Climb     /     Ctrl  ·  Descend"
const DIVE_HINT := "Dive   ·   Double-click and drag down"
const MMO_HINT = "A / E   Strafe     ·     Drag LMB   Rotate camera     ·     Double RMB   Recenter"

var game
var heading: Font
var body: Font
var items = []
var dock_width := 0.0
var wizard_look = -1
var mount_type = -1
var spell_keys:Array[BaseButton]=[]
var _recharge:=-1
var displayed_mmo := -1
var displayed_path:=-1
var displayed_xp:=-1
var focus_id = -1
var hero_name = ""
var school_id := -1
var displayed_aspect := -1
var district:=-1
var _last_wing:=-1
var _place_size:=22
var _place:=PackedStringArray(["",""])
var portals:=Button.new()
var station:=Button.new()

func setup(realm, heading_font: Font, body_font: Font, select_page: Callable):
	game = realm
	heading = heading_font
	body = body_font
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var x := 0.0
	for spec in [
		["Instances",game.key_label(KEY_J),"finder",164.,"Choose a destination and difficulty."],
		["Wizard",game.key_label(KEY_C),"wizard",136.,"Choose your Wizard's name and appearance."],
		["Equipment",game.key_label(KEY_I),"equipment",168.,"Open season chests and equip your gear."],
		["Stables",game.key_label(KEY_B),"stable",144.,"Choose a mount and ride through Lysmer."],
	]:
		var item = DockAction.new()
		item.title = spec[0]
		item.accessibility_name = spec[0]
		item.accessibility_description = spec[4]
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
	for button:Button in [portals,station]:
		add_child(button)
		button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		button.offset_left=-256.
		button.offset_right=-24.
		button.offset_top=83. if button==portals else 120.
		button.offset_bottom=button.offset_top+33.
		button.add_theme_font_override("font",body)
		button.add_theme_font_size_override("font_size",17)
		button.add_theme_color_override("font_color",PAPER)
		button.focus_mode=Control.FOCUS_NONE
		button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		Enamel.skin(button,false,3.)
	portals.name="Portals"
	portals.text="Portals     "+game.key_label(KEY_P)
	portals.pressed.connect(select_page.bind("portals"))
	station.name="Interact"
	station.pressed.connect(func():game.gates.interact(game))
	_shortcuts()
	for i in 5:
		var key:=HubKey.new()
		key.name="HubSpell%d"%(i+1)
		key.number=i+1
		key.font=body
		key.focus_mode=Control.FOCUS_NONE
		key.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		key.position=Vector2(24+i*48,116)
		key.size=Vector2(43,43)
		key.pressed.connect(game.cast.bind(i+1,true))
		add_child(key)
		spell_keys.append(key)

class HubKey extends BaseButton:
	var art:Texture2D
	var font:Font
	var number:int
	var remaining:=0

	func _ready()->void:
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw()->void:
		if not art:return
		var face:=Rect2(Vector2(1,1),size-Vector2(2,2))
		draw_rect(face.grow(1.),INK)
		draw_texture_rect(art,face,false)
		Enamel.socket(self,face,Enamel.FOAM if is_hovered() or button_pressed else EDGE)
		if remaining>0:
			draw_rect(face,Color("#051121ab"))
			draw_string_outline(font,Vector2(0,25),"%.1f"%(remaining*.1),HORIZONTAL_ALIGNMENT_CENTER,43.,16,3,INK)
			draw_string(font,Vector2(0,25),"%.1f"%(remaining*.1),HORIZONTAL_ALIGNMENT_CENTER,43.,16,PAPER)
		draw_string_outline(font,Vector2(4,39),str(number),HORIZONTAL_ALIGNMENT_LEFT,15.,14,4,INK)
		draw_string(font,Vector2(4,39),str(number),HORIZONTAL_ALIGNMENT_LEFT,15.,14,PAPER)

func _shortcuts() -> void:
	# One quiet line above the dock, with no confirmation or queue modal.
	var row := HBoxContainer.new()
	row.name="QuickPlay"
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	var links_width:=maxf(dock_width,1010.)
	row.offset_left=-links_width*.5
	row.offset_right=links_width*.5
	row.offset_top=-108.
	row.offset_bottom=-75.
	row.add_theme_constant_override("separation",0)
	for entry in [
		["QuickDungeon","Dungeon    "+game.key_label(KEY_Q),"Five Wizards, one healer",game.quick_instance.bind(false)],
		["QuickRaid","Raid    "+game.key_label(KEY_E),"Twenty Wizards, four healers",game.quick_instance.bind(true)],
		["WavesFive","Waves 5    "+game.key_label(KEY_Y),"Endless Tide  ·  Five wizards. Survive the waves for seasonal XP.",game.endless.start.bind(game,5)],
		["WavesTwenty","Waves 20    Shift+"+game.key_label(KEY_Y),"Endless Tide  ·  Twenty wizards. An elite rises every third wave.",game.endless.start.bind(game,20)],
		["ArenaLobby","Arena    "+game.key_label(KEY_O),"Arena lobby and local leaderboard",game.arena_lobby],
		["QuickDuo","2v2    "+game.key_label(KEY_K),"Enter the offline Arena with one ally",game.quick_arena.bind(2)],
		["QuickTrio","3v3    Shift+"+game.key_label(KEY_K),"Enter the offline Arena with two allies",game.quick_arena.bind(3)],
		["QuickTriad","2v2v2    Shift+"+game.key_label(KEY_O),"Three rival pairs. Last duo standing wins.",game.quick_arena.bind(222)],
		["College","College    "+game.key_label(KEY_L),"Cross the bridge. Shift+%s for the forest lake. Steer at any time."%game.key_label(KEY_L),game.visit_college]
	]:
		var link:=Button.new()
		link.name=entry[0]
		link.text=entry[1]
		link.tooltip_text=entry[2]
		link.add_theme_font_override("font",body)
		link.add_theme_font_size_override("font_size",16)
		link.add_theme_color_override("font_color",Color("#9befd8") if link.name.begins_with("Waves") else Color("#d4e4dc"))
		link.add_theme_color_override("font_hover_color",Color("#eafcef"))
		link.add_theme_color_override("font_outline_color",Color("#071220"))
		link.add_theme_constant_override("outline_size",4)
		link.focus_mode=Control.FOCUS_NONE
		link.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		link.pressed.connect(entry[3])
		for state in ["normal","hover","pressed"]:
			var rule:=StyleBoxFlat.new()
			rule.bg_color=Color.TRANSPARENT if state=="normal" else Color("#235556eb")
			rule.border_color=Color("#8ec9bf")
			rule.border_width_bottom=0 if state=="normal" else 1
			link.add_theme_stylebox_override(state,rule)
		row.add_child(link)
	_sync_quick_keys()

func _sync_quick_keys() -> void:
	var shoulder:bool=game.world.mmo
	if displayed_mmo==int(shoulder):return
	displayed_mmo=int(shoulder)
	var prefix:="Shift+" if shoulder else ""
	$QuickPlay/QuickDungeon.text="Dungeon    "+prefix+game.key_label(KEY_Q)
	$QuickPlay/QuickRaid.text="Raid    "+prefix+game.key_label(KEY_E)
	queue_redraw()

func refresh():
	if not game.town:
		if items[0].art != null:
			for item in items:
				item.art = null
				item.queue_redraw()
			wizard_look = -1
		return
	if not visible: return
	_sync_quick_keys()
	var location:int=game.gates.where(game)
	if district!=location or _last_wing!=game.gates.wing:
		_last_wing=game.gates.wing
		_place=Enamel.location_text(game.gates,location)
		_place_size=20 if heading.get_string_size(_place[0],HORIZONTAL_ALIGNMENT_LEFT,-1,22).x>327. else 22
		district=location
		queue_redraw()
	var action:String=game.gates.action(game)
	station.visible=not action.is_empty()
	if station.visible:station.text=action+"     "+game.key_label(KEY_F)
	portals.disabled=game.gates.pending>=0
	var link:Button=$QuickPlay/College
	link.text=("Quay    " if location in [0,2] else "College    ")+game.key_label(KEY_L)
	# Let the portrait frame clear when the player zooms in. Moving the
	# pointer toward the controls brings them back before the first click.
	var portrait: bool = game.world.distance < (3. if game.world.mmo else 10.)
	var pointer:=get_local_mouse_position()
	var at_dock := pointer.y >= size.y - 122. or (pointer.x>size.x-275. and pointer.y<175.) or (pointer.x<283. and pointer.y<(231. if game.riding else 196.))
	var target_alpha := .0 if portrait and not at_dock else 1.
	modulate.a = move_toward(modulate.a, target_alpha, get_physics_process_delta_time()*5.)
	if items[0].art == null:
		items[0].art = load(JOURNAL)
		items[1].art = Portraits.ATLAS
		items[2].art = load(FOCUS_ART)
		items[3].art = load(MOUNTS)
	var look = int(game.profile.look)
	var mount = int(game.profile.mount)
	var remaining:int=-1 if game.riding else ceili(game.leap.hub.cooldown*10.)
	if remaining!=_recharge:
		_recharge=remaining
		queue_redraw()
	var aspect:int=game.profile.get("aspect",0)
	var icons_changed:bool=school_id!=game.profile.school or displayed_aspect!=aspect or displayed_path!=game.profile.healing_path
	for key in spell_keys:
		key.visible=not game.gates.timeless()
		if icons_changed:
			var spell:Dictionary=game.schools.book(game.profile.school)[key.number-1]
			key.art=preload("res://code/spell_art.gd").icon(game.profile.school,key.number,game.profile.healing_path,aspect)
			key.tooltip_text="%s  [%d]\n%s\nPractice cast   ·   Click to aim forward"%[spell.title,key.number,spell.text]
			key.accessibility_name=spell.title
			key.queue_redraw()
		var left:int=ceili(maxf(0.,game.social_magic.ready[key.number]-game.clock)*10.)
		if key.remaining!=left:
			key.remaining=left
			key.queue_redraw()
	var focus = int(game.profile.focus)
	var name_now = str(game.profile.hero_name)
	if not icons_changed and look==wizard_look and mount==mount_type and focus==focus_id and name_now==hero_name and game.profile.school==school_id and displayed_path==game.profile.healing_path and displayed_xp==game.season.xp:return
	displayed_path=game.profile.healing_path
	displayed_xp=game.season.xp
	items[3].tooltip_text="Stables  [%s]\n%s   ·   %d seasonal XP"%[items[3].binding,game.MOUNTS[mount],displayed_xp]
	school_id=game.profile.school
	displayed_aspect=aspect
	wizard_look=look
	mount_type=mount
	focus_id=focus
	hero_name=name_now
	items[1].region=Portraits.region(look)
	var cell=Vector2(items[2].art.get_size())*.5
	items[2].region=Rect2(cell*Vector2(focus%2,floori(focus/2.0)),cell)
	items[2].tooltip_text="Equipment  [%s]\nMoonwake   ·   %d seasonal XP\nArcane focus   ·   %s"%[items[2].binding,game.season.xp,game.FOCI[focus]]
	items[3].region=Rect2(Vector2(game.Registry.RIG[mount]*512.+170.,16.),Vector2(305,305))
	for item in items:item.queue_redraw()
	queue_redraw()

func inscription(font: Font, at: Vector2, width: float, caption: String, height: int, tint: Color, align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font,at,caption,align,width,height,3,Color("#090d12ea"))
	draw_string(font,at,caption,align,width,height,tint)

func _draw():
	if wizard_look < 0:return
	if displayed_mmo==1:
		inscription(body,Vector2((size.x-dock_width)*.5,size.y-116.),dock_width,MMO_HINT,16,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	var wing:=minf(419.,size.x*.5-193.)
	Enamel.wash(self,Rect2(16,14,wing,62))
	Enamel.wash(self,Rect2(size.x-16.-wing,14,wing,62),true)
	var badge:=Rect2(25.,20.,43.,48.)
	Enamel.plate(self,badge.grow(4.),Enamel.PETROL,INK,EDGE,8.)
	draw_texture_rect_region(Portraits.ATLAS,badge,Portraits.region(wizard_look))
	Enamel.socket(self,badge,Enamel.ETCH)
	Enamel.gem(self,Vector2(46.5,71),5.)
	var practice:bool=not game.gates.timeless()
	var extra:=21. if _recharge<0 else 0.
	Enamel.wash(self,Rect2(16,108,293,(102 if practice else 47)+extra))
	if practice:
		draw_line(Vector2(24,163),Vector2(259,163),Color("#d5be8d45"),1.)
	# Stop before the six seals in the centre, even for wide 16-letter names.
	var name_room:=maxf(1.,size.x*.5-84.-165.-11.)
	var title_size:=23
	if name_room<370.:
		var span:=heading.get_string_size(hero_name,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
		if span>name_room:title_size=clampi(floori(23.*name_room/span),16,23)
	inscription(heading,Vector2(84.,41.),name_room,hero_name,title_size,PAPER)
	inscription(body,Vector2(85.,63.),245.,"Level 80   ·   "+game.schools.title(school_id)+"   [%s]"%game.key_label(KEY_T),15,MUTED)
	draw_line(Vector2(84.,70.),Vector2(186.,70.),Color("#ada08578"),1.)
	var move:=FLIGHT_KEYS if _recharge<0 else "Space  ·  Dash" if _recharge==0 else "Space  ·  Jump    /    Dash in %.1f s"%(_recharge*.1)
	inscription(body,Vector2(25,126 if game.gates.timeless() else 180),270,move,15,PAPER)
	var baseline:=201. if practice else 147.
	if _recharge<0:inscription(body,Vector2(25,baseline),270,DIVE_HINT,15,PAPER)
	inscription(body,Vector2(25,baseline+extra),270,"%d seasonal XP"%displayed_xp,15,HIGHLIGHT)

	var right=size.x-25.
	var label:String=_place[0]
	inscription(heading,Vector2(right-360.,40.),327.,label,_place_size,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	inscription(body,Vector2(right-355.,61.),322.,_place[1],15,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	var center=Vector2(right-11.,42.)
	Enamel.rose(self,center,22.)
	draw_line(Vector2(right-170.,69.),Vector2(right-32.,69.),Color("#ada08578"),1.)

	draw_set_transform(Vector2(roundf(size.x*.5),size.y))
	var half:=dock_width*.5
	Enamel.plate(self,Rect2(-half-8.,-111.,dock_width+16.,91.),Color("#15363aef"),Color("#051216f7"),EDGE,9.)
	var row_width:float=$QuickPlay.size.x
	Enamel.plate(self,Rect2(-row_width*.5-7.,-111.,row_width+14.,35.),Color("#143639f5"),Color("#05161df5"),Enamel.ETCH,6.)
	Enamel.plate(self,Rect2(-half-3.,-71.,dock_width+6.,50.),Color("#0a1f26"),Color("#102f33"),Enamel.ETCH,5.)
	for s:float in [-1.,1.]:
		var root:=Vector2((half+8.)*s,-57.)
		var d:=Vector2(s,0)
		var lower:=Vector2(0,31)
		draw_colored_polygon(PackedVector2Array([root-lower,root+d*32.,root+lower]),INK)
		draw_polyline(PackedVector2Array([root-lower,root+d*32.,root+lower]),EDGE,1.,true)
		draw_arc(root,17.,0.,TAU,40,Enamel.ETCH,1.,true)
		draw_circle(root,13.,Enamel.PETROL,true,-1,true)
		draw_arc(root,13.,0.,TAU,40,EDGE,1.,true)
		Enamel.gem(self,root,8.5)
		Enamel.gem(self,root+d*24.,3.,HIGHLIGHT)
	draw_colored_polygon(PackedVector2Array([Vector2(-126,-19),Vector2(0,-14),Vector2(126,-19)]),EDGE)
	Enamel.gem(self,Vector2(0,-17.),6.)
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
			draw_rect(Rect2(1,1,w-2.,44),Color("#245456ec") if not button_pressed else Color("#143b40eb"))
			draw_line(Vector2(3,44),Vector2(w-3,44),Enamel.FOAM,1.3)
		if get_index()!=0:
			draw_line(Vector2(0,6),Vector2(0,40),Color("#4c504c"),1.)
			draw_line(Vector2(1,6),Vector2(1,40),Color("#080d11"),1.)
		var icon=Rect2(9,5,36,36)
		draw_rect(icon,Color("#151c22"))
		draw_texture_rect_region(art,icon,region)
		var corners=PackedVector2Array([Vector2(13,5),Vector2(41,5),Vector2(45,9),Vector2(45,37),Vector2(41,41),Vector2(13,41),Vector2(9,37),Vector2(9,9)])
		draw_polyline(corners+PackedVector2Array([corners[0]]),Enamel.FOAM if is_hovered() else EDGE,1.,true)
		draw_string(heading,Vector2(52,29),title,HORIZONTAL_ALIGNMENT_LEFT,w-TITLE_INSETS,TITLE_SIZE,PAPER)
		var key=Rect2(w-26.,14.,17.,17.)
		Enamel.plate(self,key,Enamel.PETROL,INK,EDGE,3.)
		draw_string(body,key.position+Vector2(0,13),binding,HORIZONTAL_ALIGNMENT_CENTER,key.size.x,14,HIGHLIGHT)
