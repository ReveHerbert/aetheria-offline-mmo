extends SceneTree
# Run with Godot 4.7: --path native --rendering-method forward_plus --rendering-driver vulkan --script res://tests/rt_probe.gd
# This isolated scene never opens the game profile or changes the desktop resolution.

const RT = preload("res://addons/True_Ray_Tracing/RayTracing.gd")

class Probe extends RT:
	var last_size := Vector2i.ZERO
	var results: Dictionary = {}

	func _compile_stages(device: RenderingDevice) -> bool:
		# Compiling SPIR-V needs no RT hardware. Never create an unsupported pipeline.
		var source := RDShaderSource.new()
		source.source_raygen = HYBRID_RAYGEN_SOURCE
		source.source_miss = MISS_SOURCE
		source.source_closest_hit = CLOSEST_HIT_SOURCE
		var spirv := device.shader_compile_spirv_from_source(source, false)
		if spirv == null:
			return false
		for stage in [RenderingDevice.SHADER_STAGE_RAYGEN, RenderingDevice.SHADER_STAGE_MISS, RenderingDevice.SHADER_STAGE_CLOSEST_HIT]:
			var error := spirv.get_stage_compile_error(stage)
			if not error.is_empty() or spirv.get_stage_bytecode(stage).is_empty():
				printerr("RT shader stage ", stage, ": ", error)
				return false
		return not device.shader_compile_binary_from_spirv(spirv, "RT probe").is_empty()

	func _render_callback(kind: int, data: RenderData) -> void:
		var buffers: RenderSceneBuffersRD = data.get_render_scene_buffers()
		var size := buffers.get_internal_size()
		if size != last_size:
			var device := RenderingServer.get_rendering_device()
			var ok := last_size != Vector2i.ZERO or _compile_stages(device)
			last_size = size
			ok = ok and kind == EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
			ok = ok and buffers.has_texture("forward_clustered", "normal_roughness")
			if ok:
				var normals := buffers.get_texture_slice("forward_clustered", "normal_roughness", 0, 0, 1, 1)
				for layer in [buffers.get_color_layer(0), buffers.get_depth_layer(0), normals]:
					if not layer.is_valid() or not device.texture_is_valid(layer):
						ok = false
						break
					var fmt := device.texture_get_format(layer)
					ok = ok and fmt.samples == RenderingDevice.TEXTURE_SAMPLES_1 and Vector2i(fmt.width, fmt.height) == size
				if ok:
					var color := device.texture_get_format(buffers.get_color_layer(0))
					ok = color.format == RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
					ok = ok and (color.usage_bits & RenderingDevice.TEXTURE_USAGE_STORAGE_BIT) != 0
			_record.call_deferred(size, buffers.get_msaa_3d(), ok)
		super(kind, data)

	func _record(size: Vector2i, msaa: int, ok: bool) -> void:
		results[size] = msaa if ok else -1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var device := RenderingServer.get_rendering_device()
	if device == null or RenderingServer.get_current_rendering_method() != "forward_plus" or RenderingServer.get_current_rendering_driver_name() != "vulkan":
		print("SKIP rt_probe requires Forward+ and Vulkan.")
		quit(0)
		return

	var scene := SubViewport.new()
	scene.world_3d = World3D.new()
	scene.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(scene)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	scene.add_child(world)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.6, 4)
	scene.add_child(camera)
	camera.look_at(Vector3(0, -0.5, 0))
	var mesh := MeshInstance3D.new()
	mesh.mesh = SphereMesh.new()
	mesh.material_override = StandardMaterial3D.new()
	mesh.material_override.roughness = 0.18
	scene.add_child(mesh)
	var mirror := MeshInstance3D.new()
	mirror.mesh = PlaneMesh.new()
	mirror.mesh.size = Vector2(6, 6)
	mirror.material_override = mesh.material_override
	mirror.position.y = -0.5
	scene.add_child(mirror)
	scene.add_child(DirectionalLight3D.new())

	var probe := Probe.new()
	probe.debug_mode = RT.DebugMode.HYBRID_REFLECTIONS
	var events: Array[String] = []
	probe.render_status_changed.connect(func(status): events.append(status))
	var ok := probe.get_render_status() == "pending"
	world.compositor = Compositor.new()
	world.compositor.compositor_effects = [probe]
	for msaa in [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]:
		var size := Vector2i(320 + 32 * msaa, 180 + 18 * msaa)
		scene.size = size
		scene.msaa_3d = msaa
		world.environment.ssao_enabled = msaa != Viewport.MSAA_2X
		for frame in 30:
			await RenderingServer.frame_post_draw
			if probe.results.has(size) and probe.get_render_status() != "pending":
				break
		var valid: bool = probe.results.get(size, -1) == msaa
		ok = ok and valid
		print("RT probe ", size, " MSAA ", 1 << msaa, "x buffers and shaders valid=", valid)

	await process_frame
	var supported := device.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE)
	var expected := "active" if supported else "failed"
	var reason := "" if supported else "Vulkan ray tracing is unavailable on this device."
	ok = ok and events == [expected] and probe.get_render_error() == reason
	print("RT probe ", device.get_device_name(), " events=", events, " ", probe.get_render_error(), " PASS=", ok)
	world.compositor = null
	scene.queue_free()
	await process_frame
	quit(0 if ok else 1)
