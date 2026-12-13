extends Node3D

const Surface = preload("res://code/encounter_seal.gdshader")
const MOTIFS := {"undertow":0., "claw":1., "starburst":2., "shards":3., "choir":4., "bell":5.}
static var plane: PlaneMesh
var span: float
var bed: MeshInstance3D
var marks: Array[MeshInstance3D] = []
var gap_guides: MeshInstance3D
var receding:=false
var occupied := false
var neighbors := PackedVector2Array()

func setup(at: Vector3, aim: Vector3, kind: String, radius: float, duration: float, back: float, reach: float, island:=0.) -> void:
	position = at + Vector3.UP * .062
	span = duration
	if plane == null:
		var surface := ShaderMaterial.new()
		surface.shader = Surface
		surface.set_shader_parameter("profile_map",preload("res://code/salt_shore.gd").texture())
		surface.set_shader_parameter("wild",preload("res://art/tidegarden.png"))
		plane = PlaneMesh.new()
		plane.size = Vector2(2., 2.)
		plane.material = surface
	if kind == "breath":
		rotation.y = atan2(aim.x, aim.z)
		add_mark(1., Vector2(radius, (reach-back)*.5), 0., Vector3.BACK*(reach+back)*.5)
	elif kind == "tide":
		# The crest crosses the whole arena. Leave its navigable channel open.
		var extent := 18.4+absf(at.x-island)
		var wave:=add_mark(2., Vector2(extent, .70), radius, Vector3.ZERO)
		wave.set_instance_shader_parameter("island",island)
		gap_guides = add_mark(3., Vector2(radius+.4, 11.4), radius, Vector3.BACK*11.4)
		gap_guides.set_instance_shader_parameter("island",island)
	else:
		# Extend the surface past the hit radius to antialias the outer rim.
		add_mark(0., Vector2.ONE*radius*1.03, MOTIFS[kind], Vector3.ZERO)
		marks[0].set_instance_shader_parameter("source_position",Vector2(at.x,at.z))
		bed=preload("res://code/salt_garden.gd").raise_bed(int(MOTIFS[kind]),radius,at)
		add_child(bed)
	set_cast(span)

# One Choir places up to five disks. Only disks in this cast share a
# boundary. A later strike at the same spot keeps its own timing marks.
func join_disks(centers: Array, radius: float) -> void:
	var here := Vector2(position.x,position.z)
	for center: Vector3 in centers:
		var other := Vector2(center.x,center.z)
		if here.is_equal_approx(other) or here.distance_squared_to(other)>=4.*radius*radius:continue
		if not neighbors.has(other):neighbors.append(other)
	if neighbors.is_empty():return
	# Repeat a valid coordinate in unused pairs. Zero is a playable position.
	var a := neighbors[0]
	var b := neighbors[mini(1,neighbors.size()-1)]
	var c := neighbors[mini(2,neighbors.size()-1)]
	var d := neighbors[mini(3,neighbors.size()-1)]
	marks[0].set_instance_shader_parameter("joined_ab",Vector4(a.x,a.y,b.x,b.y))
	marks[0].set_instance_shader_parameter("joined_cd",Vector4(c.x,c.y,d.x,d.y))
	marks[0].set_instance_shader_parameter("joined_radius",radius)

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

func set_cast(seconds_left: float, inside := false) -> void:
	var closure := clampf(1.-seconds_left/span, 0., 1.)
	if bed:bed.set_instance_shader_parameter("bud",closure)
	for mark in marks:
		mark.set_instance_shader_parameter("closure", closure)
		if occupied!=inside:
			mark.set_instance_shader_parameter("exposure",1. if inside else 0.)
	occupied=inside
	if gap_guides != null:
		gap_guides.visible = seconds_left > 0.

func retreat(remaining:float)->void:
	if not receding:return
	var progress:=clampf(1.-remaining/.27,0.,1.)
	for mark in marks:mark.set_instance_shader_parameter("fall",progress)
	if bed:bed.set_instance_shader_parameter("bud",1.-progress)
