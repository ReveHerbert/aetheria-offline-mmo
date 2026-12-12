extends RefCounted

const FINISH := preload("res://code/harbor_paving.gdshader")
const MEDALLION := preload("res://code/harbor_seal.gdshader")
const PAVING := "res://art/paving.webp"
const SEAL := "res://art/dragonseal.webp"
const FRAME := ^"Joint0/Joint1/Joint11"
const SLATE := preload("res://art/slate.webp")
const MINERAL := preload("res://art/ossuary_limestone_normal.png")

# The deck and the bronze dragon seal are separate surfaces in the bake.
# Keep the cached scene, its meshes and any existing overrides untouched.
static func dress(stage: Node3D) -> void:
	for part: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null or part.material_override != null:
			continue
		for index in part.mesh.get_surface_count():
			if part.get_surface_override_material(index) != null:
				continue
			var source := part.mesh.surface_get_material(index) as BaseMaterial3D
			if not source or not source.albedo_texture or not source.normal_texture:
				continue
			var texture_path := source.albedo_texture.resource_path
			if texture_path != PAVING and texture_path != SEAL:
				continue
			var finish := ShaderMaterial.new()
			if texture_path == SEAL:
				finish.shader = MEDALLION
				age_frame(stage)
			else:
				finish.shader = FINISH
				finish.set_shader_parameter("tint", source.albedo_color)
				finish.set_shader_parameter("tile_scale", Vector2(source.uv1_scale.x, source.uv1_scale.y))
				finish.set_shader_parameter("mineral", MINERAL)
			finish.set_shader_parameter("stone", source.albedo_texture)
			finish.set_shader_parameter("relief", source.normal_texture)
			finish.set_shader_parameter("grain", SLATE)
			part.set_surface_override_material(index, finish)

# The four bronze rails are stretched instances of a unit cube. Sample in
# world space to retain the same grain across their long and short axes.
static func age_frame(stage: Node3D) -> void:
	var rails := stage.get_node_or_null(FRAME) as MultiMeshInstance3D
	if not rails or rails.material_override or rails.get_meta("instance_total", 0) != 4:
		return
	var source := rails.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
	if not source or source.albedo_texture or source.metallic < 0.5:
		return
	var bronze := source.duplicate() as StandardMaterial3D
	bronze.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	bronze.uv1_triplanar = true
	bronze.uv1_world_triplanar = true
	bronze.uv1_scale = Vector3.ONE * 0.65
	bronze.albedo_texture = SLATE
	bronze.albedo_color = Color(1.0, 0.86, 0.68)
	bronze.normal_enabled = true
	bronze.normal_texture = MINERAL
	bronze.normal_scale = 0.7
	rails.material_override = bronze
