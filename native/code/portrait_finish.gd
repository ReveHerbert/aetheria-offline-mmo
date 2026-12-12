extends RefCounted

# Direct children of the head joint are the material groups in sculptWizardHead.
# Keep the baked meshes, dyes and any explicit wardrobe overrides intact.
const HEAD := ^"Joint0/Joint1/Joint2/Joint10"
const VISAGE := preload("res://code/wizard_visage.gdshader")
const HEADWORK := preload("res://code/wizard_headwork.gdshader")
const FINISH := preload("res://code/portrait_finish.gdshader")
const SCALE := [Vector2(1,1), Vector2(.94,1.02), Vector2(1.04,1.02),
		Vector2(.97,.985), Vector2(.94,.99), Vector2(.96,1.02)]
const COMPLEXION := [Vector3(.88,.96,1.01), Vector3(.98,1.04,1.1), Vector3(.69,.78,.9),
		Vector3(.98,1.02,1.01), Vector3(.81,.88,.93), Vector3.ONE]
const HAIR := [Vector3(.91,.93,.99), Vector3(.74,.78,.87), Vector3(.59,.72,.93),
		Vector3(.88,.9,.95), Vector3(.5,.57,.67), Vector3(.69,.76,.9)]
# Linear pigments for the brow and iris. Oracle and Exile have no visible iris.
const BROW := [Vector3(.116,.095,.073), Vector3(.061,.046,.039), Vector3(.016,.013,.012),
		Vector3(.07,.061,.05), Vector3(.036,.029,.024), Vector3.ZERO]
const IRIS := [Vector3(.048,.072,.081), Vector3(.044,.075,.096), Vector3(.043,.027,.019),
		Vector3.ZERO, Vector3(.049,.057,.039), Vector3.ZERO]
enum Group { FACE, SKIN, LOCKS, CLOTH, MASK }

static func fit(figure: Node3D, look: int) -> void:
	if look < 0 or look >= SCALE.size():
		return
	var head := figure.get_node_or_null(HEAD)
	if head == null:
		return
	for node in head.get_children():
		var part := node as MeshInstance3D
		if part == null or part.mesh == null or not part.name.begins_with("Joint"):
			continue
		if part.material_override != null:
			continue
		for surface in part.mesh.get_surface_count():
			if part.get_surface_override_material(surface) != null:
				continue
			var base := part.mesh.surface_get_material(surface)
			var group := _group(base, look)
			if group < 0:
				continue
			var coat := ShaderMaterial.new()
			coat.shader = FINISH
			coat.set_shader_parameter("family", group)
			coat.set_shader_parameter("look", look)
			coat.set_shader_parameter("head_scale", SCALE[look])
			coat.set_shader_parameter("complexion", COMPLEXION[look])
			coat.set_shader_parameter("hair_tint", HAIR[look])
			coat.set_shader_parameter("brow_tint", BROW[look])
			coat.set_shader_parameter("iris_tint", IRIS[look])
			if group == Group.FACE or group == Group.CLOTH:
				var source := base as ShaderMaterial
				var texture := &"face_atlas" if group == Group.FACE else &"weave"
				var atlas := source.get_shader_parameter(texture) as Texture2D
				if atlas == null:
					continue
				coat.set_shader_parameter(texture, atlas)
			part.set_surface_override_material(surface, coat)

static func _group(base: Material, look: int) -> int:
	if base is ShaderMaterial:
		if base.shader == VISAGE:
			return Group.FACE
		if base.shader == HEADWORK:
			return Group.LOCKS if int(base.get_shader_parameter("kind")) == 0 else Group.CLOTH
	elif base is StandardMaterial3D and base.vertex_color_use_as_albedo:
		# The bake assigns these two finishes to the lid/ear group and the
		# Exile's metal group. Leave other jewelry and custom surfaces alone.
		if look == 5 and is_equal_approx(base.metallic, .61) and is_equal_approx(base.roughness, .44):
			return Group.MASK
		if look != 5 and is_zero_approx(base.metallic) and is_equal_approx(base.metallic_specular, .22):
			return Group.SKIN
	return -1
