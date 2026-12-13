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
var presentation: Label
var resolution: OptionButton
var render_detail: Label
var write_failed := false
var occlusion: Button
var ao_detail: Label
var tracing: Button
var trace_detail: Label
var boost: Label
var soothing: Button
var angle: OptionButton
var angle_detail: Label
var angle_failed:=false
var comfort_detail: Label
var comfort_failed := false
var presets: Array[Button] = []

func setup(owner_hud) -> void:
	hud = owner_hud
	game = hud.game
	name = "GraphicsMenu"
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	var banner := PanelContainer.new()
	banner.custom_minimum_size.y = 97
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
	heading.position = Vector2(18,6)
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
		button.custom_minimum_size = Vector2(133,37)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	presentation = hud.label("",16,false,PEWTER)
	display.add_child(presentation)
	var rendering := row("3D resolution")
	resolution = picker("RenderResolution", ["Native", "4K UHD"])
	resolution.item_selected.connect(change_resolution)
	resolution.tooltip_text = "4K UHD targets 3840 × 2160. Smaller displays receive a supersampled image up to 2× per axis.\nHigher GPU load. Choose Native to restore display resolution."
	if game.free_flight: resolution.tooltip_text += "\nFree Flight   ·   Session only"
	rendering.add_child(resolution)
	render_detail = hud.label("",16,false,PEWTER)
	rendering.add_child(render_detail)
	var ambient := row("Ambient occlusion")
	occlusion = hud.button("",toggle_occlusion)
	occlusion.name = "AmbientOcclusion"
	occlusion.disabled = not game.graphics.forward_plus
	occlusion.custom_minimum_size = Vector2(133,34)
	occlusion.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ambient.add_child(occlusion)
	ao_detail = hud.label("",16,false,PEWTER)
	ambient.add_child(ao_detail)
	var rays := row("Ray tracing")
	tracing = hud.button("",toggle_tracing)
	tracing.name = "TraceMode"
	tracing.disabled = not game.world.rt_supported
	tracing.custom_minimum_size = Vector2(133,34)
	tracing.alignment = HORIZONTAL_ALIGNMENT_CENTER
	rays.add_child(tracing)
	trace_detail = hud.label("",16,false,PEWTER)
	rays.add_child(trace_detail)
	var latency := row("NVIDIA Reflex")
	boost = hud.label("",17,false,PEWTER)
	latency.add_child(boost)
	rule()
	var lens := row("ARPG camera")
	angle=picker("FieldAngle",["Three-quarter","Classic"])
	angle.item_selected.connect(change_angle)
	angle.tooltip_text="Changes the angle of the overhead camera. Leave the MMO view in Pause to see it."
	lens.add_child(angle)
	angle_detail=hud.label("",16,false,PEWTER)
	lens.add_child(angle_detail)
	var comfort := row("Soothing mode")
	soothing = hud.button("",toggle_soothing)
	soothing.name = "SoothingMode"
	soothing.custom_minimum_size = Vector2(133,34)
	soothing.alignment = HORIZONTAL_ALIGNMENT_CENTER
	soothing.tooltip_text = "Gentler camera movement, softer spells and quieter impacts."
	comfort.add_child(soothing)
	comfort_detail = hud.label("",16,false,PEWTER)
	comfort.add_child(comfort_detail)
	var interface_row := row("Combat HUD")
	var scale_picker := picker("CombatHudSize",["Compact   85%","Standard   100%","Large   115%"])
	scale_picker.select(game.profile.hud_scale)
	scale_picker.item_selected.connect(hud.set_combat_scale)
	interface_row.add_child(scale_picker)
	interface_row.add_child(hud.layout_button())
	refresh()
	get_viewport().size_changed.connect(refresh)
	game.world.raytracing_changed.connect(refresh)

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

func change_angle(index:int)->void:
	var old:bool=game.profile.three_quarter
	game.profile.three_quarter=index==0
	angle_failed=game.save()!=OK
	if angle_failed:game.profile.three_quarter=old
	elif not game.world.mmo:
		game.world.perspective(false)
		if game.arena.state!="":game.arena._camera(0.)
		elif is_instance_valid(game.player):game.world.follow(game.player.position,0.,game.town)
	refresh()

func toggle_soothing() -> void:
	game.profile.soothing = not game.profile.soothing
	comfort_failed = game.save() != OK
	if comfort_failed: game.profile.soothing = not game.profile.soothing
	game.graphics.apply_soothing()
	refresh()

func toggle_tracing() -> void:
	game.toggle_rt()

func toggle_occlusion() -> void:
	game.graphics.toggle_occlusion()
	refresh()

func change_resolution(index: int) -> void:
	write_failed = game.graphics.select_resolution(index == 1) != OK
	refresh()

func change_display(index: int) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if index == 1 else Window.MODE_WINDOWED
	refresh()

func refresh() -> void:
	angle.select(0 if game.profile.three_quarter else 1)
	angle_detail.text="MMO view stays unchanged" if game.world.mmo else "Movement follows the screen" if game.profile.three_quarter else "Original angle and movement"
	if angle_failed:angle_detail.text="Couldn’t save. Select again to retry."
	soothing.text = "On" if game.profile.soothing else "Off"
	comfort_detail.text = "Gentler camera, spell light and sound"
	if comfort_failed: comfort_detail.text = "Couldn’t save. Select again to retry."
	var size_px := get_window().size
	var adapter := RenderingServer.get_video_adapter_name()
	device.text = "%s   ·   %s   ·   %d × %d" % [adapter if not adapter.is_empty() else "Display",
			RenderingServer.get_current_rendering_driver_name().capitalize(), size_px.x, size_px.y]
	var chosen: String = game.profile.graphics_mode
	for i in presets.size(): presets[i].set_pressed_no_signal(game.graphics.MODES[i] == chosen)
	var level: String = game.graphics.active.capitalize()
	var view := get_viewport()
	var scale_3d := view.scaling_3d_scale
	var pixels := Vector2i((Vector2(size_px) * scale_3d).round())
	resolution.select(int(game.profile.render_uhd))
	var method := "Native output"
	if scale_3d > 1.0:
		method = "Supersampled"
		if scale_3d >= game.graphics.MAX_SUPERSAMPLE and pixels.x < game.graphics.UHD.x and pixels.y < game.graphics.UHD.y:
			method = "2× window limit"
	render_detail.text = "%d × %d   ·   %s" % [pixels.x, pixels.y, method]
	if write_failed: render_detail.text = "Save failed   ·   Select again to retry"
	render_detail.modulate = Color("#ffbd91") if write_failed else Color.WHITE
	var aa := "SSAA" if scale_3d > 1.0 else "FXAA"
	if view.msaa_3d == Viewport.MSAA_2X: aa = "2× MSAA"
	if view.msaa_3d == Viewport.MSAA_4X: aa = "4× MSAA"
	var filtering := 1 << int(view.anisotropic_filtering_level)
	caption.text = "%s   ·   %d px shadows   ·   %s   ·   %d× anisotropic" % [level, game.graphics.shadow_size, aa, filtering]
	var env: Environment = game.world.environment_node.environment
	detail.text = "Screen-space reflections" if env.ssr_enabled else "Sky reflections"
	if game.world.raytracing_active(): detail.text = "Ray-traced reflections"
	if game.free_flight: detail.text += "   ·   Session only"
	if chosen == "auto": detail.text += "   ·   Selected at startup"
	fullscreen.select(1 if get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else 0)
	presentation.text = "V-Sync on" if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_ENABLED else "V-Sync off"
	if game.graphics.triple_buffer_requested(): presentation.text += "   ·   Triple buffering requested"
	occlusion.text = "On" if env.ssao_enabled else "Off"
	ao_detail.text = "Contact shadows in creases and underfoot"
	if occlusion.disabled: ao_detail.text = "Requires Forward+ rendering"
	tracing.text = "Starting…" if game.world.raytracing_requested() else "Off"
	if game.world.raytracing_active(): tracing.text = "On"
	trace_detail.text = "Hardware reflections   ·   Experimental"
	if tracing.disabled: trace_detail.text = "Requires a compatible Vulkan GPU and driver"
	elif not game.world.rt_error.is_empty(): trace_detail.text = "Reflections reverted to the selected preset"
	tracing.tooltip_text = game.world.rt_error
	boost.text = "On + Boost" if game.graphics.boost_active() else "Unavailable in this build or on this device"
