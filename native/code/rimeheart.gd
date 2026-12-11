extends Node3D

# These sections run from the back of the cheek toward the snout. Their
# varying widths and shared broken edge let the two rows of scutes interlock.
const SECTIONS := [
	Vector3(-0.370, 0.008, -0.025), Vector3(-0.291, 0.093, -0.018),
	Vector3(-0.201, 0.147, 0.009), Vector3(-0.104, 0.171, 0.021),
	Vector3(-0.060, 0.177, -0.012), Vector3(0.038, 0.166, -0.023),
	Vector3(0.124, 0.148, 0.018), Vector3(0.173, 0.139, -0.002),
	Vector3(0.260, 0.083, -0.011), Vector3(0.335, 0.008, 0.008)
]
const PLATE_RIDGES := [
	Vector2(0.00, 0.031), Vector2(0.05, 0.060), Vector2(0.13, 0.072),
	Vector2(0.48, 0.068), Vector2(0.69, 0.046), Vector2(0.88, 0.037),
	Vector2(1.00, 0.004)
]
const FINISHES := [
	Color("#7296a5"), Color("#acb9b5"), Color("#63737b"),
	Color("#52616a"), Color("#64747c"), Color("#48575e")
]
const CHEEK_CENTER := Vector3(0.322, 0.162, -0.569)
const SHARD_COUNT := 7

var state := ""
var fraction := 0.0
var cheeks: Array[Node3D] = []
var plates: Array[MeshInstance3D] = []
var splinters: Array[MeshInstance3D] = []
var vapor := MeshInstance3D.new()
var lamplight := OmniLight3D.new()
var scales_material := ShaderMaterial.new()
var mist_material := ShaderMaterial.new()

func _ready() -> void:
	name = "Rimeheart"
	scales_material.shader = preload("res://code/rimeheart.gdshader")
	scales_material.set_shader_parameter("scute_hide", preload("res://art/scales.webp"))
	scales_material.set_shader_parameter("scute_relief", preload("res://art/scales_normal.png"))
	var core_mesh := make_core()
	var plate_meshes := [make_plate(-1.0), make_plate(1.0)]
	var shard_mesh := make_splinter()
	for side: float in [-1.0, 1.0]:
		var cheek := Node3D.new()
		cheek.name = "LeftGill" if side < 0.0 else "RightGill"
		cheek.position = Vector3(CHEEK_CENTER.x * side, CHEEK_CENTER.y, CHEEK_CENTER.z)
		# Local X points along the jaw, Y crosses its flank, Z faces outward.
		cheek.basis = Basis(Vector3.BACK, Vector3(-side * 0.56, 0.83, 0).normalized(),
				Vector3(side * 0.83, 0.56, 0).normalized())
		add_child(cheek)
		cheeks.append(cheek)
		mesh_child(cheek, "IceBed", core_mesh)
		for i in plate_meshes.size():
			plates.append(mesh_child(cheek, "UpperScute" if i == 1 else "LowerScute", plate_meshes[i]))
		for i in SHARD_COUNT:
			splinters.append(mesh_child(cheek, "Splinter%d" % i, shard_mesh))
	vapor.name = "DrawnBreath"
	vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vapor.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	vapor.mesh = make_vapor()
	add_child(vapor)
	lamplight.name = "RimeLight"
	lamplight.position = Vector3(0, 0.19, -0.36)
	lamplight.omni_range = 1.85
	lamplight.light_color = Color("#a5cee3")
	lamplight.light_volumetric_fog_energy = 0.0
	lamplight.light_cull_mask = 1
	lamplight.shadow_enabled = false
	add_child(lamplight)
	set_state(state, fraction)

func mesh_child(parent_node: Node3D, part_name: String, mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	# The close light grazes the surrounding scales. The ice supplies its own light.
	part.layers = 2
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent_node.add_child(part)
	return part

func set_state(next_state: String, elapsed_fraction: float) -> void:
	state = next_state
	fraction = clampf(elapsed_fraction, 0.0, 1.0)
	visible = state in ["inhale", "open", "grounded"]
	if cheeks.is_empty():
		return
	vapor.visible = state == "inhale"
	var grounded := state == "grounded"
	for shard in splinters:
		shard.visible = grounded
	if not visible:
		return
	var aperture := 0.0
	var light_strength := 0.0
	var shock := 0.0
	match state:
		"inhale":
			aperture = 0.04 + 0.37 * smoothstep(0.0, 1.0, fraction)
			light_strength = 0.42 + 0.70 * fraction
			mist_material.set_shader_parameter("draw", fraction)
		"open":
			var pulse := 0.5 + 0.5 * cos(fraction * TAU * 2.0)
			aperture = (0.92 + 0.08 * pulse) * (1.0 - 0.62 * smoothstep(0.86, 1.0, fraction))
			light_strength = 1.0 + 0.36 * pulse
		"grounded":
			shock = 2.8 * (1.0 - smoothstep(0.02, 0.42, fraction))
			aperture = (1.06 + 0.43 * sin(PI * minf(fraction / 0.45, 1.0))) * (1.0 - smoothstep(0.35, 1.0, fraction))
			light_strength = (1.29 + shock) * (1.0 - smoothstep(0.53, 1.0, fraction))
			pose_splinters()
	for i in plates.size():
		var bank := -1.0 if i % 2 == 0 else 1.0
		var plate := plates[i]
		plate.position = Vector3(-aperture * 0.015, bank * aperture * 0.109, aperture * 0.019)
		plate.rotation.x = bank * aperture * 0.31
	scales_material.set_shader_parameter("glow", light_strength)
	scales_material.set_shader_parameter("discharge", shock)
	lamplight.light_energy = light_strength * 0.70

func strike_point() -> Vector3:
	if cheeks.is_empty():
		return global_position
	var camera := get_viewport().get_camera_3d()
	var cheek := cheeks[0]
	if camera and camera.global_position.distance_squared_to(cheeks[1].global_position) < camera.global_position.distance_squared_to(cheek.global_position):
		cheek = cheeks[1]
	return cheek.to_global(Vector3(0, 0, 0.067))

func pose_splinters() -> void:
	for index in splinters.size():
		var i := index % SHARD_COUNT
		var phase := float(i) * 2.39996 + (0.42 if index >= SHARD_COUNT else 0.0)
		var elapsed := clampf((fraction - 0.013 * float(i % 3)) / (0.80 + 0.08 * (i % 3)), 0.0, 1.0)
		var drift := 1.0 - pow(1.0 - elapsed, 2.0)
		var shard := splinters[index]
		var bed := Vector3(-0.24 + i * 0.077, 0.014 * sin(phase), 0.066)
		shard.position = bed + drift * Vector3(cos(phase) * 0.36, sin(phase) * 0.53, 0.25 + 0.08 * (i % 4))
		shard.position.y -= 0.29 * elapsed * elapsed
		shard.rotation = Vector3(phase - 2.5 * drift, 0.45 + cos(phase) + 2.0 * drift, phase + 1.1 * drift)
		shard.scale = Vector3.ONE * (0.69 + 0.19 * (i % 3)) * maxf(0.001, 1.0 - smoothstep(0.26, 1.0, elapsed))

func new_surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(scales_material)
	return surface

func face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color, finish: float) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var linear := tint.srgb_to_linear()
	linear.a = finish
	for p: Vector3 in [a, c, b]:
		surface.set_normal(normal)
		surface.set_color(linear)
		surface.set_uv(Vector2((p.x + 0.37) / 0.705, (p.y + 0.175) / 0.35))
		surface.add_vertex(p)

func arch(along: float) -> float:
	# The skull narrows faster toward the nose than it does toward the throat.
	return 0.015 - absf(along) * (0.40 if along > 0 else 0.23)

func plate_point(section: Vector3, ridge: Vector2, bank: float) -> Vector3:
	var crown := smoothstep(0.0, 0.11, section.y)
	var offset := 0.052 * sin(4.0 * section.x + 0.34 * bank) * ridge.x
	return Vector3(section.x + offset, section.z + bank * section.y * ridge.x,
			arch(section.x) + 0.043 + ridge.y * crown)

func make_plate(bank: float) -> ArrayMesh:
	var surface := new_surface()
	for row in SECTIONS.size() - 1:
		for band in PLATE_RIDGES.size() - 1:
			var a := plate_point(SECTIONS[row], PLATE_RIDGES[band], bank)
			var b := plate_point(SECTIONS[row + 1], PLATE_RIDGES[band], bank)
			var c := plate_point(SECTIONS[row + 1], PLATE_RIDGES[band + 1], bank)
			var d := plate_point(SECTIONS[row], PLATE_RIDGES[band + 1], bank)
			var finish := 0.45 if band in [0, 1, 4] else 0.0
			var tint: Color = FINISHES[band]
			tint = tint.darkened(0.085 * float(row % 3))
			if bank < 0.0:
				face(surface, a, d, b, tint, finish)
				face(surface, d, c, b, tint, finish)
			else:
				face(surface, a, b, d, tint, finish)
				face(surface, d, b, c, tint, finish)
	surface.generate_tangents()
	return surface.commit()

func make_core() -> ArrayMesh:
	var surface := new_surface()
	for row in SECTIONS.size() - 1:
		var a: Vector3 = SECTIONS[row]
		var b: Vector3 = SECTIONS[row + 1]
		for band in 4:
			var corners: Array[Vector3] = []
			for point: Vector2i in [Vector2i(0, band), Vector2i(1, band), Vector2i(1, band + 1), Vector2i(0, band + 1)]:
				var section := a if point.x == 0 else b
				var span := 0.5 * point.y - 1.0
				corners.append(Vector3(section.x, section.z + span * section.y,
						arch(section.x) + 0.035 * (1.0 - span * span)))
			face(surface, corners[0], corners[1], corners[2], Color.WHITE, 1.0)
			face(surface, corners[0], corners[2], corners[3], Color.WHITE, 1.0)
	surface.generate_tangents()
	return surface.commit()

func make_splinter() -> ArrayMesh:
	var surface := new_surface()
	var waist := [Vector3(-0.019, -0.021, 0), Vector3(0.006, -0.033, 0.019),
			Vector3(0.019, -0.012, -0.005), Vector3(-0.003, -0.014, -0.018)]
	for i in waist.size():
		var a: Vector3 = waist[i]
		var b: Vector3 = waist[(i + 1) % waist.size()]
		face(surface, a, b, Vector3(0.015, 0.109, 0.004), Color.WHITE, 1.0)
		face(surface, b, a, Vector3(-0.006, -0.051, -0.004), Color("#859ea4"), 0.45)
	surface.generate_tangents()
	return surface.commit()

func make_vapor() -> ArrayMesh:
	mist_material.shader = Shader.new()
	mist_material.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float draw = 0.0;
void vertex() {
	float u = UV.x;
	VERTEX.y += u * 0.064 * sin(13.0 * u + draw * 11.0 + COLOR.r * 3.0);
	VERTEX.x += u * 0.048 * cos(10.0 * u + draw * 8.0);
}
void fragment() {
	float u = UV.x;
	float flow = u * 16.0 + draw * 20.0 + COLOR.r * 2.0;
	float fold = 0.17 * sin(flow) + 0.08 * sin(flow * 2.4 + u);
	float offset = UV.y - 0.5 - fold;
	float wisp = exp(-offset * offset * 37.0);
	float thread = exp(-pow(abs(offset + 0.16 + 0.06 * cos(flow * 1.5)), 2.0) * 210.0);
	float taper = smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.48, 1.0, u));
	taper *= smoothstep(0.0, 0.15, UV.y) * (1.0 - smoothstep(0.85, 1.0, UV.y));
	ALBEDO = mix(vec3(0.27, 0.42, 0.49), vec3(0.65, 0.79, 0.83), wisp);
	ALPHA = taper * (0.50 * wisp + 0.24 * thread) * (0.56 + 0.44 * draw) * (0.76 + 0.24 * sin(flow * 1.43));
}
"""
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mist_material)
	const STEPS := 24
	for side: float in [-1.0, 1.0]:
		for step in STEPS:
			for point: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var u := (float(step) + point.x) / STEPS
				var path := Vector3(side * (0.049 + u * (0.40 + 0.24 * sin(3.9 * u))),
						0.011 + 0.23 * u + 0.15 * sin(6.7 * u + side) * u, 0.026 + 1.37 * u)
				var width := Vector3(side * 0.69, 0.71, 0.09) * (0.073 + 0.37 * u)
				surface.set_uv(Vector2(u, point.y))
				surface.set_color(Color(0.5 + 0.5 * side, 1, 1))
				surface.add_vertex(path + (point.y - 0.5) * width)
	return surface.commit()
