extends Node3D

const IRON := Color("#433e37")
const BRONZE := Color("#95704a")
const TRIM := Color("#c4a06b")
const IVORY := Color("#d6b57d")
const FLAME := preload("res://code/harbor_votives.gdshader")
const NORTH := [
	[-12.6,4], [-9.09,6], [-3.63,7], [-2.83,3], [2.77,5], [3.65,4], [9.,6], [12.4,5]
]
const SOUTH := [[-10.62,5], [-7.93,8], [-7.09,3], [-2.2,4], [4.8,6], [5.51,3], [10.33,6]]
enum Fire { TONGUE, GLOW, CINDER }

static var batches: Array[ArrayMesh] = []
var rng := RandomNumberGenerator.new()
var carving := SurfaceTool.new()
var radiance := SurfaceTool.new()
var lights: Array[OmniLight3D] = []
var energies: Array[float] = []
var clock := 0.

func _ready() -> void:
	var arcade := get_parent().get_node("Joint0/Joint1")
	# Retain the four light sockets and their footings on the original quay.
	arcade.get_node("Joint16").hide()
	arcade.get_node("Joint17").hide()
	var build := batches.is_empty()
	if build:
		rng.seed = 661937
		carving.begin(Mesh.PRIMITIVE_TRIANGLES)
		radiance.begin(Mesh.PRIMITIVE_TRIANGLES)
	for id in range(7,11):
		var lamp := arcade.get_node("Joint%d" % id) as OmniLight3D
		if build:
			brazier(lamp.position)
		register_light(lamp, 3.25, 4.8, Color("#ffb76a"))
	if build:
		for cluster in NORTH:
			votives(cluster[0], north_edge(cluster[0]), cluster[1])
		for cluster in SOUTH:
			votives(cluster[0], 8.38, cluster[1])
		var metal := StandardMaterial3D.new()
		metal.vertex_color_use_as_albedo = true
		metal.cull_mode = BaseMaterial3D.CULL_DISABLED
		metal.metallic = .44
		metal.roughness = .53
		carving.set_material(metal)
		batches.append(carving.commit())
		var fire := ShaderMaterial.new()
		fire.shader = FLAME
		radiance.set_material(fire)
		batches.append(radiance.commit())
	for i in batches.size():
		var prop := MeshInstance3D.new()
		prop.mesh = batches[i]
		if i == 1:
			prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			prop.extra_cull_margin = 2.
		add_child(prop)
	for x in [-9.08, -3.48, 3.08, 9.02]:
		candlelight(Vector3(x,.66,north_edge(x)+.24))
	for x in [-7.82, -2.2, 4.99, 10.3]:
		candlelight(Vector3(x,.6,8.12))

func north_edge(x: float) -> float:
	return -4.719 + absf(x-.336)*.17

func candlelight(p: Vector3) -> void:
	var light := OmniLight3D.new()
	light.position = p
	add_child(light)
	register_light(light, .82, 2.63, Color("#ffbf7b"))

func register_light(light: OmniLight3D, energy: float, reach: float, hue: Color) -> void:
	light.light_color = hue
	light.omni_range = reach
	light.omni_attenuation = 1.37
	light.light_energy = energy
	light.light_size = .21
	light.light_volumetric_fog_energy = .66
	lights.append(light)
	energies.append(energy)

func _process(delta: float) -> void:
	clock += delta
	for i in lights.size():
		var phase := i * 7.25
		var pulse := .043*sin(7.7*clock+phase) + .022*sin(14.1*clock-phase) + .016*sin(23.8*clock+i)
		lights[i].light_energy = energies[i] * (1. + pulse)

func brazier(socket: Vector3) -> void:
	var rim := socket - Vector3.UP*.18
	# Blackened stem, three turned collars, flared bronze bowl and chased rim.
	var foot := Vector3(rim.x,.08,rim.z)
	turn(foot, .0, .1, .274, .244, IRON)
	turn(foot, .1, .135, .245, .234, TRIM)
	turn(foot, .135, .23, .228, .165, BRONZE)
	turn(foot, .23, rim.y-.445, .161, .159, IRON)
	turn(rim, -.37, -.32, .186, .186, BRONZE)
	turn(rim, -.32, -.255, .161, .182, IRON)
	turn(rim, -.255, -.214, .196, .215, TRIM)
	turn(rim, -.214, -.063, .218, .366, BRONZE, 24)
	turn(rim, -.063, -.022, .374, .375, IRON, 24)
	turn(rim, -.022, 0., .376, .375, TRIM, 24)
	turn(rim, .0, -.048, .375, .0, IRON, 24)
	for i in 12:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, i*TAU/12.)
		var point := rim + radial*.343
		turn(point, -.054, .05, .035, .043, BRONZE, 6)
		turn(point, .05, .192 if i%3==0 else .094, .043, .002, TRIM, 6)
		var coal := rim + radial*rng.randf_range(.07,.24)
		turn(coal, -.033, .031, .067, .042, Color("#4c2b21"), 6)
		turn(coal, .031, .039, .042, .0, IRON, 6)
	for i in 8:
		var ember := rim + Vector3.RIGHT.rotated(Vector3.UP, i*TAU/8.)*rng.randf_range(.03,.18)
		var height := rng.randf_range(.26,.64)
		sprite(ember, .24, height, Fire.TONGUE)
		sprite(ember, .027, .048, Fire.CINDER)
	sprite(rim+Vector3.UP*.19, 1.33, 1.29, Fire.GLOW)

func votives(x: float, z: float, count: int) -> void:
	# Candles on the coping have burned at different rates. The taller
	# pillars sit in the back row behind a crescent of short stubs.
	for j in count:
		var dx := (j-(count-1)*.5)*.117 + rng.randf_range(-.012,.012)
		var p := Vector3(x+dx, .104, z + (.077 if j%2 else -.076))
		if z < 0.:
			p.z = north_edge(p.x) + p.z - z
		var h := rng.randf_range(.123,.243) if j%2 else rng.randf_range(.245,.39)
		var r := rng.randf_range(.047,.075)
		var wax := IVORY.lerp(Color("#975827"), rng.randf_range(0.,.39))
		turn(p, -.01,.025,r*1.35,r*1.32,BRONZE,10)
		turn(p, .025,.047,r*1.32,r*.99,TRIM,10)
		turn(p, .047,h,r,r*.94,wax,10)
		turn(p, h,h-.013,r*.94,.0,IVORY,10)
		for k in 2:
			var drop := p + Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(0.,TAU))*r*.945
			turn(drop, h*rng.randf_range(.47,.91), h, .005,.013,IVORY,5)
		turn(p, h-.012,h+.029,.007,.005,IRON,5)
		sprite(p+Vector3.UP*(h+.014),.066,rng.randf_range(.088,.15),Fire.TONGUE)
		sprite(p+Vector3.UP*(h+.05),.29,.29,Fire.GLOW)

# A lathed course. Alternate facets pick up small differences in patina.
func turn(center: Vector3, low: float, high: float, bottom: float, top: float, tint: Color, sides := 16) -> void:
	var previous := Vector3.RIGHT
	for i in sides:
		var next := Vector3.RIGHT.rotated(Vector3.UP, TAU*(i+1)/sides)
		var n := ((previous+next).normalized()*(high-low) + Vector3.UP*(bottom-top)).normalized()
		var a := center + previous*bottom + Vector3.UP*low
		var b := center + previous*top + Vector3.UP*high
		var c := center + next*top + Vector3.UP*high
		var d := center + next*bottom + Vector3.UP*low
		carving.set_color(tint.srgb_to_linear() * rng.randf_range(.8,1.08))
		carving.set_normal(n)
		for point in [a,b,c,a,c,d]:
			carving.add_vertex(point)
		previous = next

func sprite(origin: Vector3, width: float, height: float, kind: Fire) -> void:
	var phase := rng.randf_range(0., TAU)
	for uv in [Vector2(0,0), Vector2(1,0), Vector2(1,1), Vector2(0,0), Vector2(1,1), Vector2(0,1)]:
		radiance.set_uv(uv)
		radiance.set_uv2(Vector2(kind,phase))
		radiance.set_color(Color(width*.5, height*.5, 0.))
		radiance.add_vertex(origin)
