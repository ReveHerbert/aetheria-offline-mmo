extends VBoxContainer

const Journal = preload("res://code/expedition_journal.gd")
const HARBOR = preload("res://art/passage_lysmer.webp")
const IVORY = Color("#e8e7dc")
const SILVER = Color("#cbd8db")
const PEWTER = Color("#9cabb2")
const BRASS = Color("#d9c49b")
const FADED = Color("#8d9aa2")
const WARM = Color("#d7ad99")
const RULE = Color("#405059")
const STATE_WIDTH = 106
const TIME_WIDTH = 126

class MetalCorners extends Node2D:
	# Hammered L plates sit inside the panel's original border.
	func _draw() -> void:
		var frame := get_parent() as PanelContainer
		var extent := frame.size
		var bracket := PackedVector2Array([Vector2(0,0),Vector2(47,0),Vector2(42,3),
			Vector2(12,4),Vector2(6,8),Vector2(4,15),Vector2(3,32),Vector2(0,37)])
		var bevel := PackedVector2Array([Vector2(0,37),Vector2(0,0),Vector2(47,0)])
		var engraving := PackedVector2Array([Vector2(3,23),Vector2(5,9),Vector2(11,4),Vector2(34,2)])
		for direction: Vector2 in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			var corner := Vector2(2 if direction.x>0 else extent.x-2,2 if direction.y>0 else extent.y-2)
			draw_set_transform(corner,0,direction)
			draw_colored_polygon(bracket,Color("#3c4c54"))
			draw_polyline(bevel,Color("#89969a"),1,true)
			draw_polyline(engraving,Color("#202d34"),1,true)
			draw_line(Vector2(13,2),Vector2(38,1),Color("#677982"),1,true)
			draw_circle(Vector2(4,4),1.7,Color("#192932"),true,-1,true)
			draw_circle(Vector2(3.8,3.8),.9,Color("#baa685"),true,-1,true)

var _hud
var _panel: PanelContainer
var _plate := Control.new()
var _crop := AtlasTexture.new()
var _chambers := 0

func setup(hud) -> void:
	_hud = hud
	_panel = hud.modal
	name = "ExpeditionResult"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",13)
	var game = hud.game
	var victory: bool = game.hp > 0
	var report: Dictionary = game.passage_report()
	_chambers = report.rows.size()
	var trim := MetalCorners.new()
	_panel.add_child(trim)
	_panel.move_child(trim,0)
	_panel.resized.connect(trim.queue_redraw)
	_build_plate(game,victory)
	var scroll := ScrollContainer.new()
	scroll.name = "PassageDetails"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.focus_mode = Control.FOCUS_NONE
	add_child(scroll)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation",10)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(details)
	_build_metrics(details,game,report,victory)
	_rule(details)
	_build_ledger(details,report.rows)
	if not game.reward_note.is_empty() and game.reward_note != "New personal best":
		var reward := _text(details,game.reward_note,17,BRASS,false,"ResultReward")
		reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule(self)
	_build_actions(game,victory)
	hud.base.resized.connect(_fit_window)
	_fit_window()

func _text(parent: Control, value: String, pixels: int, tint: Color, heading := false, id := "") -> Label:
	var label: Label = _hud.label(value,pixels,heading,tint)
	if not id.is_empty(): label.name = id
	parent.add_child(label)
	return label

func _rule(parent: Control) -> void:
	var rule := ColorRect.new()
	rule.color = RULE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 1
	parent.add_child(rule)

func _build_plate(game, victory: bool) -> void:
	_plate.name = "PassagePlate"
	_plate.clip_contents = true
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	var painting := TextureRect.new()
	_crop.atlas = HARBOR
	_crop.filter_clip = true
	painting.texture = _crop
	painting.modulate = Color.WHITE if victory else Color("#b7c8d4")
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(painting)
	painting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_plate.resized.connect(_crop_plate)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.31,0.53,1.0])
	gradient.colors = PackedColorArray([Color("#08121a00"),Color("#08121a00"),Color("#08121ac5"),Color("#08121aef")])
	var wash := GradientTexture2D.new()
	wash.gradient = gradient
	wash.fill_from = Vector2(0,.5)
	wash.fill_to = Vector2(1,.5)
	var shade := TextureRect.new()
	shade.texture = wash
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inscription := VBoxContainer.new()
	_plate.add_child(inscription)
	inscription.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inscription.anchor_left = .51
	inscription.offset_right = -20
	inscription.alignment = BoxContainer.ALIGNMENT_CENTER
	inscription.add_theme_constant_override("separation",3)
	var kind := "RAID" if game.site>=10 else "DUNGEON"
	_text(inscription,kind+"    /    "+("HIGH TIDE" if game.high_tide else "STANDARD"),16,BRASS)
	var title := _text(inscription,game.route().name,34,IVORY,true,"ResultDestination")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var outcome := "Expedition complete" if victory else "The party has fallen"
	if game.high_tide and victory: outcome = "High Tide cleared"
	_text(inscription,outcome,20,SILVER if victory else WARM,false,"ResultOutcome")

func _fit_window() -> void:
	if not is_instance_valid(_panel) or _panel.is_queued_for_deletion(): return
	var canvas: Vector2 = _hud.base.size
	var height := 530 if _chambers==1 else 605+(_chambers-1)*34
	var extent := Vector2(minf(985,canvas.x-44),minf(height,canvas.y-40))
	_panel.offset_left = -extent.x*.5
	_panel.offset_right = extent.x*.5
	_panel.offset_top = -extent.y*.5
	_panel.offset_bottom = extent.y*.5
	_plate.custom_minimum_size.y = minf(198 if _chambers==1 else 220,extent.y*.38)

func _crop_plate() -> void:
	if _plate.size.x <= 0 or _plate.size.y <= 0: return
	var source := HARBOR.get_size()
	var cover_scale := maxf(_plate.size.x/source.x,_plate.size.y/source.y)
	var visible_source := _plate.size/cover_scale
	# Keep the dragon's eye in the same position as the plate resizes.
	_crop.region = Rect2((source-visible_source)*Vector2(.2,.25),visible_source)

func _build_metrics(parent: Control, game, report: Dictionary, victory: bool) -> void:
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation",20)
	parent.add_child(metrics)
	var best := int(report.best_ms)
	var previous := int(report.previous_best_ms)
	var legacy: bool = report.legacy_reference
	var clock_caption := "Clear time" if victory else "Attempt time"
	if report.new_best:
		clock_caption += "   ·   New personal best" if previous>0 else "   ·   First personal best"
	_metric(metrics,clock_caption,Journal.format_clear_time(report.elapsed_ms),"ResultRunTime",BRASS if report.new_best else IVORY)
	var best_field := _metric(metrics,"Best with transitions" if legacy else "Personal best",Journal.format_clear_time(best) if best>0 else "—","ResultBest",BRASS)
	best_field.visible = not report.new_best
	if report.new_best and previous>0:
		_metric(metrics,"Previous best with transitions" if legacy else "Previous best",Journal.format_clear_time(previous),"ResultPriorBest",SILVER)
	if victory and previous>0:
		var delta := int(report.comparison_ms)-previous
		var difference := "Matched"
		if delta!=0:
			var margin := Journal.format_clear_time(absi(delta)) if absi(delta)>=10 else "<0.01 s"
			difference = margin+(" faster" if delta<0 else " slower")
		_metric(metrics,"Difference with transitions" if legacy else "Against previous best",difference,"ResultComparison",SILVER)
	if game.high_tide:
		_metric(metrics,"High Tide clears",str(int(game.tide_record(game.site).clears)),"ResultClears",SILVER)

func _metric(parent: Control, caption: String, value: String, id: String, tint: Color) -> VBoxContainer:
	var field := VBoxContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_constant_override("separation",1)
	parent.add_child(field)
	_text(field,caption,16,PEWTER)
	_text(field,value,24,tint,true,id)
	return field

func _build_ledger(parent: Control, rows: Array) -> void:
	var ledger := VBoxContainer.new()
	ledger.add_theme_constant_override("separation",3)
	parent.add_child(ledger)
	var headings := _ledger_line(ledger)
	var chamber := _text(headings,"Chamber",16,PEWTER)
	chamber.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cell(headings,"Outcome",16,PEWTER,STATE_WIDTH,false)
	var current_heading := _cell(headings,"Chamber time",16,PEWTER,TIME_WIDTH,true)
	current_heading.mouse_filter = Control.MOUSE_FILTER_PASS
	current_heading.tooltip_text = "Time spent fighting in this chamber. Travel between chambers is excluded."
	var best_heading := _cell(headings,"Prior best run",16,PEWTER,TIME_WIDTH,true)
	best_heading.mouse_filter = Control.MOUSE_FILTER_PASS
	best_heading.tooltip_text = "Time spent in each chamber during your fastest previous clear on this difficulty."
	for room: Dictionary in rows:
		_rule(ledger)
		var row := _ledger_line(ledger)
		row.name = "ResultSplit%d" % (room.index+1)
		row.custom_minimum_size.y = 32
		var cleared: bool = room.state=="cleared"
		var fallen: bool = room.state=="fallen"
		var tint := SILVER if cleared else (WARM if fallen else FADED)
		var ordinal := _text(row,"%02d" % (room.index+1),16,BRASS)
		ordinal.custom_minimum_size.x = 24
		var title := _text(row,room["name"],18,tint,false,"RoomName")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_cell(row,"Cleared" if cleared else ("Fallen" if fallen else "Unreached"),17,tint,STATE_WIDTH,false,"RoomState")
		var current := Journal.format_clear_time(room.duration_ms) if cleared or fallen else "—"
		_cell(row,current,18,tint,TIME_WIDTH,true,"RoomTime")
		var previous := int(room.previous_duration_ms)
		_cell(row,Journal.format_clear_time(previous) if previous>0 else "—",18,PEWTER,TIME_WIDTH,true,"RoomBest")

func _ledger_line(ledger: VBoxContainer) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",13)
	ledger.add_child(line)
	return line

func _cell(row: HBoxContainer, value: String, pixels: int, tint: Color, width: int, numeric: bool, id := "") -> Label:
	var label := _text(row,value,pixels,tint,false,id)
	label.custom_minimum_size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if numeric else HORIZONTAL_ALIGNMENT_LEFT
	return label

func _build_actions(game, victory: bool) -> void:
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	add_child(actions)
	var leave := _action(actions,"ReturnToLysmer","Return to Lysmer",game.city)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_child(spacer)
	var journal := _action(actions,"ResultJournal","Expedition Journal    J",_hud.open_result_journal)
	journal.tooltip_text = "Choose your next expedition. Closing the journal returns to this result."
	var caption := "Enter again" if victory else "Retry expedition"
	if game.high_tide: caption = "Enter High Tide again" if victory else "Retry High Tide"
	var retry := _action(actions,"RetryExpedition",caption,game.join.bind(game.site,game.high_tide))
	retry.add_theme_stylebox_override("normal",_hud.style(Color("#25343c"),Color("#9a907a")))
	var stops := [leave,journal,retry]
	for i in stops.size():
		stops[i].focus_next = stops[i].get_path_to(stops[(i+1)%stops.size()])
		stops[i].focus_previous = stops[i].get_path_to(stops[posmod(i-1,stops.size())])
	_focus_initial.call_deferred(leave)

func _action(parent: Control, id: String, caption: String, callback: Callable) -> Button:
	var button: Button = _hud.button(caption,callback)
	button.name = id
	button.custom_minimum_size.x = 164
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.focus_mode = Control.FOCUS_ALL
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("#c5d5db")
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus",focus)
	parent.add_child(button)
	return button

func _focus_initial(button: Button) -> void:
	if not button.is_visible_in_tree() or _hud.page!="result" or _hud.modal!=_panel: return
	var current := get_viewport().gui_get_focus_owner()
	if current == null or not is_ancestor_of(current): button.grab_focus()
