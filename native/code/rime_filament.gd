extends MeshInstance3D

const LIFETIME := 0.23
# Distance along the discharge, side slip, and lift. Long leaders break into
# short, sharper turns where the current changes direction.
const LEADERS := [
	Vector3(0, 0, 0), Vector3(0.048, -0.035, 0.028), Vector3(0.124, 0.055, 0.065),
	Vector3(0.172, 0.009, 0.101), Vector3(0.260, 0.227, 0.120),
	Vector3(0.292, 0.195, 0.088), Vector3(0.369, 0.247, 0.066),
	Vector3(0.469, -0.025, 0.090), Vector3(0.489, 0.027, 0.071),
	Vector3(0.568, -0.203, 0.042), Vector3(0.642, -0.134, 0.057),
	Vector3(0.679, -0.152, 0.025), Vector3(0.764, 0.062, 0.040),
	Vector3(0.831, 0.045, 0.021), Vector3(0.867, 0.131, 0.054),
	Vector3(0.929, 0.067, 0.020), Vector3(1, 0, 0)
]

static var finish: ShaderMaterial
var elapsed := 0.0

func setup(from_world: Vector3, to_world: Vector3, camera: Camera3D) -> void:
	position = from_world
	elapsed = 0.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var span := to_world - from_world
	var length := span.length()
	visible = length > 0.001
	if not visible:
		return
	var sight := (camera.global_position - from_world.lerp(to_world, 0.5)).normalized() if camera else Vector3(0.095, 0.782, 0.617)
	var axis := span / length
	var lateral := axis.cross(sight).normalized()
	if lateral.length_squared() < 0.01:
		lateral = axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var lift := (Vector3.UP - axis * axis.y).normalized()
	var spread := clampf(length * 0.17, 0.08, 1.8)
	var points := PackedVector3Array()
	for knot: Vector3 in LEADERS:
		points.append(span * knot.x + spread * (knot.y * lateral + knot.z * lift))
	if finish == null:
		finish = ShaderMaterial.new()
		finish.shader = Shader.new()
		finish.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
instance uniform float current = 1.0;
void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float aa = max(0.05, 0.35 * fwidth(UV.y * 2.0));
	float wire = 1.0 - smoothstep(max(0.0, 0.19 - aa), 0.19 + aa, across);
	float corona = exp(-4.3 * across) * (1.0 - smoothstep(0.75, 1.0, across));
	float root = COLOR.r;
	float end_fade = mix(1.0 - smoothstep(0.48, 1.0, UV.x), 1.0, root);
	ALBEDO = vec3(0.15, 0.47, 0.80) * corona + vec3(1.05, 1.18, 1.24) * wire;
	ALPHA = current * mix(0.69, 0.98, root) * end_fade;
}
"""
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(finish)
	add_ribbon(surface, points, sight, 0.070, true)
	for root_index in [3, 7, 11, 13]:
		var tip_sign := -1.0 if root_index in [3, 11] else 1.0
		var lean := lateral * tip_sign * spread
		var reach := axis * minf(length * 0.14, 1.20)
		var root_point := points[root_index]
		var twig := PackedVector3Array([
			root_point, root_point + reach * 0.21 + lean * 0.14,
			root_point + reach * 0.48 + lean * 0.17 + lift * spread * 0.04,
			root_point + reach * 0.57 + lean * 0.28,
			root_point + reach * 0.81 + lean * 0.32,
			root_point + reach + lean * (0.32 + root_index * 0.009)
		])
		add_ribbon(surface, twig, sight, 0.041, false)
	mesh = surface.commit()
	advance(0.0)

func add_ribbon(surface: SurfaceTool, path: PackedVector3Array, sight: Vector3, width: float, main: bool) -> void:
	var edges := PackedVector3Array()
	var previous_side := Vector3.ZERO
	for i in path.size():
		var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := tangent.cross(sight).normalized()
		if side.length_squared() < 0.01:
			side = previous_side
		if side.dot(previous_side) < 0.0:
			side = -side
		previous_side = side
		var u := float(i) / (path.size() - 1)
		var taper := 0.62 + 0.38 * sin(PI * u) if main else lerpf(1.0, 0.21, u)
		edges.append(side * width * taper)
	for i in path.size() - 1:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var j := i + corner.x
			surface.set_uv(Vector2(float(j) / (path.size() - 1), float(corner.y)))
			surface.set_color(Color(1.0 if main else 0.0, 0, 0, 1))
			surface.add_vertex(path[j] + edges[j] * (2 * corner.y - 1))

func advance(dt: float) -> bool:
	elapsed += dt
	if elapsed >= LIFETIME:
		visible = false
		return true
	var first := exp(-pow((elapsed - 0.017) / 0.038, 2.0))
	var second := exp(-pow((elapsed - 0.144) / 0.038, 2.0))
	var current := (0.22 + 0.78 * first + 0.72 * second) * (1.0 - smoothstep(0.17, LIFETIME, elapsed))
	set_instance_shader_parameter("current", current)
	return false
