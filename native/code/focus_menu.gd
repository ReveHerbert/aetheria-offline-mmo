extends VBoxContainer

const PORTRAITS = "res://art/arcane_foci.png"
const SOURCE_TEXT = [
	"Issued to your Wizard at Stillwater College.",
	"Reach 150 seasonal XP or defeat the Bell Diver.",
	"Reach 750 seasonal XP or defeat Vaelora.",
	"Reach 450 seasonal XP or win on High Tide.",
]
const SILVER = Color("#dce4e4")
const PEWTER = Color("#a4b4ba")
const BRASS = Color("#c4ad83")

var selected_id := 0
var _hud
var _game
var _portraits: Array[AtlasTexture] = []
var _list := ItemList.new()
var _portrait := TextureRect.new()
var _comparison := VBoxContainer.new()
var _count: Label
var _condition: Label
var _title: Label
var _effect: Label
var _source: Label
var _equipped_name: Label
var _equipped_effect: Label
var _equip: Button

func setup(hud) -> void:
	_hud = hud
	_game = hud.game
	name = "FocusReliquary"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 13)

	var sheet: Texture2D = load(PORTRAITS)
	var heading := HBoxContainer.new()
	add_child(heading)
	var title := _text(heading, "Arcane Foci", 32, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count = _text(heading, "", 17, false, PEWTER)
	_rule(self)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	_list.name = "FocusList"
	_list.custom_minimum_size.x = 225
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.fixed_icon_size = Vector2i(44,44)
	_list.allow_reselect = true
	_list.add_theme_font_override("font", hud.words)
	_list.add_theme_font_size_override("font_size", 17)
	_list.add_theme_color_override("font_color", SILVER)
	_list.add_theme_color_override("font_selected_color", Color("#f6ecd7"))
	_list.add_theme_constant_override("v_separation", 9)
	_list.add_theme_constant_override("icon_margin", 9)
	_list.add_theme_stylebox_override("panel", hud.style(Color("#0a1219"), Color("#35454e")))
	var highlight: StyleBoxFlat = hud.style(Color("#293941"), Color("#8b8b77"))
	highlight.border_width_left = 3
	_list.add_theme_stylebox_override("selected", highlight)
	_list.add_theme_stylebox_override("selected_focus", highlight)
	var focus_line: StyleBoxFlat = hud.style(Color.TRANSPARENT, Color("#bbcacd"))
	focus_line.draw_center = false
	_list.add_theme_stylebox_override("focus", focus_line)
	row.add_child(_list)
	for id in _game.FOCI.size():
		_portraits.append(hud.atlas(sheet,id,2,2))
		_list.add_item(_game.FOCI[id],_portraits[id])
	_list.item_selected.connect(inspect_focus)
	_list.item_activated.connect(func(id: int): inspect_focus(id); _equip_selected())

	var gallery := PanelContainer.new()
	gallery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gallery.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gallery.size_flags_stretch_ratio = 1.07
	var casing: StyleBoxFlat = hud.style(Color("#0a1015"),Color("#746f60"))
	casing.set_content_margin_all(4)
	gallery.add_theme_stylebox_override("panel", casing)
	row.add_child(gallery)
	_portrait.name = "FocusPortrait"
	_portrait.custom_minimum_size = Vector2(220,276)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gallery.add_child(_portrait)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_stretch_ratio = 1.0
	details.add_theme_constant_override("separation", 8)
	row.add_child(details)
	_condition = _text(details,"",15,false,BRASS)
	_title = _text(details,"",26,true)
	_title.name = "FocusName"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_effect = _text(details,"",19)
	_effect.name = "FocusEffect"
	_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_source = _text(details,"",16,false,PEWTER)
	_source.name = "FocusSource"
	_source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(_comparison)
	_comparison.add_theme_constant_override("separation", 3)
	_rule(_comparison)
	_text(_comparison,"Currently equipped",15,false,BRASS)
	_equipped_name = _text(_comparison,"",18,true)
	_equipped_effect = _text(_comparison,"",16,false,PEWTER)
	_equipped_effect.name = "EquippedEffect"
	_equipped_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(gap)
	_equip = hud.button("Equip focus", _equip_selected)
	_equip.name = "EquipFocus"
	_equip.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_equip.add_theme_stylebox_override("normal",hud.style(Color("#263942"),Color("#a29577")))
	_equip.add_theme_stylebox_override("disabled",hud.style(Color("#101a21"),Color("#3d4d55")))
	_equip.add_theme_color_override("font_disabled_color",PEWTER)
	details.add_child(_equip)
	_rule(self)

	get_viewport().size_changed.connect(_fit_window)
	_fit_window()
	inspect_focus(int(_game.profile.focus))
	_list.grab_focus.call_deferred()

func _text(parent: Control, value: String, pixels: int, heading := false, tint := SILVER) -> Label:
	var label: Label = _hud.label(value,pixels,heading,tint)
	parent.add_child(label)
	return label

func _rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = 1
	line.color = Color("#66757a90")
	parent.add_child(line)

func _fit_window() -> void:
	if not is_instance_valid(_hud.modal) or not _hud.modal.is_ancestor_of(self): return
	var extent := Vector2(minf(1010,_hud.base.size.x-48),minf(546,_hud.base.size.y-44))
	_hud.modal.offset_left = -extent.x*.5
	_hud.modal.offset_right = extent.x*.5
	_hud.modal.offset_top = -extent.y*.5
	_hud.modal.offset_bottom = extent.y*.5
	_portrait.custom_minimum_size.y = clampf(extent.y-238.,180.,310.)

func inspect_focus(id: int) -> void:
	if id<0 or id>=_portraits.size(): return
	selected_id = id
	_list.select(id)
	_list.ensure_current_is_visible()
	var equipped := int(_game.profile.focus)
	var recovered := 0
	for i in _portraits.size():
		var owned: bool = _game.owns("equipment",i)
		if owned: recovered += 1
		var status := "Equipped" if i==equipped else "Recovered" if owned else "Unrecovered"
		_list.set_item_tooltip(i,"%s\n%s"%[_game.FOCI[i],status])
		_list.set_item_icon_modulate(i, Color.WHITE if owned else Color("#abb9c2"))
	_count.text = "%d of %d recovered" % [recovered,_portraits.size()]
	var available: bool = _game.owns("equipment",id)
	_portrait.texture = _portraits[id]
	_title.text = _game.FOCI[id]
	_effect.text = _game.schools.focus_text(id)
	_source.text = SOURCE_TEXT[id]
	_condition.text = "Equipped" if id==equipped else "Recovered" if available else "Unrecovered"
	_comparison.visible = id != equipped
	_equipped_name.text = _game.FOCI[equipped]
	_equipped_effect.text = _game.schools.focus_text(equipped)
	_equip.disabled = id==equipped or not available
	_equip.visible = id!=equipped

func _equip_selected() -> void:
	if _hud.page not in ["equipment","focuses"] or _equip.disabled: return
	_game.equip("equipment",selected_id)
	inspect_focus(selected_id)
	_list.grab_focus()

func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and _hud!=null and _hud.page in ["equipment","focuses"] and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_hud.close()
