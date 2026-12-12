extends RefCounted

const MATERIAL_SHADERS := [
	"res://code/velis_glass.gdshader",
	"res://code/velis_tissue.gdshader",
	"res://code/velis_iris.gdshader",
	"res://code/velis_scute.gdshader",
]

var surfaces: Array[MeshInstance3D] = []
var state := Vector4.ZERO

func _init(parts: Array) -> void:
	# The baked rig has several materials on independent animated joints.
	# Set the uniform on each instance so scene-cache materials stay shared.
	for part: MeshInstance3D in parts:
		for i in part.mesh.get_surface_count():
			var finish := part.get_active_material(i) as ShaderMaterial
			if finish != null and finish.shader != null and finish.shader.resource_path in MATERIAL_SHADERS:
				surfaces.append(part)
				part.set_instance_shader_parameter("pearl_state",state)
				break

func set_state(next: Vector4) -> void:
	if next == state:
		return
	state = next
	for part in surfaces:
		part.set_instance_shader_parameter("pearl_state",state)
