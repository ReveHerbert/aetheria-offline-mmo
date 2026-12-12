extends RefCounted

const Quality = preload("res://code/graphics_profile.gd")
var trial
var game
var input
var hud
var menu
var report := {"presets":[], "resolver_cases":0, "saved_selection":"", "layout_focus_returned":false}

func _init(harness, controls) -> void:
	trial = harness
	game = trial.g
	input = controls
	hud = game.hud

func resolver() -> void:
	var mib: int = 1024*1024
	for fixture in [
		[{"available":0},"balanced"], [{"available":2048*mib-1,"physical":32*1024*mib},"balanced"],
		[{"available":2048*mib,"physical":4*1024*mib},"balanced"], [{"available":2048*mib},"high"],
		[{"available":4096*mib,"physical":8*1024*mib},"balanced"], [{"physical":8*1024*mib+1},"high"],
		[{"available":4096*mib,"free":0},"balanced"], [{"available":4096*mib,"free":1536*mib-1},"balanced"],
		[{"available":2048*mib,"physical":8*1024*mib+1,"free":1536*mib},"high"],
		[{"available":-1,"free":-1,"physical":8*1024*mib},"balanced"],
		[{"physical":0},"high"], [{"physical":-1},"high"], [{},"high"]]:
		trial.check(Quality.choose_automatic(fixture[0])==fixture[1],"Automatic preset for memory sample "+str(fixture[0]))
		report.resolver_cases+=1

func click(id: String) -> bool:
	if not input.click_control(hud.modal,id):return false
	await input.settle()
	return true

func panel() -> bool:
	menu = hud.modal.find_child("GraphicsMenu",true,false) if is_instance_valid(hud.modal) else null
	trial.check(hud.page=="settings" and is_instance_valid(menu),"Graphics menu opened inside the pause interface")
	return is_instance_valid(menu)

func assert_mode(selected: String) -> void:
	var actual: String = game.graphics.automatic if selected=="auto" else selected
	var atlas := 4096 if actual=="high" else 2048
	trial.check(game.get_viewport().positional_shadow_atlas_size==atlas,"Room lights use the selected shadow size")
	var env: Environment = game.world.environment_node.environment
	trial.check(game.profile.graphics_mode==selected and game.graphics.active==actual and game.graphics.shadow_size==atlas
			and env.ssr_enabled==(actual=="high") and env.ssao_enabled==(actual=="high"),
			"Selected %s applies the shadow atlas, reflections and ambient occlusion of %s" % [selected,actual])
	for i in menu.presets.size():
		trial.check(menu.presets[i].button_pressed == (game.graphics.MODES[i]==selected),"Exactly one quality preset is selected")
	trial.check(menu.caption.text.contains(actual.capitalize()) and menu.caption.text.contains(str(atlas)),
			"Caption reports the effective preset and shadow size")
	var backend_size = null
	if RenderingServer.has_method("directional_shadow_atlas_get_size") and DisplayServer.get_name()!="headless":
		backend_size=RenderingServer.call("directional_shadow_atlas_get_size")
		trial.check(backend_size==atlas,"The backend reports the selected directional shadow size")
	report.presets.append({"selected":selected,"active":actual,"requested_atlas_px":atlas,"queried_atlas_px":backend_size,
			"ssr":env.ssr_enabled,"ssao":env.ssao_enabled})

func fit_controls() -> void:
	var viewport: Rect2 = trial.get_viewport().get_visible_rect().grow(1.)
	var heading := false
	for child in menu.find_children("*","Control",true,false):
		if not child.is_visible_in_tree() or not (child is Label or child is Button):continue
		var rect: Rect2 = child.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,child.size)
		trial.check(viewport.encloses(rect),"Graphics control stays within the viewport: "+str(child.name))
		if child is Label:
			var label := child as Label
			if label.text=="Graphics":heading=true
			if label.autowrap_mode==TextServer.AUTOWRAP_OFF:
				var width := label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,
						label.get_theme_font_size("font_size")).x
				trial.check(width<=label.size.x+2.,"Graphics label fits the available width: "+label.text)
			else:
				trial.check(label.get_visible_line_count()>=label.get_line_count(),"Wrapped quality description fits its allotted height")
		elif child in menu.presets:
			trial.check(child.get_combined_minimum_size().x<=child.size.x+1.,"Preset title fits its button")
	trial.check(heading and menu.device.text.contains(" × "),"Graphics banner includes a title and the actual window extent")
	var gpu := RenderingServer.get_video_adapter_name()
	if not gpu.is_empty():trial.check(gpu in menu.device.text,"The graphics menu names the actual adapter")

func ray_controls() -> void:
	var supported: bool = game.world.rt_supported
	var prior: bool = game.world.raytracing_active()
	var enable_found := false
	if supported:
		if prior:await click("TraceMode")
		await click("TraceMode")
		enable_found=game.world.raytracing_active() and game.profile.rt and menu.tracing.text=="On"
		trial.check(enable_found,"Turning ray tracing on enables the active world compositor on supported hardware")
		await click("TraceMode")
		trial.check(not game.world.raytracing_active() and not game.profile.rt and menu.tracing.text=="Off",
				"Turning ray tracing off removes the compositor")
		if prior:await click("TraceMode")
	else:
		trial.check(menu.tracing.disabled and menu.tracing.text=="Off","Unsupported hardware exposes the disabled Off state")
		input.click(input.center(menu.tracing))
		await input.settle()
		trial.check(not game.world.raytracing_active() and not game.profile.rt,"Clicking disabled tracing leaves the renderer unchanged")
	report["ray_tracing_supported"]=supported
	report["ray_tracing_enabled_observed"]=enable_found

func restore_selection() -> void:
	var file := ConfigFile.new()
	trial.check(file.load(game.save_path)==OK and file.get_value("wizard","graphics_mode","")=="balanced",
			"The quality picker writes Balanced to the Wizard save")
	game.profile.graphics_mode="auto"
	game.load_profile()
	game.graphics.setup(game)
	menu.refresh()
	assert_mode("balanced")
	report.saved_selection = game.profile.graphics_mode
	# Recreate what an old Wizard (or a future/unknown choice) supplies at
	# launch. Other saved fields continue down the normal profile loader.
	for stale in [null,"unknown-quality"]:
		if stale==null:file.erase_section_key("wizard","graphics_mode")
		else:file.set_value("wizard","graphics_mode",stale)
		trial.check(file.save(game.save_path)==OK,"Save isolated graphics compatibility fixture")
		game.profile.graphics_mode="auto"
		game.load_profile()
		game.graphics.setup(game)
		menu.refresh()
		trial.check(game.profile.graphics_mode=="auto" and game.graphics.active==game.graphics.automatic,
				"Missing and unknown saved presets fall back to Automatic")

func run() -> Dictionary:
	var original_path: String = game.save_path
	# The fixtures are disposable and must never overwrite the real Wizard.
	if original_path=="user://lysmer.cfg":game.save_path="user://graphics-qa-%d.cfg"%OS.get_process_id()
	resolver()
	trial.check(game.profile.graphics_mode=="auto","A new Wizard starts with Automatic selected")
	input.press_key(KEY_ESCAPE)
	await input.settle()
	trial.check(hud.page=="pause","Esc opens the pause menu")
	if not await click("GraphicsSettings") or not panel():return report
	assert_mode("auto")
	fit_controls()
	await trial.snap("Graphics-Settings")
	if not await click("PresetBalanced"):return report
	assert_mode("balanced")
	input.press_key(KEY_TAB)
	await input.settle()
	var high := hud.modal.find_child("PresetHigh",true,false) as Button
	trial.check(is_instance_valid(high) and high.has_focus(),"Tab moves keyboard focus from Balanced to High")
	input.press_key(KEY_ENTER)
	await input.settle()
	trial.check(game.profile.graphics_mode=="high","Enter activates the focused quality preset")
	if not await click("PresetHigh"):return report
	assert_mode("high")
	fit_controls()
	await trial.snap("Graphics-High")
	await ray_controls()
	if not await click("PresetAutomatic"):return report
	assert_mode("auto")
	if not await click("PresetBalanced"):return report
	restore_selection()
	if not await click("EditCombatLayout"):return report
	trial.check(hud.page=="layout" and is_instance_valid(hud.layout_editor),"Legacy Edit HUD Layout opens from Graphics")
	if not input.click_control(hud.layout_editor,"CancelLayout"):return report
	await input.settle()
	if not panel():return report
	var edit := hud.modal.find_child("EditCombatLayout",true,false) as Button
	report.layout_focus_returned = is_instance_valid(edit) and edit.has_focus()
	trial.check(report.layout_focus_returned,"The returning settings menu restores keyboard focus to Edit HUD Layout")
	game.save()
	game.save_path=original_path
	return report
