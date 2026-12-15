extends RefCounted

# Socket, shaft and jewel in the moving staff's own frame (figures3d.js).
const JEWEL := Vector3(.2,.79,.295)
const FOOT := Vector3(.102,-1.052,.23)
const NECK := Vector3(.184,.476,.285)
const RIM := Vector3(.203,.674,.295)
const METAL := [Color("#ac9168"), Color("#abbac0"), Color("#c59b5d"),
		Color("#c2b9a2"), Color("#988764"), Color("#a3865d")]
const EDGE := [Color("#c8b994"), Color("#d4d7cc"), Color("#d4c393"),
		Color("#d2d7d0"), Color("#bcb897"), Color("#c7b183")]
const OXIDE := Color("#4b5651")
static var fittings: Dictionary = {}
static var alloy: StandardMaterial3D
static var crystal: ShaderMaterial

static func fit(figure: Node3D, look: int) -> void:
	# The baked joint numbers vary with the headdress and veil.
	for node in figure.find_children("*","MeshInstance3D",true,false):
		var haft := node as MeshInstance3D
		if haft.mesh == null or haft.get_aabb().size.y < 1.55:
			continue
		var material := haft.get_active_material(0) as ShaderMaterial
		if material == null or material.shader == null or material.shader.resource_path != "res://code/wizard_regalia.gdshader":
			continue
		var pivot := haft.get_parent() as Node3D
		if pivot == null or pivot.has_node("Astrolabe"):
			return
		if not fittings.has(look):
			fittings[look] = _build(look)
		var ornament := MeshInstance3D.new()
		ornament.name = "Astrolabe"
		ornament.mesh = fittings[look]
		# Shade only the cut stone on this pivot. Keep the baked mesh,
		# its nonuniform scale and the other scene materials untouched.
		for child in pivot.get_children():
			var gem := child as MeshInstance3D
			if not gem or gem == haft or gem.position.distance_to(JEWEL) > .01:
				continue
			if not gem.get_aabb().size.is_equal_approx(Vector3.ONE*.126):
				continue
			if crystal == null:
				crystal = ShaderMaterial.new()
				crystal.shader = preload("res://code/wizard_moonstone.gdshader")
			gem.material_override = crystal
			break
		pivot.add_child(ornament)
		return

# Join consecutive cross sections. Each face has its own normal to keep
# a sharp arris on the meridian and the stepped edges of the two collars.
static func _join(tool: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array, tint: Color) -> void:
	tool.set_color(tint.darkened(.47))
	for i in a.size():
		var j := (i+1) % a.size()
		tool.set_normal((b[i]-a[i]).cross(a[j]-a[i]).normalized())
		tool.add_vertex(a[i])
		tool.add_vertex(a[j])
		tool.add_vertex(b[i])
		tool.add_vertex(a[j])
		tool.add_vertex(b[j])
		tool.add_vertex(b[i])

# The open meridian dies into the two original horns. The inclined hoop
# crosses in front of the bottom of the crystal, leaving its center clear.
static func _band(tool: SurfaceTool, up: Vector3, radius: float, width: float, arc: float, tint: Color) -> void:
	var last := PackedVector3Array()
	var normal := Vector3.RIGHT.cross(up)
	for i in 33:
		var angle := lerpf(-arc,arc,i/32.)
		var radial := Vector3.RIGHT*sin(angle)-up*cos(angle)
		var center := JEWEL+radial*radius
		var half_width := width
		if arc < PI:
			half_width *= lerpf(.32,1.,smoothstep(0.,5.,mini(i,32-i)))
		var edge := radial*half_width
		var ridge := normal*(half_width*.82)
		var ring := PackedVector3Array([center+edge,center+ridge,center-edge,center-ridge])
		if i > 0:
			_join(tool,last,ring,tint)
		last = ring

# Rows give axial distance, turning radius and the metal on the new face.
static func _turn(tool: SurfaceTool, base: Vector3, axis: Vector3, profile: Array) -> void:
	var side := axis.cross(Vector3.BACK).normalized()
	var front := side.cross(axis)
	var last := PackedVector3Array()
	for row: Array in profile:
		var center := base+axis*float(row[0])
		var ring := PackedVector3Array()
		for i in 8:
			var angle := TAU*(i+.5)/8.
			ring.append(center+(side*cos(angle)+front*sin(angle))*float(row[1]))
		if not last.is_empty():
			_join(tool,last,ring,row[2])
		last = ring

static func _build(look: int) -> ArrayMesh:
	var metal: Color = METAL[look]
	var edge: Color = EDGE[look]
	var patina := metal.lerp(OXIDE,.64)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_band(tool,Vector3.UP,.171,.014,2.69,metal)
	_band(tool,Vector3(0,.55,-.835).normalized(),.145,.009,PI,edge)
	# Opposed pivot pins secure both hoops to the jewel's existing cradle.
	for axis: Vector3 in [Vector3.LEFT,Vector3.RIGHT]:
		_turn(tool,JEWEL,axis,[[.124,.012],[.147,.022,patina],
			[.172,.019,metal],[.182,.028,edge],[.191,.023,metal],[.216,.001,edge]])
	_turn(tool,NECK,NECK.direction_to(RIM),[
		[-.056,.016],[-.045,.027,metal],[-.010,.03,patina],
		[.002,.04,edge],[.014,.04,metal],[.021,.036,patina],
		[.028,.036,edge],[.085,.044,patina],[.099,.048,metal],
		[.110,.048,edge],[.118,.048,patina],[.141,.053,metal],
		[.153,.063,edge],[.165,.063,metal],[.177,.045,patina]])
	_turn(tool,FOOT,FOOT.direction_to(Vector3(.201,.637,.295)),[
		[-.020,.001],[-.012,.03,patina],[.012,.033,metal],[.023,.03,edge],
		[.098,.027,patina],[.107,.035,metal],[.118,.035,edge],[.125,.021,patina]])
	if alloy == null:
		alloy = StandardMaterial3D.new()
		alloy.vertex_color_use_as_albedo = true
		alloy.vertex_color_is_srgb = true
		alloy.metallic = .55
		alloy.roughness = .54
		alloy.metallic_specular = .24
	tool.index()
	tool.set_material(alloy)
	return tool.commit()
