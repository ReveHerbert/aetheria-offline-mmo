extends VBoxContainer

const PAPER := Color("#e5dfd1")
const PEWTER := Color("#aab8bc")
const STEEL := Color("#60737b")
const LINE := Color("#49555a")
var hud
var game
var caption: Label
var detail: Label
var device: Label
var fullscreen: OptionButton
var tracing: Button
var presets: Array[Button] = []

func setup(owner_hud) -> void:
	hud = owner_hud
	game = hud.game
	name = "GraphicsMenu"
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 13)
	var banner := PanelContainer.new()
	banner.custom_minimum_size.y = 91
	banner.clip_contents = true
	banner.add_theme_stylebox_override("panel", hud.style(Color("#142028"), STEEL))
	add_child(banner)
	var layers := Control.new()
	layers.mouse_filter = MOUSE_FILTER_IGNORE
	banner.add_child(layers)
	var carving := TextureRect.new()
	carving.mouse_filter = MOUSE_FILTER_IGNORE
	carving.texture = load("res://art/tidal_frieze.webp")
	carving.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	carving.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	carving.modulate = Color(.60,.68,.72)
	layers.add_child(carving)
	carving.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0., .35, .76, 1.])
	fade.colors = PackedColorArray([Color("#0a131bf9"),Color("#0b151de9"),Color("#0b151d58"),Color("#101b233d")])
	var gradient := GradientTexture2D.new()
	gradient.gradient = fade
	gradient.fill_to = Vector2.RIGHT
	var wash := TextureRect.new()
	wash.mouse_filter = MOUSE_FILTER_IGNORE
	wash.texture = gradient
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layers.add_child(wash)
	wash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var heading := VBoxContainer.new()
	heading.add_theme_constant_override("separation", 0)
	layers.add_child(heading)
	heading.position = Vector2(18,9)
	heading.add_child(hud.label("Graphics",34,true,PAPER))
	device = hud.label("",16,false,PEWTER)
	heading.add_child(device)

	var quality := row("Render quality")
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation",4)
	quality.add_child(choices)
	var group := ButtonGroup.new()
	for id in game.graphics.MODES:
		var title: String = "Automatic" if id == "auto" else str(id).capitalize()
		var button: Button = hud.button(title, choose.bind(id))
		button.name = "Preset" + title
		button.toggle_mode = true
		button.button_group = group
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.custom_minimum_size = Vector2(115,37)
		button.add_theme_stylebox_override("pressed", hud.style(Color("#283e48"), Color("#b6b29d")))
		choices.add_child(button)
		presets.append(button)
	var summary := HBoxContainer.new()
	add_child(summary)
	var blank := Control.new()
	blank.custom_minimum_size.x = 197
	summary.add_child(blank)
	var copy := VBoxContainer.new()
	copy.add_theme_constant_override("separation",2)
	copy.size_flags_horizontal = SIZE_EXPAND_FILL
	summary.add_child(copy)
	caption = hud.label("",19,false,PAPER)
	detail = hud.label("",16,false,PEWTER)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(caption)
	copy.add_child(detail)
	rule()
	var display := row("Display mode")
	fullscreen = picker("DisplayMode",["Windowed","Fullscreen"])
	fullscreen.item_selected.connect(change_display)
	display.add_child(fullscreen)
	var rays := row("Hardware ray tracing")
	tracing = hud.button("",toggle_tracing)
	tracing.name = "TraceMode"
	tracing.disabled = not game.world.rt_supported
	tracing.custom_minimum_size = Vector2(115,34)
	rays.add_child(tracing)
	if tracing.disabled: rays.add_child(hud.label("Unavailable on this GPU",16,false,PEWTER))
	rule()
	var interface_row := row("Combat HUD")
	var scale_picker := picker("CombatHudSize",["Compact   85%","Standard   100%","Large   115%"])
	scale_picker.select(game.profile.hud_scale)
	scale_picker.item_selected.connect(hud.set_combat_scale)
	interface_row.add_child(scale_picker)
	interface_row.add_child(hud.layout_button())
	refresh()
	get_viewport().size_changed.connect(refresh)

func row(title: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	add_child(line)
	var label: Label = hud.label(title,19,false,PAPER)
	label.custom_minimum_size.x = 189
	line.add_child(label)
	return line

func rule() -> void:
	var separator := ColorRect.new()
	separator.color = LINE
	separator.custom_minimum_size.y = 1.
	separator.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(separator)

func picker(id: String, names: Array) -> OptionButton:
	var menu := OptionButton.new()
	menu.name = id
	menu.custom_minimum_size = Vector2(172,35)
	menu.add_theme_font_override("font",hud.words)
	menu.add_theme_font_size_override("font_size",18)
	for value in names: menu.add_item(value)
	return menu

func choose(mode: String) -> void:
	game.graphics.select(mode)
	refresh()

func toggle_tracing() -> void:
	game.toggle_rt()
	refresh()

func change_display(index: int) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if index == 1 else Window.MODE_WINDOWED
	refresh()

func refresh() -> void:
	var size_px := get_window().size
	var adapter := RenderingServer.get_video_adapter_name()
	device.text = "%s   ·   %s   ·   %d × %d" % [adapter if not adapter.is_empty() else "Display",
			RenderingServer.get_current_rendering_driver_name().capitalize(), size_px.x, size_px.y]
	var chosen: String = game.profile.graphics_mode
	for i in presets.size(): presets[i].set_pressed_no_signal(game.graphics.MODES[i] == chosen)
	var level: String = game.graphics.active.capitalize()
	caption.text = "%s   ·   %d px shadows" % [level, game.graphics.shadow_size]
	detail.text = ("Screen-space reflections and ambient occlusion." if game.graphics.active == "high"
			else "Sky reflections and distance fog.")
	if chosen == "auto": detail.text += " Selected at startup from available system memory."
	fullscreen.select(1 if get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else 0)
	tracing.text = "On" if game.world.raytracing_active() else "Off"
