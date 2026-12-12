extends Control

const REGIONS := ["party", "boss", "objective", "belt"]
const CAPTIONS := {
	"party": "Party frames", "boss": "Boss & alerts",
	"objective": "Objective", "belt": "Action bar",
}
const BONE := Color("#e6dfce")
const PEWTER := Color("#adbac0")
const BRASS := Color("#c0ab82")
const ICE := Color("#a3c7c9")

var draft: Dictionary
var selected := "party"
var _saved: Dictionary
var _hud
var _combat
var _on_apply: Callable
var _on_cancel: Callable
var _finished := false
var _dragging := false
var _drag_changed := false
var _grab_offset := Vector2.ZERO
var _grab_at := Vector2.ZERO
var _hovered := ""
var _dock_right := true
var _panel := PanelContainer.new()
var _dock := Button.new()
var _chart := Control.new()
var _position_label: Label
var _hint: Label
var _select_help:Label
var _failed:=false
var _input_mode:=""
var _choices := {}
var _tabs := {}

func setup(hud, combat, saved: Dictionary, on_apply: Callable, on_cancel: Callable) -> void:
	name = "HudLayoutEditor"
	_hud = hud
	_combat = combat
	_saved = saved.duplicate(true)
	draft = _saved.duplicate(true)
	_on_apply = on_apply
	_on_cancel = on_cancel
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_panel()
	resized.connect(_fit)
	_combat.resized.connect(_refresh)
	_fit()
	select_region("party")
	_device_hints()

func _metal(bg: Color, edge: Color, inset: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_content_margin_all(inset)
	return s

func _row(parent: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row

func _column(parent: Control, gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	parent.add_child(column)
	return column

func _caption(parent: Control, caption: String, height: int, heading := false, tint := BONE) -> Label:
	var label: Label = _hud.label(caption, height, heading, tint)
	parent.add_child(label)
	return label

func _rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = Color("#596268")
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func _button(button: Button, key: String, caption: String, action: Callable, primary := false) -> Button:
	button.name = key
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", _hud.words)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", BONE if primary else PEWTER)
	button.add_theme_color_override("font_hover_color", Color("#fff4d8"))
	button.add_theme_stylebox_override("normal", _metal(Color("#29414a") if primary else Color("#142029"), BRASS.darkened(.24) if primary else Color("#42535b"), 5))
	button.add_theme_stylebox_override("hover", _metal(Color("#2a3940"), BRASS, 5))
	button.add_theme_stylebox_override("pressed", _metal(Color("#30474d"), ICE, 5))
	button.pressed.connect(action)
	return button

func _build_panel() -> void:
	_panel.name = "LayoutTools"
	var skin := _metal(Color("#0c171ef8"), Color("#78776a"), 14)
	skin.border_width_top = 2
	skin.shadow_color = Color("#02080ab0")
	skin.shadow_size = 5
	_panel.add_theme_stylebox_override("panel", skin)
	add_child(_panel)
	var body := _column(_panel, 9)
	var plate := Control.new()
	plate.custom_minimum_size.y = 59
	plate.clip_contents = true
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(plate)
	var artwork := TextureRect.new()
	artwork.texture = load("res://art/cartographer_plate.webp")
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(artwork)
	artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var header := _row(plate, 8)
	header.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	header.offset_left = 6.
	header.offset_right = -4.
	var titles := _column(header, 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	_caption(titles, "Interface layout", 22, true)
	_caption(titles, "Combat preview" if _hud.game.town else "Encounter paused", 14, false, Color("#cad6d5"))
	header.add_child(_button(_dock, "DockPanel", "", _switch_dock))
	_dock.custom_minimum_size = Vector2(30, 26)
	_dock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dock.add_theme_font_size_override("font_size", 18)
	_rule(body)
	var navigator := _row(body, 11)
	var map_column := _column(navigator, 5)
	map_column.alignment = BoxContainer.ALIGNMENT_CENTER
	map_column.custom_minimum_size.x = 109
	_chart.name = "LayoutOverview"
	_chart.custom_minimum_size = Vector2(109, 67)
	_chart.mouse_filter = Control.MOUSE_FILTER_STOP
	_chart.tooltip_text = "Positions of the four combat frames"
	map_column.add_child(_chart)
	_chart.draw.connect(_draw_chart)
	_chart.gui_input.connect(_chart_input)
	_position_label = _caption(map_column, "", 14, false, PEWTER)
	_position_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var frame_choices := _column(navigator, 2)
	frame_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id: String in REGIONS:
		var choice := _button(Button.new(), "Region" + id.capitalize(), CAPTIONS[id], select_region.bind(id))
		choice.custom_minimum_size.x = 134
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		frame_choices.add_child(choice)
		_choices[id] = choice
	_rule(body)
	_hint = _caption(body, "Drag a frame or move it with the arrow keys.", 15)
	_select_help=_caption(body, "Tab selects   ·   Shift + arrows move 10 px", 14, false, PEWTER)
	var reset := _button(Button.new(), "RestoreDefaults", "Restore defaults", restore_defaults)
	reset.tooltip_text = "Restore the original frame positions (Delete)"
	body.add_child(reset)
	var footer := _row(body, 7)
	var apply := _button(Button.new(), "ApplyLayout", "Apply", apply_layout, true)
	apply.tooltip_text = "Apply for this session only (Enter)" if _hud.game.get("free_flight")==true else "Save this combat layout (Enter)"
	var cancel := _button(Button.new(), "CancelLayout", "Cancel", cancel_layout)
	cancel.tooltip_text = "Discard changes (Esc)"
	for button in [apply, cancel]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_child(button)

func _switch_dock() -> void:
	_dock_right = not _dock_right
	_fit()

func _fit() -> void:
	if not is_inside_tree():return
	var extent := _panel.get_combined_minimum_size().ceil()
	_panel.size = extent
	_panel.position = Vector2(maxf(size.x - extent.x - 18., 0.) if _dock_right else 18., maxf((size.y - extent.y) * .5, 0.)).round()
	_dock.text = "←" if _dock_right else "→"
	_dock.tooltip_text = "Move these controls to the %s (Home)" % ("left" if _dock_right else "right")
	_refresh()

func select_region(id: String) -> void:
	if not CAPTIONS.has(id):
		return
	selected = id
	for key in _choices:
		var choice: Button = _choices[key]
		var active: bool = key == selected
		var s := _metal(Color("#263a41") if active else Color("#121f2600"), BRASS if active else Color("#35454d"), 4)
		s.set_border_width_all(0)
		s.border_width_left = 3 if active else 1
		s.content_margin_left = 9
		choice.add_theme_stylebox_override("normal", s)
		choice.add_theme_color_override("font_color", BONE if active else PEWTER)
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(_position_label):
		return
	var position_px: Vector2i = Vector2i(_combat.region_rect(selected).position.round())
	_position_label.text = "X %d   Y %d" % [position_px.x, position_px.y]
	_arrange_tabs()
	_chart.queue_redraw()
	queue_redraw()

func _place(origin: Vector2) -> void:
	draft[selected] = _combat.set_region_origin(selected, origin)
	_refresh()

func nudge(delta: Vector2) -> void:
	var box: Rect2 = _combat.region_rect(selected)
	_place(box.position + delta)

func restore_defaults() -> void:
	draft.clear()
	_combat.set_layout(draft)
	_refresh()

func apply_layout() -> void:
	if _finished:
		return
	_finished = true
	var saved = _on_apply.call(draft.duplicate(true))
	if saved is bool and not saved:
		_finished = false
		_failed=true
		_input_mode=""
		_device_hints()
		_hint.add_theme_color_override("font_color", Color("#ffda92"))

func cancel_layout() -> void:
	if _finished:
		return
	_finished = true
	_combat.set_layout(_saved)
	_on_cancel.call()

func _in_combat_space(point: Vector2) -> Vector2:
	return _combat.get_global_transform_with_canvas().affine_inverse() * (get_global_transform_with_canvas() * point)

func _local_box(id: String) -> Rect2:
	var transform_to_overlay: Transform2D = get_global_transform_with_canvas().affine_inverse() * _combat.get_global_transform_with_canvas()
	return transform_to_overlay * Rect2(_combat.region_rect(id))

func _selection_order() -> Array:
	var order := REGIONS.duplicate()
	order.erase(selected)
	order.push_front(selected)
	return order

func _arrange_tabs() -> void:
	_tabs.clear()
	var boxes := {}
	var blocked: Array[Rect2] = [_panel.get_rect().grow(4.)]
	for id: String in REGIONS:
		boxes[id] = _local_box(id)
	for id: String in _selection_order():
		var width: float = ceilf(_hud.words.get_string_size(CAPTIONS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 35.
		var tab := _find_tab(boxes[id], Vector2(width, 21.), boxes, blocked)
		_tabs[id] = tab
		blocked.append(tab.grow(3.))

func _find_tab(box: Rect2, extent: Vector2, boxes: Dictionary, blocked: Array[Rect2]) -> Rect2:
	var screen := Rect2(Vector2(2., 2.), size - Vector2(4., 4.))
	var center := box.get_center()
	var across := center.x - extent.x * .5
	var down := center.y - extent.y * .5
	var candidates := PackedVector2Array()
	for x in [across, box.position.x, box.end.x - extent.x]:
		candidates.append(Vector2(x, box.position.y - extent.y - 3.))
		candidates.append(Vector2(x, box.end.y + 3.))
	for y in [down, box.position.y, box.end.y - extent.y]:
		candidates.append(Vector2(box.position.x - extent.x - 3., y))
		candidates.append(Vector2(box.end.x + 3., y))
	# A frame can lie entirely under the tool panel. In that case attach its
	# tab to the nearest unoccupied part of the screen and draw a leader.
	var panel := _panel.get_rect()
	candidates.append(Vector2(panel.position.x - extent.x - 7., down))
	candidates.append(Vector2(panel.end.x + 7., down))
	var best := Rect2()
	var lowest_cost := INF
	for at in candidates:
		var fit := at.clamp(screen.position, (screen.end - extent).max(screen.position)).round()
		var candidate := Rect2(fit, extent)
		if blocked.any(func(b: Rect2): return b.intersects(candidate)):
			continue
		var cost := fit.distance_to(at.round())
		for region: Rect2 in boxes.values():
			cost += candidate.intersection(region).get_area()
		if cost < lowest_cost:
			lowest_cost = cost
			best = candidate
		if cost == 0.:
			break
	if best.has_area():
		return best
	for y in range(3, maxi(4, int(size.y - extent.y)), int(extent.y + 4.)):
		for x in range(3, maxi(4, int(size.x - extent.x)), int(extent.x + 4.)):
			var spare := Rect2(Vector2(x, y), extent)
			if not blocked.any(func(b: Rect2): return b.intersects(spare)):
				return spare
	return Rect2(screen.position, extent)

func _pick(point: Vector2) -> String:
	var order := _selection_order()
	for id: String in order:
		if _tabs.has(id) and _tabs[id].has_point(point):
			return id
	for id: String in order:
		if _local_box(id).has_point(point):
			return id
	return ""

func _gui_input(event: InputEvent) -> void:
	if _finished:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var hit := _pick(event.position)
			if not hit.is_empty():
				select_region(hit)
				_grab_at = event.position
				_grab_offset = _in_combat_space(event.position) - _combat.region_rect(hit).position
				_dragging = true
				_drag_changed = false
				mouse_default_cursor_shape = Control.CURSOR_DRAG
		else:
			if _dragging and _drag_changed:
				_place(_in_combat_space(event.position) - _grab_offset)
			_dragging = false
			_hover(event.position)
		accept_event()
	elif event is InputEventMouseMotion:
		if _dragging:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_drag_changed = _drag_changed or event.position.distance_to(_grab_at) >= 2.
				if _drag_changed:
					_place(_in_combat_space(event.position) - _grab_offset)
			else:
				_dragging = false
		if not _dragging:
			_hover(event.position)
		accept_event()
	elif event is InputEventMouseButton:
		accept_event()

func _hover(point: Vector2) -> void:
	var hit := _pick(point)
	if _hovered != hit:
		_hovered = hit
		queue_redraw()
	mouse_default_cursor_shape = Control.CURSOR_MOVE if not hit.is_empty() else Control.CURSOR_ARROW

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _finished or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed:
		return
	var code: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	var directions := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}
	if directions.has(code):
		nudge(directions[code] * (10. if event.shift_pressed else 1.))
	elif not event.echo:
		match code:
			KEY_ESCAPE: cancel_layout()
			KEY_ENTER, KEY_KP_ENTER: apply_layout()
			KEY_HOME: _switch_dock()
			KEY_DELETE: restore_defaults()
			KEY_TAB:
				var step := -1 if event.shift_pressed else 1
				select_region(REGIONS[posmod(REGIONS.find(selected) + step, REGIONS.size())])

func _chart_rect() -> Rect2:
	var logical: Vector2 = _combat.size
	var factor := minf((_chart.size.x - 8.) / maxf(logical.x, 1.), (_chart.size.y - 8.) / maxf(logical.y, 1.))
	var extent := logical * factor
	return Rect2(((_chart.size - extent) * .5).round(), extent)

func _draw_chart() -> void:
	var area := _chart_rect()
	_chart.draw_rect(area.grow(3.), Color("#27353c"))
	_chart.draw_rect(area, Color("#0c1419"))
	_chart.draw_rect(area, Color("#677276"), false, 1.)
	var center := area.get_center()
	_chart.draw_line(Vector2(area.position.x, center.y), Vector2(area.end.x, center.y), Color("#4b636855"), 1.)
	_chart.draw_line(Vector2(center.x, area.position.y), Vector2(center.x, area.end.y), Color("#4b636855"), 1.)
	for id: String in REGIONS:
		var box: Rect2 = _combat.region_rect(id)
		var footprint := Rect2(area.position + box.position / _combat.size * area.size, box.size / _combat.size * area.size)
		_chart.draw_rect(footprint, Color("#8f8067") if id == selected else Color("#52646c"))
		if id == selected:
			_chart.draw_rect(footprint, BRASS, false, 1.)

func _chart_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var area := _chart_rect()
		if area.has_point(event.position):
			var at: Vector2 = (event.position - area.position) / area.size * _combat.size
			for id: String in REGIONS:
				if _combat.region_rect(id).has_point(at):
					select_region(id)
					break
		_chart.accept_event()

func _draw() -> void:
	if not is_instance_valid(_combat):
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#07101b30"))
	var center := (size * .5).round()
	# These edge ticks keep the screen center visible while positioning a frame.
	for direction in [-1., 1.]:
		var edge := Vector2(center.x, 3. if direction < 0. else size.y - 3.)
		draw_line(edge, edge - Vector2(0., direction * 11.), PEWTER, 1.)
		edge = Vector2(3. if direction < 0. else size.x - 3., center.y)
		draw_line(edge, edge - Vector2(direction * 11., 0.), PEWTER, 1.)
	for id: String in REGIONS:
		if id != selected:
			_draw_frame(id)
	_draw_frame(selected)
	for id: String in REGIONS:
		if _tabs.has(id):
			_draw_tab(id, _tabs[id])

func _draw_frame(id: String) -> void:
	var box := _local_box(id)
	var active := id == selected
	var tint := BRASS if active else ICE if id == _hovered else Color("#92afb4")
	draw_rect(box, Color("#254c5e19") if active else Color("#1423330d"))
	draw_rect(box, Color("#081016ab"), false, 3.)
	draw_rect(box, Color(tint, .80 if active else .52), false, 1.)
	for dx in [0., 1.]:
		for dy in [0., 1.]:
			var corner := box.position + box.size * Vector2(dx, dy)
			draw_line(corner, corner + Vector2(9. if dx == 0. else -9., 0.), tint, 2.)
			draw_line(corner, corner + Vector2(0., 9. if dy == 0. else -9.), tint, 2.)

func _draw_tab(id: String, tag: Rect2) -> void:
	var active := id == selected
	var tint := BRASS if active else ICE if id == _hovered else Color("#92afb4")
	var box := _local_box(id)
	var on_frame := tag.get_center().clamp(box.position, box.end)
	var on_tab := on_frame.clamp(tag.position, tag.end)
	if on_frame.distance_to(on_tab) > 5.:
		draw_line(on_frame, on_tab, Color(tint, .65), 1., true)
	draw_rect(tag, Color("#122129f4"))
	draw_rect(tag, Color(tint, .7), false, 1.)
	for i in 3:
		var tick := tag.position + Vector2(7.5 + 2.8*i, 7.)
		draw_line(tick, tick + Vector2(0., 7.), tint, 1.)
	draw_string(_hud.words, tag.position + Vector2(21., 15.), CAPTIONS[id], HORIZONTAL_ALIGNMENT_LEFT, tag.size.x - 24., 15, BONE if active else PEWTER)

func _process(_dt):
	if is_visible_in_tree() and not _finished:_device_hints()

func _device_hints():
	var pad=_hud.game.get("harbor_pad")
	var mode:String=pad.menu_keys()[0] if pad and pad.using_pad else "keyboard"
	if mode==_input_mode:return
	_input_mode=mode
	_fit.call_deferred()
	if mode=="keyboard":
		_hint.text="Save failed. Press Enter to retry." if _failed else "Drag a frame or move it with the arrow keys."
		_select_help.text="Tab selects   ·   Shift + arrows move 10 px"
	else:
		var labels:Array=pad.menu_keys()
		var keys:Array=pad.bindings()
		_hint.text="Save failed. Press %s to retry."%mode if _failed else "%s / %s   Frame    ·    D-pad   Move"%[keys[3],keys[4]]
		_select_help.text="%s   Apply    %s   Back    Hold %s   ×10"%[mode,labels[1],labels[3]]

func pad_button(code:int,fast:bool):
	if _finished:return
	_device_hints()
	var directions:={JOY_BUTTON_DPAD_LEFT:Vector2.LEFT,JOY_BUTTON_DPAD_RIGHT:Vector2.RIGHT,
		JOY_BUTTON_DPAD_UP:Vector2.UP,JOY_BUTTON_DPAD_DOWN:Vector2.DOWN}
	if directions.has(code):
		nudge(directions[code]*(10. if fast else 1.))
	elif code==JOY_BUTTON_B:cancel_layout()
	elif code==JOY_BUTTON_A:apply_layout()
	elif code in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		var step:=1 if code==JOY_BUTTON_RIGHT_SHOULDER else -1
		select_region(REGIONS[posmod(REGIONS.find(selected)+step,REGIONS.size())])
