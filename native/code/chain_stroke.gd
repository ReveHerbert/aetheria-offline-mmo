extends MeshInstance3D

const LIFETIME := 0.235
static var discharge_shader: Shader
var discharge := ShaderMaterial.new()
var age := 0.0
var vertices := PackedVector3Array()
var uvs := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func setup(origin: Vector3, impact: Vector3, hop: int, camera: Camera3D) -> void:
	global_position = origin
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var span := impact - origin
	var sight := (camera.global_position - origin.lerp(impact, 0.5)).normalized() if camera else Vector3(0.1, 0.78, 0.61)
	var length := span.length()
	var axis := span.normalized()
	var side := axis.cross(sight).normalized()
	if side.length_squared() < 0.01:
		side = sight.cross(Vector3.RIGHT if absf(sight.x) < 0.95 else Vector3.UP).normalized()
	var bend := clampf(length * 0.13, 0.018, 0.93)
	var width := 0.235 if hop == 0 else 0.148
	var random := RandomNumberGenerator.new()
	random.seed = hash([origin.snappedf(0.02), impact.snappedf(0.02), hop])
	var knots := PackedVector3Array([Vector3.ZERO])
	var count := clampi(ceili(length * 2.7), 7, 24)
	for i in range(1, count):
		var along := (i + random.randf_range(-0.3, 0.3)) / count
		var envelope := sin(along * PI) * bend
		knots.append(span * along + envelope * (side * random.randf_range(-0.45, 0.45) +
				Vector3.UP * random.randf_range(-0.12, 0.43)))
	knots.append(span)
	if length > 0.045:
		ribbon(knots, sight, width, 0.0)
		# The cloud of short dead-end leaders branches off the main return path.
		for i in [int(count * 0.28), int(count * 0.63)]:
			var root := knots[i]
			var reach := minf(length * 0.17, 1.15)
			var turn := side * reach * (-0.65 if i < count * 0.5 else 0.68)
			var elbow := root + axis * reach * 0.40 + turn * 0.39
			ribbon(PackedVector3Array([root, elbow, elbow + axis * reach * 0.13 + turn * 0.28,
					root + axis * reach + turn + Vector3.UP * reach * 0.08]), sight, width * 0.64, 0.5)
	# A brief earth contact starts at the struck creature and crawls across the chamber floor.
	var foot := Vector3(span.x, 0.085 - origin.y, span.z)
	if impact.y > 0.13:
		ribbon(PackedVector3Array([span, span.lerp(foot, 0.35) + side * 0.11,
				span.lerp(foot, 0.61) - side * 0.055, foot]), sight, width * 0.75, 1.0)
	var bearing := random.randf_range(0.0, TAU)
	for i in 3:
		var angle := bearing + i * TAU / 3.0
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var skew := Vector3(-direction.z, 0.0, direction.x)
		var reach := random.randf_range(0.31, 0.63)
		ribbon(PackedVector3Array([foot, foot + direction * reach * 0.36 + skew * 0.07,
				foot + direction * reach * 0.62, foot + direction * reach + skew * 0.09]), sight, width * 0.54, 1.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var stroke := ArrayMesh.new()
	stroke.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = stroke
	if discharge_shader == null:
		discharge_shader = Shader.new()
		discharge_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform float age = 0.0;
void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float aa = clamp(fwidth(across) * 0.42, 0.035, 0.24);
	float fork = step(.25,COLOR.r) * (1.-step(.8,COLOR.r));
	float core = 1.0 - smoothstep(0.17 - aa, 0.17 + aa, across);
	float vapor = exp(-3.3 * across) * (1.0 - smoothstep(0.7, 1.0, across));
	float return_time = 0.078 + 0.032 * (1.0 - UV.x);
	float return_phase = (age - return_time) / 0.027;
	float recoil = exp(-return_phase * return_phase);
	float main_current = exp(-age * 12.0) + 0.81 * recoil;
	float contact = smoothstep(0.0, 0.020, age) * exp(-age * 11.0);
	float current = mix(main_current, contact, step(0.8, COLOR.r)) * (1.0 - smoothstep(0.17, 0.235, age));
	// Offset the return stroke from the leader. Let the dead ends fade
	// early, keeping the path between successive victims unmistakable.
	vec3 corona = mix(vec3(.12,.28,1.),vec3(.04,.78,.85),recoil);
	ALBEDO = corona * vapor * 1.18 + vec3(1.48,1.74,2.1) * core;
	ALPHA = clamp(current, 0.0, 1.0) * (1.-fork*smoothstep(.03,.13,age));
}
"""
	discharge.shader = discharge_shader
	material_override = discharge

func ribbon(path: PackedVector3Array, sight: Vector3, width: float, kind: float) -> void:
	var first := vertices.size()
	var previous := Vector3.ZERO
	for i in path.size():
		var tangent := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var side := tangent.cross(sight).normalized()
		if side.length_squared() < 0.01:
			side = previous if previous != Vector3.ZERO else Vector3.RIGHT
		if side.dot(previous) < 0.0:
			side = -side
		previous = side
		var along := float(i) / (path.size() - 1)
		var remaining := lerpf(1.0, 0.20, along) if kind > 0.0 else 0.84 + 0.16 * sin(PI * along)
		for edge in 2:
			vertices.append(path[i] + side * (edge * 2 - 1) * width * remaining)
			uvs.append(Vector2(along, edge))
			colors.append(Color(kind, 0.0, 0.0, 1.0))
		if i > 0:
			var j := first + i * 2
			indices.append_array(PackedInt32Array([j-2, j-1, j, j, j-1, j+1]))

func advance(dt: float) -> bool:
	age += dt
	discharge.set_shader_parameter("age", age)
	return age >= LIFETIME
