extends Node3D

const MARK_SECONDS := 3.5
const CLASP_COUNT := 3
# Each transverse section gives length, sweep, half-width and height.
const SECTIONS := [
	Vector4(0.010, 0.073, 0.070, 0.148), Vector4(0.075, 0.070, 0.095, 0.159),
	Vector4(0.149, 0.044, 0.086, 0.136), Vector4(0.170, 0.037, 0.083, 0.130),
	Vector4(0.302, -0.021, 0.057, 0.086), Vector4(0.423, -0.102, 0.036, 0.048),
	Vector4(0.520, -0.204, 0.004, 0.008)
]
# The ice sits between two worn silver lips above an oxidized blue-steel heel.
const SECTION_PROFILE := [
	Vector2(-0.68, 0.00), Vector2(-1.00, 0.36), Vector2(-0.54, 0.68),
	Vector2(-0.10, 1.00), Vector2(0.48, 0.64), Vector2(0.74, 0.61),
	Vector2(1.00, 0.25), Vector2(0.62, 0.00)
]
const FINISHES := [
	Color("#485963"), Color("#a5aba4"), Color("#88aeb4"), Color("#678d98"),
	Color("#abb6b3"), Color("#5e737a"), Color("#43555e"), Color("#35454d")
]
static var blades: Array[Mesh] = []

var pieces: Array[MeshInstance3D] = []
var fracturing := false
var _radius := 1.12
var _blade_size := 1.0
var _spread := 1.0
var _elapsed := 0.0
var _duration := 0.48
var _launch_radius := 0.0

func setup(is_boss: bool) -> void:
	_radius = 1.88 if is_boss else 1.12
	_blade_size = 1.36 if is_boss else 1.0
	if blades.is_empty():
		prepare_blades()
	for index in CLASP_COUNT * 2:
		var shard := MeshInstance3D.new()
		shard.name = "Shard%d" % index
		shard.mesh = blades[index % 2]
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(shard)
		pieces.append(shard)
	track(MARK_SECONDS)

static func prepare_blades() -> void:
	var silver := ShaderMaterial.new()
	silver.shader = Shader.new()
	silver.shader.code = """
shader_type spatial;
instance uniform float exposed_glint = 0.0;
varying vec3 local_point;
void vertex() {
	local_point = VERTEX;
}
void fragment() {
	float ice = step(0.8, COLOR.a);
	float lip = step(0.3, COLOR.a) * (1.0 - ice);
	float line = 158.0 * local_point.x + 89.0 * local_point.z;
	float grain = sin(line + 0.7 * sin(line * 0.41)) * (1.0 - smoothstep(0.6, 2.4, fwidth(line)));
	ALBEDO = COLOR.rgb * (1.0 + grain * 0.045);
	METALLIC = mix(0.62 + 0.09 * lip, 0.06, ice);
	ROUGHNESS = 0.50 - 0.16 * lip - 0.19 * ice + grain * 0.026;
	SPECULAR = 0.41;
	EMISSION = COLOR.rgb * ice * (0.12 + 0.26 * exposed_glint);
}
"""
	for handedness: float in [-1.0, 1.0]:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(silver)
		var rings: Array[PackedVector3Array] = []
		for section: Vector4 in SECTIONS:
			var ring := PackedVector3Array()
			var heel := 0.009 + 0.053 * smoothstep(0.25, 0.52, section.x)
			for point: Vector2 in SECTION_PROFILE:
				ring.append(Vector3(handedness * section.x, heel + section.w * point.y, section.y + section.z * point.x))
			rings.append(ring)
		for band in SECTION_PROFILE.size():
			var next := (band + 1) % SECTION_PROFILE.size()
			for row in rings.size() - 1:
				var a := rings[row][band]
				var b := rings[row + 1][band]
				var c := rings[row + 1][next]
				var d := rings[row][next]
				var normal := (d - b).cross(c - a).normalized() * handedness
				var color: Color = FINISHES[band].srgb_to_linear()
				color.a = 1.0 if band in [2, 3] else 0.5 if band in [1, 4] else 0.0
				if row == 2 and band in [2, 3]:
					# A recessed steel cross-cut interrupts the inset near the heel.
					color = Color("#404e53").srgb_to_linear()
					color.a = 0.0
				triangle(surface, a, b, c, normal, color)
				triangle(surface, a, c, d, normal, color)
			for row in [0, rings.size() - 1]:
				var ring := rings[row]
				var center := (ring[0] + ring[4]) * 0.5
				var normal := Vector3.RIGHT * handedness * (-1.0 if row == 0 else 1.0)
				var color := Color("#50636b").srgb_to_linear()
				color.a = 0.0
				triangle(surface, center, ring[band], ring[next], normal, color)
		blades.append(surface.commit())

static func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, finish: Color) -> void:
	# Godot uses clockwise faces. Reflection reverses their winding.
	surface.set_normal(normal)
	surface.set_color(finish)
	surface.add_vertex(a)
	if (b - a).cross(c - a).dot(normal) > 0.0:
		surface.add_vertex(c)
		surface.add_vertex(b)
	else:
		surface.add_vertex(b)
		surface.add_vertex(c)

func track(remaining: float) -> void:
	if fracturing:
		return
	var fraction := clampf(remaining / MARK_SECONDS, 0.0, 1.0)
	_launch_radius = _radius * lerpf(0.84, 1.0, fraction)
	for index in pieces.size():
		var angle := clasp_angle(index)
		pieces[index].position = Vector3(sin(angle) * _launch_radius, 0.113, cos(angle) * _launch_radius)
		pieces[index].rotation = Vector3(0.0, angle, 0.0)
		pieces[index].scale = Vector3.ONE * _blade_size

func clasp_angle(index: int) -> float:
	return floorf(index * 0.5) * TAU / CLASP_COUNT - 0.17

func burst(exposed: bool) -> void:
	if fracturing:
		return
	fracturing = true
	if exposed:
		_duration = 0.58
		_spread = 1.38
		for shard in pieces:
			shard.set_instance_shader_parameter("exposed_glint", 1.0)

func advance_burst(dt: float) -> bool:
	if not fracturing:
		return false
	_elapsed += dt
	var u := clampf(_elapsed / _duration, 0.0, 1.0)
	var travel := 1.0 - (1.0 - u) * (1.0 - u)
	var shrink := 1.0 - smoothstep(0.35, 1.0, u)
	for index in pieces.size():
		var angle := clasp_angle(index)
		var side := -1.0 if index % 2 == 0 else 1.0
		var radial := Vector3(sin(angle), 0.0, cos(angle))
		var tangent := Vector3(radial.z, 0.0, -radial.x)
		var shard := pieces[index]
		var lift := (0.62 + 0.08 * (index % 3)) * _spread * 4.0 * u * (1.0 - u)
		shard.position = radial * (_launch_radius + 0.94 * _spread * travel)
		shard.position += tangent * side * 0.43 * _spread * travel
		shard.position.y = 0.113 + lift
		shard.rotation = Vector3(-1.6 * u, angle + side * 0.64 * u, side * 1.9 * u)
		shard.scale = Vector3.ONE * _blade_size * maxf(0.001, shrink)
	return u >= 1.0
