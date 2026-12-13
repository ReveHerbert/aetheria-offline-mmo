extends HBoxContainer

# Godot numbers horizontal wheel inputs before the two thumb buttons.
# Keep the user-facing names independent of those internal indices.
const BUTTONS := {
	MOUSE_BUTTON_MIDDLE: "Middle (Mouse 3)",
	MOUSE_BUTTON_XBUTTON1: "Side 1 (Mouse 4)",
	MOUSE_BUTTON_XBUTTON2: "Side 2 (Mouse 5)",
}
const DEFAULT := 0

var game
var bind_button: Button
var reset: Button
var listening := false
var _shortcut: String

static func sanitize(value: Variant) -> int:
	return value if value is int and BUTTONS.has(value) else DEFAULT

static func matches(button: MouseButton, selected: int) -> bool:
	if selected == DEFAULT:
		return button in [MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_XBUTTON2]
	return button == selected and BUTTONS.has(button)

func setup(hud) -> void:
	game=hud.game
	name="TonicBinding"
	add_theme_constant_override("separation",8)
	_shortcut=game.key_label(KEY_H)
	var label: Label=hud.label("Crimson Tonic    ·    "+_shortcut,16,false,Color("#c1b292"))
	label.size_flags_vertical=SIZE_SHRINK_CENTER
	add_child(label)
	bind_button=hud.button("",_listen)
	bind_button.name="BindTonic"
	bind_button.size_flags_horizontal=SIZE_EXPAND_FILL
	reset=hud.button("",_reset)
	reset.name="ResetTonic"
	for button in [bind_button,reset]:
		button.alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_font_size_override("font_size",16)
		button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		button.focus_mode=FOCUS_ALL
		add_child(button)
	_finish()

func _listen() -> void:
	listening=true
	set_process_input(true)
	bind_button.text="Press middle or a side button"
	bind_button.tooltip_text="Press Esc or click to cancel."
	bind_button.accessibility_name=bind_button.text
	reset.text="Cancel"
	reset.tooltip_text="Keep your current binding."
	reset.show()

func _finish() -> void:
	listening=false
	set_process_input(false)
	bind_button.text=BUTTONS.get(game.profile.tonic_button,"Middle or Side 2")
	bind_button.tooltip_text="Change the mouse button for Crimson Tonic. %s always works."%_shortcut
	bind_button.accessibility_name="Crimson Tonic, %s or %s"%[_shortcut,bind_button.text]
	reset.text="Reset"
	reset.tooltip_text="Restore both the middle button and Side 2."
	var custom:bool=game.profile.tonic_button!=DEFAULT
	if not custom and reset.has_focus():bind_button.grab_focus()
	reset.visible=custom

func _reset() -> void:
	if not listening:_save(DEFAULT)
	else:_finish()

func _save(button: int) -> void:
	if button!=game.profile.tonic_button:
		game.profile.tonic_button=button
		game.save()
	_finish()

func _input(event: InputEvent) -> void:
	if not listening or not is_visible_in_tree() or game.hud.page!="pause":return
	if event is InputEventKey and event.pressed:
		get_viewport().set_input_as_handled()
		if event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE:_finish()
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		if BUTTONS.has(event.button_index):_save(event.button_index)
		elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:_finish()
