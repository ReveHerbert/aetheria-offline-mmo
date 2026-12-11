extends Node3D
var environment_node:WorldEnvironment
var stage
var water
var camera:Camera3D
var distance=20.0
var initialized=false
var rt_effect
var rt_supported=false
var cached_scenes={}
var moon:DirectionalLight3D
var sky_light:OmniLight3D

func setup() -> void:
	var sky=Sky.new()
	var atmosphere=ProceduralSkyMaterial.new()
	atmosphere.sky_top_color=Color("#34455c");atmosphere.sky_horizon_color=Color("#8493a3")
	atmosphere.ground_bottom_color=Color("#19202b");atmosphere.ground_horizon_color=Color("#4a5664")
	sky.sky_material=atmosphere
	var env=Environment.new();env.background_mode=Environment.BG_SKY;env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#92a6bc");env.ambient_light_energy=.61
	env.tonemap_mode=Environment.TONE_MAPPER_ACES;env.tonemap_exposure=.92
	env.fog_enabled=true;env.fog_light_color=Color("#778ba2");env.fog_density=.009
	env.ssao_enabled=true;env.ssao_radius=.8;env.ssao_intensity=1.4
	env.ssr_enabled=true;env.ssr_max_steps=48
	env.glow_enabled=true;env.glow_intensity=.32;env.glow_bloom=.045
	environment_node=WorldEnvironment.new();environment_node.environment=env;add_child(environment_node)
	moon=DirectionalLight3D.new();moon.light_color=Color("#d0e1fc");moon.light_energy=2.1
	moon.rotation_degrees=Vector3(-53,-32,0);moon.shadow_enabled=true;moon.directional_shadow_max_distance=58
	add_child(moon)
	sky_light=OmniLight3D.new();sky_light.light_color=Color("#b9d8e9");sky_light.light_energy=1.15;sky_light.omni_range=7;add_child(sky_light)
	camera=Camera3D.new();camera.fov=36;camera.near=.20;camera.far=170;add_child(camera);camera.current=true
	var mat=ShaderMaterial.new();mat.shader=load("res://code/harbor_water.gdshader");mat.set_shader_parameter("slate",load("res://art/slate.webp"))
	water=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(185,165);plane.subdivide_width=70;plane.subdivide_depth=64
	water.mesh=plane;water.material_override=mat;water.position.y=-1.42;add_child(water)
	var device=RenderingServer.get_rendering_device()
	rt_supported=device!=null and device.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE)

func set_raytracing(on:bool) -> bool:
	if not rt_supported:return false
	if on and not rt_effect:
		rt_effect=load("res://addons/True_Ray_Tracing/RayTracing.gd").new()
		rt_effect.render_in_editor=false;rt_effect.samples_per_frame=1;rt_effect.max_reflection_bounces=2
		rt_effect.max_multimesh_instances=4096;rt_effect.effect_callback_type=CompositorEffect.EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
		var compositor=Compositor.new();compositor.compositor_effects=[rt_effect];environment_node.compositor=compositor
	elif not on and rt_effect:
		environment_node.compositor=null;rt_effect=null
	return true

func instance(asset:String):
	if not cached_scenes.has(asset):cached_scenes[asset]=load("res://assets/%s.scn"%asset)
	return cached_scenes[asset].instantiate()

func place(asset:String):
	if is_instance_valid(stage):stage.free()
	stage=instance(asset);add_child(stage);initialized=false
	for batch in stage.find_children("*","MultiMeshInstance3D",true,false):
		var geometry:MultiMesh=batch.multimesh
		if batch.has_meta("instance_buffer"):
			geometry.instance_count=int(batch.get_meta("instance_total"))
			geometry.buffer=batch.get_meta("instance_buffer")
			geometry.custom_aabb=AABB(Vector3(-32,-5,-25),Vector3(64,22,55))
	environment_node.environment.fog_density=.0028 if asset=="lysmer" else .0045

func follow(position3:Vector3,dt:float,town:bool):
	var target=position3+Vector3(0,.27,-.82)
	var r=distance*(1 if town else 1.18)
	var eye=target+Vector3(.095,.782,.617).normalized()*r
	camera.global_position=camera.global_position.lerp(eye,1-exp(-11*dt)) if initialized else eye
	camera.rotation=Vector3(-.898,.153,0)
	camera.look_at(camera.global_position-Vector3(.095,.782,.617),Vector3.UP)
	initialized=true;sky_light.global_position=position3+Vector3(-1.3,2.4,.8)

func ground_point(screen:Vector2):
	return Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(screen),camera.project_ray_normal(screen))
