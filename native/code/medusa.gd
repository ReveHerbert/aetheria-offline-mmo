extends RefCounted

const ARMS := preload("res://code/medusa_arms.gd")
const SKIN := preload("res://code/medusa.gdshader")
const SIDES := 96
# Radius, local height and depth of the radial flutes. The profile doubles
# back under the rim, so the mouth of the bell stays open above the arms.
const PROFILE := [
	Vector3(.0,1.596,.0),Vector3(.080,1.614,.002),Vector3(.141,1.603,.006),
	Vector3(.209,1.578,.009),Vector3(.28,1.54,.013),Vector3(.373,1.477,.016),
	Vector3(.47,1.388,.022),Vector3(.544,1.293,.026),Vector3(.597,1.185,.033),
	Vector3(.623,1.084,.034),Vector3(.618,1.024,.033),Vector3(.626,.99,.032),
	Vector3(.655,.965,.033),Vector3(.67,.926,.038),Vector3(.669,.856,.051),
	Vector3(.632,.86,.047),Vector3(.572,.951,.021),Vector3(.427,1.067,.014),
	Vector3(.24,1.09,.009),Vector3(0.,1.063,.0)]
static var anatomy: ArrayMesh
static var finish: ShaderMaterial

static func fit(figure: Node3D, index: int, boss: bool) -> void:
	var pivot := figure.get_node_or_null("Joint0/Joint1")
	if not pivot or pivot.has_node("PelagicBell"):
		return
	var light := pivot.get_node_or_null("Joint2") as MeshInstance3D
	var body := pivot.get_node_or_null("Joint3") as MeshInstance3D
	if not light or not body:
		return
	if anatomy == null:
		anatomy = sculpt()
		finish = ShaderMaterial.new()
		finish.shader = SKIN
		finish.set_shader_parameter("tissue",load("res://art/membrane.webp"))
	# Both baked meshes ride the same animated pivot. Retire the white
	# beacon on this instance before the realm builds its picking list.
	light.free()
	body.name = "PelagicBell"
	body.mesh = anatomy
	body.material_override = finish
	body.extra_cull_margin = .12
	body.set_instance_shader_parameter("brood",Vector3(index*2.41,float(index%3)*.5,1. if boss else 0.))

static func point(row: int, a: float) -> Vector3:
	var band: Vector3 = PROFILE[row]
	var crest := cos(a*8.+.35*sin(2.8*band.y))
	var lobe := cos(16.*a)
	var radius := band.x + band.z*(crest*.63+.37*lobe)
	var y := band.y+.27*band.z*crest
	if row >= 12 and row <= 16:
		var skirt := 1. if row in [14,15] else .33
		y -= skirt*(.047*lobe+.014*sin(5.*a))
	return Vector3(sin(a)*radius,y,cos(a)*radius)

static func sculpt() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var texcoords := PackedVector2Array()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Two pole fans and a continuous veil with smooth curved normals.
	for row in PROFILE.size():
		for i in SIDES+1:
			var u := float(i)/SIDES
			var a := u*TAU
			var normal := Vector3.UP if row == 0 else Vector3.DOWN
			if row > 0 and row < PROFILE.size()-1:
				var across := point(row,a+.002)-point(row,a-.002)
				var along := point(row+1,a)-point(row-1,a)
				normal = along.cross(across).normalized()
			vertices.append(point(row,a))
			normals.append(normal)
			texcoords.append(Vector2(u,float(row)/14.))
	tool.set_color(Color(0.,0.,0.,1.))
	for row in PROFILE.size()-1:
		for i in SIDES:
			var k := row*(SIDES+1)+i
			var m := k+SIDES+1
			var corners := [k,k+1,m,m,k+1,m+1]
			var begin := 3 if row == 0 else 0
			var end := 3 if row == PROFILE.size()-2 else 6
			for c in range(begin,end):
				var v: int = corners[c]
				tool.set_normal(normals[v])
				tool.set_uv(texcoords[v])
				tool.add_vertex(vertices[v])
	ARMS.sculpt(tool)
	tool.index()
	return tool.commit()
