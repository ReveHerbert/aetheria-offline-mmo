extends RefCounted

const MODES := ["auto", "balanced", "high"]
const MIB := 1048576
const AUTO_HEADROOM := 2048 * MIB
var game
var automatic := "high"
var active := ""
var shadow_size := 4096

static func choose_automatic(memory: Dictionary) -> String:
	# Some Windows VMs report the total commit limit as "available". Include
	# physical capacity and free RAM before choosing the more costly effects.
	var physical := int(memory.get("physical", -1))
	var free := int(memory.get("free", -1))
	var available := int(memory.get("available", -1))
	if physical > 0 and physical <= 8192 * MIB: return "balanced"
	if free >= 0 and free < 1536 * MIB: return "balanced"
	return "balanced" if available >= 0 and available < AUTO_HEADROOM else "high"

func setup(realm) -> void:
	game = realm
	automatic = choose_automatic(OS.get_memory_info())
	if game.profile.get("graphics_mode", "auto") not in MODES: game.profile.graphics_mode = "auto"
	apply()

func select(mode: String) -> void:
	if mode not in MODES or game.profile.graphics_mode == mode: return
	game.profile.graphics_mode = mode
	apply()
	game.save()

func apply() -> void:
	var chosen: String = automatic if game.profile.graphics_mode == "auto" else game.profile.graphics_mode
	if chosen == active: return
	active = chosen
	var high := active == "high"
	shadow_size = 4096 if high else 2048
	game.get_viewport().positional_shadow_atlas_size = shadow_size
	var depth_16 := bool(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits", true))
	RenderingServer.directional_shadow_atlas_set_size(shadow_size, depth_16)
	var environment: Environment = game.world.environment_node.environment
	environment.ssr_enabled = high
	environment.ssao_enabled = high
	environment.volumetric_fog_enabled = high and game.world.stage_asset in ["bellcrypt", "glassvault"]
	var moon: DirectionalLight3D = game.world.moon
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high else DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 58. if high else 40.
