extends Node3D

const BAY_CENTER := 2.67
const NORTH_WALL := -6.84
const FLUTES := 15
const SLICES := FLUTES * 6
const RINGS := 17
const HINGE := Vector3(0, .60, -.16)

static var reliquary: ArrayMesh
static var sea_stain: ShaderMaterial

func _ready() -> void:
	name = "OssuaryReliquaries"
	if reliquary == null:
		reliquary = make_cabinet()
		sea_stain = reliquary.surface_get_material(0).duplicate()
		sea_stain.set_shader_parameter("tide", .86)
	for side: float in [-1.,1.]:
		var bay := MeshInstance3D.new()
		bay.name = "WestShell" if side < 0. else "EastShell"
		bay.mesh = reliquary
		bay.position = Vector3(side * BAY_CENTER, 0, NORTH_WALL)
		bay.rotation.y = side * .105
		if side > 0.:
			bay.set_surface_override_material(0,sea_stain)
			bay.scale = Vector3(.956, .94, 1.)
			bay.rotate_y(.08)
		add_child(bay)

static func make_cabinet() -> ArrayMesh:
	var cabinet := ArrayMesh.new()
	var shell := surface(valve_finish())
	valve(shell, false, 0.)
	valve(shell, true, 1.)
	shell.index()
	shell.commit(cabinet)

	var masonry := surface(plinth_finish())
	plinth(masonry)
	masonry.index()
	masonry.commit(cabinet)

	var pewter := surface(material(Color("#596363"), .60, .65))
	var bronze := surface(material(Color("#b09e82"), .51, .58))
	for side in [-1., 1.]:
		# Three-point stays bear on the back of the upright valve. The lip
		# of the lower valve sits between the two shoes above the plinth.
		var foot := Vector3(side * .79, .58, -.35)
		var shoulder := Vector3(side * .86, 1.16, -.56)
		var rim := Vector3(side * .98, 1.28, -.39)
		stay(pewter, foot, shoulder, .08, Color("#475653"))
		stay(pewter, shoulder, rim, .07, Color("#737974"))
		stay(pewter, Vector3(side * .91, .55, .28), Vector3(side * .91, .69, .17), .08, Color("#646e69"))
		stay(bronze, Vector3(side * .91, .57, .34), Vector3(side * .91, .60, .34), .098, Color("#8f8067"))
		stay(bronze, Vector3(side * .41, .61, -.11), Vector3(side * .57, .61, -.11), .084, Color("#80705c"))
		# A narrow retaining strap turns over the cap and bolts into the front face.
		var x: float = side * .87
		stay(bronze, Vector3(x,.548,.31), Vector3(x,.552,.482), .036, Color("#82745b"))
		stay(bronze, Vector3(x,.552,.482), Vector3(x,.387,.428), .036, Color("#50635a"))
		stay(bronze, Vector3(x,.399,.417), Vector3(x,.399,.459), .047, Color("#968367"))
	stay(pewter, Vector3(-.57, .61, -.11), Vector3(.57, .61, -.11), .058, Color("#58605c"))
	for side: float in [-1.,1.]:
		# Split bronze tongues spring from the hinge and follow the flutes.
		for finger in 3:
			var outer := float(finger) / 2.
			var last := Vector3(side * (.08 + .042 * finger), .65, .075)
			for k in range(1, 10):
				var t := k / 10.
				var bend := .19 * sin(PI * t)
				var x := lerpf(.08 + .042 * finger, .16 + .58 * outer, t) + bend * (1. - .48 * outer)
				var next := Vector3(side * x, .65 + (.87 - .19 * outer) * t - outer * .078 * sin(TAU*t),
						.075 - .286*t + .054 * sin(PI*t))
				var tint := Color("#a58856").lerp(Color("#45736e"), .68 * smoothstep(.60,.9,t))
				stay(bronze, last, next, (.041 - .028 * t*t) * (1. - .27 * outer), tint)
				last = next
		# The two projecting lips have worn through the green oxide.
		for y in [.166, .481]:
			var z := .45 if y < .3 else .458
			stay(bronze, Vector3(0,y,z), Vector3(side*1.14,y,z), .017, Color("#86724e"))
		# A diamond-shaped escutcheon covers the front seam.
		var shoulder := Vector3(side*.214,.323,.445)
		stay(bronze, Vector3(0,.468,.444), shoulder, .027, Color("#a28a66"))
		stay(bronze, shoulder, Vector3(0,.188,.444), .027, Color("#7d6a49"))
	pewter.index()
	pewter.commit(cabinet)
	bronze.index()
	bronze.commit(cabinet)

	var offering := surface(material(Color("#798f96"), .19, .40))
	# The pearl is recessed between the tines and separate from the boss target.
	pearl(offering, Vector3(0, .899, .075), Vector3(.157, .182, .152))
	pearl(offering, Vector3(0, .323, .447), Vector3(.091, .078, .049))
	offering.index()
	offering.commit(cabinet)

	return cabinet

static func material(base: Color, metalness: float, surface_roughness: float) -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.albedo_color = base
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	finish.metallic = metalness
	finish.metallic_specular = .20
	finish.roughness = surface_roughness
	return finish

static func surface(finish: Material) -> SurfaceTool:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(finish)
	return batch

# A growth front crosses several ribs before dying away on a flank.
static func growth_line(u: float, r: float, age: float) -> float:
	var line := r + .042 * sin(7.4*u + age*1.6) + .015 * sin(17.*u + 2.9*age)
	var first := (1.-smoothstep(.012,.065,absf(line-.54))) * smoothstep(.10,.43,u)
	var second := (1.-smoothstep(.014,.064,absf(line-.81))) * (1.-smoothstep(.56,.94,u))
	return first + second

static func rib_phase(u: float, r: float, age: float) -> float:
	return TAU * FLUTES * u + .69*sin(7.*u + age*1.8) + .67*r*sin(14.*u + age)

static func valve_point(u: float, r: float, lower: bool, age: float) -> Vector3:
	var angle := (u - .5) * 2.71
	var rib := pow(.5 + .5 * cos(rib_phase(u,r,age)), 1.85)
	var split := (.73 if age < .5 else .32) + (.10 if lower else 0.)
	var chipped := maxf(0.,1. - absf(u-split)*15.) * (.12 if lower else .20)
	chipped += .083 * smoothstep(.50,.83,u) * maxf(0.,cos(15.*u+age))
	var lip := .94 + .041 * rib + .025 * sin(11.*u + 2.6*age) - chipped
	var radius := r * lerpf(1., lip, r*r)
	var height := .77 + .17*sin(16.*u + age) + .13*cos(32.*u + 3.*age)
	var relief := (.075 if lower else .115) * pow(r,.70) * rib * height
	relief += .033*growth_line(u,r,age)
	var cup := sin(PI*r)
	if lower:
		return HINGE + Vector3(1.23*sin(angle)*radius,
				(.12+.19*r)*radius - .105*cup + relief*.60,
				.43*radius + .31*cos(angle)*radius)
	return HINGE + Vector3(1.39*sin(angle)*radius*(1.+.046*cos(5.*u+age)),
			(.43+1.58*cos(angle))*radius,
			-.34*radius - .28*cup*cos(angle) + relief)

static func shell_tint(u: float, r: float, lower: bool, age: float) -> Color:
	var flute := .5 + .5*cos(rib_phase(u,r,age))
	var mineral := .5 + .29*sin(15.*u + 8.5*r + 3.*age) + .21*cos(22.*u - 12.*r + age)
	var ribs := .5 + .5*sin(26.*u + 1.2*age)
	var growth := growth_line(u,r,age)
	# Sediment beds in sheltered valleys and at the hinge; raised crests shed their dark outer layer.
	var bare := smoothstep(.29,.92,flute)*(.37+.57*smoothstep(.12,.79,r)) + .16*mineral
	var sediment := Color("#343c39").lerp(Color("#766b55"), .13+.62*mineral)
	var chalk := Color("#a49d83").lerp(Color("#ddd9bf"), .24+.65*ribs)
	var tint := sediment.lerp(chalk,clampf(bare,0.,1.))
	tint = tint.lerp(Color("#626551"),growth*(.62-.28*flute))
	tint = tint.lerp(Color("#dee0c9"),smoothstep(.81,1.,r)*smoothstep(.65,.97,flute)*.38)
	if lower:
		tint = tint.lerp(Color("#6c6958"),.20+.22*(1.-r))
	return tint

static func valve(batch: SurfaceTool, lower: bool, age: float) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for ring in RINGS + 1:
		var r := lerpf(.045, 1., float(ring) / RINGS)
		for i in SLICES + 1:
			var u := float(i) / SLICES
			var point := valve_point(u, r, lower, age)
			var du := valve_point(u + .0007, r, lower, age) - valve_point(u - .0007, r, lower, age)
			var dr := valve_point(u, r + .001, lower, age) - valve_point(u, r - .001, lower, age)
			var normal := du.cross(dr).normalized()
			if lower: normal = -normal
			var tint := shell_tint(u,r,lower,age)
			points.append(point)
			normals.append(normal)
			colors.append(tint)
	for ring in RINGS:
		for i in SLICES:
			var a := ring * (SLICES + 1) + i
			var b := a + 1
			var c := b + SLICES + 1
			var d := a + SLICES + 1
			var order := [a, b, c, a, c, d] if lower else [a, c, b, a, d, c]
			for j: int in order:
				batch.set_uv(Vector2(float(j % (SLICES + 1)) / SLICES,
						.045 + .955 * floorf(float(j) / (SLICES + 1)) / RINGS))
				batch.set_uv2(Vector2(age, 0.))
				batch.set_color(colors[j])
				batch.set_normal(normals[j])
				batch.add_vertex(points[j])
	# A broken, layered rim gives the thin fossil real depth at grazing angles.
	for i in SLICES:
		var a := RINGS * (SLICES + 1) + i
		var offset := Vector3.DOWN * .038 if lower else Vector3.FORWARD * .048
		var outward := (points[a] - HINGE).normalized()
		batch.set_uv(Vector2((i+.5) / SLICES, 1.))
		batch.set_uv2(Vector2(age, 1.))
		quad(batch, points[a], points[a + 1], points[a + 1] + offset, points[a] + offset,
				outward, colors[a].lerp(Color("#d1c7ac"), .35))

static func plinth(batch: SurfaceTool) -> void:
	# Eight-sided sandstone blocks with projecting caps and a recessed mortar course.
	var courses := [
		Vector3(1.47, -.065, .54), Vector3(1.47, .105, .54), Vector3(1.39, .16, .49),
		Vector3(1.28, .17, .41), Vector3(1.28, .305, .41), Vector3(1.24, .318, .398),
		Vector3(1.28, .335, .41), Vector3(1.28, .46, .41), Vector3(1.41, .49, .49),
		Vector3(1.43, .535, .50), Vector3(1.39, .58, .48)]
	var previous := PackedVector3Array()
	for k in courses.size():
		var p: Vector3 = courses[k]
		var cut := .16
		var row := PackedVector3Array()
		for v in [Vector2(-p.x + cut, -p.z), Vector2(p.x - cut, -p.z), Vector2(p.x, -p.z + cut),
				Vector2(p.x, p.z - cut), Vector2(p.x - cut, p.z), Vector2(-p.x + cut, p.z),
				Vector2(-p.x, p.z - cut), Vector2(-p.x, -p.z + cut)]:
			row.append(Vector3(v.x, p.y, v.y))
		if k > 0:
			for i in row.size():
				var j := (i + 1) % row.size()
				var center := (row[i] + row[j]) * .5
				var outward := Vector3(center.x, .2, center.z)
				var tint := Color("#536166").lightened(.068 * float((i + k) % 3))
				if k == 5: tint = Color("#353e41")
				quad(batch, previous[i], previous[j], row[j], row[i], outward, tint)
		if k == courses.size() - 1:
			for i in row.size():
				face(batch, Vector3(0, p.y, 0), row[i], row[(i + 1) % row.size()], Vector3.UP, Color("#6a7475"))
		previous = row

static func stay(batch: SurfaceTool, from: Vector3, to: Vector3, radius: float, tint: Color) -> void:
	var axis := (to - from).normalized()
	var side := axis.cross(Vector3.UP if absf(axis.y) < .9 else Vector3.RIGHT).normalized()
	var back := axis.cross(side)
	for i in 8:
		var a := TAU * i / 8.
		var b := TAU * (i + 1) / 8.
		var p := (side * cos(a) + back * sin(a)) * radius
		var q := (side * cos(b) + back * sin(b)) * radius
		quad(batch, from + p, from + q, to + q, to + p, p + q, tint)
		face(batch, to, to + p, to + q, axis, tint)

static func quad(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, tint: Color) -> void:
	face(batch, a, b, c, outward, tint)
	face(batch, a, c, d, outward, tint)

static func face(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, tint: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var points := [a, b, c]
	if normal.dot(outward) < 0.:
		normal = -normal
		points = [a, c, b]
	for point in points:
		batch.set_normal(normal)
		batch.set_color(tint)
		batch.add_vertex(point)

# Growth coordinates stay on the curved valve, including the closed lip.
# Dissolve fine bands into the wider layers as the camera recedes.
static func valve_finish() -> ShaderMaterial:
	var program := Shader.new()
	program.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D scale : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tide = .16;
varying vec3 place;
void vertex() { place = VERTEX; }
void fragment() {
	vec2 uv = clamp(UV,vec2(0.),vec2(1.));
	float lower = clamp(UV2.x,0.,1.);
	float rim = clamp(UV2.y,0.,1.);
	vec2 bed = vec2(place.x,place.y+.57*place.z) + vec2(.93,.27)*tide;
	float grain = smoothstep(.115,.36,texture(scale,bed*.94).g);
	float cloud = smoothstep(.21,.76,texture(silt,bed*.49).r);
	float front = uv.y + .037*sin(uv.x*9.+tide*3.) + .020*sin(uv.x*21.+lower*1.8) + .014*cloud;
	float crest = smoothstep(.21,.78,COLOR.r);
	float lamina = front*10.4 + .083*grain;
	float pixel = clamp(fwidth(lamina), .012, .68);
	float resolve = 1.-smoothstep(.19,.62,pixel);
	float channel = (1.-smoothstep(.035,.107+pixel*.6,abs(fract(lamina)-.41)))*resolve;
	float line = (1.-smoothstep(.02,.085+pixel*.5,abs(fract(lamina)-.57)))*resolve;
	float bloom = .5+.5*cos(front*26.+cloud*2.7+.61*grain);
	float outer = smoothstep(.48,.86,front+.10*grain);
	float sediment = 1.-smoothstep(.04,.44,front+.081*cloud);
	float lip = max(rim,smoothstep(.932,.985,uv.y+.024*grain));
	vec3 deep = mix(vec3(.091,.133,.154),vec3(.143,.208,.213),grain);
	vec3 nacre = mix(vec3(.355,.423,.453),vec3(.585,.558,.474),bloom*.42+.52*outer);
	nacre *= mix(vec3(1.),vec3(.73,.96,1.05),tide);
	vec3 shell = mix(deep,nacre,clamp(.17+.62*crest+.15*grain+.09*cloud,0.,1.));
	shell *= 1.-.33*channel-.38*sediment-.17*lower;
	shell += vec3(.065,.067,.059)*line + vec3(.032,.068,.071)*bloom*(1.-outer);
	shell = mix(shell,vec3(.68,.66,.57)*(.58+.42*grain),lip*.83);
	float sheen = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.)*(1.-sediment)*(1.-outer);
	shell += vec3(.043,.089,.111)*sheen;
	// The high lip sits behind the encounter title in the field camera.
	shell *= (.89 - .15*smoothstep(.57,1.,uv.y)) * (OUTPUT_IS_SRGB ? .90 : 1.);
	shell = clamp(shell,vec3(.020),vec3(.65));
	ALBEDO = OUTPUT_IS_SRGB ? shell : pow(shell,vec3(1.88));
	ROUGHNESS = clamp(.43+.15*sediment+.19*outer+.09*channel+.085*grain,.39,.91);
	SPECULAR = .26+.06*crest;
	AO = 1.-.36*sediment-.13*channel;
}
"""
	var finish := ShaderMaterial.new()
	finish.shader = program
	finish.set_shader_parameter("scale", preload("res://art/bell_chitin.png"))
	finish.set_shader_parameter("silt", preload("res://art/slate.webp"))
	return finish

static func plinth_finish() -> ShaderMaterial:
	var program := Shader.new()
	program.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 place;
void vertex() { place=VERTEX; }
void fragment() {
	vec2 p = vec2(place.x+.47*place.z,place.y+.68*place.z);
	float grain = smoothstep(.17,.79,texture(slate,p*1.53).g);
	float salt = smoothstep(.32,.68,texture(slate,p*vec2(.36,.86)).r);
	float tide = smoothstep(.05,.46,place.y+grain*.047);
	float seam = 1.-smoothstep(.003,.019,abs(place.y-.318));
	float edge = smoothstep(.46,.51,place.y)*(1.-smoothstep(.56,.59,place.y));
	float border = abs(place.y-.32) + .006*grain;
	float panel = (1.-smoothstep(.095,.111,border))*step(.39,place.z);
	float scroll = abs(place.y-.319-.058*sin(abs(place.x)*17.));
	float incised = (1.-smoothstep(.008,.015+fwidth(scroll),scroll))*panel;
	vec3 stone = mix(vec3(.084,.128,.16),vec3(.27,.315,.343),grain);
	stone *= (.56+.34*tide)*(1.-.54*seam-.20*panel);
	stone += vec3(.081,.075,.061)*edge*salt;
	stone = mix(stone,vec3(.312,.289,.207),incised*(.33+.54*salt));
	ALBEDO = OUTPUT_IS_SRGB ? stone : pow(stone,vec3(1.81));
	ROUGHNESS = .59+.22*tide;
	SPECULAR = .20;
}
"""
	var finish := ShaderMaterial.new()
	finish.shader = program
	finish.set_shader_parameter("slate", preload("res://art/slate.webp"))
	return finish

static func pearl(batch: SurfaceTool, origin: Vector3, radii: Vector3) -> void:
	for j in 10:
		for i in 16:
			var corners := [Vector2i.ZERO, Vector2i.ONE, Vector2i.RIGHT,
					Vector2i.ZERO, Vector2i.DOWN, Vector2i.ONE]
			if j == 0: corners = corners.slice(3)
			if j == 9: corners = corners.slice(0,3)
			for v: Vector2i in corners:
				var angle := TAU*(i+v.x)/16.
				var arc := PI*(j+v.y)/10.
				var point := Vector3(cos(angle)*sin(arc), cos(arc), sin(angle)*sin(arc))
				var color := Color("#193644").lerp(Color("#8c9fa0"), .45+.39*point.y+.08*point.x)
				batch.set_color(color)
				batch.set_normal((point/radii).normalized())
				batch.add_vertex(origin + point*radii)
