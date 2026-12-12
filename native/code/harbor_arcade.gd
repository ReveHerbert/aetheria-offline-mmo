extends Node3D

const LEFT := -16.007
const SPAN := 6.326
const GLASS := preload("res://art/tide_window.png")
const GRANITE := preload("res://art/slate.webp")
const GRAIN := preload("res://art/ossuary_limestone_normal.png")

# One indexed batch per material. The chapel stays on the far side of the
# original five bays, with the outer arches open to the water.
static var meshes: Array[ArrayMesh] = []
var ashlar := SurfaceTool.new()
var brass := SurfaceTool.new()
var glass := SurfaceTool.new()
var stone_count := 0
var metal_count := 0

func _ready() -> void:
	if meshes.is_empty():
		ashlar.begin(Mesh.PRIMITIVE_TRIANGLES)
		brass.begin(Mesh.PRIMITIVE_TRIANGLES)
		glass.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:
			var footing := pier_at(i)
			pier(footing)
			if i < 5:
				bay(footing, pier_at(i + 1))
		for i in [-1, 0]:
			lancet(1.46 + i * 2.92, i >= 0)
		ashlar.set_material(weathered(false))
		brass.set_material(weathered(true))
		glass.set_material(transmission())
		meshes = [ashlar.commit(), brass.commit(), glass.commit()]
	for mesh in meshes:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)

func weathered(alloy: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = GRANITE
	mat.albedo_color = Color(1.19, 0.96, 0.66) if alloy else Color(0.82, 0.91, 0.99)
	mat.metallic = 0.62 if alloy else 0.03
	mat.roughness = 0.48 if alloy else 0.79
	mat.normal_enabled = true
	mat.normal_texture = GRAIN
	mat.normal_scale = 0.47 if alloy else 0.86
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * (0.65 if alloy else 0.34)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

func transmission() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pane : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec3 enamel = texture(pane, UV).rgb;
	// Silver stain transmits pale honey and blue-green through the old glass.
	float amber = min(enamel.r, enamel.g * 1.65);
	vec3 light = vec3(amber, enamel.g, enamel.b + enamel.g * 0.14);
	float dust = smoothstep(0.0, 0.24, 1.0 - UV.y);
	ALBEDO = light * 0.12;
	EMISSION = light * vec3(0.39,0.84,0.9) * (0.08 + 0.24 * dust);
	ROUGHNESS = 0.41;
}
"""
	mat.set_shader_parameter("pane", GLASS)
	return mat

func pier_at(index: int) -> Vector3:
	var x := LEFT + index * SPAN
	return Vector3(x, 0., -5.839 + absf(x - 0.336) * 0.17)

func pier(base: Vector3) -> void:
	# Bundled shafts, bell capitals and thin bronze neck rings.
	for side in [-1, 1]:
		var axis := base + Vector3(side * 0.46, 0., 0.52)
		for course in [[0.56, 0.77, 0.22], [0.77, 0.92, 0.19], [0.92, 2.58, 0.133],
				[2.58, 2.78, 0.16], [2.78, 2.91, 0.20], [2.91, 3.08, 0.27]]:
			shaft(ashlar, axis, course[0], course[1], course[2])
		for height in [0.79, 0.94, 1.14, 2.49, 2.60, 2.74]:
			shaft(brass, axis, height, height + 0.055, 0.209 if height < 0.90 else 0.17)
		var fin := axis + Vector3(0., 0., 0.14)
		shaft(brass, fin, 1.18, 2.48, 0.025)
		shaft(ashlar, axis, 3.08, 3.45, 0.17)
		shaft(brass, axis, 3.41, 3.5, 0.195)
		shaft(ashlar, axis, 3.50, 4.52, 0.16, 0.006)

func shaft(batch: SurfaceTool, origin: Vector3, low: float, high: float, radius: float, tip := -1.) -> void:
	rib(batch, [origin + Vector3.UP * low, origin + Vector3.UP * high], radius, Vector3.BACK, tip)

func bay(left: Vector3, right: Vector3) -> void:
	var center := left.lerp(right, 0.5)
	var axis := left.direction_to(right)
	var front := axis.cross(Vector3.UP)
	var width := left.distance_to(right)
	# The pairs of lancets follow the tangent of the sloped quay.
	var mullion := center + front * 0.23
	shaft(ashlar, mullion, 0.51, 0.74, 0.21)
	shaft(ashlar, mullion, 0.74, 1.77, 0.135)
	shaft(brass, mullion, 0.71, 0.79, 0.19)
	shaft(brass, mullion, 1.63, 1.74, 0.185)
	for side in [-1, 1]:
		var spring: Vector3 = center + axis * (side * width * 0.242) + Vector3.UP * 1.7244
		moulding(spring, axis, front, width * 0.47)
	moulding(center + Vector3.UP * 2.84, axis, front, width - 0.55)
	rose(center + Vector3.UP * 3.67 + front * 0.14, axis, front)

func moulding(origin: Vector3, axis: Vector3, front: Vector3, width: float) -> void:
	# Echo the baked arch profile in court3d and set each fillet proud of it.
	for side in [-1, 1]:
		var fillet: Array[Vector3] = []
		var trim: Array[Vector3] = []
		for i in 17:
			var u := i / 16.0
			var offset: float = side * (1.0 - u * u) * width * 0.5
			var rise := width * (0.807 * u - 0.191 * u * u)
			var point := origin + axis * offset + Vector3.UP * rise
			fillet.append(point + front * 0.176)
			trim.append(point + front * 0.222 - Vector3.UP * 0.048)
		rib(ashlar, fillet, 0.089, front)
		rib(brass, trim, 0.037, front)

func rose(center: Vector3, axis: Vector3, front: Vector3) -> void:
	# Openwork quatrefoil above each pair of lancets.
	var rim: Array[Vector3] = []
	var petals: Array[Vector3] = []
	for i in 65:
		var angle := TAU * i / 64.
		var ray := cos(angle) * axis + sin(angle) * Vector3.UP
		rim.append(center + ray * 0.86)
		petals.append(center + ray * (0.56 + 0.21 * cos(4.0 * angle)) + front * 0.07)
	rib(ashlar, rim, 0.106, front)
	rib(brass, petals, 0.053, front)
	for side in [-1, 1]:
		rib(ashlar, [center + axis * (side * 0.84), center + axis * (side * 1.54) - Vector3.UP * 0.14], 0.084, front)
	rib(ashlar, [center - Vector3.UP * 0.84, center - Vector3.UP * 1.95], 0.088, front)

func lancet(x: float, reverse: bool) -> void:
	const STEPS := 32
	var top: Array[Vector3] = []
	var bottom: Array[Vector3] = []
	for i in STEPS + 1:
		var t := i * 2.0 / STEPS - 1.0
		var high := 2.21 + 1.34 * sqrt(1.0 - absf(t))
		var point := Vector3(x + t * 1.16, high, -7.55)
		top.append(point)
		bottom.append(Vector3(point.x, -0.61, point.z))
		if i == 0:
			continue
		for vertex in [top[i-1], top[i], bottom[i], top[i-1], bottom[i], bottom[i-1]]:
			var u: float = (vertex.x - x) / 2.32 + 0.5
			glass.set_normal(Vector3.BACK)
			glass.set_uv(Vector2(1.0 - u if reverse else u, (3.55 - vertex.y) / 4.16))
			glass.add_vertex(vertex)
	var jambs: Array[Vector3] = [bottom.front()]
	jambs.append_array(top)
	jambs.append(bottom.back())
	rib(ashlar, jambs, 0.155, Vector3.BACK)
	for i in jambs.size():
		jambs[i].z += 0.15
	rib(brass, jambs, 0.040, Vector3.BACK)
	for height in [0.25, 1.54, 2.19]:
		rib(brass, [Vector3(x-1.16, height, -7.50), Vector3(x+1.16, height, -7.50)], 0.022, Vector3.BACK)

# Sweep one octagonal section around the curve. Sharing adjacent rings keeps
# the stonework continuous even when the camera is zoomed in at the quay.
func rib(batch: SurfaceTool, path: Array[Vector3], radius: float, front: Vector3, tip := -1.) -> void:
	const SIDES := 8
	var base := stone_count if batch == ashlar else metal_count
	for i in path.size():
		var tangent := path[maxi(i-1, 0)].direction_to(path[mini(i+1, path.size()-1)])
		var edge := tangent.cross(front).normalized()
		var depth := edge.cross(tangent)
		var width := tip if tip >= 0.0 and i == path.size() - 1 else radius
		for j in SIDES:
			var angle := TAU * j / SIDES
			var normal := edge * cos(angle) + depth * sin(angle)
			batch.set_normal(normal)
			batch.add_vertex(path[i] + normal * width)
			if i == 0:
				continue
			var a := base + (i - 1) * SIDES + j
			var b := base + (i - 1) * SIDES + (j + 1) % SIDES
			batch.add_index(a)
			batch.add_index(b)
			batch.add_index(a + SIDES)
			batch.add_index(b)
			batch.add_index(b + SIDES)
			batch.add_index(a + SIDES)
	if batch == ashlar:
		stone_count += path.size() * SIDES
	else:
		metal_count += path.size() * SIDES
