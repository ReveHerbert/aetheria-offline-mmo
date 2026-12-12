extends Node3D

const Surface = preload("res://code/encounter_seal.gdshader")
const MOTIFS := {"undertow":0., "claw":1., "starburst":2., "shards":3., "choir":4., "bell":5.}
static var plane: PlaneMesh
var span: float
var marks: Array[MeshInstance3D] = []
var gap_guides: MeshInstance3D

func setup(at: Vector3, aim: Vector3, kind: String, radius: float, duration: float, back: float, reach: float) -> void:
	position = at + Vector3.UP * .062
	span = duration
	if plane == null:
		var surface := ShaderMaterial.new()
		surface.shader = Surface
		plane = PlaneMesh.new()
		plane.size = Vector2(2., 2.)
		plane.material = surface
	if kind == "breath":
		rotation.y = atan2(aim.x, aim.z)
		add_mark(1., Vector2(radius, (reach-back)*.5), 0., Vector3.BACK*(reach+back)*.5)
	elif kind == "tide":
		# The crest crosses the whole arena. Leave its navigable channel open.
		var extent := radius + 31.
		add_mark(2., Vector2(extent, .70), radius, Vector3.ZERO)
		gap_guides = add_mark(3., Vector2(radius+.4, 7.2), radius, Vector3.BACK*7.2)
	else:
		# Extend the surface past the hit radius to antialias the outer rim.
		add_mark(0., Vector2.ONE*radius*1.03, MOTIFS[kind], Vector3.ZERO)
	set_cast(span)

func add_mark(shape: float, extent: Vector2, motif: float, offset: Vector3) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.mesh = plane
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.scale = Vector3(extent.x, 1., extent.y)
	mark.position = offset
	add_child(mark)
	mark.set_instance_shader_parameter("pattern", Vector4(shape, extent.x, extent.y, motif))
	marks.append(mark)
	return mark

func set_cast(seconds_left: float) -> void:
	var closure := clampf(1.-seconds_left/span, 0., 1.)
	for mark in marks:
		mark.set_instance_shader_parameter("closure", closure)
	if gap_guides != null:
		gap_guides.visible = seconds_left > 0.
