extends RefCounted

# These are individual meshes because the flight rig swings each existing
# shoulder or hip independently. The surface uses the body's skin override.
const LEGS := [^"Joint3/Joint4", ^"Joint5/Joint6", ^"Joint10/Joint11", ^"Joint12/Joint13"]
const HIDE := Color("#51798b")
const RIDGE := Color("#86a4aa")
const CLAW := Color("#dfd5ba")
const GILT := Color("#d3b87c")
const VERDIGRIS := Color("#597972")
enum Finish { SCALE, HORN, BRASS, PEARL }
static var limbs: Array[ArrayMesh] = []
var sculpt := SurfaceTool.new()
var vertices := 0
var side := 1.0

static func fit(body: Node3D) -> void:
	for index in LEGS.size():
		var part := body.get_node(LEGS[index]) as MeshInstance3D
		if index == limbs.size():
			var pivot := part.get_parent() as Node3D
			var carver := new()
			limbs.append(carver.build(signf(pivot.position.x), pivot.position.z > 0.0, part.material_override))
		part.mesh = limbs[index]

func build(flank: float, fore: bool, material: Material) -> ArrayMesh:
	side = flank
	sculpt.begin(Mesh.PRIMITIVE_TRIANGLES)
	sculpt.set_material(material)
	# The forearm folds back at the elbow. The hind leg has a deeper haunch,
	# a forward stifle and a high rear hock. Both plant on the same sole.
	var bend := -1.0 if fore else 1.0
	var breadth := 1.0 if fore else 1.19
	sweep([
		[-.080,.239,-.026,.018,.028],
		[-.029,.208,.000,.112,.156*breadth],
		[.065,.134,.023*bend,.174,.205*breadth],
		[.137,.041,.046*bend,.196,.222*breadth],
		[.198,-.059,.087*bend,.192,.204*breadth],
		[.252,-.145,.147*bend,.158,.172*breadth],
		[.299,-.222,.206*bend,.127,.148],
		[.327,-.276,.231*bend,.128,.139],
		[.350,-.329,.219*bend,.129,.124],
		[.365,-.380,.176*bend,.123,.119],
		[.385,-.438,.104*bend,.103,.105],
		[.397,-.504,.039*bend,.085,.091],
		[.412,-.566,-.010*bend,.077,.075],
		[.427,-.619,-.031*bend,.075,.069],
		[.439,-.680,-.018*bend,.076,.073],
		[.451,-.729,.017,.089,.092],
		[.454,-.766,.054,.084,.085],
		[.454,-.794,.080,.045,.057]
	], HIDE, Finish.SCALE, 22)
	# Overlapping shields follow the rounded deltoid and outside of the joint.
	for i in 4:
		var y := .122 - .097*i
		var x := [.204,.278,.325,.351][i] as float
		for k in [-1,0,1]:
			var z: float = k * .108 * breadth + bend * (.025 + .041*i)
			var root := Vector3(x - .044 * absf(k), y - .021 * absf(k), z)
			scute(root, .080 * breadth, .158 - .008*i, .066, i)
	for i in 3:
		scute(Vector3(.438 + i*.006, -.296 - i*.073, (.22 - i*.071)*bend), .066, .118, .042, i)
	# Backward-facing spur on the outer edge of the elbow or hock.
	var spur := Vector3(.394,-.272,.228*bend)
	sweep([ring(spur, .058), ring(spur + Vector3(.052,.031,-.052), .046),
			ring(spur + Vector3(.080,.077,-.121), .027),
			ring(spur + Vector3(.089,.122,-.203), .002)], RIDGE, Finish.HORN)
	cuff(bend)
	foot()
	return sculpt.commit()

func ring(p: Vector3, radius: float) -> Array:
	return [p.x, p.y, p.z, radius, radius]

func scute(root: Vector3, width: float, length: float, lift: float, row: int) -> void:
	var color := HIDE.lerp(RIDGE, .66 - row * .12)
	sweep([
		[root.x-.024, root.y+.031, root.z, .009, width*.54],
		[root.x+.009, root.y, root.z, lift*.59, width],
		[root.x+lift*.62, root.y-length*.34, root.z-.012, lift*.51, width*.88],
		[root.x+lift, root.y-length*.73, root.z-.034, lift*.27, width*.46],
		[root.x+lift*1.08, root.y-length, root.z-.058, .002, .003]
	], color, Finish.SCALE, 10)

func cuff(bend: float) -> void:
	# Raised gilt lips guard the oxidized band and its small nacre cabochon.
	var center := Vector3(.425,-.618,-.028*bend)
	var axis := Vector3(.225,-1.,-.06*bend).normalized()
	sweep([ring(center-axis*.061,.079),ring(center-axis*.055,.099),
			ring(center-axis*.039,.098),ring(center-axis*.031,.088),
			ring(center+axis*.031,.088),ring(center+axis*.039,.098),
			ring(center+axis*.055,.099),ring(center+axis*.061,.079)], GILT, Finish.BRASS, 24)
	sweep([ring(center-axis*.030,.090),ring(center+axis*.030,.090)], VERDIGRIS, Finish.BRASS, 24)
	var socket := center + Vector3(.084,.018,0.)
	sweep([ring(socket+Vector3.UP*.052,.003),ring(socket,.047),
			ring(socket-Vector3.UP*.052,.003)], GILT, Finish.BRASS, 8)
	socket.x += .032
	sweep([ring(socket+Vector3.UP*.027,.003),ring(socket,.021),
			ring(socket-Vector3.UP*.027,.003)], Color("#b0dbce"), Finish.PEARL, 10)

func foot() -> void:
	sweep([[.449,-.739,-.059,.019,.012],[.451,-.783,-.019,.087,.071],
			[.457,-.801,.049,.112,.086],[.463,-.808,.118,.145,.081],
			[.466,-.815,.171,.143,.067],[.470,-.825,.213,.096,.041],
			[.473,-.829,.236,.048,.019]], HIDE, Finish.SCALE, 18)
	for finger: float in [-1.,0.,1.]:
		var reach := .330 - .048*absf(finger)
		var toe := .479 + finger*.151
		sweep([[.459+finger*.078,-.803,.101,.049,.035],
				[.460+finger*.099,-.793,.168,.061,.059],
				[.467+finger*.118,-.817,reach-.082,.057,.063],
				[toe,-.831,reach-.029,.054,.056],
				[toe,-.838,reach,.039,.037]], HIDE.lerp(RIDGE,.28), Finish.SCALE, 12)
		# Each hooked ivory tip turns down to the original ankle's floor datum.
		sweep([[toe,-.822,reach-.036,.038,.033],
				[toe+finger*.008,-.817,reach+.012,.039,.036],
				[toe+finger*.021,-.825,reach+.055,.028,.026],
				[toe+finger*.026,-.854,reach+.083,.016,.018],
				[toe+finger*.025,-.897,reach+.093,.001,.001]], CLAW, Finish.HORN, 12)
	sweep([[.491,-.732,.017,.042,.049],[.541,-.748,-.062,.037,.039],
			[.562,-.788,-.108,.019,.023],[.549,-.827,-.112,.002,.002]], CLAW, Finish.HORN)

# Each row stores a center and the two radii of its elliptical section. Carry
# the frame down the curve and tilt the normal with the taper of the tissue.
func sweep(rows: Array, tint: Color, finish: int, sides := 10) -> void:
	var path := PackedVector3Array()
	var radii := PackedVector2Array()
	for row in rows:
		path.append(Vector3(row[0]*side, row[1], row[2]))
		radii.append(Vector2(row[3], row[4]))
	var wide := Vector3.RIGHT
	var distance := 0.
	for i in path.size():
		var a := maxi(i-1,0)
		var b := mini(i+1,path.size()-1)
		var tangent := path[a].direction_to(path[b])
		var taper := (radii[b] - radii[a]) / path[a].distance_to(path[b])
		wide = wide.slide(tangent).normalized()
		var deep := wide.cross(tangent)
		distance += path[a].distance_to(path[i])
		for j in sides+1:
			var u := float(j)/sides
			var unit := Vector2(cos(u*TAU), sin(u*TAU))
			var offset := radii[i] * unit
			var slope := unit / radii[i]
			var normal := wide * slope.x + deep * slope.y - tangent * slope.dot(taper * unit)
			sculpt.set_normal(normal.normalized())
			sculpt.set_color(tint)
			sculpt.set_uv(Vector2(u, distance * 1.72))
			sculpt.set_uv2(Vector2(finish, 0.))
			sculpt.add_vertex(path[i] + wide * offset.x + deep * offset.y)
			if i and j:
				var start := vertices - sides - 2
				for index in [start,start+1,vertices,start,vertices,vertices-1]:
					sculpt.add_index(index)
			vertices += 1
