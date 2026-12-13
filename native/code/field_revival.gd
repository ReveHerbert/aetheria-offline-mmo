extends Node3D

const SEAL = preload("res://code/revival_seal.gdshader")
const THREAD = preload("res://code/revival_thread.gdshader")
var realm
var seals: Array[MeshInstance3D] = []
var thread: MeshInstance3D
var thread_material: ShaderMaterial

func setup(game) -> void:
	realm = game
	var face = PlaneMesh.new()
	face.size = Vector2(2.4, 2.4)
	var silver = ShaderMaterial.new()
	silver.shader = SEAL
	for slot in 19:
		var seal = ornament(face, silver)
		seal.set_instance_shader_parameter("phase_offset", slot * 1.37)
		seals.append(seal)
	thread_material = ShaderMaterial.new()
	thread_material.shader = THREAD
	# UV.y specifies distance along each strand. The vertex shader bends
	# this longitudinally subdivided sheet between the two figures.
	var ribbons = PlaneMesh.new()
	ribbons.size = Vector2.ONE
	ribbons.subdivide_depth = 46
	ribbons.subdivide_width = 1
	thread = ornament(ribbons, thread_material)
	thread.custom_aabb = AABB(Vector3(-4.5, -2.0, -4.5), Vector3(9.0, 5.0, 9.0))

func ornament(shape: Mesh, surface: Material) -> MeshInstance3D:
	var mesh = MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = surface
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mesh.hide()
	add_child(mesh)
	return mesh

func _process(_delta: float) -> void:
	if realm == null or thread == null:
		return
	var active: bool = not realm.town and realm.hp > 0.0 and not realm.run_finished
	# Allocate the second wing only if this client enters a Grand Raid.
	if active and realm.companions.size()>seals.size():
		for slot in range(seals.size(),realm.companions.size()):
			var extra:=ornament(seals[0].mesh,seals[0].material_override)
			extra.set_instance_shader_parameter("phase_offset",slot*1.37)
			seals.append(extra)
	var ally: Dictionary = realm.revive_ally if active else {}
	var progress: float = clampf(realm.revive_elapsed / realm.REVIVE_TIME, 0.0, 1.0)
	for slot in seals.size():
		var seal: MeshInstance3D = seals[slot]
		seal.visible = active and slot < realm.companions.size() and realm.companions[slot].hp <= 0.0
		if seal.visible:
			var fallen: Dictionary = realm.companions[slot]
			seal.position = fallen.node.position + Vector3.UP * 0.051
			seal.set_instance_shader_parameter("rescue", progress if is_same(ally, fallen) else 0.0)
	thread.visible = not ally.is_empty()
	if thread.visible:
		var caster: Node3D = realm.player
		thread.position = caster.position + Vector3.UP * 1.24 + caster.basis.z * 0.28
		var endpoint: Vector3 = ally.node.position + Vector3.UP * 0.40
		thread_material.set_shader_parameter("reach", endpoint - thread.position)
		thread_material.set_shader_parameter("progress", progress)
