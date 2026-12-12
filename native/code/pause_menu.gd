extends VBoxContainer
const SeaRoutes=preload("res://code/sea_routes.gd")

const Enamel=preload("res://code/mariner_ui.gd")
const Journal = preload("res://code/expedition_journal.gd")
const Horizons = preload("res://code/horizon_art.gd")
const Portraits = preload("res://code/wizard_portraits.gd")
const Schools = preload("res://code/wizard_schools.gd")
const IVORY = Enamel.IVORY
const PEWTER = Enamel.SILVER
const SILVER = Enamel.LIGHT

var hud
var game
var actions: Array[Button] = []
var camera_button:Button
var music_button:Button
var pad_button:Button
var quick_keys:Dictionary = {}
var travel_keys:Label
var mmo_hints:Array[Label] = []

func setup(owner_hud) -> void:
	hud = owner_hud
	game = hud.game
	name = "PauseMenu"
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation",17)
	location_banner()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",20)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(row)
	var commands := VBoxContainer.new()
	commands.custom_minimum_size.x = 239
	commands.add_theme_constant_override("separation",7)
	row.add_child(commands)
	action(commands,"ResumeGame","Resume",hud.close,"Esc",true)
	action(commands,"CameraView","Camera View",_toggle_camera)
	camera_button=actions.back()
	_show_view()
	action(commands,"EditCombatLayout","Edit HUD Layout",hud.open.bind("layout"),"F10")
	action(commands,"GraphicsSettings","Graphics",hud.open.bind("settings"))
	if game.get("music")!=null:
		action(commands,"MusicLevel","Music",_toggle_music)
		music_button=actions.back()
		_music_label()
	if game.town and game.get("harbor_pad")!=null:
		action(commands,"StickZone","Stick dead zone",_toggle_zone)
		pad_button=actions.back()
		_zone_text()
	if not game.town:
		action(commands,"ReturnToLysmer","Leave party" if game.endless.active else "Return to College",game.city)
		if game.endless.active:
			var note := _wave_save_note()
			var leave: Button = actions.back()
			leave.tooltip_text = "End this run and return to college. " + ("Keep the XP from cleared waves." if note.is_empty() else note + ".")
			leave.accessibility_description = leave.tooltip_text
	action(commands,"QuitToDesktop","Quit to Desktop",game.end_session)
	var rule := ColorRect.new()
	rule.color = Color("#b6955a8f")
	rule.mouse_filter = MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.x = 1
	row.add_child(rule)
	var bindings := VBoxContainer.new()
	bindings.add_theme_constant_override("separation",8)
	bindings.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(bindings)
	wizard_bindings(bindings)
	var tonic := preload("res://code/tonic_binding.gd").new()
	bindings.add_child(tonic)
	tonic.setup(hud)
	actions.append(tonic.bind_button)
	actions.append(tonic.reset)
	for i in actions.size():
		var before := actions[i].get_path_to(actions[posmod(i-1,actions.size())])
		var after := actions[i].get_path_to(actions[(i+1)%actions.size()])
		actions[i].focus_neighbor_top = before
		actions[i].focus_previous = before
		actions[i].focus_neighbor_bottom = after
		actions[i].focus_next = after
	actions[0].grab_focus()

func _show_view()->void:
	var shoulder:bool=game.world.mmo
	camera_button.text="Camera View    "+("MMO" if shoulder else "ARPG")
	camera_button.tooltip_text="Switch to the overhead ARPG view" if shoulder else "Switch to the third-person MMO view"
	camera_button.accessibility_name=camera_button.text
	camera_button.accessibility_description=camera_button.tooltip_text
	_sync_movement_keys()

func _sync_movement_keys() -> void:
	var shoulder:bool=game.world.mmo
	if travel_keys:
		var keys:="%s%s%s%s"%[game.key_label(KEY_W),game.key_label(KEY_A),game.key_label(KEY_S),game.key_label(KEY_D)]
		travel_keys.text=keys if shoulder else keys+" / LMB"
	for code in quick_keys:
		quick_keys[code].text=("Shift+" if shoulder else "")+game.key_label(code)
	for hint in mmo_hints:hint.visible=shoulder

func _toggle_camera()->void:
	game.set_camera_view(not game.world.mmo)
	_show_view()

func _wave_save_note() -> String:
	if game.free_flight: return "Session only"
	if game.endless.cleared > 0 and not game.season.saved: return "Last XP save failed"
	return ""

func location_banner() -> void:
	var frame := PanelContainer.new()
	frame.custom_minimum_size.y = 171
	var rim: StyleBoxFlat = hud.style(Enamel.NIGHT, Enamel.BRASS)
	rim.set_content_margin_all(1)
	frame.add_theme_stylebox_override("panel",rim)
	add_child(frame)
	var layers := Control.new()
	layers.clip_contents = true
	layers.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(layers)
	var plate := TextureRect.new()
	plate.name = "PausePainting"
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	var title := "Lysmer"
	var detail := "Between dimensions"
	var panorama:AtlasTexture
	if game.town:
		var district:int=game.gates.where(game)
		var place:=Enamel.location_text(game.gates,district)
		title=place[0]
		detail=place[1]
		plate.texture = load("res://art/lysmer.webp")
	else:
		var route: Dictionary = game.route()
		title = route.name
		panorama=Horizons.painting(game.site)
		if not panorama:
			plate.texture = load(Journal.GLASSWATER_ART) if game.site==1 else hud.atlas(load(Journal.MAP_ART),int(route.rooms.back().map),2,3)
		if game.endless.active:
			var tide = game.endless
			var waiting: bool = tide.rest>0.
			var wave: int = tide.wave+int(waiting)
			title = "Endless Tide"
			detail = "%d Wizards  ·  %s %d  ·  %s" % [tide.group_size,"Elite wave" if wave%3==0 else "Wave",wave,tide.incoming() if waiting else tide.title()]
		else:
			var expedition := "Dungeon" if game.site in SeaRoutes.DUNGEONS else "Raid"
			var destination:String=route.rooms.back().name
			if game.voyage.active and game.voyage.direct:
				destination="Direct  ·  "+destination
			elif game.voyage.active:
				var next:int=game.voyage.leg+int(game.voyage.crossing)
				var room:Dictionary=route.rooms[next]
				var caption:String=room.title if next<route.rooms.size()-1 else room.name
				destination="%s%d/%d  ·  %s"%["Next " if game.voyage.crossing else "",next+1,route.rooms.size(),caption]
			detail = "%s  ·  %s" % [expedition,destination]
			if game.high_tide: detail += "  ·  High Tide"
	layers.add_child(plate)
	plate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if panorama:Horizons.mount(plate,panorama,.322)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.,.26,.65,1.])
	gradient.colors = PackedColorArray([Color("#082229fc"),Color("#071922f3"),Color("#07171d88"),Color("#09111809")])
	var wash := GradientTexture2D.new()
	wash.gradient = gradient
	wash.fill_from = Vector2(0.,.62)
	wash.fill_to = Vector2(1.,.38)
	var shade := TextureRect.new()
	shade.texture = Horizons.wash(.322) if panorama else wash
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layers.add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.draw.connect(_navigation_chart.bind(shade))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation",1)
	layers.add_child(words)
	words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	words.offset_left = 101.
	words.offset_right = -20.
	words.add_child(hud.label("Game Paused     /     Stillwater   7.0.7",16,false,SILVER))
	words.add_child(hud.label(title,32,true,IVORY))
	words.add_child(hud.label(detail,17,false,PEWTER))
	if not game.town and game.endless.active:
		var line := "Waves cleared  %d  ·  +%d seasonal XP" % [game.endless.cleared,game.endless.earned]
		var note := _wave_save_note()
		if not note.is_empty(): line += "  ·  " + note
		var xp: Label = hud.label(line,16,false,Color("#abe1cf"))
		xp.name = "EndlessProgress"
		words.add_child(xp)
	elif not game.town and game.voyage.active and game.voyage.crossing:
		words.add_child(hud.label("Follow the lanterns east",16,false,Color("#abe1cf")))

func _navigation_chart(c:Control)->void:
	var at:=Vector2(53.,c.size.y*.5)
	c.draw_arc(at,64.,-1.6,1.6,48,Color("#c7cf9c18"),1.,true)
	c.draw_arc(at,74.,-1.6,1.6,48,Color("#c7cf9c18"),1.,true)
	for i in 12:
		var v:=Vector2.from_angle(i*PI/6.)
		c.draw_line(at+v*34.,at+v*115.,Color("#d8e6bf1b"),1.,true)
	Enamel.rose(c,at,36.)
	c.draw_line(Vector2(15.,c.size.y-6.),Vector2(c.size.x-15.,c.size.y-6.),Color("#efdba16c"),1.)

func _zone_text()->void:
	pad_button.text="Stick dead zone    %d%%"%game.profile.stick_zone
	pad_button.tooltip_text="Increase to prevent stick drift. Both sticks use this setting.\nLeft stick    Move      Right stick    Look or zoom      R3    Recenter\nSouth    Interact      West    Dash or jump      North    Mount      Start    Pause\nD-pad up / Select    Commands      L1 / R1    Journal tabs"
	if game.free_flight:pad_button.tooltip_text+="\nFree Flight    This session only"
	pad_button.accessibility_name=pad_button.text
	pad_button.accessibility_description=pad_button.tooltip_text

func _toggle_zone()->void:
	var old:int=game.profile.stick_zone
	var choices:Array=game.harbor_pad.ZONES
	game.profile.stick_zone=choices[(choices.find(old)+1)%choices.size()]
	if game.save()!=OK:
		game.profile.stick_zone=old
		_zone_text()
		pad_button.text="Save failed   ·   Retry"
	else:
		game.harbor_pad.recalibrate(game.profile.stick_zone)
		_zone_text()

func _music_label():
	music_button.text="Music   ·   "+game.music.LEVELS[game.profile.music_level]
	music_button.tooltip_text="Change the soundtrack volume. Spells and ambience stay audible."
	music_button.accessibility_description=music_button.tooltip_text

func _toggle_music():
	var before:int=game.profile.music_level
	game.profile.music_level=(before+1)%3
	if game.save()!=OK:
		game.profile.music_level=before
		hud.toast("Could not save music volume. Try again.")
	_music_label()

# Each command has a distinct motif. Draw inside the reserved left gutter only.
func _command_mark(c:Button)->void:
	var p:=Vector2(21.,roundf(c.size.y*.5))
	var hue:=Enamel.FOAM if c.is_hovered() or c.has_focus() else Enamel.LIGHT
	match c.name:
		&"ResumeGame":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-4,-7),p+Vector2(7,0),p+Vector2(-4,7)]),hue)
		&"CameraView":
			c.draw_polyline(PackedVector2Array([p+Vector2(-9,0),p+Vector2(-4,-5),p+Vector2(4,-5),p+Vector2(9,0),p+Vector2(4,5),p+Vector2(-4,5),p+Vector2(-9,0)]),hue,1.25,true)
			c.draw_circle(p,2.7,hue,true,-1,true)
		&"EditCombatLayout":
			for x in [-4,4]:
				for y in [-4,4]:
					c.draw_rect(Rect2(p+Vector2(x-2.5,y-2.5),Vector2(5,5)),hue,x==y,-1. if x==y else 1.)
		&"StickZone":
			c.draw_arc(p,8.,0.,TAU,32,hue,1.3,true)
			c.draw_line(p,p+Vector2(4.,-4.),hue,2.,true)
			c.draw_circle(p+Vector2(4.,-4.),3.,hue,true,-1.,true)
		&"MusicLevel":
			c.draw_polyline(PackedVector2Array([p+Vector2(-4,6),p+Vector2(-4,-5),p+Vector2(6,-8),p+Vector2(6,3)]),hue,1.7,true)
			for q in [p+Vector2(-6,6),p+Vector2(4,3)]:c.draw_circle(q,2.7,hue,true,-1,true)
		&"GraphicsSettings":
			c.draw_arc(p,4.2,0.,TAU,20,hue,1.2,true)
			for i in 8:
				var v:=Vector2.from_angle(i*PI/4.)
				c.draw_line(p+v*6.,p+v*9.,hue,1.45,true)
		&"ReturnToLysmer":
			c.draw_polyline(PackedVector2Array([p+Vector2(-7,7),p+Vector2(-7,-2),p+Vector2(0,-8),p+Vector2(7,-2),p+Vector2(7,7),p+Vector2(-7,7)]),hue,1.2,true)
			Enamel.gem(c,p+Vector2(0,2),3.,hue)
		&"QuitToDesktop":
			c.draw_arc(p,7.,-1.,PI+1.,28,hue,1.5,true)
			c.draw_line(p-Vector2(0,9),p,hue,1.5,true)

func action(parent: VBoxContainer, id: String, caption: String, callback: Callable, key := "", primary := false) -> void:
	var button: Button = hud.button(caption,callback)
	button.name = id
	button.custom_minimum_size.y = 41
	button.focus_mode = FOCUS_ALL
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.draw.connect(_command_mark.bind(button))
	var normal:=Enamel.style(Enamel.JADE if primary else Color("#24241fe9"), Enamel.BRASS if primary else Color("#6c5a40"))
	normal.content_margin_left = 41
	button.add_theme_stylebox_override("normal",normal)
	for state in ["hover","pressed"]:
		var surface: StyleBoxFlat = button.get_theme_stylebox(state).duplicate()
		surface.content_margin_left = normal.content_margin_left
		button.add_theme_stylebox_override(state,surface)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(2)
	focus.border_color = Enamel.LIGHT
	button.add_theme_stylebox_override("focus",focus)
	button.add_theme_color_override("font_color",IVORY)
	if not key.is_empty():
		var shortcut: Label = hud.label(key,15,false,SILVER)
		shortcut.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		shortcut.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.add_child(shortcut)
		shortcut.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		shortcut.offset_right = -12.
	parent.add_child(button)
	actions.append(button)

func wizard_bindings(parent: VBoxContainer) -> void:
	var identity := HBoxContainer.new()
	identity.add_theme_constant_override("separation",10)
	parent.add_child(identity)
	var face := AtlasTexture.new()
	face.atlas = Portraits.ATLAS
	face.region = Portraits.region(game.profile.look)
	face.filter_clip = true
	var portrait := TextureRect.new()
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.texture = face
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	portrait.custom_minimum_size = Vector2(39,44)
	identity.add_child(portrait)
	var nameplate := VBoxContainer.new()
	nameplate.add_theme_constant_override("separation",-3)
	identity.add_child(nameplate)
	nameplate.add_child(hud.label(game.profile.hero_name,21,true,IVORY))
	nameplate.add_child(hud.label("Level 80 Wizard",15,false,PEWTER))

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation",6)
	parent.add_child(bar)
	for i in 5:
		var slot := VBoxContainer.new()
		slot.size_flags_horizontal = SIZE_EXPAND_FILL
		slot.add_theme_constant_override("separation",1)
		bar.add_child(slot)
		var binding = hud.fight_hud.spells[i]
		var icon := AtlasTexture.new()
		icon.atlas = binding.art
		icon.region = binding.region
		icon.filter_clip = true
		var image := TextureRect.new()
		image.texture = icon
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.mouse_filter = MOUSE_FILTER_IGNORE
		image.custom_minimum_size = Vector2(42,42)
		image.size_flags_horizontal = SIZE_SHRINK_CENTER
		slot.add_child(image)
		var key: Label = hud.label(binding.binding,15,true,IVORY)
		key.add_theme_constant_override("outline_size",4)
		key.add_theme_color_override("font_outline_color",Color("#111820"))
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		key.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		image.add_child(key)
		key.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		key.offset_right = -2.
		var spell: Label = hud.label(game.schools.book(game.profile.school)[i].title,15,false,IVORY)
		spell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(spell)

	var rule := HSeparator.new()
	parent.add_child(rule)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",1 if game.town and game.riding else 2)
	parent.add_child(grid)
	var controls := [["","Move"],["RMB","Interact" if game.town else "Auto-attack"]]
	if game.town:
		controls.append_array([[game.key_label(KEY_J),"Instances"],[game.key_label(KEY_T),"Change school"],
			[game.key_label(KEY_Q),"Quick dungeon",KEY_Q],[game.key_label(KEY_E),"Quick raid",KEY_E],
			[game.key_label(KEY_K),"Arena 2v2"],["Shift+"+game.key_label(KEY_K),"Arena 3v3"],
			[game.key_label(KEY_O),"Arena lobby"],["Shift+"+game.key_label(KEY_O),"Arena 2v2v2"],
			[game.key_label(KEY_Y),"Waves 5"],["Shift+"+game.key_label(KEY_Y),"Waves 20"]])
	else:
		controls.append_array([["Tab","Cycle target"],[game.key_label(KEY_T),"Change school"],["6","Mist Step"],[game.key_label(KEY_H),"Crimson Tonic"],
			["Hold 1","Repeat spell"],["Hold "+game.key_label(KEY_F),"Revive ally"],
			[game.key_label(KEY_G),"Rally party"],[game.key_label(KEY_V),"Focus fire"]])
	if game.riding:
		controls.append_array([["Space","Climb"],["Ctrl","Descend"]])
		if game.town:controls.append_array([["Double-click","Drag down to dive"],["Release","Stop diving"]])
	else:
		controls.append_array([["Space","Dash"],["On cooldown","Space to jump"]])
	if game.town:
		controls.append_array([[game.key_label(KEY_X),"Smoke Churchwarden"],[game.key_label(KEY_B),"Stables"]])
	var controller:bool=(not game.town or game.riding) and game.get("harbor_pad")!=null and game.harbor_pad.using_pad
	if controller and game.town:
		var keys:Array=game.harbor_pad.flight_keys()
		controls=[["Left stick","Steer"],["Right stick","Look / zoom"],[keys[0],"Climb"],[keys[1],"Descend / dive"],
			["Release","Hold altitude"],[keys[2],"Land / dismount"],["D-pad up","Commands"],[game.harbor_pad.bindings()[0],"Interact"],["R3","Reset camera"],["Start","Resume"]]
	elif controller:
		var labels:Array=game.harbor_pad.bindings()
		controls=[["Left stick","Walk"],["Right stick","Look / zoom"],["D-pad L / R","Cycle enemy"],["D-pad U / D","Heal target" if game.profile.school==6 else "Focus / Mend"],
			["Hold "+labels[0],"Repeat spell"],[labels[5],"Dash / jump"],[labels[6],"Crimson Tonic"],["Hold Select","Revive ally"],["R3","Reset camera"],["Start","Resume"]]
	for pair in controls:
		var key:Label=hud.label(pair[0],15,false,SILVER)
		if pair[1]=="Move":travel_keys=key
		if pair.size()>2:quick_keys[pair[2]]=key
		grid.add_child(key)
		var meaning: Label = hud.label(pair[1],16,false,PEWTER)
		meaning.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.add_child(meaning)
	if controller:return
	# Strafe uses logical letters on both AZERTY and QWERTY.
	for pair in [["A / E","Strafe"],["Drag LMB","Rotate camera"],["Wheel","Zoom"],["Double RMB","Recenter camera"]]:
		mmo_hints.append(hud.label(pair[0],15,false,SILVER))
		mmo_hints.append(hud.label(pair[1],16,false,PEWTER))
	for hint in mmo_hints:grid.add_child(hint)
	_sync_movement_keys()
