extends VBoxContainer

const MAP_ART = "res://art/expedition_journal.png"
const GLASSWATER_ART = "res://art/glasswater_vault.png"
const PassageRecord = preload("res://code/passage_record.gd")
const PARCHMENT = Color("#dce1df")
const PEWTER = Color("#a8b8bf")
const SILVER = Color("#d3c4a4")

var selected_id := 0
var selected_high_tide := false
var _category := -1
var _last := {0:0,10:10}
var _scroll_positions := {}
var _hud
var _game
var _plates: Array[AtlasTexture] = []
var _list := ItemList.new()
var _dungeons := Button.new()
var _raids := Button.new()
var _close := Button.new()
var _enter := Button.new()
var _tide_toggle := CheckButton.new()
var _tide_hint: Label
var _art := TextureRect.new()
var _hero := PanelContainer.new()
var _destination: Label
var _kind: Label
var _lore: Label
var _record: Label
var _tally: Label
var _rewards: Label
var _encounters := VBoxContainer.new()
var _details := ScrollContainer.new()

func setup(hud, initial_high_tide := false) -> void:
	_hud = hud
	_game = hud.game
	name = "ExpeditionJournal"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 13)
	var texture: Texture2D = load(MAP_ART)
	for map in range(6):
		_plates.append(hud.atlas(texture,map,2,3))
	var top := _horizontal(self, 14)
	var title := _text(top,"Expedition Journal",32,true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(_close,"CloseJournal","Close   Esc",_close_journal)
	top.add_child(_close)
	_rule(self)
	var body := _horizontal(self, 22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var index := _vertical(body, 9)
	index.custom_minimum_size.x = 291
	var tabs := _horizontal(index, 6)
	for entry in [[_dungeons,"DungeonTab","Dungeons",0],[_raids,"RaidTab","Raids",10]]:
		var tab: Button = entry[0]
		_button(tab,entry[1],entry[2],select_category.bind(entry[3]))
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
	_setup_list(index)
	_tally = _text(index,"",15,false,PEWTER)
	var right := _vertical(body,10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_setup_hero(right)
	_details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_details)
	var report := _vertical(_details, 7)
	report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lore = _text(report,"",18)
	_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule(report)
	var subhead := _horizontal(report, 10)
	var encounters := _text(subhead,"Encounters",19,true)
	encounters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_record = _text(subhead,"",15,false,PEWTER)
	_record.name = "HighTideRecord"
	_encounters.add_theme_constant_override("separation", 2)
	report.add_child(_encounters)
	_rewards = _text(report,"",15,false,SILVER)
	_rewards.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule(right)
	var mode := _horizontal(right,12)
	_button(_tide_toggle,"HighTideToggle","High Tide",Callable())
	_tide_toggle.custom_minimum_size.x = 143
	_tide_toggle.add_theme_stylebox_override("disabled",_surface("#111920","#35434c",7))
	_tide_toggle.add_theme_color_override("font_disabled_color",Color("#86959d"))
	_tide_toggle.toggled.connect(_set_high_tide)
	mode.add_child(_tide_toggle)
	_tide_hint = _text(mode,"",16,false,PEWTER)
	_tide_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tide_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var foot := _horizontal(right,12)
	var party := _text(foot,"Your Wizard and four AI companions",16,false,PEWTER)
	party.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(_enter,"EnterExpedition","Enter dungeon",_enter_expedition,true)
	_enter.custom_minimum_size.x = 176
	foot.add_child(_enter)
	var stops := [_dungeons,_raids,_list,_tide_toggle,_enter,_close]
	for i in stops.size():
		stops[i].focus_next = stops[i].get_path_to(stops[(i+1)%stops.size()])
		stops[i].focus_previous = stops[i].get_path_to(stops[posmod(i-1,stops.size())])
	var initial: int = clampi(hud.selection,0,_game.routes.size()-1)
	var category := 10 if initial >= 10 else 0
	_last[category] = initial
	select_category(category)
	if initial_high_tide: _set_high_tide(true)
	get_viewport().size_changed.connect(_fit_window)
	_fit_window()
	_focus_initial.call_deferred()

func _focus_initial() -> void:
	if not is_visible_in_tree() or _hud.page != "finder" or not is_instance_valid(_hud.modal): return
	if not _hud.modal.is_ancestor_of(self): return
	var current := get_viewport().gui_get_focus_owner()
	if current == null or not is_ancestor_of(current): _list.grab_focus()

func _horizontal(parent: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",gap)
	parent.add_child(row)
	return row

func _vertical(parent: Control, gap: int) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",gap)
	parent.add_child(col)
	return col

func _text(parent: Control, value: String, pixels: int, heading := false, tint := PARCHMENT) -> Label:
	var label: Label = _hud.label(value,pixels,heading,tint)
	parent.add_child(label)
	return label

func _rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = 1
	line.color = Color("#52646c99")
	parent.add_child(line)

func _surface(bg: String, edge: String, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.border_color = Color(edge)
	s.set_border_width_all(1)
	s.set_content_margin_all(margin)
	return s

func _focus_frame() -> StyleBoxFlat:
	var frame := _surface("#00000000","#b8cad0",0)
	frame.draw_center = false
	frame.set_border_width_all(2)
	return frame

func _button(button: Button, key: String, caption: String, action: Callable, primary := false) -> void:
	button.name = key
	button.text = caption
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_override("font",_hud.words)
	button.add_theme_font_size_override("font_size",17)
	button.add_theme_color_override("font_color",PARCHMENT)
	button.add_theme_stylebox_override("normal",_surface("#293941" if primary else "#141f27","#9b927c" if primary else "#3d5059",7))
	button.add_theme_stylebox_override("hover",_surface("#293d46","#99aab0",7))
	button.add_theme_stylebox_override("pressed",_surface("#34414a","#b2ac98",7))
	button.add_theme_stylebox_override("focus",_focus_frame())
	if action.is_valid(): button.pressed.connect(action)

func _setup_list(parent: Control) -> void:
	_list.name = "Destinations"
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.focus_mode = Control.FOCUS_ALL
	_list.allow_reselect = true
	_list.fixed_icon_size = Vector2i(55,41)
	_list.add_theme_font_override("font",_hud.words)
	_list.add_theme_font_size_override("font_size",17)
	_list.add_theme_constant_override("v_separation",5)
	_list.add_theme_constant_override("icon_margin",9)
	_list.add_theme_stylebox_override("panel",_surface("#0b131a","#394a53",4))
	var chosen := _surface("#263944","#83979c",3)
	chosen.border_width_left = 3
	_list.add_theme_stylebox_override("selected",chosen)
	_list.add_theme_stylebox_override("selected_focus",chosen)
	var focus := _focus_frame()
	focus.set_border_width_all(1)
	focus.border_color = Color("#99adb4")
	_list.add_theme_stylebox_override("focus",focus)
	_list.add_theme_color_override("font_color",PARCHMENT)
	_list.add_theme_color_override("font_selected_color",Color("#faf1db"))
	_list.item_selected.connect(func(row: int): _show_destination(_category+row))
	_list.item_activated.connect(func(row: int): select_destination(_category+row); _enter_expedition())
	parent.add_child(_list)

func _setup_hero(parent: Control) -> void:
	_hero.clip_contents = true
	_hero.add_theme_stylebox_override("panel",_surface("#17212b","#6c7676",1))
	parent.add_child(_hero)
	var layers := Control.new()
	_hero.add_child(layers)
	layers.clip_contents = true
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layers.add_child(_art)
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.42,0.72,1.0])
	gradient.colors = PackedColorArray([Color("#050b120c"),Color("#070d1210"),Color("#07101893"),Color("#071018f6")])
	var ink := GradientTexture2D.new()
	ink.gradient = gradient
	ink.fill_from = Vector2(.5,0)
	ink.fill_to = Vector2(.5,1)
	var shade := TextureRect.new()
	shade.texture = ink
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layers.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var legend := _vertical(layers, 0)
	legend.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	legend.offset_left = 18
	legend.offset_right = -12
	legend.offset_bottom = -9
	legend.alignment = BoxContainer.ALIGNMENT_END
	_kind = _text(legend,"",15,false,Color("#d5d5c7"))
	_destination = _text(legend,"",29,true,Color("#f5f0e2"))
	_destination.name = "DestinationName"
	_destination.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _fit_window() -> void:
	if not is_instance_valid(_hud.modal) or not _hud.modal.is_ancestor_of(self): return
	var canvas: Vector2 = _hud.base.size
	var extent := Vector2(minf(1110,canvas.x-52),minf(690,canvas.y-48))
	_hud.modal.offset_left = -extent.x*.5
	_hud.modal.offset_top = -extent.y*.5
	_hud.modal.offset_right = extent.x*.5
	_hud.modal.offset_bottom = extent.y*.5
	_hero.custom_minimum_size.y = clampf(extent.y-454,135,238)

func select_category(start: int) -> void:
	if start not in [0,10]: return
	if start == _category:
		_dungeons.set_pressed_no_signal(start==0)
		_raids.set_pressed_no_signal(start==10)
		return
	if _category >= 0:
		_scroll_positions[_category] = _list.get_v_scroll_bar().value
	_category = start
	_hud.category = start
	_dungeons.set_pressed_no_signal(start==0)
	_raids.set_pressed_no_signal(start==10)
	_list.clear()
	var end := mini(10,_game.routes.size()) if start==0 else int(_game.routes.size())
	var complete := 0
	for id in range(start,end):
		var route: Dictionary = _game.routes[id]
		var clears := int(_game.profile.clears.get(str(id),0))
		var title: String = route.name + ("  ✓" if clears>0 else "")
		var thumbnail = _plates[int(route.rooms[0].map)]
		if id == 1:
			thumbnail = AtlasTexture.new()
			thumbnail.atlas = load(GLASSWATER_ART)
			var plate_size: Vector2 = thumbnail.atlas.get_size()
			thumbnail.region = Rect2(plate_size*Vector2(.47,.02),plate_size*Vector2(.47,.96))
			thumbnail.filter_clip = true
		var row := _list.add_item(title,thumbnail)
		_list.set_item_tooltip(row,"%s\n%s"%[route.name,_clear_record(clears)])
		if clears > 0: complete += 1
	_tally.text = "%d of %d %s cleared" % [complete,end-start,"dungeons" if start==0 else "raids"]
	var remembered := int(_last[start])
	_list.select(remembered-start)
	_show_destination(remembered)
	if _scroll_positions.has(start):
		_restore_scroll.call_deferred(start,remembered,_scroll_positions[start])
	else:
		_list.ensure_current_is_visible()

func _restore_scroll(tab: int, expected_id: int, value: float) -> void:
	if _category==tab and selected_id==expected_id:
		_list.get_v_scroll_bar().value = value

func select_destination(id: int) -> void:
	if id<0 or id>=_game.routes.size(): return
	var tab := 10 if id>=10 else 0
	if tab!=_category: select_category(tab)
	_list.select(id-tab)
	_list.ensure_current_is_visible()
	_show_destination(id)

func _clear_record(count: int) -> String:
	if count==0: return "Awaiting first clear"
	return "%d clear%s" % [count,"" if count==1 else "s"]

static func format_clear_time(ms: int) -> String:
	var seconds := floori(maxi(0,ms)/1000.0)
	return "%d:%02d.%02d" % [seconds/60,seconds%60,(maxi(0,ms)%1000)/10]

func _set_high_tide(requested: bool) -> void:
	selected_high_tide = requested and _game.can_enter_high_tide(selected_id)
	_tide_toggle.set_pressed_no_signal(selected_high_tide)
	_update_mode()

func _show_destination(id: int) -> void:
	if id != selected_id:
		selected_high_tide = false
	selected_id = id
	_last[_category] = id
	_hud.selection = id
	var route: Dictionary = _game.routes[id]
	var rooms: Array = route.rooms
	_art.texture = load(GLASSWATER_ART) if id==1 else _plates[int(rooms[0].map)]
	_destination.text = route.name
	match id:
		0: _lore.text = "The Bell Diver rings the stone beneath distant Wizards. Leave the first circle, then step inside the returning ring to send the toll back through its shell."
		1: _lore.text = "Velis keeps watch over the flooded observatory. Cast Frostbind when its pearl iris opens, or retreat beyond the circle before it strikes."
		2: _lore.text = "When Harrow calls Whiteout, reach the lit watchfire and send its flame back with Starbolt."
		17: _lore.text = "Vaelora guards the court alone through three phases. Bait White Breath and leave its path before she exhales. When the scales beneath her jaw part, strike the exposed Rimeheart with Chain Lightning."
		_: _lore.text = route.lore
	for old in _encounters.get_children():
		_encounters.remove_child(old)
		old.queue_free()
	for i in rooms.size():
		var row := _horizontal(_encounters,12)
		var stage := _text(row,"Chamber %d" % (i+1),15,false,PEWTER)
		stage.custom_minimum_size.x = 82
		var foe := _text(row,PassageRecord.room_name(rooms[i]),17,false,Color("#eee6d4") if rooms[i].has("name") else PARCHMENT)
		foe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tide_toggle.disabled = not _game.can_enter_high_tide(id)
	_list.focus_next = _list.get_path_to(_enter if _tide_toggle.disabled else _tide_toggle)
	_enter.focus_previous = _enter.get_path_to(_list if _tide_toggle.disabled else _tide_toggle)
	_set_high_tide(selected_high_tide)
	_details.scroll_vertical = 0

func _update_mode() -> void:
	var id := selected_id
	var raid := id >= 10
	var rooms: int = _game.routes[id].rooms.size()
	var clears := int(_game.profile.clears.get(str(id),0))
	var category := "RAID" if raid else "DUNGEON"
	if selected_high_tide: category += "   ·   HIGH TIDE"
	_kind.text = "%s   ·   %d %s" % [category,rooms,"CHAMBER" if rooms==1 else "CHAMBERS"]
	_tide_hint.text = "Clear this expedition on Standard to unlock." if _tide_toggle.disabled else "Reach the break in each crossing wave."
	_tide_toggle.tooltip_text = _tide_hint.text
	if selected_high_tide:
		var record: Dictionary = _game.tide_record(id)
		var victories := int(record.get("clears",0))
		_record.text = "Best  %s   ·   %s" % [format_clear_time(int(record.best_ms)),_clear_record(victories)] if victories>0 else "Awaiting first High Tide clear"
		var recovered: bool = _game.owns("equipment",3)
		_rewards.text = "Recovered focus   Tideglass Prism" if recovered else "First High Tide victory   ·   Tideglass Prism"
		_rewards.text += "\nFrostbind recharges Mist Step when it hits an enemy."
		_rewards.visible = true
		_enter.text = "Enter High Tide"
		return
	var best: int = _game.passage_best_ms(id,false)
	_record.text = "Best  %s   ·   %s" % [format_clear_time(best),_clear_record(clears)] if best>0 else _clear_record(clears)
	var spoils := PackedStringArray()
	if id in [0,17]:
		var focus: String = _game.FOCI[1 if id==0 else 2]
		spoils.append(("Recovered focus" if clears>0 else "First-clear focus")+"   "+focus)
	var mount := 2 if id>=10 else 1
	if not _game.owns("stable",mount):
		spoils.append(("First raid mount" if id>=10 else "First dungeon mount")+"   "+_game.MOUNTS[mount])
	_rewards.text = "    ·    ".join(spoils)
	_rewards.visible = not spoils.is_empty()
	_enter.text = "Enter raid" if id>=10 else "Enter dungeon"

func _enter_expedition() -> void:
	if _hud.page=="finder": _game.join(selected_id,selected_high_tide and _game.can_enter_high_tide(selected_id))

func _close_journal() -> void:
	_hud.close_journal()

func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and _hud!=null and _hud.page=="finder" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_journal()
