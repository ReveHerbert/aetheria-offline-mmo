extends RefCounted

# Local joints and plate dimensions follow the Ivory Wyrm authored in figures3d.js.
const WINGS := [^"Joint7", ^"Joint14"]
const FORELEGS := [^"Joint5", ^"Joint12"]
const HINDLEGS := [^"Joint3", ^"Joint10"]
const STEEL := Color("#586267")
const TARNISH := Color("#303e43")
const RIDGE := Color("#97a3a4")
const BEAD := Color("#afa17d")
# Longitudinal stations run from the poll to the bridge of the nose.
# Each value gives the forward position, crown height, half-width and side drop.
const STATIONS := [
	Vector4(.86,1.965,.11,.046), Vector4(1.02,2.028,.24,.122),
	Vector4(1.14,2.045,.30,.164), Vector4(1.28,2.013,.27,.125),
	Vector4(1.41,1.936,.222,.103), Vector4(1.54,1.824,.158,.068),
	Vector4(1.67,1.775,.102,.049), Vector4(1.79,1.751,.022,.021)
]
const FLUTES := [-1.,-.86,-.14,-.045,.045,.14,.86,1.]
static var _silverwork: ArrayMesh

static func attach(flight: Dictionary) -> void:
	var body: Node3D = flight.body
	var wings: Array[Node3D] = []
	var forelegs: Array[Node3D] = []
	var hindlegs: Array[Node3D] = []
	for i in 2:
		wings.append(body.get_node(WINGS[i]))
		forelegs.append(body.get_node(FORELEGS[i]))
		hindlegs.append(body.get_node(HINDLEGS[i]))
	flight["wings"] = wings
	flight["forelegs"] = forelegs
	flight["hindlegs"] = hindlegs
	if _silverwork == null: _silverwork = _forge()
	var plate := MeshInstance3D.new()
	plate.name = "HornboundChamfron"
	plate.mesh = _silverwork
	body.add_child(plate)

static func pose(flight: Dictionary) -> void:
	var stroke := sin(float(flight.elapsed)*7.9+.42)
	for i in 2:
		var side := -1. if i==0 else 1.
		var wing: Node3D = flight.wings[i]
		var fore: Node3D = flight.forelegs[i]
		var hind: Node3D = flight.hindlegs[i]
		wing.rotation.z = side*(.12+.39*stroke)
		wing.rotation.y = side*(.12+.13*maxf(stroke,0.))
		fore.rotation = Vector3(.91+.04*stroke,0.,-side*.16)
		hind.rotation = Vector3(1.18+.035*stroke,0.,-side*.22)

static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, tint: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.dot(outward)<0.:
		var swap := b
		b = c
		c = swap
		normal = -normal
	surface.set_color(tint.srgb_to_linear())
	for point in [a,b,c]:
		surface.set_normal(normal)
		surface.add_vertex(point)

static func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, tint: Color) -> void:
	_face(surface,a,b,c,outward,tint)
	_face(surface,a,c,d,outward,tint)

static func _brow(station: Vector4, u: float) -> Vector3:
	var across := absf(u)
	var ridge := .022*(1.-smoothstep(.0,.145,across))
	return Vector3(u*station.z,station.y-station.w*pow(across,1.71)+ridge,station.x)

static func _collar(surface: SurfaceTool, side: float) -> void:
	var temple := Vector3(side*.185,1.868,1.16)
	var bend := Vector3(side*.405,2.079,.75)
	var axis := temple.direction_to(bend)
	var x := Vector3.UP.cross(axis).normalized()
	var y := axis.cross(x)
	var stops := [.04,.10,.155,.20,.63,.70,.74]
	var rise := [.008,.027,.028,.012,.010,.025,.011]
	for band in stops.size()-1:
		var a: float = stops[band]
		var b: float = stops[band+1]
		var ra: float = lerpf(.118,.053,a)+rise[band]
		var rb: float = lerpf(.118,.053,b)+rise[band+1]
		var ca := temple.lerp(bend,a)
		var cb := temple.lerp(bend,b)
		for j in 16:
			var t := TAU*j/16.
			var n := TAU*(j+1)/16.
			var first := x*cos(t)+y*sin(t)
			var next := x*cos(n)+y*sin(n)
			var tint := RIDGE if band in [0,1,4,5] else (TARNISH if band==2 else STEEL)
			_quad(surface,ca+first*ra,ca+next*ra,cb+next*rb,cb+first*rb,first+next,tint)

static func _rivet(surface: SurfaceTool, center: Vector3, outward: Vector3) -> void:
	var tangent := outward.cross(Vector3.FORWARD).normalized()
	var bitangent := outward.cross(tangent)
	for i in 8:
		var angle := TAU*i/8.
		var next := TAU*(i+1)/8.
		var a := center+(tangent*cos(angle)+bitangent*sin(angle))*.021
		var b := center+(tangent*cos(next)+bitangent*sin(next))*.021
		_face(surface,a,b,center+outward*.013,outward,BEAD)

static func _forge() -> ArrayMesh:
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	metal.metallic = .72
	metal.roughness = .43
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(metal)
	for j in STATIONS.size()-1:
		for i in FLUTES.size()-1:
			var u: float = FLUTES[i]
			var v: float = FLUTES[i+1]
			var tint := RIDGE if i in [0,3,6] else (TARNISH if i in [2,4] else STEEL)
			_quad(surface,_brow(STATIONS[j],u),_brow(STATIONS[j],v),
				_brow(STATIONS[j+1],v),_brow(STATIONS[j+1],u),Vector3.UP,tint)
	for side: float in [-1.,1.]:
		_collar(surface,side)
		for idx in [2,4]:
			var normal := Vector3(side*.52,.85,.10).normalized()
			_rivet(surface,_brow(STATIONS[idx],side*.69)+normal*.006,normal)
	return surface.commit()
