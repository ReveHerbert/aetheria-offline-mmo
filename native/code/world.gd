extends Node3D
signal raytracing_changed
var environment_node:WorldEnvironment
var stage
var water
var harbor_surface: ShaderMaterial
var first_light := preload("res://code/first_light.gd").new()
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
	var atmosphere=ShaderMaterial.new()
	atmosphere.shader=preload("res://code/winter_sound.gdshader")
	atmosphere.set_shader_parameter("silk",preload("res://art/membrane.webp"))
	atmosphere.set_shader_parameter("salt",preload("res://art/slate.webp"))
	sky.sky_material=atmosphere
	var env=Environment.new();env.background_mode=Environment.BG_SKY;env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#92a6bc");env.ambient_light_energy=.61
	env.tonemap_mode=Environment.TONE_MAPPER_ACES;env.tonemap_exposure=.66
	env.fog_enabled=true;env.fog_light_color=Color("#778ba2");env.fog_density=.009
	env.ssao_radius=.8;env.ssao_intensity=1.4
	env.ssr_max_steps=48
	env.glow_enabled=true;env.glow_intensity=.32;env.glow_bloom=.045
	environment_node=WorldEnvironment.new();environment_node.environment=env;add_child(environment_node)
	moon=DirectionalLight3D.new();moon.light_color=Color("#d0e1fc");moon.light_energy=2.1
	moon.rotation_degrees=Vector3(-53,-32,0);moon.shadow_enabled=true;moon.directional_shadow_max_distance=58
	add_child(moon)
	var bounce:=DirectionalLight3D.new()
	bounce.name="Seaglass"
	bounce.rotation_degrees=Vector3(-19.,-23.,0.)
	bounce.light_color=Color("#83cabc")
	bounce.light_energy=.34
	bounce.light_specular=.48
	bounce.light_volumetric_fog_energy=.0
	add_child(bounce)
	sky_light=OmniLight3D.new();sky_light.light_color=Color("#b9d8e9");sky_light.light_energy=1.15;sky_light.omni_range=7;add_child(sky_light)
	camera=Camera3D.new();camera.fov=36;camera.near=.20;camera.far=255;add_child(camera);camera.current=true
	preload("res://code/gloaming.gd").install(camera)
	var mat=ShaderMaterial.new();mat.shader=load("res://code/harbor_water.gdshader");mat.set_shader_parameter("slate",load("res://art/slate.webp"))
	water=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(185,165);plane.subdivide_width=70;plane.subdivide_depth=64
	harbor_surface = mat
	first_light.bind_surface(mat)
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
	if asset.begins_with("mount") and asset.trim_prefix("mount").is_valid_int():
		var id:=int(asset.trim_prefix("mount"))
		if id>=5 and id<preload("res://code/stable_registry.gd").NAMES.size():
			# The imported rig supplies the rider socket and idle/stride clips.
			# Load only its scene. Avoid building the spectral dragon underneath.
			if not cached_scenes.has("mount0"):cached_scenes["mount0"]=load("res://assets/mount0.scn")
			var legendary:Node3D=cached_scenes["mount0"].instantiate()
			preload("res://code/legend_mount.gd").dress(legendary,id,0)
			return legendary
	if asset=="mount3":return instance("mount1")
	if asset=="mount4":return instance("mount0")
	if not cached_scenes.has(asset):
		var path := "res://assets/glassvault.tscn" if asset=="glassvault" else "res://assets/%s.scn"%asset
		# The stable's Obsidian Seadrake is a walking quadruped. Only the
		# wild sea serpents retain their swimming rig and broad fins.
		cached_scenes[asset]=load("res://assets/mount0.scn" if asset=="mount2" else path)
	var figure: Node3D = cached_scenes[asset].instantiate()
	if asset in ["beastW","beastD","beastS"]:
		preload("res://code/encounter_forms.gd").prepare(asset)
	if asset.begins_with("wizard"):
		preload("res://code/churchwarden.gd").fit(figure, int(asset.trim_prefix("wizard")))
	elif asset=="mount0":
		preload("res://code/drowned_king.gd").saddle(figure)
	elif asset=="beastW":
		preload("res://code/whitecap_wyrm.gd").airborne(figure)
	elif asset=="beastD":
		preload("res://code/storm_drake.gd").dress(figure)
	elif asset=="beastS":
		preload("res://code/brine_serpent.gd").dress(figure)
	elif asset=="mount2":
		preload("res://code/obsidian_drake.gd").dress(figure)
	elif asset in ["mount1","vaelora"]:
		preload("res://code/deep_skin.gd").fit(figure,asset)
	if asset=="mount1":
		preload("res://code/portrait_tack.gd").fit(figure,int(asset.right(1)))
	return figure

func place(asset:String, actor_models:=PackedStringArray()):
	view.clearance.setup(null)
	if is_instance_valid(stage):stage.free()
	# Reuse the harbor, six wizard looks and five common combat rigs between
	# queues. Each visit still creates new nodes. Drop mounts and unique maps.
	for key in cached_scenes.keys():
		if key=="lysmer" or key.begins_with("wizard") or key in ["beastC","beastJ","beastS","beastD","beastW"]:continue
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
	var harbor := asset == "lysmer"
	env.sky_rotation=Vector3.ZERO
	# The expanded college pushes the eastern flight limit past x=93.
	# Preserve the original water mesh density and bounds in encounters.
	# The Titan orbit can see past the former edge of the sea.
	water.mesh.size=Vector2(768,672) if harbor else Vector2(300,165)
	water.mesh.subdivide_depth=192 if harbor else 64
	water.mesh.subdivide_width=224 if harbor else 112
	# Keep the shadows readable while giving the lanterns and spell tells
	# headroom. Restrict the grade to the 3D world, never the canvas.
	env.tonemap_exposure=.65 if harbor else .72 if crypt or vault else .64
	env.fog_sky_affect=.34 if harbor else .61
	env.volumetric_fog_sky_affect=.33 if harbor else .76
	if harbor or asset=="stars":preload("res://code/open_water.gd").dress(stage,harbor)
	first_light.reset(harbor and get_parent().town)
	harbor_surface.set_shader_parameter("harbor", harbor)
	env.fog_light_color=Color("#254539") if harbor else Color("#32594f")
	env.fog_density = .0075 if harbor else .0062
	env.ambient_light_energy = .35 if harbor else .40 if crypt else .42 if vault else .44
	env.ambient_light_color = Color("#a9b5b8") if harbor else Color("#92a6bc")
	env.glow_intensity = .32 if harbor else .235
	env.glow_bloom = .0 if harbor else .012
	env.ssao_intensity = 2.2 if harbor else 1.4
	env.ssao_light_affect = .37 if harbor else 0.
	env.ssao_radius = .58 if harbor else .8
	get_parent().graphics.refresh_effects()
	if harbor:
		stage.add_child(preload("res://code/harbor_arcade.gd").new())
		stage.add_child(preload("res://code/harbor_mist.gd").new())
		stage.add_child(preload("res://code/harbor_rowan.gd").new())
		stage.add_child(preload("res://code/harbor_votives.gd").new())
		preload("res://code/brine_fern.gd").new().college(stage)
		env.volumetric_fog_density = .0105
		env.volumetric_fog_albedo = Color("#6a9083")
		env.volumetric_fog_length = 43.
		env.volumetric_fog_anisotropy = .34
		env.volumetric_fog_ambient_inject = .12
		window_light(Vector3(7,8,-6),Vector3(-.2,.3,1.3),Color("#ffe1ad"),6.2)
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
	moon.rotation_degrees=Vector3(-28,131,0) if harbor else Vector3(-41,-51,0) if crypt else Vector3(-53,-32,0)
	moon.light_color = Color("#bbdfcd") if harbor else Color("#d0e1fc")
	moon.light_energy=1.46 if harbor else 1.34 if crypt else 1.26 if vault else 1.48
	moon.light_volumetric_fog_energy=.39 if harbor else .26 if crypt else 1.0
	sky_light.light_energy = 1.77 if harbor else 1.15
	sky_light.light_color = Color("#fff0cf") if harbor else Color("#b9d8e9")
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

const Lens=preload("res://code/meridian_lens.gd")
var lens:=Lens.new()
var diagonal:=true
var view:=preload("res://code/shoulder_view.gd").new()

var _look_point:=Vector3.ZERO
var _look_axis:=Vector3.BACK
var _look_distance:=20.

func _top_clearance() -> float:
	var aspect:=get_viewport().get_visible_rect().size.aspect()
	var id:int=get_parent().profile.mount
	var extra:=14.8 if id==16 else 12.1 if id==15 else 10.9 if id in [12,13,14,17,18,28] else 0.
	var stature:=preload("res://code/mount_stature.gd").size_at(get_parent())
	if id==0:extra=13.8
	if id in [2,12,13,14,15]:extra=maxf(extra,12.5)
	if stature>4.:extra+=1.+clampf((distance-14.)*.24,-1.5,2.4)
	return maxf(extra,9.55*clampf((16./9.)/aspect,1.,4./3.))*stature

func _top_follow(position3:Vector3,dt:float,town:bool,focus_offset:=Vector3.ZERO):
	var close := 1. - smoothstep(5.,14.,distance) if town else 0.
	var framing := Vector3(0,.58,-1.47).lerp(Vector3(0,1.35,0),close)
	if town and get_parent().riding: framing.y += .57*close
	var target:Vector3=position3+focus_offset+(framing if town else Vector3(0,.56,-1.02))
	var r:float=distance*(1. if town else 1.045)
	if town and get_parent().riding: r = maxf(r,ride_clearance())
	var axis := Vector3(.105,.61,.785).lerp(Vector3(.23,.18,.96),close) if town else Vector3(.11,.655,.748)
	if diagonal:
		axis=Lens.FIELD.lerp(Vector3(-.34,.31,.89),close) if town else Lens.FIELD
		if town:
			target=position3+focus_offset+Vector3(.34,.72,-.83).lerp(Vector3(0,framing.y,0),close)
		else:
			var local:Vector3=position3-Vector3.RIGHT*get_parent().voyage.center()
			target=position3+lens.framing(get_parent(),local,focus_offset+Vector3(.28,.91,-.44),r,get_viewport().get_visible_rect().size.aspect())
	if town and position3.x>12.:
		var approach:=smoothstep(12.,18.,position3.x)*(1.-smoothstep(21.,31.,position3.x))
		var court:=smoothstep(24.,32.,position3.x)
		axis=axis.lerp(Vector3(-.72,.38,.69),approach*.77)
		axis.y-=court*(.15 if diagonal else .133)*(1.-close)
		if diagonal and not get_parent().riding:
			target+=Vector3(.51,.21,-1.47)*court*(1.-close)
		target.y+=(approach*.10+court*.10) if get_parent().riding else approach*(.79+.58*close)+court*.39
		target.x+=approach*(.12 if get_parent().riding else 1.14)
	if town and "gates" in get_parent() and get_parent().gates.away():
		var vault:bool=get_parent().gates.timeless()
		var rise:=smoothstep(1.,11.,position3.y)
		axis=Vector3(.09,lerpf(.29 if vault else .39,.69,rise),.93)
		if diagonal and not vault and get_parent().gates.current!=get_parent().gates.HALL:
			axis=Lens.FIELD.lerp(Vector3(-.19,.82,.54),rise)
		target=position3+Vector3(0,1.45 if get_parent().riding else 1.25,-.54)
		if vault:r=minf(r,16.)
		if get_parent().gates.current==get_parent().gates.HALL:axis.x=0.
		if get_parent().gates.wing==13:
			axis=Vector3(0.,.95,.36)
			target.y=position3.y+.82
			r=clampf(r,8.,17.)
	if town and get_parent().riding:
		if diagonal:r*=1.10
		target.y+=preload("res://code/mount_stature.gd").shoulder(get_parent())*.84
		if r>40.:
			axis=Vector3(-.28,.81,.53) if diagonal else Vector3(.09,.81,.59)
			target.y+=2.6
			r*=1.09
	# Swing about the focus, keeping the rider on the same sight line as
	# the lens turns at each end of the bridge. Never cut across the arc.
	var blend:=1.-exp(-11.*dt) if initialized else 1.
	var ease:=1.-exp(-7.5*dt) if initialized and get_parent().profile.get("soothing",true) else blend
	_look_point=_look_point.lerp(target,blend)
	_look_axis=_look_axis.slerp(axis.normalized(),ease).normalized()
	_look_distance=lerpf(_look_distance,r,ease)
	camera.global_position=_look_point+_look_axis*_look_distance
	camera.look_at(_look_point,Vector3.UP)
	initialized=true;sky_light.global_position=position3+Vector3(-1.3,2.4,.8)


var mmo:=false
var _in_combat:=false
var _travel_zoom:=[20.,4.65]
var _combat_zoom:=[20.,4.7]

func _remember_zoom()->void:
	if _in_combat:_combat_zoom[int(mmo)]=distance
	else:_travel_zoom[int(mmo)]=distance

func _recall_zoom()->void:
	distance=_combat_zoom[int(mmo)] if _in_combat else _travel_zoom[int(mmo)]
	initialized=false

func zone_camera(town:bool)->void:
	if _in_combat==(not town):return
	_remember_zoom()
	_in_combat=not town
	_recall_zoom()

func perspective(over_shoulder:bool)->void:
	view.release()
	_remember_zoom()
	mmo=over_shoulder
	_recall_zoom()
	camera.near=.075 if mmo else .2
	diagonal=get_parent().profile.get("three_quarter",true)
	camera.fov=56. if mmo else (Lens.FOV if diagonal else 36.)

func ride_clearance()->float:
	if not mmo:return _top_clearance()
	return view.minimum_ride(get_parent())

func face_view(heading:Vector3)->void:
	view.face(heading,not get_parent().town)
	initialized=false

func frame_stage(area:Node3D)->void:
	view.clearance.setup(area)
	initialized=false

func view_direction(direction:Vector3)->Vector3:
	if mmo:return view.direction(direction)
	return Lens.steering(direction,camera) if diagonal else direction

# Height in excess of the ordinary combat frame, measured after fitting
# the armor. Neither social spaces nor arena rounds borrow this framing.
func boss_rise(clearance:=4.1) -> float:
	var game=get_parent()
	if game.town or game.arena.state!="" or game.enemies.is_empty():return 0.
	var foe:Dictionary=game.enemies[0]
	if not foe.get("boss",false) or foe.hp<=0.:return 0.
	return clampf(foe.plate_height-clearance,0.,3.35)

func follow(position3:Vector3,dt:float,town:bool,focus_offset:=Vector3.ZERO):
	if town and not get_parent().gates.away():
		var giant:bool=get_parent().riding and preload("res://code/mount_stature.gd").size_at(get_parent())>4.
		environment_node.environment.fog_density=.0038 if giant else .011
		environment_node.environment.volumetric_fog_density=.005 if giant else .016
	if mmo:
		view.follow(self,position3,dt,town,focus_offset)
	else:
		if not town and not diagonal:
			var local:=position3
			if get_parent().voyage.active:local.x-=get_parent().voyage.center()
			focus_offset=preload("res://code/instant_instances.gd").arrival_offset(local,distance,get_viewport().get_visible_rect().size,focus_offset)
			var rise:=boss_rise()
			if rise>0.:
				var close:=1.-smoothstep(13.,25.,distance)
				var axis:=Vector3(.11,.655,.748).normalized()
				var up:=Vector3.UP.slide(axis).normalized()
				focus_offset+=rise*(up*(.19+.54*close)+axis*.79*close)
		_top_follow(position3,dt,town,focus_offset)
	if town and get_parent().riding:
		var rise:=preload("res://code/mount_stature.gd").shoulder(get_parent())
		sky_light.global_position+=Vector3(-rise*.27,rise,.29*rise)

func ground_point(screen:Vector2):
	return Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(screen),camera.project_ray_normal(screen))
