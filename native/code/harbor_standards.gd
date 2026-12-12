extends Node3D

func _ready() -> void:
	var cloth := _pendant()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#b29260")
	metal.metallic = .71
	metal.roughness = .46
	var pole := CylinderMesh.new()
	pole.top_radius = .038
	pole.bottom_radius = .038
	pole.height = 1.86
	pole.material = metal
	var finial := SphereMesh.new()
	finial.radius = .077
	finial.height = .24
	finial.material = metal
	# The surviving standard hangs on the eastern pier of the sunken college.
	var point := Vector3(2.971, 3.63, -4.247)
	_place(cloth, point, 0)
	_place(pole, point, PI/2.)
	for side in [-1,1]:
		_place(finial, point + Vector3(.92*side, 0, 0), PI/2.)
	var lamp := OmniLight3D.new()
	lamp.position = point + Vector3(.13,-2.14,.6)
	lamp.light_color = Color("#e8dcaf")
	lamp.light_energy = 1.12
	lamp.light_specular = .45
	lamp.light_volumetric_fog_energy = .41
	lamp.omni_range = 3.05
	add_child(lamp)

func _place(mesh: Mesh, point: Vector3, roll: float) -> void:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.rotation.z = roll
	item.position = point
	add_child(item)

func _pendant() -> ArrayMesh:
	var velvet := ShaderMaterial.new()
	velvet.shader = preload("res://code/tide_standard.gdshader")
	velvet.set_shader_parameter("silk", preload("res://art/tide_standard.png"))
	velvet.set_shader_parameter("threads", preload("res://art/wool.webp"))
	var panel := SurfaceTool.new()
	panel.begin(Mesh.PRIMITIVE_TRIANGLES)
	panel.set_material(velvet)
	const W := 56
	const H := 24
	for row in H+1:
		var v := float(row) / H
		for col in W+1:
			var u := float(col) / W
			var turn := TAU * u
			var folds := sin(turn*3. + .8*v) * .067 + .04 * cos(turn*5. - v)
			var hem := .35 * pow(absf(u*2. - 1.), 1.55)
			hem += .022 * sin(turn * 13.) + (.085 if col % 9 == 2 else 0.)
			panel.set_uv(Vector2(u,v))
			panel.add_vertex(Vector3((u-.5)*1.47, -2.52*v + hem*pow(v,5.), folds*(.14 + v)))
			if col > 0 and row > 0:
				var k := row*(W+1)+col
				for corner in [k-W-2,k-W-1,k,k-W-2,k,k-1]:
					panel.add_index(corner)
	panel.generate_normals()
	return panel.commit()
