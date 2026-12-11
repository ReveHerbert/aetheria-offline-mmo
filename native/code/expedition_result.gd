extends VBoxContainer

const Journal = preload("res://code/expedition_journal.gd")
const MAP_ART = preload("res://art/expedition_journal.png")
const PEWTER = Color("#adbec5")
const GOLD = Color("#dfc69a")

func setup(hud) -> void:
	name = "ExpeditionResult"
	var game = hud.game
	var victory: bool = game.hp > 0
	var route: Dictionary = game.route()
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",13)
	var hero := Control.new()
	hero.custom_minimum_size.y = 165
	hero.clip_contents = true
	add_child(hero)
	var art := TextureRect.new()
	art.texture = hud.atlas(MAP_ART,int(route.rooms[0].map),2,3)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.modulate = Color.WHITE if victory else Color("#abb6c1")
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade := GradientTexture2D.new()
	fade.fill_from = Vector2(.5,0)
	fade.fill_to = Vector2(.5,1)
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color("#0c142300"),Color("#070d15f7")])
	var shade := TextureRect.new()
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := VBoxContainer.new()
	hero.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.offset_left = 18
	title.offset_right = -12
	title.offset_bottom = -12
	title.alignment = BoxContainer.ALIGNMENT_END
	title.add_theme_constant_override("separation",1)
	var outcome: String = "Expedition complete" if victory else "The party has fallen"
	if game.high_tide: outcome = "High Tide cleared" if victory else "High Tide   ·   The party has fallen"
	var heading: Label = hud.label(outcome,18,false,GOLD if victory else PEWTER)
	heading.name = "ResultOutcome"
	title.add_child(heading)
	title.add_child(hud.label(route.name,29,true))
	if game.high_tide:
		var record: Dictionary = game.tide_record(game.site)
		var best := int(record.get("best_ms",0))
		var metrics := HBoxContainer.new()
		metrics.add_theme_constant_override("separation",18)
		add_child(metrics)
		_metric(hud,metrics,"Clear time" if victory else "Attempt time",Journal.format_clear_time(roundi(game.run_clock*1000)),"ResultRunTime")
		_metric(hud,metrics,"Personal best",Journal.format_clear_time(best) if best>0 else "—","ResultBest")
		_metric(hud,metrics,"High Tide clears",str(int(record.get("clears",0))),"ResultClears")
	if not game.reward_note.is_empty():
		var result_note: Label = hud.paragraph(self,game.reward_note,18)
		result_note.name = "ResultReward"
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(space)
	var rule := ColorRect.new()
	rule.color = Color("#53606c")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 1
	add_child(rule)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation",10)
	add_child(actions)
	var leave: Button = hud.button("Return to Lysmer",game.city)
	leave.name = "ReturnToLysmer"
	actions.add_child(leave)
	var caption := "Enter again"
	if game.high_tide: caption = "Enter High Tide again" if victory else "Retry High Tide"
	var retry: Button = hud.button(caption,game.join.bind(game.site,game.high_tide))
	retry.name = "RetryExpedition"
	actions.add_child(retry)
	for button: Button in [leave,retry]:
		button.custom_minimum_size.x = 178
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.focus_mode = Control.FOCUS_ALL
	leave.focus_next = leave.get_path_to(retry)
	leave.focus_previous = leave.focus_next
	retry.focus_next = retry.get_path_to(leave)
	retry.focus_previous = retry.focus_next
	leave.grab_focus.call_deferred()

func _metric(hud, row: HBoxContainer, caption: String, value: String, control_name: String) -> void:
	var field := VBoxContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_constant_override("separation",1)
	row.add_child(field)
	field.add_child(hud.label(caption,16,false,PEWTER))
	var amount: Label = hud.label(value,24,true)
	amount.name = control_name
	field.add_child(amount)
