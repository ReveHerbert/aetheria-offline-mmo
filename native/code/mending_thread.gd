extends MeshInstance3D

const STEPS := 40
const RELEASE := .48
static var ribbon_mesh: ArrayMesh
var caster: Node3D
var recipient: Node3D
var landing := false
var age := 0.
var duration := .8

func setup(source: Node3D, patient: Node3D, is_landing: bool, cast_duration: float) -> void:
	caster = source
	recipient = patient
	landing = is_landing
	duration = RELEASE if landing else cast_duration
	if ribbon_mesh == null:
		ribbon_mesh = weave()
	mesh = ribbon_mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_instance_shader_parameter("landing",1. if landing else 0.)
	advance(0.)

func advance(dt: float) -> bool:
	if not is_instance_valid(caster) or not is_instance_valid(recipient):
		return true
	age += dt
	if age >= duration:
		return true
	var source := caster.to_global(Vector3(-.25,1.35,.32))
	var patient := recipient.to_global(Vector3(0.,1.04,.10))
	global_position = patient if landing else source
	var span := patient - global_position
	# Culling uses undeformed geometry unless the moving endpoints are included.
	custom_aabb = AABB(Vector3.ZERO,Vector3.ZERO).expand(span).grow(2.)
	set_instance_shader_parameter("span",span)
	set_instance_shader_parameter("self_cast",1. if caster == recipient else 0.)
	set_instance_shader_parameter("progress",clampf(age/duration,0.,1.))
	return false

static func weave() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var coords := PackedVector2Array()
	var indices := PackedInt32Array()
	for strand in 3:
		for i in STEPS+1:
			var t := float(i)/STEPS
			var first := vertices.size()
			for edge in 2:
				vertices.append(Vector3(t,2.*edge-1.,strand))
				coords.append(Vector2(t,edge))
			if i < STEPS:
				indices.append_array(PackedInt32Array([first,first+1,first+2,first+2,first+1,first+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://code/mending_thread.gdshader")
	surface.surface_set_material(0,finish)
	return surface
