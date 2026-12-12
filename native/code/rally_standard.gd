extends Node3D

const NACRE := preload("res://code/rally_standard.gdshader")
const QUARTZ := Color("#d2ebff")
const PEARL := Color("#98c8ec")
const ABYSS := Color("#203563")
const SURF := Color("#76ebd1")

static var tide: ArrayMesh
static var survey: ArrayMesh
var mode := ""
var _tide: MeshInstance3D
var _reticle: MeshInstance3D
var _light: OmniLight3D

func _ready() -> void:
	if tide == null:
		tide = make_tide()
		survey = make_reticle()
	_tide = mesh_child("NacreSpiral", tide)
	_reticle = mesh_child("SurveyMark", survey)
	_light = OmniLight3D.new()
	_light.name = "SeaLight"
	_light.position.y = 1.05
	_light.light_color = SURF
	_light.light_specular = .34
	_light.light_volumetric_fog_energy = .23
	_light.omni_range = 2.28
	_light.omni_attenuation = 1.1
	add_child(_light)
	update_visual(mode, 0.)

func update_visual(next_mode: String, elapsed: float) -> void:
	mode = next_mode
	visible = mode == "preview" or mode == "held"
	if _tide == null:
		return
	# The sight remains fixed at the clicked point. Only the water above
	# it moves, driven by the order clock so it freezes during pause.
	_tide.visible = mode == "held"
	_light.visible = _tide.visible
	if _tide.visible:
		_tide.position.y = .054 * sin(elapsed * 1.83)
		_tide.rotation.y = elapsed * .36
		_tide.set_instance_shader_parameter("tide_clock", elapsed)
		_light.light_energy = .58 + .14 * sin(elapsed * 1.83)

func mesh_child(part_name: String, shape: ArrayMesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = part_name
	piece.mesh = shape
	piece.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece

static func start_surface() -> SurfaceTool:
	var material := ShaderMaterial.new()
	material.shader = NACRE
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	return surface

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(d)

static func make_tide() -> ArrayMesh:
	var surface := start_surface()
	# Three folded shells rise from the same opening, turning their
	# pearlescent lips outwards before curling over the suspended drop.
	const TINTS := [QUARTZ, ABYSS, PEARL, SURF, ABYSS, PEARL, ABYSS, PEARL]
	for strand in 3:
		var last := PackedVector3Array()
		for i in 45:
			var u := i / 44.
			var a := TAU * strand / 3. + 2.9 * u + .26 * sin(PI * u)
			var radial := Vector3(cos(a), 0., sin(a))
			var tangent := Vector3(-radial.z, 0., radial.x)
			var wave := maxf(0., sin(PI*u))
			var r := .048 + .46 * wave + .13 * sin(PI * u * u)
			var axis := radial * r + Vector3.UP * (.39 + 2.46 * u)
			var size := pow(wave, .82) * (.66 + .34 * sin(5.2*u - 1.34))
			var x := (tangent - Vector3.UP*.48) * (.175 * size + .004)
			var z := radial * (.073 * size + .003)
			var row := PackedVector3Array([axis-x, axis-x*.78+z*.56,
					axis-x*.47+z*.28, axis-x*.21+z*.79, axis+x*.14+z,
					axis+x*.48+z*.27, axis+x, axis-z*.64, axis-x])
			if i > 0:
				for k in TINTS.size():
					surface.set_color(TINTS[k].srgb_to_linear())
					quad(surface, last[k], row[k], row[k+1], last[k+1])
			last = row
	# The lower point of this asymmetric pearl points at the sight.
	var previous := PackedVector3Array()
	for i in 17:
		var t := i / 16.
		var radius := .196 * sin(PI*t) * (.49+t)
		var row := PackedVector3Array()
		for j in 16:
			var a := j * TAU / 16. + t * .63
			row.append(Vector3(cos(a)*radius, 1.11 + 1.04*t, sin(a)*radius))
		if i > 0:
			surface.set_color(SURF.srgb_to_linear())
			for j in 16:
				var k := (j+1)%16
				quad(surface, previous[j], row[j], row[k], previous[k])
		previous = row
	surface.index()
	surface.generate_normals()
	return surface.commit()

static func face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var reverse := normal.y > 0.
	surface.set_normal(normal if reverse else -normal)
	surface.set_color(tint.srgb_to_linear())
	surface.add_vertex(a)
	surface.add_vertex(c if reverse else b)
	surface.add_vertex(b if reverse else c)

static func make_reticle() -> ArrayMesh:
	var surface := start_surface()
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
		face(surface, tip, left, ridge, QUARTZ)
		face(surface, tip, ridge, right, SURF)
		face(surface, ridge, left, end, ABYSS)
		face(surface, ridge, end, right, PEARL)
		var next := tangent * 0.416 + Vector3.UP * 0.120
		var bridge := radial * 0.416 + Vector3.UP * 0.120
		var break_point := (bridge + next) * 0.5
		var edge := (radial + tangent) * 0.021
		face(surface, bridge, break_point + edge, break_point - edge, PEARL)
		face(surface, break_point + edge, next, break_point - edge, QUARTZ)
	return surface.commit()
