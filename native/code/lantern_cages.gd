extends RefCounted

# The light in the original court sits 337 mm above the brass seat.
# Keep the cage local to that seat, including on the sloping north quay.
const LIGHT_OFFSET := .337
const BRONZE := Color("#6c5238")
const OXIDE := Color("#345056")
const RECESS := Color("#272c30")
const WORN := Color("#99835c")
static var cage: ArrayMesh

static func dress(stage: Node3D) -> void:
	for lamp: OmniLight3D in stage.find_children("*","OmniLight3D",true,false):
		var center := stage.to_local(lamp.global_position)
		if center.z >= -4. or absf(center.y - (.95 + LIGHT_OFFSET)) > .01:
			continue
		var label := "WestLantern" if center.x < 0. else "EastLantern"
		if stage.has_node(label):
			continue
		if cage == null:
			cage = _build()
		var metalwork := MeshInstance3D.new()
		metalwork.name = label
		metalwork.mesh = cage
		metalwork.position = center - Vector3.UP*LIGHT_OFFSET
		stage.add_child(metalwork)

# Sharp facets catch a narrow highlight along the high side of each rib.
static func _join(tool: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array, tint: Color) -> void:
	tool.set_color(tint.darkened(.24))
	for i in a.size():
		var j := (i+1) % a.size()
		tool.set_normal((b[i]-a[i]).cross(a[j]-a[i]).normalized())
		tool.add_vertex(a[i])
		tool.add_vertex(a[j])
		tool.add_vertex(b[i])
		tool.add_vertex(a[j])
		tool.add_vertex(b[j])
		tool.add_vertex(b[i])

static func _radial(i: float) -> Vector3:
	var angle := TAU*i/8.
	return Vector3(cos(angle),0.,sin(angle))

# Each row gives the height, outside radius and finish of an octagonal course.
static func _cast(tool: SurfaceTool, rows: Array) -> void:
	var last := PackedVector3Array()
	for row: Array in rows:
		var ring := PackedVector3Array()
		for i in 8:
			ring.append(_radial(i+.5)*float(row[1])+Vector3.UP*float(row[0]))
		if not last.is_empty():
			_join(tool,last,ring,row[2])
		last = ring

# Sweep a diamond section along a planar curve, with the narrow axis
# perpendicular to the plane. Both ends are let into adjacent metalwork.
static func _rib(tool: SurfaceTool, axis: Vector3, rows: Array) -> void:
	var last := PackedVector3Array()
	for i in rows.size():
		var center: Vector3 = rows[i][0]
		var start: Vector3 = rows[maxi(0,i-1)][0]
		var end: Vector3 = rows[mini(rows.size()-1,i+1)][0]
		var radius: float = rows[i][1]
		var ridge := start.direction_to(end).cross(axis).normalized()*radius
		var side := axis*(radius*.78)
		var ring := PackedVector3Array([center+ridge,center+side,center-ridge,center-side])
		if i > 0:
			_join(tool,last,ring,rows[i][2])
		last = ring

static func _build() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tide-stained foot and a flared cup under the original five tines.
	_cast(tool,[[-.966,.328],[-.888,.328,RECESS],[-.857,.296,OXIDE],
			[-.839,.296,WORN],[-.831,.258,BRONZE],[-.778,.247,OXIDE],
			[-.745,.207,BRONZE],[-.720,.207,WORN],[-.688,.143,RECESS]])
	_cast(tool,[[-.266,.143],[-.226,.202,OXIDE],[-.198,.209,WORN],
			[-.173,.187,RECESS],[-.083,.285,OXIDE],[-.05,.30,BRONZE],
			[.04,.30,BRONZE],[.069,.274,WORN],[.052,.239,RECESS]])
	# Open shoulder band and bud finial. The intervening spaces vent the crown.
	_cast(tool,[[.683,.258],[.683,.304,RECESS],[.70,.321,WORN],
			[.722,.306,BRONZE],[.722,.258,OXIDE],[.683,.258,RECESS]])
	_cast(tool,[[.802,.002],[.82,.087,RECESS],[.85,.106,BRONZE],
			[.87,.106,WORN],[.895,.049,OXIDE],[.948,.076,BRONZE],
			[1.074,.002,WORN]])

	for i in 8:
		var upright := _radial(i+.5)
		var tangent := upright.cross(Vector3.UP)
		_rib(tool,tangent,[[upright*.16+Vector3.UP*(-.727),.029],
				[upright*.144+Vector3.UP*(-.476),.022,OXIDE],
				[upright*.16+Vector3.UP*(-.232),.03,BRONZE]])
		_rib(tool,tangent,[[upright*.274+Vector3.UP*.021,.035],
				[upright*.285+Vector3.UP*.115,.024,BRONZE],
				[upright*.285+Vector3.UP*.427,.016,OXIDE],
				[upright*.285+Vector3.UP*.472,.028,WORN],
				[upright*.285+Vector3.UP*.704,.018,BRONZE],
				[upright*.238+Vector3.UP*.727,.024,OXIDE],
				[upright*.144+Vector3.UP*.795,.018,BRONZE],
				[upright*.063+Vector3.UP*.839,.022,WORN]])
		# Paired cusps spring from the posts to leave eight open lancets.
		var front := _radial(i)
		var mid := front*(.285*cos(PI/8.))
		for sign_x in [-1.,1.]:
			var along := front.cross(Vector3.UP)*float(sign_x)
			_rib(tool,front,[[mid+along*.109+Vector3.UP*.467,.015],
					[mid+along*.092+Vector3.UP*.552,.012,OXIDE],
					[mid+along*.045+Vector3.UP*.61,.014,BRONZE],
					[mid+Vector3.UP*.694,.014,WORN]])

	var alloy := StandardMaterial3D.new()
	alloy.vertex_color_use_as_albedo = true
	alloy.vertex_color_is_srgb = true
	alloy.metallic = .64
	alloy.metallic_specular = .26
	alloy.roughness = .53
	tool.set_material(alloy)
	tool.index()
	return tool.commit()
