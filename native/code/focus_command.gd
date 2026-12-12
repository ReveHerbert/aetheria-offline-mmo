extends BaseButton

const INSIGNIA = preload("res://art/focus_insignia.webp")
const IVORY := Color("#e5decf")
const PEWTER := Color("#aab8bf")
const SILVER := Color("#c1d5df")
const BRONZE := Color("#928674")
var heading: Font
var body: Font
var caption := ""
var details: Dictionary = {}
var _reading: Array = []
var _target_line := TextLine.new()
var _rail := 0

func _ready() -> void:
	for event in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up]:
		event.connect(queue_redraw)
	_target_line.width = 157
	_target_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _get_tooltip(_at:Vector2) -> String:
	return ""

func update_command(game, editing:bool) -> void:
	var order = game.focus_order
	var current:Dictionary = order.target
	var selected:Dictionary = game.selected_enemy
	var selected_name := str(selected.get("tag","")) if order.valid_enemy(game,selected) else ""
	var called_name := str(current.get("tag",""))
	var release := not current.is_empty() and (is_same(current,selected) or selected_name.is_empty())
	var has_fighter:bool = editing or order.has_fighter(game)
	var allowed:bool = order.can_issue(game) and (release or (has_fighter and not selected_name.is_empty()))
	var remaining := roundi(198.*order.remaining/order.DURATION)
	if _rail != remaining:
		_rail = remaining
		queue_redraw()
	var reading := [selected_name,called_name,release,allowed,has_fighter,editing,game.rally.mode]
	if reading == _reading: return
	_reading = reading
	disabled = not allowed or editing
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	var line := selected_name
	var state := selected_name
	var instruction := "Your companions prioritize this enemy for eight seconds. You can select another target for your own spells."
	if release:
		caption = "Release focus"
		line = called_name
		state = "Party target · " + called_name
		instruction = "Click or press V to release the party from this target."
	elif not called_name.is_empty():
		caption = "Transfer focus"
		state = "Party target · " + called_name
		instruction = "Click or press V to move the order to %s for eight seconds." % selected_name
	else:
		caption = "Focus fire"
		if selected_name.is_empty():
			line = "Select an enemy"
			state = "No target selected"
			instruction = "Select an enemy with Tab or a left click. Click this order or press V to direct the party's attacks for eight seconds."
	if not has_fighter and not release:
		line = "No companions standing"
		state = line
		instruction = "Revive a companion before calling a target."
	if game.rally.mode == "preview":
		line = "Placing rally standard"
		state = "Rally order in progress"
		instruction = "Place or cancel the rally standard before issuing another command."
	_target_line.clear()
	_target_line.add_string(line,body,15)
	details = {"title":"Focus fire","binding":"V","state":state,"ready":not disabled,"description":instruction}
	accessibility_name = caption + " [V]"
	accessibility_description = state + ". " + instruction
	queue_redraw()

func _draw() -> void:
	if caption.is_empty(): return
	var over := not disabled and (is_hovered() or has_focus())
	var active := _rail > 0
	var rim := SILVER if active else BRONZE
	var edge := rim if over or active else Color("#5d6465")
	var outline := PackedVector2Array([Vector2(0,0),Vector2(200,0),Vector2(207,7),Vector2(207,38),Vector2(0,38)])
	draw_colored_polygon(outline,Color("#24313af8") if over else Color("#131c24f5"))
	draw_polyline(outline+PackedVector2Array([outline[0]]),edge,1.,true)
	draw_line(Vector2(2,2),Vector2(198,2), Color(rim,.23),1.)
	draw_texture_rect(INSIGNIA,Rect2(5,3,33,33),false,Color("#8c989e") if disabled else Color.WHITE)
	draw_string(body,Vector2(43,17),caption,HORIZONTAL_ALIGNMENT_LEFT,132,17,PEWTER if disabled else IVORY)
	_target_line.draw(get_canvas_item(),Vector2(43,18),SILVER if active else PEWTER)
	var key := Rect2(178,4,21,17)
	draw_rect(key,Color("#273239"))
	draw_rect(key,edge.darkened(.24),false,1.)
	draw_string(heading,key.position+Vector2(0,13),"V",HORIZONTAL_ALIGNMENT_CENTER,key.size.x,13,IVORY)
	if active:
		draw_line(Vector2(4,36),Vector2(4+_rail,36),SILVER.darkened(.15),1.5)
