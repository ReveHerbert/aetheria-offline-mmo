extends VBoxContainer
const SeaRoutes=preload("res://code/sea_routes.gd")

const Journal = preload("res://code/expedition_journal.gd")
const Horizons = preload("res://code/horizon_art.gd")
const IVORY = Color("#e8e7dc")
const SILVER = Color("#cbd8db")
const PEWTER = Color("#9cabb2")
const BRASS = Color("#d9c49b")
const RULE = Color("#405059")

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

func setup(hud) -> void:
	_hud = hud
	_panel = hud.modal
	name = "ExpeditionResult"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",13)
	var game = hud.game
	var victory: bool = game.hp > 0
	var endless: bool = game.endless.active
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
	if endless:
		_build_endless_metrics(details,game)
	else:
		var report:Dictionary=game.passage_report()
		_build_metrics(details,game,report,victory)
		if report.rows.size()==3:
			var legs:=HBoxContainer.new()
			legs.name="VoyageSplits"
			legs.add_theme_constant_override("separation",10)
			details.add_child(legs)
			for row:Dictionary in report.rows:
				var i:int=row.index
				var stamp:=Journal.format_clear_time(row.duration_ms) if row.duration_ms>0 else "—"
				var field:=_metric(legs,["I","II","III"][i]+"   "+String(row.name),stamp,"VoyageLeg%d"%i,BRASS if i==2 else SILVER)
				field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				var caption:=field.get_child(0) as Label
				caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
				caption.tooltip_text=String(row.name)
				field.tooltip_text=String(row.name)
	_text(details,game.meter.summary(),17,Color("#9de0ce"),false,"ResultDamage")
	if not endless and not game.reward_note.is_empty() and game.reward_note != "New personal best":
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
	painting.name="ResultPainting"
	var panorama:=Horizons.painting(game.site)
	painting.modulate = Color.WHITE if victory else Color("#b7c8d4")
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(painting)
	painting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wash:GradientTexture2D
	if panorama:
		Horizons.mount(painting,panorama,.317)
		wash=Horizons.wash(.317)
	else:
		_crop.atlas=load("res://art/passage_lysmer.webp")
		_crop.filter_clip=true
		painting.texture=_crop
		_plate.resized.connect(_crop_plate)
		var gradient:=Gradient.new()
		gradient.offsets=PackedFloat32Array([0.,.31,.53,1.])
		gradient.colors=PackedColorArray([Color("#08121a00"),Color("#08121a00"),Color("#08121ac5"),Color("#08121aef")])
		wash=GradientTexture2D.new()
		wash.gradient=gradient
		wash.fill_from=Vector2(0,.5)
		wash.fill_to=Vector2(1,.5)
	var shade := TextureRect.new()
	shade.texture = wash
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inscription := VBoxContainer.new()
	_plate.add_child(inscription)
	inscription.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if panorama:
		inscription.set_anchor(SIDE_RIGHT,.498,true)
		inscription.offset_left=20
	else:
		inscription.set_anchor(SIDE_LEFT,.51,true)
		inscription.offset_right=-20
	inscription.alignment = BoxContainer.ALIGNMENT_CENTER
	inscription.add_theme_constant_override("separation",3)
	if game.endless.active:
		var tide = game.endless
		var group := _text(inscription,"%d WIZARDS    /    SURVIVAL" % tide.group_size,16,BRASS)
		group.name = "EndlessGroup"
		_text(inscription,"Endless Tide",34,Color("#c5ebe0"),true,"ResultDestination")
		_text(inscription,"The party fell on wave %d" % tide.wave,20,SILVER,false,"ResultOutcome")
		_text(inscription,tide.title(),17,BRASS,false,"EndlessLastWave")
		return
	var kind := "GRAND RAID" if game.toll else "RAID" if game.site in SeaRoutes.RAIDS else "DUNGEON"
	_text(inscription,kind+"    /    "+("HIGH TIDE" if game.high_tide else "STANDARD"),16,BRASS)
	var title := _text(inscription,game.route().name,34,IVORY,true,"ResultDestination")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var outcome := "Expedition complete" if victory else "The party has fallen"
	if game.high_tide and victory: outcome = "High Tide cleared"
	if game.toll:outcome+="    ·    %d/%d Tolls broken"%[game.toll.broken,game.toll.turn]
	_text(inscription,outcome,20,SILVER,false,"ResultOutcome")
	if game.payout_granted:
		var info:String="+%d seasonal XP    ·    %d total"%[game.season.last_gain,game.season.xp]
		if not game.season.saved:info+="    ·    Save failed"
		elif game.free_flight:info+="    ·    Session only"
		elif game.season.last_chest>=0:info+="    ·    New chest!"
		_text(inscription,info,17,Color("#a1e2cf"),false,"ResultSeasonXP")

func _fit_window() -> void:
	if not is_instance_valid(_panel) or _panel.is_queued_for_deletion(): return
	var canvas: Vector2 = _hud.base.size
	var extent := Vector2(minf(900,canvas.x-44),minf(461,canvas.y-40))
	_panel.offset_left = -extent.x*.5
	_panel.offset_right = extent.x*.5
	_panel.offset_top = -extent.y*.5
	_panel.offset_bottom = extent.y*.5
	_plate.custom_minimum_size.y = minf(187,extent.y*.44)

func _crop_plate() -> void:
	if _plate.size.x <= 0 or _plate.size.y <= 0: return
	var source := _crop.atlas.get_size()
	var cover_scale := maxf(_plate.size.x/source.x,_plate.size.y/source.y)
	var visible_source := _plate.size/cover_scale
	# Keep the dragon's eye in the same position as the plate resizes.
	_crop.region = Rect2((source-visible_source)*Vector2(.2,.25),visible_source)

func _build_endless_metrics(parent: Control, game) -> void:
	var tide = game.endless
	var best := int(game.profile.get("endless_best20" if tide.group_size==20 else "endless_best",0))
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation",20)
	parent.add_child(metrics)
	_metric(metrics,"Waves cleared",str(tide.cleared),"ResultClears",IVORY)
	_metric(metrics,"Personal best",str(best),"ResultBest",BRASS)
	_metric(metrics,"Time survived",Journal.format_clear_time(roundi(game.run_clock*1000.)),"ResultRunTime",SILVER)
	var xp := "+%d seasonal XP this run    ·    %d total" % [tide.earned,game.season.xp]
	if game.free_flight: xp += "    ·    Session only"
	elif not game.season.saved: xp += "    ·    Save failed"
	_text(parent,xp,18,Color("#b7e9d8"),false,"ResultSeasonXP")

func _build_metrics(parent: Control, game, report: Dictionary, victory: bool) -> void:
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation",20)
	parent.add_child(metrics)
	var best := int(report.best_ms)
	var previous := int(report.previous_best_ms)
	var clock_caption := "Clear time" if victory else "Attempt time"
	if report.new_best:
		clock_caption += "   ·   New best" if previous>0 else "   ·   First record"
	_metric(metrics,clock_caption,Journal.format_clear_time(report.elapsed_ms),"ResultRunTime",BRASS if report.new_best else IVORY)
	var best_field := _metric(metrics,"Personal best",Journal.format_clear_time(best) if best>0 else "—","ResultBest",BRASS)
	best_field.visible = not report.new_best
	if report.new_best and previous>0:
		_metric(metrics,"Previous best",Journal.format_clear_time(previous),"ResultPriorBest",SILVER)
	if victory and previous>0:
		var delta := int(report.elapsed_ms)-previous
		var difference := "Matched"
		if delta!=0:
			var margin := Journal.format_clear_time(absi(delta)) if absi(delta)>=10 else "<0.01 s"
			difference = margin+(" faster" if delta<0 else " slower")
		_metric(metrics,"Against previous best",difference,"ResultComparison",SILVER)
	if game.high_tide:
		_metric(metrics,"High Tide clears",str(int(game.tide_record(game.site).clears)),"ResultClears",SILVER)
	else:
		_metric(metrics,"Standard clears",str(int(game.profile.clears.get(str(game.site),0))),"ResultClears",SILVER)

func _metric(parent: Control, caption: String, value: String, id: String, tint: Color) -> VBoxContainer:
	var field := VBoxContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_constant_override("separation",1)
	parent.add_child(field)
	_text(field,caption,16,PEWTER)
	_text(field,value,24,tint,true,id)
	return field

func _build_actions(game, victory: bool) -> void:
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	add_child(actions)
	var leave := _action(actions,"ReturnToLysmer","College    Esc",game.city)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_child(spacer)
	if game.endless.active:
		var again := _action(actions,"RetryExpedition","Retry    R",game.endless.start.bind(game,game.endless.group_size))
		again.tooltip_text = "Start a new Endless Tide run with %d wizards." % game.endless.group_size
		again.add_theme_stylebox_override("normal",_hud.style(Color("#173a43"),Color("#7dbeb4")))
		_connect_actions([leave,again])
		return
	var journal := _action(actions,"ResultJournal","Instances    "+game.key_label(KEY_I),_hud.open_result_journal)
	journal.tooltip_text = "Choose a dungeon or raid. Press Esc to return to this result."
	var caption := "Play again" if victory else "Retry"
	var retry := _action(actions,"RetryExpedition",caption+"    R",game.join.bind(game.site,game.high_tide,game.toll!=null))
	retry.add_theme_stylebox_override("normal",_hud.style(Color("#25343c"),Color("#9a907a")))
	var stops := [leave,journal,retry]
	var next_id: int = game.next_expedition()
	if victory and next_id>=0:
		var next := _action(actions,"NextExpedition","Next raid    N" if game.site in SeaRoutes.RAIDS else "Next dungeon    N",game.chain_expedition)
		next.tooltip_text = game.routes[next_id].name + ("   ·   High Tide" if game.high_tide else "")
		next.add_theme_stylebox_override("normal",_hud.style(Color("#173a43"),Color("#7dbeb4")))
		stops.append(next)
	_connect_actions(stops)

func _connect_actions(stops: Array) -> void:
	for i in stops.size():
		stops[i].focus_next = stops[i].get_path_to(stops[(i+1)%stops.size()])
		stops[i].focus_previous = stops[i].get_path_to(stops[posmod(i-1,stops.size())])
	_focus_initial.call_deferred(stops[0])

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
