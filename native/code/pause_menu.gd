extends VBoxContainer

const Journal = preload("res://code/expedition_journal.gd")
const Portraits = preload("res://code/wizard_portraits.gd")
const IVORY = Color("#e8e2d5")
const PEWTER = Color("#b4c1c5")
const SILVER = Color("#c1b292")

var hud
var game
var actions: Array[Button] = []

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
	commands.custom_minimum_size.x = 219
	commands.add_theme_constant_override("separation",7)
	row.add_child(commands)
	action(commands,"ResumeGame","Resume",hud.close,"Esc",true)
	action(commands,"EditCombatLayout","Edit HUD Layout",hud.open.bind("layout"),"F10")
	action(commands,"GraphicsSettings","Graphics",hud.open.bind("settings"))
	if not game.town:
		action(commands,"ReturnToLysmer","Return to Lysmer",game.city)
	action(commands,"QuitToDesktop","Quit to Desktop",game.end_session)
	for i in actions.size():
		var before := actions[i].get_path_to(actions[posmod(i-1,actions.size())])
		var after := actions[i].get_path_to(actions[(i+1)%actions.size()])
		actions[i].focus_neighbor_top = before
		actions[i].focus_previous = before
		actions[i].focus_neighbor_bottom = after
		actions[i].focus_next = after
	actions[0].grab_focus()

	var rule := ColorRect.new()
	rule.color = Color("#56657480")
	rule.mouse_filter = MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.x = 1
	row.add_child(rule)
	var bindings := VBoxContainer.new()
	bindings.add_theme_constant_override("separation",8)
	bindings.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(bindings)
	wizard_bindings(bindings)

func location_banner() -> void:
	var frame := PanelContainer.new()
	frame.custom_minimum_size.y = 171
	var rim: StyleBoxFlat = hud.style(Color("#142028"), Color("#777768"))
	rim.set_content_margin_all(1)
	frame.add_theme_stylebox_override("panel",rim)
	add_child(frame)
	var layers := Control.new()
	layers.clip_contents = true
	layers.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(layers)
	var plate := TextureRect.new()
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	var title := "Lysmer"
	var detail := "Capital Harbor"
	if game.town:
		plate.texture = load("res://art/lysmer.webp")
	else:
		var route: Dictionary = game.route()
		title = route.name
		plate.texture = load(Journal.GLASSWATER_ART) if game.site==1 else hud.atlas(load(Journal.MAP_ART),int(route.rooms[0].map),2,3)
		var expedition := "Dungeon" if game.site<10 else "Raid"
		detail = "%s  ·  Chamber %d of %d" % [expedition,game.chamber+1,route.rooms.size()]
		if game.high_tide: detail += "  ·  High Tide"
	layers.add_child(plate)
	plate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.,.26,.65,1.])
	gradient.colors = PackedColorArray([Color("#081018fa"),Color("#0a121aeb"),Color("#0a111944"),Color("#09111809")])
	var wash := GradientTexture2D.new()
	wash.gradient = gradient
	wash.fill_from = Vector2(0.,.62)
	wash.fill_to = Vector2(1.,.38)
	var shade := TextureRect.new()
	shade.texture = wash
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layers.add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation",1)
	layers.add_child(words)
	words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	words.offset_left = 22.
	words.offset_right = -20.
	words.add_child(hud.label("Game Paused",16,false,SILVER))
	words.add_child(hud.label(title,32,true,IVORY))
	words.add_child(hud.label(detail,17,false,PEWTER))

func action(parent: VBoxContainer, id: String, caption: String, callback: Callable, key := "", primary := false) -> void:
	var button: Button = hud.button(caption,callback)
	button.name = id
	button.custom_minimum_size.y = 41
	button.focus_mode = FOCUS_ALL
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var normal: StyleBoxFlat = hud.style(Color("#25343b") if primary else Color("#121e26"), Color("#9c917b") if primary else Color("#48575e"))
	normal.content_margin_left = 13
	button.add_theme_stylebox_override("normal",normal)
	for state in ["hover","pressed"]:
		var surface: StyleBoxFlat = button.get_theme_stylebox(state).duplicate()
		surface.content_margin_left = normal.content_margin_left
		button.add_theme_stylebox_override(state,surface)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(2)
	focus.border_color = Color("#d0bfa1")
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
		var spell: Label = hud.label(game.SPELLS[i],15,false,IVORY)
		spell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(spell)

	var rule := HSeparator.new()
	parent.add_child(rule)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",3)
	parent.add_child(grid)
	for pair in [["WASD / RMB","Move"],["Hold F","Revive ally"],["Space","Mist Step"],["H","Crimson Tonic"],["Hold 1 / LMB","Starbolt"],["Tab","Cycle target"]]:
		grid.add_child(hud.label(pair[0],15,false,SILVER))
		var meaning: Label = hud.label(pair[1],16,false,PEWTER)
		meaning.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.add_child(meaning)
