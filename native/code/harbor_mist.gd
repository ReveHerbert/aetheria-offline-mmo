extends Node3D

const TIDE := preload("res://code/harbor_mist.gdshader")
const WISPS := preload("res://code/harbor_spindrift.gdshader")
static var currents: ImageTexture
static var spindrift: ArrayMesh

func _ready() -> void:
	if not currents:
		var noise := FastNoiseLite.new()
		noise.seed = 36072
		noise.frequency = .028
		noise.fractal_octaves = 4
		noise.fractal_gain = .51
		var field := noise.get_seamless_image(256,256)
		field.generate_mipmaps()
		currents = ImageTexture.create_from_image(field)
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		var bank := ShaderMaterial.new()
		bank.shader = TIDE
		bank.set_shader_parameter("currents", currents)
		volume(bank, Vector3(0.,.84,-1.), Vector3(41.,6.,25.))
		# The close camera looks out to sea, well past the end of the arcade.
		# Wrap the visible horizon in a thicker bank extending out to sea.
		volume(bank, Vector3(-5.,1.4,-23.), Vector3(92.,15.,32.))

	# Sub-froxel strands through the openings on the seaward side of the
	# walkway. Both forms of mist follow the same wind across the arches.
	if not spindrift:
		var ribbons := SurfaceTool.new()
		ribbons.begin(Mesh.PRIMITIVE_TRIANGLES)
		var material := ShaderMaterial.new()
		material.shader = WISPS
		material.set_shader_parameter("currents", currents)
		ribbons.set_material(material)
		var index := 0
		for stream in [
			[Vector3(-12.2,.73,-3.3), 9.5, 1.17, 1.9],
			[Vector3(-5.3,.96,-5.7), 8.5, 1.42, 4.7],
			[Vector3(3.1,.64,-4.8), 11.6, 1.52, 8.2],
			[Vector3(-10.2,.24,-1.34), 6.7, .94, 6.1],
			[Vector3(-7.3,.27,-2.61), 9.5, .76, 8.7],
			[Vector3(1.7,.32,-2.14), 9.8, 1.1, 3.2],
			[Vector3(5.1,.28,.61), 7.6, .84, 1.3],
			[Vector3(-14.6,.24,5.7), 10.1, .84, 5.3],
			[Vector3(2.6,.17,6.6), 9.5, .61, 9.8]
		]:
			const STEPS := 52
			for j in STEPS+1:
				var u := float(j)/STEPS
				var seed: float = stream[3]
				var p: Vector3 = stream[0] + Vector3(stream[1]*u,0.,.94*u+.42*sin(seed+u*5.7))
				for edge in [0.,1.]:
					ribbons.set_uv(Vector2(u,edge))
					ribbons.set_uv2(Vector2(seed, stream[2]))
					ribbons.add_vertex(p + Vector3(0.,.72,-.63) * stream[2] * (edge-.5))
				if j > 0:
					for vertex in [index-2,index-1,index,index,index-1,index+1]:
						ribbons.add_index(vertex)
				index += 2
		spindrift = ribbons.commit()
	var veil := MeshInstance3D.new()
	veil.mesh = spindrift
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.extra_cull_margin = .9
	add_child(veil)

func volume(material: ShaderMaterial, center: Vector3, extent: Vector3) -> void:
	var fog := FogVolume.new()
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fog.position = center
	fog.size = extent
	fog.material = material
	add_child(fog)
