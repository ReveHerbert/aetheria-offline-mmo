extends Node3D

const PENNON_SHADER := preload("res://code/rally_standard.gdshader")
const WOOL := preload("res://art/wool.webp")
const IRON := Color("#455260")
const SILVER := Color("#c1c5bc")
const EDGE := Color("#d4d7c8")
const BRONZE := Color("#9c896a")
const PATINA := Color("#677a7d")
const BLUE_STEEL := Color("#566674")
const CREST := """<svg xmlns="http://www.w3.org/2000/svg" width="384" height="256" viewBox="0 0 384 256">
<g fill="#fff">
<path fill-rule="evenodd" d="M37 180 C61 182 75 174 86 158 C96 142 101 125 121 118 C134 113 144 116 156 111
C169 105 170 95 164 87 L149 86 L160 81 Q151 72 133 65 L154 67 L137 48
Q160 55 175 70 Q182 69 189 73 L211 73 L205 82 L188 88 L182 97
Q184 115 168 126 C155 137 132 131 119 141 Q102 154 94 166 C80 181 59 188 37 180 Z
M175 76 L184 77 L177 80 Z"/>
<path d="M50 192 Q80 197 99 180 C113 167 119 151 135 145 C151 138 164 141 179 131
Q173 141 155 147 Q168 147 181 143 Q169 152 151 156 C133 159 123 172 108 182 Q82 202 50 192 Z"/>
<path d="M83 146 Q84 123 99 109 Q105 103 113 101 Q106 91 96 87 Q114 88 122 95
Q124 89 119 80 Q139 92 143 103 Q126 103 113 111 Q96 120 83 146 Z"/>
<path d="M194 62 L199 49 L203 59 L215 61 L203 65 L199 77 L195 66 L183 65 Z"/>
</g></svg>"""

# Profile sections list radius, elevation and the finish above each section.
const FERRULES := [
	[0.19, 0.008, IRON], [0.20, 0.094, PATINA], [0.18, 0.134, BRONZE],
	[0.145, 0.157, IRON], [0.140, 0.205, BLUE_STEEL], [0.089, 0.338, SILVER],
	[0.080, 0.350, IRON], [0.062, 0.364, IRON], [0.052, 0.420, BLUE_STEEL],
	[0.044, 1.380, BRONZE], [0.059, 1.397, SILVER], [0.059, 1.413, BLUE_STEEL],
	[0.046, 1.429, IRON], [0.059, 1.448, BRONZE], [0.060, 1.473, IRON],
	[0.043, 1.480, IRON], [0.044, 1.928, BRONZE], [0.060, 1.938, BRONZE],
	[0.060, 1.959, IRON], [0.044, 1.966, IRON], [0.043, 2.415, BRONZE],
	[0.064, 2.422, SILVER], [0.064, 2.448, BRONZE], [0.072, 2.466, BRONZE],
	[0.072, 2.508, SILVER], [0.055, 2.531, IRON], [0.047, 2.566, BRONZE],
	[0.077, 2.595, SILVER], [0.066, 2.625, BLUE_STEEL], [0.032, 2.650, IRON]
]

static var ironwork: ArrayMesh
static var pennon: ArrayMesh
static var survey: ArrayMesh
var mode := ""
var _staff: MeshInstance3D
var _cloth: MeshInstance3D
var _reticle: MeshInstance3D

func _ready() -> void:
	if ironwork == null:
		ironwork = make_ironwork()
		pennon = make_pennon()
		survey = make_reticle()
	_staff = mesh_child("FerruledStaff", ironwork)
	_cloth = mesh_child("SplitPennon", pennon)
	_cloth.custom_aabb = AABB(Vector3(-0.1, 0.84, -0.5), Vector3(1.95, 1.78, 1.5))
	_cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_reticle = mesh_child("SurveyMark", survey)
	_reticle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	update_visual(mode, 0.0)

func update_visual(next_mode: String, elapsed: float) -> void:
	mode = next_mode
	visible = mode == "preview" or mode == "held"
	if _cloth == null:
		return
	_staff.visible = mode == "held"
	_cloth.visible = mode == "held"
	_reticle.visible = mode == "preview"
	if mode == "held":
		_cloth.set_instance_shader_parameter("wind_clock", elapsed)

func mesh_child(part_name: String, shape: ArrayMesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = part_name
	piece.mesh = shape
	piece.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(piece)
	return piece

static func metal_surface(matte: bool) -> SurfaceTool:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.metallic = 0.19 if matte else 0.57
	material.roughness = 0.49 if matte else 0.40
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	return surface

static func face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outside: Vector3, tint: Color) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var reverse := normal.dot(outside) > 0.0
	surface.set_normal(normal if reverse else -normal)
	surface.set_color(tint.srgb_to_linear())
	surface.add_vertex(a)
	surface.add_vertex(c if reverse else b)
	surface.add_vertex(b if reverse else c)

static func socket_ring(angle: float, section: Array) -> Vector3:
	return Vector3(cos(angle) * section[0], section[1], sin(angle) * section[0])

static func make_ironwork() -> ArrayMesh:
	var surface := metal_surface(false)
	const SIDES := 10
	for row in FERRULES.size() - 1:
		for i in SIDES:
			var start := TAU * float(i) / SIDES
			var end := TAU * float(i + 1) / SIDES
			var a := socket_ring(start, FERRULES[row])
			var b := socket_ring(end, FERRULES[row])
			var c := socket_ring(end, FERRULES[row + 1])
			var d := socket_ring(start, FERRULES[row + 1])
			var out := Vector3(a.x + b.x, 0, a.z + b.z)
			var finish: Color = FERRULES[row][2]
			face(surface, a, b, c, out, finish)
			face(surface, a, c, d, out, finish)
	# Three hammered flukes seat the socket. Each has a raised brass spine.
	for i in 3:
		var angle := TAU * float(i) / 3.0 + 0.13
		var radial := Vector3(sin(angle), 0.0, cos(angle))
		var tangent := Vector3(radial.z, 0.0, -radial.x)
		var left := radial * 0.113 - tangent * 0.088 + Vector3.UP * 0.043
		var right := radial * 0.113 + tangent * 0.088 + Vector3.UP * 0.043
		var heel := radial * 0.100 + Vector3.UP * 0.285
		var knuckle := radial * 0.270 + Vector3.UP * 0.104
		var toe := radial * 0.373 + Vector3.UP * 0.020
		face(surface, left, knuckle, heel, Vector3.UP, BLUE_STEEL)
		face(surface, heel, knuckle, right, Vector3.UP, BRONZE)
		face(surface, left, toe, knuckle, Vector3.UP, IRON)
		face(surface, knuckle, toe, right, Vector3.UP, SILVER)
	# The leaf has a full diamond cross-section. Its ridge continues into the socket.
	var blade := [Vector2(0.030, 2.594), Vector2(0.085, 2.678),
			Vector2(0.125, 2.740), Vector2(0.086, 2.858), Vector2(0.015, 3.001)]
	for row in blade.size() - 1:
		var start: Vector2 = blade[row]
		var end: Vector2 = blade[row + 1]
		for side: float in [-1.0, 1.0]:
			for front: float in [-1.0, 1.0]:
				var a := Vector3(start.x * side, start.y, 0)
				var b := Vector3(0, start.y, (start.x * 0.42 + 0.008) * front)
				var c := Vector3(0, end.y, (end.x * 0.42 + 0.008) * front)
				var d := Vector3(end.x * side, end.y, 0)
				var out := Vector3(side, 0, front)
				var tint := SILVER if side * front < 0.0 else BLUE_STEEL
				face(surface, a, b, c, out, tint)
				face(surface, a, c, d, out, tint)
				if row == blade.size() - 2:
					face(surface, d, c, Vector3(0, 3.038, 0), out, tint)
	return surface.commit()

static func make_pennon() -> ArrayMesh:
	var crest := Image.new()
	crest.load_svg_from_string(CREST)
	crest.generate_mipmaps()
	var cloth := ShaderMaterial.new()
	cloth.shader = PENNON_SHADER
	cloth.set_shader_parameter("embroidery", ImageTexture.create_from_image(crest))
	cloth.set_shader_parameter("wool", WOOL)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(cloth)
	const COLUMNS := 24
	const ROWS := 16
	for row in ROWS:
		for col in COLUMNS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1),
					Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var across := float(row + corner.y) / ROWS
				var along := float(col + corner.x) / COLUMNS
				var cut := lerpf(1.0, 0.56, across * 2.0) if across <= 0.5 else lerpf(0.56, 0.89, across * 2.0 - 1.0)
				var uv := Vector2(along * cut, across)
				surface.set_uv(uv)
				surface.set_uv2(Vector2(along, across))
				surface.set_normal(Vector3.BACK)
				surface.add_vertex(Vector3(0.047 + 1.54 * uv.x, 2.45 - across - 0.35 * uv.x, 0.031))
	surface.index()
	return surface.commit()

static func make_reticle() -> ArrayMesh:
	var surface := metal_surface(true)
	# Inward-facing silver cuts leave a sighting hole exactly over the order point.
	for i in 4:
		var angle := TAU * float(i) / 4.0
		var radial := Vector3(sin(angle), 0, cos(angle))
		var tangent := Vector3(radial.z, 0, -radial.x)
		var tip := radial * 0.097 + Vector3.UP * 0.133
		var end := radial * 0.591 + Vector3.UP * 0.124
		var shoulder := radial * 0.373 + Vector3.UP * 0.125
		var ridge := shoulder + Vector3.UP * 0.036 - radial * 0.058
		var left := shoulder - tangent * 0.088
		var right := shoulder + tangent * 0.088
		face(surface, tip, left, ridge, Vector3.UP, EDGE)
		face(surface, tip, ridge, right, Vector3.UP, SILVER)
		face(surface, ridge, left, end, Vector3.UP, PATINA)
		face(surface, ridge, end, right, Vector3.UP, BRONZE)
		var next := tangent * 0.416 + Vector3.UP * 0.120
		var bridge := radial * 0.416 + Vector3.UP * 0.120
		var break_point := (bridge + next) * 0.5
		var edge := (radial + tangent) * 0.021
		face(surface, bridge, break_point + edge, break_point - edge, Vector3.UP, PATINA)
		face(surface, break_point + edge, next, break_point - edge, Vector3.UP, SILVER)
	return surface.commit()
