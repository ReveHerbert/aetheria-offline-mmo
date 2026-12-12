extends Node3D
static var orbit: ArrayMesh

func _ready() -> void:
	if not orbit:
		var dust := SurfaceTool.new()
		dust.begin(Mesh.PRIMITIVE_TRIANGLES)
		var spell := ShaderMaterial.new()
		spell.shader = preload("res://code/wandering_star.gdshader")
		dust.set_material(spell)
		dust.set_uv2(Vector2.ZERO)
		for p in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			dust.set_uv(p)
			dust.add_vertex(Vector3(p.x-.5,p.y-.5,0.))
		for ring in range(1,4):
			dust.set_uv2(Vector2(ring,0))
			for i in 64:
				for p in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
					dust.set_uv(Vector2((i+p.x)/64.,p.y*2.-1.))
					dust.add_vertex(Vector3.ZERO)
		orbit = dust.commit()
	var star := MeshInstance3D.new()
	star.mesh = orbit
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(star)
	var light := OmniLight3D.new()
	light.light_color = Color("#74e2db")
	light.light_energy = .41
	light.light_specular = .38
	light.light_volumetric_fog_energy = .28
	light.omni_range = 1.93
	light.omni_attenuation = 1.08
	add_child(light)
