extends BaseButton

const INSIGNIA = preload("res://art/focus_insignia.webp")
const Stamp = preload("res://code/party_order_stamp.gd")
const PEWTER := Color("#aab8bf")
const SILVER := Color("#c1d5df")
const BRONZE := Color("#928674")
var heading: Font
var body: Font
var caption := ""
var details: Dictionary = {}
var _reading: Array = []
var active_target := ""
var _rail := 0

func _ready() -> void:
	for event in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up]:
		event.connect(queue_redraw)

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
	var remaining := roundi((size.x-8.)*clampf(order.remaining/order.DURATION,0.,1.))
	if _rail != remaining:
		_rail = remaining
		queue_redraw()
	var binding: String = game.key_label(KEY_V) if game is Object and game.has_method("key_label") else "V"
	var reading := [selected_name,called_name,release,allowed,has_fighter,editing,game.rally.mode,binding]
	if reading == _reading: return
	_reading = reading
	disabled = not allowed or editing
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	active_target = called_name
	var state := selected_name
	var instruction := "Your companions prioritize this enemy for eight seconds. You can select another target for your own spells."
	if release:
		caption = "Release focus"
		state = "Party target · " + called_name
		instruction = "Click or press %s to release the party from this target." % binding
	elif not called_name.is_empty():
		caption = "Transfer focus"
		state = "Party target · " + called_name
		instruction = "Click or press %s to move the order to %s for eight seconds." % [binding,selected_name]
	else:
		caption = "Focus fire"
		if selected_name.is_empty():
			state = "No target selected"
			instruction = "Select an enemy with Tab or right-click. Click this order or press %s to direct the party's attacks for eight seconds." % binding
	if not has_fighter and not release:
		state = "No companions standing"
		instruction = "Revive a companion before calling a target."
	if game.rally.mode == "preview":
		state = "Rally order in progress"
		instruction = "Place or cancel the rally beacon before issuing another command."
	details = {"title":"Focus fire","binding":binding,"state":state,"ready":not disabled,"description":instruction}
	accessibility_name = caption + " [%s]" % binding
	accessibility_description = state + ". " + instruction
	queue_redraw()

func _draw() -> void:
	if caption.is_empty(): return
	var active := not active_target.is_empty()
	var verb := "Release" if caption == "Release focus" else "Transfer" if caption == "Transfer focus" else "Focus"
	Stamp.draw(self,heading,body,details.binding,verb,SILVER if active else BRONZE,active)
	draw_texture_rect(INSIGNIA,Rect2(25,4,21,21),false,PEWTER if disabled else Color.WHITE)
	if _rail > 0:
		draw_line(Vector2(4,26),Vector2(4+_rail,26),SILVER,1.5)
