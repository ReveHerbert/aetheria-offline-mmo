extends Node3D

# The crossing is built directly in Lysmer coordinates. A single opaque
# surface carries all the stone, the shell ribs and the light in the glass.
const START := 13.7
const END := 30.0
const SPAN := END - START
const SLATE := preload("res://art/slate.webp")
const INK := Color("#172841")
const MANTLE := Color("#304766")
const COOL := Color("#7994a5")
const SILVER := Color("#a6babb")
const TIDE := Color("#5cb6a9")
const MILK := Color("#c2ebe0")
enum Finish { PAVING, HULL, SHELL, THREAD, PEARL, GROUT }

static var cached: ArrayMesh
var tool: SurfaceTool
var count := 0

static func center(x: float) -> float:
	return 3.0 + 1.22 * sin(PI * clampf((x - 14.4) / 15., 0., 1.))

func _ready() -> void:
	if cached == null:
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_paving()
		_hull()
		_fins()
		_lantern()
		_kerb_pearls()
		tool.set_material(weathered_stone(true))
		cached = tool.commit()
		tool = null
	var crossing := MeshInstance3D.new()
	crossing.name = "ShellCauseway"
	crossing.mesh = cached
	add_child(crossing)

# The quay reaches x=15.623 and the court's outer ring begins at 28.1.
# Hold the full rise over both overlaps, easing down over open water.
static func _bank(x: float) -> float:
	return 1. - smoothstep(15.65, 16.76, x) + smoothstep(26.89, 28., x)

static func _at(x: float, y: float, across: float) -> Vector3:
	return Vector3(x, y + .03 * _bank(x), center(x) + across)

static func _grout(x: float) -> float:
	# Keep the stone between the slabs above the court's 9 mm inlay.
	return lerpf(-.054, -.015, _bank(x))

func _vertex(pos: Vector3, normal: Vector3, pigment: Color, finish: int, v := 0.) -> void:
	tool.set_normal(normal)
	tool.set_color(pigment)
	tool.set_uv(Vector2(finish, v))
	tool.add_vertex(pos)
	count += 1

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outwards: Vector3,
		tint: Color, finish: int) -> void:
	# A repeated final point closes a triangle at the centre of a slab.
	var tri := c == d
	var normal := (c - a).cross(b - a).normalized()
	var flip := normal.dot(outwards) < 0.
	if flip:
		normal = -normal
	var first := count
	var pigment := tint.srgb_to_linear()
	_vertex(a, normal, pigment, finish)
	_vertex(b, normal, pigment, finish)
	_vertex(c, normal, pigment, finish)
	tool.add_index(first)
	tool.add_index(first + (2 if flip else 1))
	tool.add_index(first + (1 if flip else 2))
	if not tri:
		_vertex(d, normal, pigment, finish)
		tool.add_index(first)
		tool.add_index(first + (3 if flip else 2))
		tool.add_index(first + (2 if flip else 3))

# Three irregular courses follow the growth of a shell. The same warp at
# every joint lets the arc of one stone continue into the adjacent course.
static func _bed(u: float, v: float, y: float) -> Vector3:
	var t := (u - START) / SPAN
	var bow := sin(PI * t) * (1. - v * v)
	var x := u + bow * (.47 + .083 * sin(1.71 * u + 2.3 * v))
	var across := 2.565 * v + bow * (.141 * sin(.86 * u + 2.9 * v) + .043 * sin(2.1 * u))
	return _at(x, y, across)

func _paving() -> void:
	const LANES := [-1., -.355, .355, 1.]
	const COURSES := [13, 10, 14]
	for lane in 3:
		var n: int = COURSES[lane]
		var left := START
		for i in n:
			var right := START + SPAN * (i + 1.) / n
			if i + 1 < n:
				right += .17 * sin(2.38 * i + 1.4 * lane)
			var seed := 4.39 * i - .83 * lane
			var tint := Color("#33404b").lerp(Color("#697476"), .46 + .31 * sin(seed))
			_slab(left, right, LANES[lane], LANES[lane + 1], seed, tint)
			left = right

func _slab(x0: float, x1: float, v0: float, v1: float, seed: float, tint: Color) -> void:
	var mid := _bed((x0 + x1) * .5, (v0 + v1) * .5, 0.)
	var rim := PackedVector3Array()
	var lip := PackedVector3Array()
	# Clip the four corners, leaving small dark pockets between worn stones.
	for uv: Vector2 in [Vector2(.065,0.), Vector2(.35,0.), Vector2(.68,0.), Vector2(.934,0.),
			Vector2(1.,.048), Vector2(1.,.32), Vector2(1.,.65), Vector2(1.,.96),
			Vector2(.951,1.), Vector2(.68,1.), Vector2(.35,1.), Vector2(.054,1.),
			Vector2(0.,.952), Vector2(0.,.65), Vector2(0.,.32), Vector2(0.,.04)]:
		var x := lerpf(x0 + .013, x1 - .013, uv.x)
		var v := lerpf(v0 + .006, v1 - .006, uv.y)
		var border := _bed(x, v, 0.)
		var wear := .036 + .012 * sin(seed + 3.9 * rim.size())
		rim.append(border.lerp(mid, wear))
		lip.append(border + Vector3.DOWN * lerpf(.028, .009, _bank(border.x)))
	for i in rim.size():
		var j := (i + 1) % rim.size()
		_quad(mid, rim[i], rim[j], rim[j], Vector3.UP, tint, Finish.PAVING)
		_quad(rim[i], rim[j], lip[j], lip[i], Vector3.UP, tint.lerp(COOL,.51), Finish.SHELL)
		_quad(lip[i], lip[j], lip[j] + Vector3.DOWN * .06, lip[i] + Vector3.DOWN * .06,
				lip[i] - mid, MANTLE, Finish.GROUT)

# A rolled lip, two luminous seams and a deep indigo keel. The inner
# kerb starts beyond 2.45 m. The outer wall flares towards both landings.
static func _section(x: float, side: float) -> PackedVector3Array:
	var t := (x - START) / SPAN
	var flare := .17 * pow(absf(t * 2. - 1.), 3.)
	var fold := .026 * sin(1.37 * x + side) + .014 * sin(4.17 * x)
	var outer := 2.78 + flare + fold
	var hull := .63 + 1.02 * pow(absf(2. * t - 1.), 2.35)
	var ring := PackedVector3Array()
	for pt: Vector2 in [Vector2(2.505,_grout(x)), Vector2(2.532,.052), Vector2(2.598,.096),
			Vector2(2.646,.102), Vector2(2.695,.096), Vector2(outer,.008),
			Vector2(outer + .015,-.088), Vector2(outer + .008,-.118),
			Vector2(outer - .05,-.184), Vector2(outer - .13,-.212),
			Vector2(outer - .24,-.30 * hull - .1), Vector2(outer - .54,-.74 * hull),
			Vector2(1.55,-.92 * hull), Vector2(0.,-hull)]:
		ring.append(_at(x, pt.y, side * pt.x))
	return ring

func _hull() -> void:
	const CUTS := 76
	const SHADES := [MANTLE, COOL, SILVER, TIDE, COOL, MANTLE, TIDE,
			INK, COOL, MANTLE, INK, MANTLE, INK]
	for side: float in [-1., 1.]:
		var last := _section(START, side)
		_end_face(last, Vector3.LEFT)
		for i in range(1, CUTS + 1):
			var x := START + SPAN * i / CUTS
			var row := _section(x, side)
			for j in row.size() - 1:
				var finish := Finish.HULL
				if j in [1,2,4,8]:
					finish = Finish.SHELL
				elif j in [3,6]:
					finish = Finish.THREAD
				var slope := row[j + 1] - row[j]
				var outward := Vector3(0., side * slope.z, -side * slope.y)
				_quad(last[j], row[j], row[j + 1], last[j + 1], outward, SHADES[j], finish)
			if side > 0.:
				var prev_x := last[0].x
				_quad(_at(prev_x,_grout(prev_x),-2.505), _at(x,_grout(x),-2.505),
						_at(x,_grout(x),2.505), _at(prev_x,_grout(prev_x),2.505),
						Vector3.UP, INK, Finish.GROUT)
			last = row
		_end_face(last, Vector3.RIGHT)

func _end_face(row: PackedVector3Array, outward: Vector3) -> void:
	var cap := _at(row[0].x, _grout(row[0].x), 0.)
	for j in row.size() - 1:
		_quad(cap, row[j], row[j + 1], row[j + 1], outward, MANTLE, Finish.HULL)

# Sweep an elliptical section along a curved spine. Each ring is shared
# by its two neighbours, with a normal that follows the taper at the tip.
func _sweep(path: PackedVector3Array, radii: PackedFloat32Array, thin: float,
		root: Color, tip: Color, finish: int, sides := 10) -> void:
	var start := count
	for i in path.size():
		var lo := maxi(0, i - 1)
		var hi := mini(i + 1, path.size() - 1)
		var tangent := path[lo].direction_to(path[hi])
		var wide := Vector3.BACK.cross(tangent).normalized()
		var deep := tangent.cross(wide)
		var taper := (radii[hi] - radii[lo]) / maxf(.0001, path[lo].distance_to(path[hi]))
		var t := float(i) / (path.size() - 1)
		var pigment := root.lerp(tip, smoothstep(.08,.86,t)).srgb_to_linear()
		for j in sides:
			var angle := TAU * j / sides
			var offset := wide * cos(angle) + deep * sin(angle) * thin
			var normal := (wide * cos(angle) * thin + deep * sin(angle) - tangent * taper * thin).normalized()
			_vertex(path[i] + offset * radii[i], normal, pigment, finish, t)
			if i > 0:
				var a := start + (i - 1) * sides + j
				var b := start + (i - 1) * sides + (j + 1) % sides
				tool.add_index(a)
				tool.add_index(a + sides)
				tool.add_index(b)
				tool.add_index(b)
				tool.add_index(a + sides)
				tool.add_index(b + sides)

func _fins() -> void:
	# Leave negative space between successive pairs of shell blades.
	for side: float in [-1.,1.]:
		for i in 4:
			var x0 := 14.14 + 3.64 * i + (.43 if side > 0. else 0.)
			var span := 3.22 + .39 * sin(2.4 * i + side)
			var lift := (.34 if side > 0. else .62) + .09 * cos(2.6 * i)
			for k in 2:
				var spine := PackedVector3Array()
				var widths := PackedFloat32Array()
				for j in 23:
					var t := j / 22.
					var arch := sin(PI * t)
					var x := x0 + span * t * (1. - .21 * k)
					var y := -.52 * (1. - t) + lift * t * t * t + (.13 + .15 * k) * arch
					var z := 2.37 + .56 * t + (.54 - .11 * k) * arch
					spine.append(_at(x, y, side * z))
					widths.append(.004 + (.169 - .097 * k) * pow(1. - t, .74) * (1. + .17 * arch))
				_sweep(spine, widths, .46, MANTLE, SILVER if k == 0 else COOL, Finish.SHELL)

func _lantern() -> void:
	# A stone tongue forks above the water, cradling one suspended drop.
	# Its two free ends lean towards the college on the far side of the path.
	for k in 3:
		var tine := PackedVector3Array()
		var width := PackedFloat32Array()
		for i in 31:
			var t := i / 30.
			var x := 14.86 + .94 * t + .63 * t * t
			var y := -.29 + .94 * sin(1.68 * t) - .17 * sin(PI * t)
			var z := -2.63 - .33 * sin(PI * t)
			if k > 0:
				x -= .43 * t
				y += (.47 if k == 1 else .27) * t * t
				z += (.18 if k == 1 else -.18) * sin(PI * t)
			tine.append(_at(x, y, z))
			width.append(.005 + (.25 if k == 0 else .123) * pow(1. - t, .93))
		_sweep(tine, width, .59, INK, SILVER, Finish.SHELL, 14)
	var pearl := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 25:
		var t := i / 24.
		pearl.append(_at(16.34 + .114 * t * t, .755 + .46 * t, -2.747 + .026 * t))
		radii.append(.001 + .149 * pow(maxf(0., sin(PI * t)), .72) * (1.29 - .98 * t))
	_sweep(pearl, radii, 1., TIDE, MILK, Finish.PEARL, 24)

func _kerb_pearls() -> void:
	# A low split shell cups each point of light outside the walking lane.
	for side: float in [-1.,1.]:
		for x: float in [17.96, 21.06, 24.16, 27.26]:
			for hand: float in [-1.,1.]:
				var lip := PackedVector3Array()
				var widths := PackedFloat32Array()
				for i in 12:
					var t := i / 11.
					var reach := .095 + .32 * (1. - t) - .051 * sin(PI * t)
					lip.append(_at(x + hand * reach, .078 + .269 * t * t, side * 2.658))
					widths.append(.009 + .068 * sin(PI * t))
				_sweep(lip, widths, .92, INK, COOL, Finish.HULL, 8)
			var drop := PackedVector3Array()
			var radii := PackedFloat32Array()
			for i in 13:
				var t := i / 12.
				drop.append(_at(x + .047 * t * t, .135 + .258 * t, side * 2.658))
				radii.append(.001 + .095 * sin(PI * pow(t,.75)))
			_sweep(drop, radii, 1., MANTLE, TIDE, Finish.PEARL, 12)

# The crossing and courtyard share one stone quarry. Local coordinates
# determine which edge of the carved strip meets the stonework.
static func weathered_stone(crossing: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://code/stillwater_stone.gdshader")
	mat.set_shader_parameter("crossing",crossing)
	mat.set_shader_parameter("slate",SLATE)
	mat.set_shader_parameter("marl",preload("res://art/paving.webp"))
	mat.set_shader_parameter("relief",preload("res://art/paving_normal.png"))
	mat.set_shader_parameter("fossil",preload("res://art/ossuary_limestone.webp"))
	mat.set_shader_parameter("frieze",preload("res://art/tidal_frieze.webp"))
	mat.set_shader_parameter("carving",preload("res://art/tidal_frieze_normal.png"))
	return mat
