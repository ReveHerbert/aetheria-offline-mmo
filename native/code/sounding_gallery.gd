extends RefCounted

const SLATE := preload("res://code/sounding_slate.gdshader")
const LANTERNS := preload("res://code/lantern_cages.gd")
static var casting: ArrayMesh
const DECK := ^"Joint0/Joint1/Joint2"

# Both terraces are used by other expeditions. Keep their baked materials
# and instance buffers intact when fitting the two galleries of the Belfry.
static func dress(stage: Node3D, chamber: int) -> void:
	var deck := stage.get_node_or_null(DECK) as MeshInstance3D
	if not deck or not deck.mesh or deck.material_override or deck.get_surface_override_material(0):
		return
	var bed := deck.mesh.surface_get_material(0) as BaseMaterial3D
	if not bed or not bed.albedo_texture or bed.albedo_texture.resource_path != "res://art/paving.webp":
		return
	var slate := ShaderMaterial.new()
	slate.shader = SLATE
	slate.set_shader_parameter("stone",bed.albedo_texture)
	slate.set_shader_parameter("relief",bed.normal_texture)
	slate.set_shader_parameter("grain",load("res://art/slate.webp"))
	slate.set_shader_parameter("frieze",load("res://art/tidal_frieze.webp"))
	slate.set_shader_parameter("carving",load("res://art/tidal_frieze_normal.png"))
	slate.set_shader_parameter("second_gallery",chamber == 1)
	deck.set_surface_override_material(0,slate)
	LANTERNS.dress(stage)

	if chamber == 0:
		hang_bells(stage)

# Read the six lips from the original foundry batch. Retain the clappers,
# yokes and crossbars. One cast shell covers the stepped body of each bell.
static func hang_bells(stage: Node3D) -> void:
	var batch := stage.get_node_or_null("Joint0/Joint1/Joint10") as MultiMeshInstance3D
	if not batch or not batch.has_meta("instance_buffer"):
		return
	var buffer: PackedFloat32Array = batch.get_meta("instance_buffer")
	var stride := 16 if batch.multimesh.use_colors else 12
	var locations := PackedVector3Array()
	for i in range(0,buffer.size(),stride):
		if absf(buffer[i+7]-1.169) < .001 and absf(buffer[i]-1.091) < .001:
			locations.append(Vector3(buffer[i+3],buffer[i+7]-.087,buffer[i+11]))
	if locations.size() != 6:
		return
	if casting == null:
		casting = mold()
	var row := MultiMesh.new()
	row.transform_format = MultiMesh.TRANSFORM_3D
	row.mesh = casting
	row.instance_count = locations.size()
	for i in locations.size():
		var turn := Basis(Vector3.UP,1.71*i).scaled(Vector3(.424,.527,.424))
		row.set_instance_transform(i,Transform3D(turn,locations[i]))
	var choir := MultiMeshInstance3D.new()
	choir.name = "BronzeBells"
	choir.multimesh = row
	stage.add_child(choir)

# The main bell in the crypt and these smaller castings carry the same
# foundry marks. Fillets at the shoulders flank a band of incised waves.
static func mold() -> ArrayMesh:
	var profile := PackedVector2Array([
		Vector2(.98,.02),Vector2(1.34,.0),Vector2(1.41,.03),Vector2(1.44,.11),
		Vector2(1.42,.19),Vector2(1.38,.22),Vector2(1.36,.27),Vector2(1.395,.306),
		Vector2(1.36,.34),Vector2(1.29,.40),Vector2(1.18,.56),Vector2(1.10,.71),
		Vector2(1.00,.97),Vector2(.935,1.33),Vector2(.928,1.55),Vector2(.978,1.61),
		Vector2(.964,1.65),Vector2(.85,1.68),Vector2(.84,1.72),Vector2(.90,1.76),
		Vector2(.88,1.79),Vector2(.803,1.84),Vector2(.77,1.91),Vector2(.67,1.985),
		Vector2(.49,2.045),Vector2(.32,2.06),Vector2(.29,2.15),Vector2(.12,2.18)])
	const SIDES := 32
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profile.size():
		var along := profile[maxi(0,j-1)].direction_to(profile[mini(j+1,profile.size()-1)])
		for i in SIDES:
			var a := TAU*i/SIDES
			var radial := Vector3(sin(a),0.,cos(a))
			tool.set_normal(radial*along.y-Vector3.UP*along.x)
			tool.add_vertex(radial*profile[j].x+Vector3.UP*profile[j].y)
			if j == 0:
				continue
			var k := (j-1)*SIDES+i
			var m := (j-1)*SIDES+(i+1)%SIDES
			for vertex in [k,k+SIDES,m,m,k+SIDES,m+SIDES]:
				tool.add_index(vertex)
	var bronze := ShaderMaterial.new()
	bronze.shader = preload("res://code/cast_bronze.gdshader")
	tool.set_material(bronze)
	return tool.commit()
