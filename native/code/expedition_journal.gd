extends VBoxContainer
const Frame=preload("res://code/mariner_ui.gd")
var _powers:=preload("res://code/instance_grimoire.gd").new()
var _advice:Label
var _folio_keys:Label
var _step_key:="6"
var _claw_brief:Label
const SeaRoutes=preload("res://code/sea_routes.gd")

const MAP_ART = "res://art/expedition_journal.png"
const GLASSWATER_ART = "res://art/glasswater_vault.png"
const OSSUARY_ART = "res://art/pearl_ossuary.webp"
const MOURNER_ART = "res://art/mourner_in_pearl.webp"
const Horizons = preload("res://code/horizon_art.gd")
const PassageRecord = preload("res://code/passage_record.gd")
const EncounterScore = preload("res://code/encounter_score.gd")
const PARCHMENT = Color("#ede7d7")
const PEWTER = Color("#b5c8c8")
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
var _index_hint: Label
var _boss_detail: Button
var _dungeons := Button.new()
var _raids := Button.new()
var _direct := Button.new()
var _voyage := Button.new()
var _forty := Button.new()
var _grand := false
var _damage := Button.new()
var _healer := Button.new()
var _path_heading: Label
var _paths: Array[Button] = []
var _damage_school: int
var _arena_buttons: Array[Control] = []
var _endless_buttons: Array[Control] = []
var _close := Button.new()
var _enter := Button.new()
var _roster: Label
var _tide_toggle := CheckButton.new()
var _tide_hint: Label
var _art := TextureRect.new()
var _panoramas: Dictionary = {}
var _hero_wash := TextureRect.new()
var _old_ink: GradientTexture2D
var _new_ink := Horizons.wash()
var _legend: VBoxContainer
var _mourner_portrait: Texture2D
var _hero := PanelContainer.new()
var _destination: Label
var _kind: Label
var _hint: Label
var _record: Label
var _rewards: Label
var _encounters := VBoxContainer.new()
var _details := ScrollContainer.new()

class TideSigil extends Control:
	# A pearl moon over three curling waves. The last wave is always gold.
	func _init() -> void:
		custom_minimum_size = Vector2(47,42)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_set_transform(size*.5)
		var pearl := Color("#d0eee0")
		var gold := Color("#e6bf82")
		draw_arc(Vector2(0,0),17.,PI*.98,TAU+.06,32,Color("#4c857e"),1.,true)
		draw_circle(Vector2(0,-6),7.,gold,true,-1,true)
		draw_circle(Vector2(2,-8),6.,Color("#11262d"),true,-1,true)
		for p in [Vector2(-13,-6),Vector2(11,-9),Vector2(3,-9)]:
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-3),p+Vector2(1.6,0),p+Vector2(0,3),p+Vector2(-1.6,0)]),pearl)
		for row in 3:
			var line := PackedVector2Array()
			for i in 31:
				var x := i/30.
				line.append(Vector2((x-.5)*(39.-8.*row),4.+row*5.+sin(x*TAU+.7)*2.1))
			draw_polyline(line,[pearl,Color("#69c4b8"),gold][row],1.7,true)

class JournalRoom:
	var site: int
	var entry: Dictionary

	func _init(id: int, encounter: Dictionary) -> void:
		site = id
		entry = encounter

	func room() -> Dictionary:
		return entry

func _draw()->void:
	# Leave the frame's gilded scrollwork visible around the inset slate.
	var body:=Rect2(Vector2(-10,-10),size+Vector2(20,20))
	Frame.plate(self,body,Color("#10262c"),Color("#070f15"),Color("#b09d724d"),6.)
	draw_texture_rect(Frame.SLATE,body.grow(-1),false,Color("#91bec113"))
	var edge:=body.position.y+2.
	draw_line(Vector2(4,edge),Vector2(size.x-4,edge),Color("#77a79d50"),1.)

func setup(hud, initial_high_tide := false) -> void:
	_hud = hud
	_game = hud.game
	name = "ExpeditionJournal"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 9)
	var texture: Texture2D = load(MAP_ART)
	for map in range(6):
		_plates.append(hud.atlas(texture,map,2,3))
	var top := _horizontal(self, 10)
	_text(top,"Instances",30,true,Color("#f5ddaa")).custom_minimum_size.x=191
	top.add_child(_powers)
	_folio_keys=_text(top,"Inspect   1–5",14,false,PEWTER)
	_folio_keys.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_folio_keys.clip_text=true
	if _game.town:
		var arena:=Button.new()
		_button(arena,"OpenArena","PvP    "+_game.key_label(KEY_O),_game.arena_lobby)
		arena.tooltip_text="Offline arena   ·   Face AI teams, view local ratings or enter a battleground."
		top.add_child(arena)
		_arena_buttons.append(arena)
		var crew:=Button.new()
		_button(crew,"CastawayTable","Auto-battler",_open_castaways.bind(crew))
		crew.tooltip_text="The Castaway Table   ·   Draft a crew and win two of three rounds. Esc to suspend."
		top.add_child(crew)
		_arena_buttons.append(crew)
		var cards:=Button.new()
		_button(cards,"CardDuel","Card duel",_open_cards.bind(cards))
		cards.tooltip_text="Arcana of the Tides   ·   Build a deck of ten cards and challenge Eira. Esc to suspend."
		top.add_child(cards)
		_arena_buttons.append(cards)
		var lights:=Button.new()
		_button(lights,"TwinLights","Twin Lights",_open_lights.bind(lights))
		lights.tooltip_text="3 vs 3 with AI   ·   Push either lane, break a tower and sink the enemy lighthouse."
		top.add_child(lights)
		_arena_buttons.append(lights)
	_button(_close,"CloseJournal","Close   Esc",_close_journal)
	top.add_child(_close)
	_rule(self)
	_setup_roles()
	if _game.town: _setup_endless()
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
	_index_hint = _text(index,"",15,false,PEWTER)
	_powers.setup(hud,_list,_index_hint)
	_sync_role()
	var right := _vertical(body,7)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_setup_hero(right)
	_setup_route(right)
	_details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_details.follow_focus = true
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_details)
	var report := _vertical(_details, 5)
	report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var subhead := _horizontal(report, 10)
	var encounters := _text(subhead,"Opponents",19,true)
	encounters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_record = _text(subhead,"",15,false,PEWTER)
	_record.name = "HighTideRecord"
	_encounters.add_theme_constant_override("separation", 5)
	report.add_child(_encounters)
	_rule(report)
	_rewards = _text(report,"",15,false,SILVER)
	_rewards.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule(right)
	var mode := _horizontal(right,12)
	_button(_tide_toggle,"HighTideToggle","High Tide",Callable())
	_tide_toggle.custom_minimum_size.x = 143
	_tide_toggle.toggled.connect(_set_high_tide)
	mode.add_child(_tide_toggle)
	_tide_hint = _text(mode,"",16,false,PEWTER)
	_tide_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tide_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var foot := _horizontal(right,12)
	_roster = _text(foot,"",16,false,PEWTER)
	_roster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(_enter,"EnterExpedition","Enter dungeon",_enter_expedition,true)
	_enter.custom_minimum_size.x = 176
	foot.add_child(_enter)
	var initial: int = clampi(hud.selection,0,_game.routes.size()-1)
	var category := 10 if initial in SeaRoutes.RAIDS else 0
	_last[category] = initial
	select_category(category)
	if initial_high_tide: _set_high_tide(true)
	get_viewport().size_changed.connect(_fit_window)
	_fit_window()
	_focus_initial.call_deferred()
	if hud.get("harbor_dock") and hud.harbor_dock.opening_from_pad: _pad_hint()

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
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var idle:=_surface("#214740" if primary else "#0a192350","#b7a16d" if primary else "#71858368",7)
	if not primary:
		idle.border_width_top=0
		idle.border_width_left=0
		idle.border_width_right=0
	button.add_theme_stylebox_override("normal",idle)
	button.add_theme_stylebox_override("hover",_surface("#234040","#baa77c",7))
	button.add_theme_stylebox_override("pressed",_surface("#324539","#ceb17b",7))
	button.add_theme_color_override("font_hover_color",Color("#fff3d4"))
	button.add_theme_color_override("font_pressed_color",Color("#ffe3a7"))
	button.add_theme_color_override("font_color",Color("#ffebb9") if primary else Color("#c9d8d6"))
	button.add_theme_stylebox_override("focus",_focus_frame())
	if action.is_valid(): button.pressed.connect(action)

func _setup_list(parent: Control) -> void:
	_list.name = "Destinations"
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.focus_mode = Control.FOCUS_ALL
	_list.allow_reselect = true
	_list.fixed_icon_size = Vector2i(55,41)
	_list.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_list.add_theme_font_override("font",_hud.words)
	_list.add_theme_font_size_override("font_size",17)
	_list.add_theme_constant_override("v_separation",5)
	_list.add_theme_constant_override("icon_margin",9)
	_list.add_theme_stylebox_override("panel",_surface("#050e14bd","#64737285",4))
	var chosen := _surface("#1b3b39","#bda26d",3)
	chosen.border_width_left = 3
	_list.add_theme_stylebox_override("selected",chosen)
	_list.add_theme_stylebox_override("selected_focus",chosen)
	var focus := _focus_frame()
	focus.set_border_width_all(1)
	focus.border_color = Color("#95bfb8")
	_list.add_theme_stylebox_override("focus",focus)
	_list.add_theme_color_override("font_color",PARCHMENT)
	_list.add_theme_color_override("font_selected_color",Color("#faf1db"))
	_list.item_selected.connect(func(row: int): _show_destination(int(SeaRoutes.tab(_category)[row])))
	_list.item_activated.connect(func(row: int): select_destination(int(SeaRoutes.tab(_category)[row])); _enter_expedition())
	parent.add_child(_list)

func _setup_endless() -> void:
	var panel := PanelContainer.new()
	panel.name = "EndlessTide"
	panel.add_theme_stylebox_override("panel",_surface("#132d3399","#45746c99",5))
	add_child(panel)
	var row := _horizontal(panel,11)
	row.add_child(TideSigil.new())
	var legend := _vertical(row,-3)
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text(legend,"Endless Tide",19,true,Color("#b8e4d7"))
	_text(legend,"Rising damage and XP. An elite every third wave.",15,false,PEWTER)
	for count in [5,20]:
		var record := int(_game.profile.get("endless_best20" if count==20 else "endless_best",0))
		var key: String = ("Shift+" if count==20 else "")+_game.key_label(KEY_Y)
		var button := Button.new()
		_button(button,"StartEndless20" if count==20 else "StartEndless","%d Wizards    %s" % [count,key],_start_endless.bind(count))
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = "Deal damage or heal alongside %d allies. Fight until the party falls.\nIf you fall, your allies can revive you by clearing the wave." % (count-1)
		button.accessibility_description = button.tooltip_text
		button.add_theme_stylebox_override("normal",_surface("#123535","#719f9596",7))
		button.add_theme_stylebox_override("hover",_surface("#265452","#bce9d9",8))
		button.add_theme_color_override("font_color",Color("#d1f6e8"))
		row.add_child(button)
		_endless_buttons.append(button)
		var best := _text(row,"Best  %d" % record,16,false,SILVER)
		best.name = "EndlessBest%d" % count
		best.custom_minimum_size.x = 64

func _start_endless(count: int) -> void:
	if _game.town and _hud.page=="finder" and is_visible_in_tree():
		_game.endless.start(_game,count)

func _role_button(row: Control, button: Button, key: String, caption: String, ink: Color, action: Callable) -> void:
	_button(button,key,caption,action)
	button.toggle_mode = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lit := _surface("#23363c","#b2ac98",7)
	lit.bg_color = Color("#0c1a21").lerp(ink,.16)
	lit.border_color = ink.darkened(.23)
	lit.border_width_bottom = 3
	button.add_theme_stylebox_override("pressed",lit)
	button.add_theme_stylebox_override("hover_pressed",lit)
	button.add_theme_color_override("font_pressed_color",ink)
	button.add_theme_color_override("font_hover_pressed_color",ink.lightened(.2))
	row.add_child(button)

func _setup_route(parent:Control) -> void:
	# Keep the mode outside the scrolling boss brief and next to its route.
	var line := _horizontal(parent,12)
	var options := _horizontal(line,5)
	options.custom_minimum_size.x = 221
	_role_button(options,_direct,"DirectMode","Direct    "+_game.key_label(KEY_D),Color("#f0ca88"),_choose_route.bind(true))
	_role_button(options,_voyage,"VoyageMode","Voyage    "+_game.key_label(KEY_V),Color("#9de1d6"),_choose_route.bind(false))
	_role_button(options,_forty,"GrandRaid","Grand 40    "+_game.key_label(KEY_B),Color("#e7ad72"),_choose_grand)
	_grand=_game.toll!=null
	_forty.tooltip_text="Grand Raid   ·   40 wizards against the boss and guards. Two groups face the Drowned Toll. Each missed Toll strengthens the next one. Damage the boss or heal wounds to reset its power."
	_forty.accessibility_description=_forty.tooltip_text
	for control in [_direct,_voyage,_forty]:
		control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var warning:=" When Blackbriar blooms, run beyond the gold edge. Staying inside hurts the entire party."
	_direct.tooltip_text = "Direct   ·   Start at the boss and guards in every dungeon and raid."+warning
	_voyage.tooltip_text = "Voyage   ·   Clear two patrols and cross two bridges before the boss."+warning
	_direct.accessibility_description = _direct.tooltip_text
	_voyage.accessibility_description = _voyage.tooltip_text
	_hint = _text(line,"",16,false,PARCHMENT)
	_hint.name = "RouteBrief"
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _choose_grand() -> void:
	if not is_visible_in_tree() or _hud.page!="finder" or selected_id not in SeaRoutes.RAIDS:return
	_grand=true
	_sync_route()
	_update_mode()

func _choose_route(direct:bool) -> void:
	if not is_visible_in_tree() or _hud.page!="finder":return
	_grand=false
	if direct!=_game.direct_mode:_game.set_direct_mode(direct)
	_sync_route()
	_update_mode()

func _sync_route() -> void:
	_forty.visible=selected_id in SeaRoutes.RAIDS
	if not _forty.visible:_grand=false
	var direct:bool=_game.direct_mode or _grand
	_forty.set_pressed_no_signal(_grand)
	_direct.set_pressed_no_signal(direct and not _grand)
	_voyage.set_pressed_no_signal(not direct)
	_hint.text = "Face the boss and guards." if direct else "Clear two patrols and cross two bridges to reach the boss."
	if _grand:_hint.text="Hit the boss or heal to break the Toll."
	for row in _list.item_count:
		var route:Dictionary=_game.routes[int(SeaRoutes.tab(_category)[row])]
		var final_room:Dictionary=route.rooms.back()
		var itinerary:String=final_room.name
		if not direct:
			itinerary="%s   ›   %s   ›   %s" % [route.rooms[0].title,route.rooms[1].title,final_room.name]
		_list.set_item_tooltip(row,"%s   ·   %s\n%s" % [route.name,"Grand 40" if _grand else "Direct" if direct else "Voyage",itinerary])
		if int(SeaRoutes.tab(_category)[row])==selected_id:_hint.tooltip_text=itinerary+"\n"+route.lore

func _setup_roles() -> void:
	var schools = _game.schools
	# Journals are recreated after every visit. Keep the last damage school
	# on this wizard's school controller for the rest of the session.
	_damage_school = _game.profile.school
	if _damage_school == schools.HEALER:
		_damage_school = schools.get_meta(&"journal_damage",schools.ARCANE)
	else:
		schools.set_meta(&"journal_wyvern",_game.profile.nacrewing)
		schools.set_meta(&"journal_damage",_damage_school)
		schools.set_meta(&"journal_aspect",schools.aspect_for(_damage_school))
	var bar := _horizontal(self,22)
	var roles := _horizontal(bar,6)
	roles.custom_minimum_size.x = 291
	_text(roles,"Role",16,false,SILVER)
	var title: String = "Nacrewing" if schools.get_meta(&"journal_wyvern",false) else schools.title(_damage_school,-1,int(schools.get_meta(&"journal_aspect",0)))
	_role_button(roles,_damage,"RoleDamage","Damage · "+title,SILVER,_choose_role.bind(false))
	_damage.tooltip_text = "Fight with %s spells. Companions cover healing." % title
	_role_button(roles,_healer,"RoleHealer","Healer",Color("#a3e1cf"),_choose_role.bind(true))
	var paths := _horizontal(bar,5)
	paths.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_path_heading = _text(paths,"",16,false,PEWTER)
	for id in schools.paths.TITLES.size():
		var button := Button.new()
		var caption: String = "Classic" if id == 0 else schools.title(schools.HEALER,id)
		var book: Array = schools.book(schools.HEALER,id)
		_role_button(paths,button,"HealerPath%d" % id,caption,_game.arena.view.PATH_INKS[id],_choose_role.bind(true,id))
		button.tooltip_text = "F%d   ·   Healer   ·   %s\n%s   —   %s\n%s   —   %s" % [
			id+1,caption,book[1].title,book[1].text,book[2].title,book[2].text]
		_paths.append(button)
	_advice=_text(bar,"",16,false,Color("#aed3cb"))
	_advice.size_flags_horizontal=SIZE_EXPAND_FILL
	_advice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	# Preview the healing row without committing a change to the player's role.
	_healer.focus_entered.connect(_preview_paths)
	_healer.focus_exited.connect(_release_preview, CONNECT_DEFERRED)
	for option in _paths:
		option.focus_exited.connect(_release_preview, CONNECT_DEFERRED)

func _preview_paths() -> void:
	_path_heading.get_parent().show()
	_advice.hide()

func _release_preview() -> void:
	if not is_inside_tree() or _healer.button_pressed:return
	var focus := get_viewport().gui_get_focus_owner()
	if focus != _healer and (not focus is Button or focus not in _paths):
		_path_heading.get_parent().hide()
		_advice.show()

func _tactic()->String:
	var s=_game.schools
	var school:int=_game.profile.school
	if school==s.HEALER:return ""
	var aspect:int=s.aspect_for(school)
	var kit:Array=s.book(school)
	if _game.profile.nacrewing:return "Send Splinter Comet into a crowd. Save Winter Reliquary for a wounded ally."
	match aspect:
		1:return "Chill a pack with Icebound Gale to widen the blast of Splinterstorm."
		2:return "Root a pack with Awaken Willow. Briar Harvest heals your weakest ally."
		3:return "Mark foes with Astral Conjunction. Detonate the marks with Cometfall."
		4:return "Bind souls with Funeral Toll. Reaping Arc restores health for each soul."
		5:return "Dash, then use Silk Guillotine or Night Parade within 3 s for 50% more damage."
	if school==2:return "Interrupt with Thunderclap. Use Forked Sky when enemies gather."
	if school==4:return "Hold Tideglass for a heavy blow. Great Flood also shields the party."
	return "Mark enemies with %s, then strike with %s before the marks fade."%[kit[1].title,kit[2].title]

func _sync_role() -> void:
	var healing: bool = _game.profile.school == _game.schools.HEALER
	var path: int = _game.profile.healing_path
	_damage.set_pressed_no_signal(not healing)
	_healer.set_pressed_no_signal(healing)
	_path_heading.get_parent().visible=healing
	_advice.visible=not healing
	_advice.text=_tactic()
	_powers.refresh()
	_healer.tooltip_text = "Heal the party with %s spells. Select any path to switch." % _paths[path].text
	for id in _paths.size():
		_paths[id].set_pressed_no_signal(healing and path == id)
	if _roster: _update_roster()

func _update_roster() -> void:
	_roster.text = "40 Wizards   ·   8 healers" if _grand else "20 Wizards   ·   4 healers" if selected_id in SeaRoutes.RAIDS else "5 Wizards   ·   1 healer"
	if _game.profile.school == _game.schools.HEALER:
		_roster.text += " (including you)" if selected_id in SeaRoutes.RAIDS else " (you)"

func _choose_role(healing: bool, path := -1) -> void:
	if not is_visible_in_tree() or _hud.page != "finder": return
	# select_path updates the spell book before choose saves a switch from
	# Damage. choose and enter_room both assign the first companion's role.
	if healing and path >= 0: _game.schools.select_path(path)
	var aspect:int=_game.schools.get_meta(&"journal_aspect",0)
	if not healing and _game.schools.get_meta(&"journal_wyvern",false):
		if not _game.profile.nacrewing:
			_game.set_nacrewing(true,_game.profile.nacre_skin,true)
	elif not healing and aspect>0:_game.schools.choose_class(aspect)
	else:_game.schools.choose(_game.schools.HEALER if healing else _damage_school)
	var brief:=is_instance_valid(_boss_detail) and _boss_detail.button_pressed
	_sync_role()
	_show_destination(selected_id)
	_list.grab_focus()
	if brief:_boss_detail.button_pressed=true

func _setup_hero(parent: Control) -> void:
	_hero.clip_contents = true
	_hero.add_theme_stylebox_override("panel",_surface("#091722","#ac9369",1))
	_new_ink.gradient.offsets=PackedFloat32Array([0.,.20,.43,.65,1.])
	_new_ink.gradient.colors=PackedColorArray([Color("#05121afc"),Color("#07161ce7"),Color("#09171fbc"),Color("#06121a18"),Color("#08121a00")])
	parent.add_child(_hero)
	var layers := Control.new()
	_hero.add_child(layers)
	layers.clip_contents = true
	_art.name = "DestinationPainting"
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
	_old_ink = ink
	_hero_wash.texture = ink
	_hero_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layers.add_child(_hero_wash)
	_hero_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var legend := _vertical(layers, 0)
	_legend = legend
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
	_path_heading.text = "Healer paths   F1–F6  " if extent.x>=1090 else "F1–F6  "
	var extra := 68. if not _endless_buttons.is_empty() else 0.
	_hero.custom_minimum_size.y = clampf(extent.y-470.-extra,108. if extra>0. else 135.,236.)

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
	for id:int in SeaRoutes.tab(start):
		var route: Dictionary = _game.routes[id]
		var thumbnail = _plates[int(route.rooms.back().map)]
		if not _panoramas.has(id):_panoramas[id]=Horizons.painting(id)
		if _panoramas[id]:
			thumbnail=Horizons.thumbnail(_panoramas[id],id)
		elif id == 1 or id == 6:
			thumbnail = AtlasTexture.new()
			thumbnail.atlas = load(GLASSWATER_ART if id == 1 else OSSUARY_ART)
			var plate_size: Vector2 = thumbnail.atlas.get_size()
			if id == 1:
				thumbnail.region = Rect2(plate_size*Vector2(.47,.02),plate_size*Vector2(.47,.96))
			else:
				var crop_width := minf(plate_size.x, plate_size.y * 55.0 / 41.0)
				thumbnail.region = Rect2((plate_size.x-crop_width)*.5, 0., crop_width, plate_size.y)
			thumbnail.filter_clip = true
		_list.add_item(route.name,thumbnail)
	var remembered := int(_last[start])
	_list.select(SeaRoutes.tab(start).find(remembered))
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
	var tab := 10 if id in SeaRoutes.RAIDS else 0
	if tab!=_category: select_category(tab)
	_list.select(SeaRoutes.tab(tab).find(id))
	_list.ensure_current_is_visible()
	_show_destination(id)

func _clear_record(count: int) -> String:
	if count==0: return "Awaiting first clear"
	return "%d clear%s" % [count,"" if count==1 else "s"]

static func format_clear_time(ms: int) -> String:
	var seconds := floori(maxi(0,ms)/1000.0)
	return "%d:%02d.%02d" % [seconds/60,seconds%60,(maxi(0,ms)%1000)/10]

func _set_high_tide(requested: bool) -> void:
	selected_high_tide = requested
	_tide_toggle.set_pressed_no_signal(selected_high_tide)
	_update_mode()

func _opening_kind(id: int, room: Dictionary) -> String:
	# Ask the combat scheduler for its phase-zero entry, including scripted openers.
	var boss := {"boss":true,"phase":0,"cycle":0,"gaze_phase":-1,
		"velis":id == 1 and room.name == "Velis, Unblinking",
		"harrow":id == 2 and room.name == "Harrow of the Stair",
		"bell_diver":id == 0 and room.name == "The Bell Diver"}
	var code := EncounterScore.next_code(JournalRoom.new(id,room),boss)
	return EncounterScore.kind_for(code,boss)

func _opening_response(kind: String, boss: String) -> String:
	var school:int=_game.profile.school
	var healing:bool=school==_game.schools.HEALER
	var kit:Array=_game.schools.book(school)
	match kind:
		"toll": return "Leave the first circle, then step inside the returning ring to expose the Bell Diver."
		"pearl_gaze":
			if healing:return "Leave the circle before impact. Guard the party with %s while a damage dealer interrupts the open iris."%kit[3].title
			return "Leave the circle before impact. When the iris opens, hit Velis with %s to interrupt the gaze."%kit[1].title
		"whiteout":
			if healing:return "Reach the lit watchfire before Whiteout lands. Use %s to shield the party if allies fall behind."%kit[3].title
			return "Reach the lit watchfire before Whiteout lands. Cast %s to return its flame."%kit[0].title
		"breath":
			if boss == "Vaelora, Last of the Stars":
				if healing:return "Sidestep White Breath. Use %s to shield the party, then %s to heal survivors."%[kit[3].title,kit[2].title]
				if school==_game.schools.ARCANE:return "Sidestep White Breath. Strike Vaelora’s exposed Rimeheart with %s."%kit[3].title
				return "Sidestep White Breath. Focus your attacks on Vaelora while her Rimeheart is exposed."
			return "Move sideways out of the breath path before the dragon exhales."
		"claw":
			if boss == "Mourner in Pearl":
				return "Bait the claw onto the pearl in the fossil skull. Leave the circle with Mist Step (%s) to break the pearl and stagger the Mourner."%_step_key
			return "Leave the circle before the claw lands. Mist Step (%s) can carry you clear."%_step_key
		"bell": return "Hold the inner refuge or move beyond the outer rim before the bell sounds."
		"tide": return "Move into the gap and hold your position as the wave passes."
		"undertow":
			if boss == "Ithren of the Choir": return "Leave the circle and stay clear until the organ finishes its note."
			return "Step outside the marked circle before the current breaks."
		"shards", "starburst": return "Move clear of all three circles before they strike."
		"choir": return "Circles form under the party. Move into clear ground away from your companions."
	return EncounterScore.ATTACKS[kind].get("move",EncounterScore.ATTACKS[kind].prep)

func _boss_row(row: Control, id: int, room: Dictionary) -> Button:
	var column := _vertical(row,4)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var kind := _opening_kind(id,room)
	var button := Button.new()
	_button(button,"BossChamber1","+   "+String(room.name),Callable())
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.toggle_mode = true
	button.tooltip_text = "Show or hide the opening attack and Wizard response."
	for state in ["normal","hover","pressed"]:
		var surface := _surface("#18292f" if state != "hover" else "#24403e","#465a5b" if state == "normal" else "#b89c65",3)
		surface.content_margin_left = 9.
		button.add_theme_stylebox_override(state,surface)
	column.add_child(button)
	var note := _vertical(column,1)
	note.name = "OpeningBrief1"
	var heading := _text(note,"Opening attack   ·   "+String(EncounterScore.ATTACKS[kind].name),16,true,SILVER)
	heading.name = "OpeningAttack"
	var answer := _text(note,_opening_response(kind,room.name),16)
	answer.name = "WizardResponse"
	_claw_brief=answer if kind=="claw" else null
	answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.hide()
	button.toggled.connect(func(opened: bool):
		note.visible = opened
		button.text = ("−   " if opened else "+   ")+String(room.name)
		if selected_id == id and id in [1,6] and button.is_inside_tree():
			_show_art(id,opened)
		if opened: _reveal_brief(note)
	)
	return button

func _reveal_brief(note: Control) -> void:
	# Wait for the newly visible wrapped response to receive its final row height.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(note) and note.is_visible_in_tree() and _details.is_ancestor_of(note):
		_details.ensure_control_visible(note)

func _show_art(id:int,brief:=false) -> void:
	var panorama:=_panoramas.get(id) as AtlasTexture
	if panorama and not brief:
		Horizons.mount(_art,panorama)
		_hero_wash.texture=_new_ink
		_legend.set_anchor(SIDE_RIGHT,.515,true)
		_legend.offset_bottom=-19
		return
	_hero_wash.texture=_old_ink
	_legend.set_anchor(SIDE_RIGHT,1.,true)
	_legend.offset_bottom=-9
	if id==6 and brief:
		if _mourner_portrait==null:_mourner_portrait=load(MOURNER_ART)
		_art.texture=_mourner_portrait
	elif id==1:_art.texture=load(GLASSWATER_ART)
	elif id==6:_art.texture=load(OSSUARY_ART)
	else:_art.texture=_plates[int(_game.routes[id].rooms.back().map)]

func _show_destination(id: int) -> void:
	selected_id = id
	_last[_category] = id
	_hud.selection = id
	var route: Dictionary = _game.routes[id]
	var room: Dictionary = route.rooms.back()
	_show_art(id)
	_destination.text = route.name
	_sync_route()
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused) and _encounters.is_ancestor_of(focused): _list.grab_focus()
	for old in _encounters.get_children():
		_encounters.remove_child(old)
		old.queue_free()
	var stops: Array[Control] = [_dungeons,_raids,_list,_direct,_voyage]
	if _forty.visible:stops.append(_forty)
	var boss := _horizontal(_encounters,12)
	var boss_label := _text(boss,"Boss",16,false,PEWTER)
	boss_label.custom_minimum_size.x = 54
	boss_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_boss_detail = _boss_row(boss,id,room)
	stops.append(_boss_detail)
	var pack := String(room.roster).substr(1)
	if not pack.is_empty():
		var row := _horizontal(_encounters,12)
		_text(row,"Pack",16,false,PEWTER).custom_minimum_size.x = 54
		var names := _text(row,PassageRecord.room_name({"roster":pack}),17)
		names.name = "PackRoster"
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stops.append(_tide_toggle)
	stops.append(_enter)
	stops.append_array(_endless_buttons)
	stops.append_array(_arena_buttons)
	stops.append(_close)
	stops.append(_damage)
	stops.append(_healer)
	stops.append_array(_paths)
	for i in stops.size():
		stops[i].focus_next = stops[i].get_path_to(stops[(i+1)%stops.size()])
		stops[i].focus_previous = stops[i].get_path_to(stops[posmod(i-1,stops.size())])
	_set_high_tide(selected_high_tide)
	_details.scroll_vertical = 0

func _update_mode() -> void:
	var id := selected_id
	var raid := id in SeaRoutes.RAIDS
	_update_roster()
	var clears := int(_game.profile.clears.get(str(id),0))
	var category := "GRAND RAID" if _grand else "RAID" if raid else "DUNGEON"
	if selected_high_tide: category += "   ·   HIGH TIDE"
	_kind.text = "%s   ·   +%d XP on victory   ·   +10 per kill" % [category,_game.season.expedition_xp(id,selected_high_tide)]
	_tide_hint.text = "Move into the gap as each wave passes." if selected_high_tide else "Add crossing waves to the fight."
	_tide_toggle.tooltip_text = _tide_hint.text
	if selected_high_tide:
		var record: Dictionary = _game.tide_record(id)
		var victories := int(record.get("clears",0))
		var tide_best: int = _game.grand_best(id,true) if _grand else _game.passage_best_ms(id,true)
		_record.text = "Best  %s   ·   %s" % [format_clear_time(tide_best),_clear_record(victories)] if tide_best>0 else _clear_record(victories)
		var recovered: bool = _game.owns("equipment",3)
		_rewards.text = "Recovered focus   Tideglass Prism" if recovered else "First High Tide victory   ·   Tideglass Prism"
		var opener:String=_game.schools.book(_game.profile.school)[1].title
		_rewards.text+="\nRecharge Mist Step when an offensive second spell hits." if _game.profile.school==_game.schools.HEALER else "\nEquip the prism to recharge Mist Step when %s hits."%opener
		_rewards.visible = true
		_enter.text = "High Tide  ·  40" if _grand else "Enter High Tide"
		return
	var best: int = _game.grand_best(id,false) if _grand else _game.passage_best_ms(id,false)
	_record.text = "Best  %s   ·   %s" % [format_clear_time(best),_clear_record(clears)] if best>0 else _clear_record(clears)
	var spoils := PackedStringArray()
	if id in [0,17]:
		var focus: String = _game.FOCI[1 if id==0 else 2]
		spoils.append(("Recovered focus" if _game.owns("equipment",1 if id==0 else 2) else "First-clear focus")+"   "+focus)
	if SeaRoutes.COMPANIONS.has(id):
		var reward:int=SeaRoutes.COMPANIONS[id]
		spoils.append(("Bonded    " if _game.owns("stable",reward) else "First clear    ")+_game.MOUNTS[reward])
	var mount := 2 if id in SeaRoutes.RAIDS else 1
	if not SeaRoutes.COMPANIONS.has(id) and not _game.owns("stable",mount):
		spoils.append(("First raid mount" if id in SeaRoutes.RAIDS else "First dungeon mount")+"   "+_game.MOUNTS[mount])
	_rewards.text = "    ·    ".join(spoils)
	_rewards.visible = not spoils.is_empty()
	_enter.text = "Enter Grand Raid" if _grand else "Enter raid" if id in SeaRoutes.RAIDS else "Enter dungeon"

func _enter_expedition() -> void:
	if _hud.page=="finder": _game.join(selected_id,selected_high_tide,_grand)

func _can_play()->bool:
	return _game.town and _hud.page=="finder" and not _game.arena.choosing and _game.gates.pending<0 and not _game.has_node("TableMatch")

func _table_focus(b:Button)->void:
	if is_instance_valid(b) and b.is_visible_in_tree():b.grab_focus.call_deferred()

func _open_castaways(button:Button)->void:
	if not _can_play():return
	var table:=preload("res://code/castaway_table.gd").new()
	table.name="TableMatch"
	table.nacrewing=_game.profile.get("nacrewing",false)
	table.season_xp=_game.season.xp
	table.defeated.connect(func(count:int):
		_game.season.defeated(count)
		table.season_xp=_game.season.xp)
	table.finished.connect(func(won:bool):
		_game.season.award(_game.season.VICTORY_XP if won else _game.season.FINISH_XP)
		table.season_xp=_game.season.xp,CONNECT_ONE_SHOT)
	table.closed.connect(_table_focus.bind(button))
	_game.add_child(table)

func _open_lights(button:Button)->void:
	if not _can_play():return
	var table=preload("res://code/twin_lights.gd").open(_game)
	if table:table.closed.connect(_table_focus.bind(button))

func _open_cards(button:Button)->void:
	if not _can_play():return
	var table:=preload("res://code/arcana_table.gd").new()
	table.name="TableMatch"
	table.nacrewing=_game.profile.get("nacrewing",false)
	table.season_xp=_game.season.xp
	var archive:Dictionary=_game.profile.previous_passages
	var state:Variant=archive.get("arcana_v10",{})
	table.restore(state if state is Dictionary else {})
	var tree:=get_tree()
	var was_paused:=tree.paused
	table.checkpoint.connect(func(data:Dictionary):
		if archive.get("arcana_v10",{})==data:return
		archive["arcana_v10"]=data
		# The result and the last move go to disk together in award().
		if table.duel.result<0:_game.season.saved=_game.save()==OK)
	table.finished.connect(func(won:bool):
		var s=_game.season
		var amount:int=s.VICTORY_XP if won else s.FINISH_XP
		if table.duel.hp[1]==0:amount+=s.KILL_XP
		s.award(amount)
		table.receipt=s.notice
		table.season_xp=s.xp
		table.panel.queue_redraw())
	table.closed.connect(func():
		tree.paused=was_paused
		_table_focus(button))
	tree.paused=true
	_game.add_child(table)

func _close_journal() -> void:
	_hud.close_journal()

func _show_controls(pad:bool) -> void:
	_powers.scheme(pad)
	var step:String=_game.harbor_pad.bindings()[5] if pad else "6"
	if _step_key==step:return
	_step_key=step
	if is_instance_valid(_claw_brief):
		_claw_brief.text=_opening_response("claw",_game.routes[selected_id].rooms.back().name)

func _pad_hint() -> void:
	_show_controls(true)
	_folio_keys.text="Inspect   "+_game.harbor_pad.menu_keys()[3]
	_close.text = "Back   Circle / B"

func pad_button(key: int) -> bool:
	if not is_visible_in_tree() or _hud.page != "finder": return false
	_pad_hint()
	if key in [JOY_BUTTON_X,JOY_BUTTON_Y]:
		_powers.step(1 if key==JOY_BUTTON_X else -1)
		return true
	if _powers._pinned>=0:
		_powers.clear()
		if key in [JOY_BUTTON_B,JOY_BUTTON_BACK]:return true
	var current := get_viewport().gui_get_focus_owner()
	if not current or not is_ancestor_of(current): current = _list
	match key:
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			select_category(10 if _category == 0 else 0)
			_list.grab_focus()
			_list.ensure_current_is_visible.call_deferred()
		JOY_BUTTON_B, JOY_BUTTON_BACK:
			_close_journal()
		JOY_BUTTON_A:
			# Review the entry button before committing to a trip. In particular,
			# an extra press while choosing a healer must never start a fight.
			if current == _list: _enter.grab_focus()
			elif current == _tide_toggle: _set_high_tide(not selected_high_tide)
			elif current == _boss_detail: _boss_detail.button_pressed = not _boss_detail.button_pressed
			elif current is Button and not current.disabled:
				current.pressed.emit()
				if is_visible_in_tree() and current in [_dungeons,_raids]: _list.grab_focus()
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
			_pad_step(current,key)
		_: return false
	return true

func _pad_step(current: Control, key: int) -> void:
	var horizontal := key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]
	var step := 1 if key in [JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_RIGHT] else -1
	if current == _list:
		if horizontal:
			if step > 0: (_forty if _grand else _direct if _game.direct_mode else _voyage).grab_focus()
			else: (_dungeons if _category == 0 else _raids).grab_focus()
			return
		var ids := SeaRoutes.tab(_category)
		var row := ids.find(selected_id) + step
		if row < 0: (_dungeons if _category == 0 else _raids).grab_focus()
		elif row >= ids.size(): _enter.grab_focus()
		else: select_destination(ids[row])
		return
	# Traverse by section, independent of scroll position and monitor aspect.
	# Top links and Endless Tide only exist when opened from town.
	var rows: Array = [_arena_buttons + [_close], [_damage,_healer] + (_paths if _path_heading.get_parent().visible else [])]
	if not _endless_buttons.is_empty(): rows.append(_endless_buttons)
	rows.append_array([[_dungeons,_raids],[_list],[_direct,_voyage,_forty] if _forty.visible else [_direct,_voyage],[_boss_detail],[_tide_toggle],[_enter]])
	for i in rows.size():
		var column: int = rows[i].find(current)
		if column < 0: continue
		var target: Control
		if horizontal:
			if current in [_direct,_voyage,_boss_detail,_tide_toggle,_enter] and column == 0 and step < 0:
				target = _list
			else:
				target = rows[i][posmod(column+step,rows[i].size())]
		else:
			var group: Array = rows[posmod(i+step,rows.size())]
			target = group[mini(column,group.size()-1)]
			if _direct in group: target = _forty if _grand else _direct if _game.direct_mode else _voyage
		target.grab_focus()
		if target == _list: _list.ensure_current_is_visible()
		return
	_list.grab_focus()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _hud==null or _hud.page!="finder": return
	var mouse_return:bool= event is InputEventMouseMotion and _powers._pad_keys and event.relative.length_squared()>4.
	if mouse_return or ((event is InputEventKey or event is InputEventMouseButton) and event.pressed):
		_close.text = "Close   Esc"
		_folio_keys.text="Inspect   1–5"
		_show_controls(false)
		if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if _powers.page_click(event.position):
				get_viewport().set_input_as_handled()
				return
			var over:=get_viewport().gui_get_hovered_control()
			if not _powers.get_global_rect().has_point(event.position) and (not over is Button or over not in _paths) and over not in [_healer,_damage]:
				_powers.clear()
	# Controller input is routed through HarborPad to track held buttons.
	if event is InputEventJoypadButton: return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _powers._pinned>=0:_powers.clear()
		else:_close_journal()
	elif event is InputEventKey and event.pressed and not event.echo and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed):
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if key in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_KP_1,KEY_KP_2,KEY_KP_3,KEY_KP_4,KEY_KP_5]:
			get_viewport().set_input_as_handled()
			_powers.toggle(key-KEY_KP_1 if key>=KEY_KP_1 else key-KEY_1)
			return
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and _powers._pinned>=0:
			_powers.clear()
			get_viewport().set_input_as_handled()
			return
		if key<KEY_F1 or key>KEY_F6:_powers.clear()
		if key==KEY_B and _forty.visible:
			get_viewport().set_input_as_handled()
			_choose_grand()
			_list.grab_focus()
		elif key in [KEY_D,KEY_V]:
			get_viewport().set_input_as_handled()
			_choose_route(key==KEY_D)
			_list.grab_focus()
		elif key>=KEY_F1 and key<=KEY_F6:
			get_viewport().set_input_as_handled()
			_choose_role(true,key-KEY_F1)
