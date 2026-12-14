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
	var shadow := {"physical":24*1024*mib,"free":12*1024*mib,"available":15*1024*mib}
	for gpu in ["NVIDIA GeForce RTX 4080","NVIDIA GeForce RTX 4080 SUPER"]:
		trial.check(Quality.choose_automatic(shadow,gpu,true)=="ultra","4080 with 24 GB selects Ultra under Vulkan")
		trial.check(Quality.choose_automatic(shadow,gpu,false)=="high","Compatibility keeps the conservative profile")
		report.resolver_cases+=2
	trial.check(Quality.choose_automatic(shadow,"NVIDIA GeForce GTX 1650",true)=="high","RAM alone cannot promote a GPU to Ultra")
	shadow.free=1000*mib
	trial.check(Quality.choose_automatic(shadow,"NVIDIA GeForce RTX 4080",true)=="balanced","Memory pressure overrides the 4080 recommendation")
	report.resolver_cases+=2

func desktop() -> void:
	var view: Viewport = game.get_viewport()
	var backend := RenderingServer.get_current_rendering_driver_name()
	trial.check(view.anisotropic_filtering_level==Viewport.ANISOTROPY_16X,"Anisotropic filtering is set to 16x on the 3D viewport")
	trial.check(ProjectSettings.get_setting(Quality.SWAPCHAIN_SETTING)==3,"Three swapchain images requested at startup")
	if backend == "vulkan":
		trial.check(game.graphics.triple_buffer_requested() and DisplayServer.window_get_vsync_mode()==DisplayServer.VSYNC_ENABLED,
				"Vulkan uses V-Sync with a three-image request")
	trial.check(menu.boost.text.begins_with("On") == game.graphics.boost_active(),"Boost status follows the native handshake")
	var surface: ShaderMaterial = game.world.harbor_surface
	if DisplayServer.get_name()!="headless":
		var slate: Texture2D = surface.get_shader_parameter("slate")
		trial.check(slate.get_image().has_mipmaps(),"Harbor water has a mip chain")
		trial.check(surface.shader.code.contains("filter_linear_mipmap_anisotropic"),"Water uses the anisotropic sampler")
	var paving: MeshInstance3D = game.world.stage.get_node("Joint0/Joint1/Joint2")
	var finish := paving.get_surface_override_material(0) as ShaderMaterial
	trial.check(finish!=null and finish.shader.resource_path=="res://code/harbor_paving.gdshader" and
			paving.mesh.surface_get_material(0) is BaseMaterial3D,"The harbor deck uses the mineral finish without mutating the shared scene")
	report["device"]={"backend":backend,"anisotropy":1 << int(view.anisotropic_filtering_level),
			"vsync":DisplayServer.window_get_vsync_mode(),"triple_buffer_requested":game.graphics.triple_buffer_requested(),
			"boost_active":game.graphics.boost_active()}

func occlusion_controls() -> void:
	var env: Environment = game.world.environment_node.environment
	trial.check(menu.occlusion.disabled==not game.graphics.forward_plus,"Occlusion reflects the renderer")
	if not game.graphics.forward_plus:
		trial.check(not env.ssao_enabled,"Compatibility shows occlusion as unavailable")
		return
	await click("AmbientOcclusion")
	trial.check(not env.ssao_enabled and not game.profile.ambient_occlusion,"Occlusion turns off without changing quality")
	game.profile.ambient_occlusion=true
	game.load_profile()
	trial.check(not env.ssao_enabled and not game.profile.ambient_occlusion,"Occlusion preference survives loading the save")
	await click("AmbientOcclusion")
	trial.check(env.ssao_enabled and menu.occlusion.text=="On","Occlusion turns back on")

func harbor_frame(label: String) -> void:
	hud.modal.hide()
	await input.settle()
	await trial.snap(label)
	hud.modal.show()
	await input.settle()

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
	var atlas := 8192 if actual=="ultra" else (4096 if actual=="high" else 2048)
	var view: Viewport = game.get_viewport()
	var expected_msaa := Viewport.MSAA_4X if actual=="ultra" else (Viewport.MSAA_2X if actual=="high" else Viewport.MSAA_DISABLED)
	trial.check(view.msaa_3d==expected_msaa,"The active preset applies the intended edge sampling")
	var fxaa := actual=="balanced" and bool(game.graphics.forward_plus)
	trial.check((view.screen_space_aa==Viewport.SCREEN_SPACE_AA_FXAA)==fxaa,"Use FXAA only on the Balanced Forward+ preset")
	trial.check(menu.caption.text.contains("FXAA")==fxaa,"The caption identifies the active screen-space filter")
	trial.check(view.positional_shadow_atlas_size==mini(4096,atlas),"Room lights use the selected shadow size")
	var env: Environment = game.world.environment_node.environment
	var expected_ssr: bool = game.graphics.forward_plus and actual!="balanced" and not game.world.raytracing_active()
	trial.check(game.profile.graphics_mode==selected and game.graphics.active==actual and game.graphics.shadow_size==atlas
			and env.ssr_enabled==expected_ssr and env.ssao_enabled==game.graphics.forward_plus,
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
			"ssr":env.ssr_enabled,"ssao":env.ssao_enabled,"msaa":int(view.msaa_3d),"mip_bias":view.texture_mipmap_bias})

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
	var prior: bool = game.world.raytracing_requested()
	var enable_found := false
	if supported:
		if prior:await click("TraceMode")
		await click("TraceMode")
		var timeout := Time.get_ticks_msec()+15000
		while game.world.raytracing_requested() and not game.world.raytracing_active() and Time.get_ticks_msec()<timeout:
			await trial.get_tree().process_frame
		enable_found=game.world.raytracing_active() and game.profile.rt and menu.tracing.text=="On"
		trial.check(enable_found,"Turning ray tracing on enables the active world compositor on supported hardware")
		if enable_found:
			trial.check(not game.world.environment_node.environment.ssr_enabled,"Ray tracing replaces screen-space reflections")
			await harbor_frame("Harbor-Ray-Tracing")
		if game.world.raytracing_requested():await click("TraceMode")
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
	desktop()
	assert_mode("auto")
	fit_controls()
	await trial.snap("Graphics-Settings")
	await occlusion_controls()
	if not await click("PresetBalanced"):return report
	assert_mode("balanced")
	await harbor_frame("Harbor-Balanced")
	var balanced := hud.modal.find_child("PresetBalanced",true,false) as Button
	balanced.grab_focus()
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
	await harbor_frame("Harbor-High")
	if not await click("PresetUltra"):return report
	assert_mode("ultra")
	fit_controls()
	await trial.snap("Graphics-Ultra")
	await harbor_frame("Harbor-Ultra")
	game.profile.graphics_mode="auto"
	game.load_profile()
	trial.check(game.profile.graphics_mode=="ultra","Ultra survives a profile reload")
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
