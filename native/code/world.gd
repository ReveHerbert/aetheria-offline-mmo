extends Node3D
signal raytracing_changed
var environment_node:WorldEnvironment
var stage
var water
var harbor_surface: ShaderMaterial
var camera:Camera3D
var distance=20.0
var initialized=false
var rt_effect
var rt_supported=false
var rt_error := ""
var cached_scenes={}
var stage_asset=""
var moon:DirectionalLight3D
var sky_light:OmniLight3D
const FieldRevival = preload("res://code/field_revival.gd")

func setup() -> void:
	if RenderingServer.get_rendering_device() != null:
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	var sky=Sky.new()
	var atmosphere=ProceduralSkyMaterial.new()
	atmosphere.sky_top_color=Color("#34455c");atmosphere.sky_horizon_color=Color("#8493a3")
	atmosphere.ground_bottom_color=Color("#19202b");atmosphere.ground_horizon_color=Color("#4a5664")
	sky.sky_material=atmosphere
	var env=Environment.new();env.background_mode=Environment.BG_SKY;env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#92a6bc");env.ambient_light_energy=.61
	env.tonemap_mode=Environment.TONE_MAPPER_ACES;env.tonemap_exposure=.92
	env.fog_enabled=true;env.fog_light_color=Color("#778ba2");env.fog_density=.009
	env.ssao_radius=.8;env.ssao_intensity=1.4
	env.ssr_max_steps=48
	env.glow_enabled=true;env.glow_intensity=.32;env.glow_bloom=.045
	environment_node=WorldEnvironment.new();environment_node.environment=env;add_child(environment_node)
	moon=DirectionalLight3D.new();moon.light_color=Color("#d0e1fc");moon.light_energy=2.1
	moon.rotation_degrees=Vector3(-53,-32,0);moon.shadow_enabled=true;moon.directional_shadow_max_distance=58
	add_child(moon)
	sky_light=OmniLight3D.new();sky_light.light_color=Color("#b9d8e9");sky_light.light_energy=1.15;sky_light.omni_range=7;add_child(sky_light)
	camera=Camera3D.new();camera.fov=36;camera.near=.20;camera.far=170;add_child(camera);camera.current=true
	var mat=ShaderMaterial.new();mat.shader=load("res://code/harbor_water.gdshader");mat.set_shader_parameter("slate",load("res://art/slate.webp"))
	water=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(185,165);plane.subdivide_width=70;plane.subdivide_depth=64
	harbor_surface = mat
	water.mesh=plane;water.material_override=mat;water.position.y=-1.42;add_child(water)
	var device=RenderingServer.get_rendering_device()
	rt_supported = device != null and RenderingServer.get_current_rendering_method() == "forward_plus" \
			and RenderingServer.get_current_rendering_driver_name() == "vulkan" \
			and device.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE)
	var revival = FieldRevival.new()
	add_child(revival)
	revival.setup(get_parent())

func raytracing_active() -> bool:
	return raytracing_requested() and rt_effect.get_render_status() == "active"

func raytracing_requested() -> bool:
	if not rt_supported or not is_instance_valid(rt_effect) or not rt_effect.enabled:
		return false
	var compositor = environment_node.compositor
	return compositor != null and rt_effect in compositor.compositor_effects

func set_raytracing(on:bool) -> bool:
	if not rt_supported:return false
	if on == raytracing_requested(): return true
	rt_error = ""
	if on:
		var script := preload("res://addons/True_Ray_Tracing/RayTracing.gd")
		rt_effect = script.new()
		rt_effect.render_in_editor = false
		rt_effect.debug_mode = script.DebugMode.HYBRID_REFLECTIONS
		rt_effect.global_illumination = false
		rt_effect.samples_per_frame = 1
		rt_effect.max_reflection_bounces = 1
		rt_effect.temporal_accumulation = false
		rt_effect.denoiser_enabled = false
		rt_effect.max_multimesh_instances = 4096
		rt_effect.render_status_changed.connect(_trace_status.bind(rt_effect.get_instance_id()))
		var compositor := Compositor.new()
		compositor.compositor_effects = [rt_effect]
		environment_node.compositor = compositor
	else:
		environment_node.compositor = null
		rt_effect = null
	raytracing_changed.emit()
	return true

func _trace_status(status: String, emitter: int) -> void:
	# A render-thread callback may arrive after toggling off or restarting.
	if not is_instance_valid(rt_effect) or emitter != rt_effect.get_instance_id(): return
	if status == "failed":
		rt_error = rt_effect.get_render_error()
		environment_node.compositor = null
		rt_effect = null
		push_warning("Ray-traced reflections unavailable: " + rt_error)
	raytracing_changed.emit()

func instance(asset:String):
	if not cached_scenes.has(asset):
		var path := "res://assets/glassvault.tscn" if asset=="glassvault" else "res://assets/%s.scn"%asset
		cached_scenes[asset]=load(path)
	var figure: Node3D = cached_scenes[asset].instantiate()
	if asset.begins_with("wizard"):
		var look := int(asset.trim_prefix("wizard"))
		preload("res://code/churchwarden.gd").fit(figure,look)
		preload("res://code/wizard_astrolabe.gd").fit(figure,look)
	return figure

func place(asset:String, actor_models:=PackedStringArray()):
	if is_instance_valid(stage):stage.free()
	# Keep the PackedScenes shared by the departing and arriving rosters.
	# Drop all others before allocating the new stage's textures and meshes.
	for key in cached_scenes.keys():
		if key != asset and not actor_models.has(key):
			cached_scenes.erase(key)
	water.material_override = harbor_surface
	stage_asset=asset
	stage=load("res://code/wyrm_landing.gd").new() if asset=="wyrm_landing" else instance(asset)
	if stage_asset == "lysmer": preload("res://code/harbor_paving.gd").dress(stage)
	add_child(stage);initialized=false
	for batch in stage.find_children("*","MultiMeshInstance3D",true,false):
		var geometry:MultiMesh=batch.multimesh
		# The baked buffer belongs to the shared MultiMesh, not each new node.
		if batch.has_meta("instance_buffer") and not geometry.has_meta("aetheria_buffer_restored"):
			geometry.instance_count=int(batch.get_meta("instance_total"))
			geometry.buffer=batch.get_meta("instance_buffer")
			geometry.custom_aabb=AABB(Vector3(-32,-5,-25),Vector3(64,22,55))
			geometry.set_meta("aetheria_buffer_restored",true)
	var crypt = asset=="bellcrypt"
	var vault = asset=="glassvault"
	var env=environment_node.environment
	env.fog_density=.0028 if asset=="lysmer" else .0045
	env.ambient_light_energy=.42 if crypt else .46 if vault else .61
	get_parent().graphics.refresh_effects()
	if crypt or vault:
		env.volumetric_fog_density=.009 if vault else .012
		env.volumetric_fog_albedo=Color("#96aebb")
		env.volumetric_fog_length=39.0
		env.volumetric_fog_anisotropy=.32
		env.volumetric_fog_ambient_inject=.23
	if crypt:
		window_light(Vector3(-7.3,6.8,-7.8),Vector3(-2,0,.4),Color("#99c9e6"),5.8)
		window_light(Vector3(3.2,7.3,-8.4),Vector3(5,0,.55),Color("#c1d9e3"),6.2)
	if vault:
		window_light(Vector3(-6,7,-8),Vector3(-1,0,0),Color("#a1c9d5"),5.4)
		window_light(Vector3(5,7.6,-7.5),Vector3(3.4,0,-.2),Color("#c8d6cb"),6.2)
	moon.rotation_degrees=Vector3(-41,-51,0) if crypt else Vector3(-53,-32,0)
	moon.light_energy=1.5 if crypt else 1.41 if vault else 2.1
	moon.light_volumetric_fog_energy=.26 if crypt else 1.0
	sky_light.light_volumetric_fog_energy=.0

# A grazing key reveals the archivolts and the low bevels of the wet paving.
# The next place() restores the harbor surface and the default rig.
func light_ossuary() -> void:
	environment_node.environment.ambient_light_energy = .48
	moon.rotation_degrees = Vector3(-37, -49, 0)
	moon.light_energy = 1.78
	var tide := ShaderMaterial.new()
	tide.shader = preload("res://code/ossuary_water.gdshader")
	tide.set_shader_parameter("current_grain", harbor_surface.get_shader_parameter("slate"))
	water.material_override = tide
	for lamp: OmniLight3D in stage.find_children("*", "OmniLight3D", true, false):
		if lamp.global_position.z < -5.:
			lamp.light_color = Color("#9bd4e7") if stage_asset == "reef" else Color("#e4c599")
			lamp.light_energy = 2.65
			lamp.omni_range = 4.7
			lamp.omni_attenuation = 1.34

func window_light(origin:Vector3, target:Vector3, tint:Color, energy:float):
	var shaft=SpotLight3D.new()
	stage.add_child(shaft)
	shaft.position=origin
	shaft.look_at(target,Vector3.UP)
	shaft.light_color=tint
	shaft.light_energy=energy
	shaft.spot_range=21.0
	shaft.spot_attenuation=.66
	shaft.spot_angle=24.0
	shaft.light_volumetric_fog_energy=2.1
	shaft.shadow_enabled=true

func follow(position3:Vector3,dt:float,town:bool,focus_offset:=Vector3.ZERO):
	var target=position3+focus_offset+Vector3(0,.27,-.82)
	var r=distance*(1 if town else 1.18)
	var eye=target+Vector3(.095,.782,.617).normalized()*r
	camera.global_position=camera.global_position.lerp(eye,1-exp(-11*dt)) if initialized else eye
	camera.rotation=Vector3(-.898,.153,0)
	camera.look_at(camera.global_position-Vector3(.095,.782,.617),Vector3.UP)
	initialized=true;sky_light.global_position=position3+Vector3(-1.3,2.4,.8)

func ground_point(screen:Vector2):
	return Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(screen),camera.project_ray_normal(screen))
