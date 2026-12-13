extends RefCounted

const MODES := ["auto", "balanced", "high", "ultra"]
const UHD := Vector2i(3840, 2160)
const MAX_SUPERSAMPLE := 2.0
const MIB := 1048576
const AUTO_HEADROOM := 2048 * MIB
const SWAPCHAIN_SETTING := "rendering/rendering_device/vsync/swapchain_image_count"
var game
var automatic := "high"
var active := ""
var shadow_size := 4096
var local_shadow_size := 4096
var forward_plus := false

static func choose_automatic(memory: Dictionary, adapter := "", vulkan := false) -> String:
	# Some Windows VMs report the total commit limit as "available". Include
	# physical capacity and free RAM before choosing the more costly effects.
	var physical := int(memory.get("physical", -1))
	var free := int(memory.get("free", -1))
	var available := int(memory.get("available", -1))
	if physical > 0 and physical <= 8192 * MIB: return "balanced"
	if free >= 0 and free < 1536 * MIB: return "balanced"
	if available >= 0 and available < AUTO_HEADROOM: return "balanced"
	# Allow some RAM to be reserved by Windows or the VM. Only promote
	# known adapters, and keep the laptop A4500 on the conservative path.
	var gpu := adapter.to_lower().strip_edges()
	if vulkan and ("rtx 4080" in gpu or gpu.ends_with("rtx a4500")) and physical >= 22 * 1024 * MIB:
		if free >= 4096 * MIB and (available < 0 or available >= 4096 * MIB):
			return "ultra"
	return "high"

func setup(realm) -> void:
	game = realm
	forward_plus = RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == "forward_plus"
	automatic = choose_automatic(OS.get_memory_info(), RenderingServer.get_video_adapter_name(),
			forward_plus and RenderingServer.get_current_rendering_driver_name() == "vulkan")
	if not game.get_viewport().size_changed.is_connected(refresh_resolution):
		game.get_viewport().size_changed.connect(refresh_resolution)
	if game.profile.get("graphics_mode", "auto") not in MODES: game.profile.graphics_mode = "auto"
	if not game.world.raytracing_changed.is_connected(refresh_effects):
		game.world.raytracing_changed.connect(refresh_effects)
	apply()

func select(mode: String) -> void:
	if mode not in MODES or game.profile.graphics_mode == mode: return
	game.profile.graphics_mode = mode
	apply()
	game.save()

# CanvasItems remain at display density. Only the world, spells and lighting
# use this scale. Keep one uniform ratio, even on wider monitors and in windows.
static func render_scale(output: Vector2i, uhd: bool) -> float:
	if not uhd or output.x <= 0 or output.y <= 0: return 1.0
	var fit := minf(float(UHD.x) / output.x, float(UHD.y) / output.y)
	return clampf(fit, 1.0, MAX_SUPERSAMPLE)

func select_resolution(uhd: bool) -> Error:
	var previous: bool = game.profile.render_uhd
	if uhd == previous: return OK
	game.profile.render_uhd = uhd
	var result: Error = game.save()
	if result != OK:
		game.profile.render_uhd = previous
		return result
	refresh_resolution()
	return OK

func refresh_resolution() -> void:
	var view: Viewport = game.get_viewport()
	var scale_factor := render_scale(game.get_window().size, game.profile.render_uhd)
	var supersample := scale_factor > 1.0
	# Supersampling replaces edge AA. Stacking 4x MSAA on top of a 4K
	# offscreen buffer can cost more memory than the whole scene.
	var msaa := Viewport.MSAA_DISABLED
	if not supersample:
		if active == "high": msaa = Viewport.MSAA_2X
		if active == "ultra": msaa = Viewport.MSAA_4X
	view.msaa_3d = msaa
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if active == "balanced" and not supersample else Viewport.SCREEN_SPACE_AA_DISABLED
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = scale_factor

func apply() -> void:
	var chosen: String = automatic if game.profile.graphics_mode == "auto" else game.profile.graphics_mode
	if chosen == active:
		refresh_resolution()
		refresh_effects()
		return
	active = chosen
	var high := active != "balanced"
	var ultra := active == "ultra"
	shadow_size = 8192 if ultra else (4096 if high else 2048)
	local_shadow_size = 4096 if high else 2048
	var view: Viewport = game.get_viewport()
	view.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
	view.positional_shadow_atlas_size = local_shadow_size
	view.texture_mipmap_bias = -.35 if ultra else (-.15 if high else 0.)
	refresh_resolution()

	var depth_16 := bool(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits", true))
	RenderingServer.directional_shadow_atlas_set_size(shadow_size, depth_16)
	var softness := RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
	if high: softness = RenderingServer.SHADOW_QUALITY_SOFT_ULTRA if ultra else RenderingServer.SHADOW_QUALITY_SOFT_HIGH
	RenderingServer.directional_soft_shadow_filter_set_quality(softness)
	RenderingServer.positional_soft_shadow_filter_set_quality(softness)
	var moon: DirectionalLight3D = game.world.moon
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high else DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 58. if high else 40.
	moon.directional_shadow_blend_splits = high
	moon.light_angular_distance = .42 if high else 0.
	if forward_plus:
		var quality := RenderingServer.ENV_SSAO_QUALITY_MEDIUM
		if high: quality = RenderingServer.ENV_SSAO_QUALITY_ULTRA if ultra else RenderingServer.ENV_SSAO_QUALITY_HIGH
		RenderingServer.environment_set_ssao_quality(quality, not high, .68 if ultra else .5, 2, 45., 65.)
	refresh_effects()

func apply_soothing() -> void:
	var enabled: bool = game.profile.get("soothing", true)
	game.magic.soothing = enabled
	# Keep canvas lettering at full contrast. Limit light spill without
	# overriding the different exposure and bloom values for each stage.
	var env: Environment = game.world.environment_node.environment
	env.adjustment_enabled = enabled
	env.adjustment_contrast = .95 if enabled else 1.
	env.adjustment_saturation = .94 if enabled else 1.
	env.glow_hdr_scale = 1.24 if enabled else 2.

func refresh_effects() -> void:
	apply_soothing()
	var environment: Environment = game.world.environment_node.environment
	var detailed := forward_plus and active != "balanced"
	environment.ssr_enabled = detailed and not game.world.raytracing_active()
	environment.ssr_max_steps = 96 if active == "ultra" else 48
	environment.ssao_enabled = forward_plus and game.profile.ambient_occlusion
	environment.ssil_enabled = environment.ssao_enabled and active=="ultra" and not game.world.raytracing_active()
	environment.ssil_radius = 2.8
	environment.ssil_intensity = .58
	environment.ssil_sharpness = .91
	environment.volumetric_fog_enabled = detailed and game.world.stage_asset in ["lysmer", "bellcrypt", "glassvault"]

func toggle_occlusion() -> void:
	if not forward_plus: return
	game.profile.ambient_occlusion = not game.profile.ambient_occlusion
	refresh_effects()
	game.save()

func triple_buffer_requested() -> bool:
	return RenderingServer.get_current_rendering_driver_name() == "vulkan" and int(ProjectSettings.get_setting(SWAPCHAIN_SETTING)) == 3

func boost_active() -> bool:
	# Only a successful driver handshake and presentation can set this flag.
	return bool(ProjectSettings.get_meta(&"wwg_reflex_boost_active", false))
