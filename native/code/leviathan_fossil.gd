extends MeshInstance3D

var chamber_index := 0
static var specimens: Dictionary = {}
signal footfall(surface: StringName, position: Vector3)
const STRIDE := 1.20
const PITCH := [.985, 1.024, .970, 1.012, 1.033, .979, 1.01, .995]
const BOOT := preload("res://art/ossuary_boot.wav")
const BONE := preload("res://art/ossuary_bone.wav")
var step_count := 0
var last_surface: StringName = &""
var last_foot_world := Vector3.ZERO
var traveled := 0.
var last_walk_end := Vector3.INF
var sole: AudioStreamPlayer
var fossil_triangles: TriangleMesh

func _ready() -> void:
	name = "LeviathanFossil"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var index := clampi(chamber_index, 0, 2)
	if not specimens.has(index):
		specimens[index] = prepare(index)
	mesh = specimens[index]
	position = [Vector3(-.25, 0, -.10), Vector3(1.05, 0, -1.32), Vector3(-1.3, 0, .30)][index]
	rotation.y = [.07, -.46, .32][index]

func _exit_tree() -> void:
	if is_instance_valid(sole):
		sole.stop()
		sole.stream = null

func walk_contact(from_world: Vector3, to_world: Vector3) -> void:
	var delta := to_world - from_world
	delta.y = 0.
	var distance := delta.length()
	# A dash or teleport cannot furnish part of the next walking stride.
	if not last_walk_end.is_finite() or from_world.distance_squared_to(last_walk_end) > .10:
		traveled = 0.
	last_walk_end = to_world
	if distance > 1.65:
		traveled = 0.
		return
	if distance < .00001: return
	var direction := delta/distance
	var lateral := Vector3(-direction.z,0.,direction.x)
	var next_contact := STRIDE-traveled
	while next_contact <= distance + .000001:
		var foot := from_world + direction*next_contact + lateral*(.065 if step_count%2==0 else -.065)
		play_contact(foot)
		next_contact += STRIDE
	traveled = clampf(distance - (next_contact-STRIDE), 0., STRIDE)

func play_contact(foot: Vector3) -> void:
	if fossil_triangles == null:
		fossil_triangles = mesh.generate_triangle_mesh()
	var start := to_local(foot + Vector3.UP*.22)
	var down := (global_transform.basis.inverse()*Vector3.DOWN).normalized()
	var hit := fossil_triangles.intersect_ray(start, down)
	last_surface = &"stone" if hit.is_empty() else &"bone"
	last_foot_world = foot
	if sole == null:
		sole = AudioStreamPlayer.new()
		sole.bus = preload("res://code/soundings.gd").CUES
		sole.name = "Bootstep"
		add_child(sole)
	sole.stream = BOOT if hit.is_empty() else BONE
	sole.volume_db = -10.0 if hit.is_empty() else -11.0
	sole.pitch_scale = PITCH[posmod(step_count+chamber_index, PITCH.size())]
	sole.play()
	step_count += 1
	footfall.emit(last_surface, foot)

static func prepare(index: int) -> ArrayMesh:
	var bone := SurfaceTool.new()
	var enamel := SurfaceTool.new()
	bone.begin(Mesh.PRIMITIVE_TRIANGLES)
	enamel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := Shader.new()
	stone.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D pores : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float pearl = 0.0;
varying vec2 bed;
void vertex() { bed = VERTEX.xz; }
void fragment() {
	float grain = texture(pores, bed * 2.26 + vec2(.34,.18)).g;
	float cleavage = texture(slate, vec2(bed.x*.42+bed.y*.26, bed.y*.93)).r;
	float chalk = smoothstep(.12, .37, grain*.69 + cleavage*.17);
	float silt = smoothstep(.30,.84,COLOR.g + (cleavage-.56)*.9 + (grain-.21)*.40);
	float crest = smoothstep(.50,.96,COLOR.b);
	vec3 cortex = mix(vec3(.156,.150,.126), vec3(.336,.317,.259), COLOR.r*(.64+.36*chalk));
	cortex *= .73 + .27*crest;
	cortex = mix(cortex, vec3(.363,.351,.298), pearl*.58*crest);
	vec3 matrix = mix(vec3(.090,.112,.127), vec3(.132,.156,.168), cleavage);
	vec3 mineral = mix(cortex, matrix, silt);
	ALBEDO = OUTPUT_IS_SRGB ? mineral : pow(mineral,vec3(1.62));
	ROUGHNESS = mix(.75-.15*pearl, .94, silt) + .04*(1.-chalk);
	SPECULAR = mix(.20+.09*pearl, .13, silt);
}
"""
	for pass_id in 2:
		var surface := ShaderMaterial.new()
		surface.shader = stone
		surface.set_shader_parameter("pores", preload("res://art/bell_chitin.png"))
		surface.set_shader_parameter("slate", preload("res://art/slate.webp"))
		surface.set_shader_parameter("pearl", float(pass_id))
		(bone if pass_id == 0 else enamel).set_material(surface)

	skull(bone, enamel, index)
	vertebral_column(bone, enamel, index)
	ribs(bone, enamel, index)
	paddle(bone, index)
	var model := ArrayMesh.new()
	bone.index()
	bone.commit(model)
	enamel.index()
	enamel.commit(model)
	return model

# Ribs and jaw emerge from oblique lenses of compacted silt. Burial is
# continuous across neighboring bones, including the small detached fragments.
static func sediment(at: Vector2) -> float:
	var rib_bed := ((at - Vector2(-1.28, .81)) * Vector2(1.08, 1.65)).length_squared()
	var neck_bed := ((at - Vector2(-2.39, -.75)) * Vector2(1.7, 2.2)).length_squared()
	var ripple := .5 + .5*sin(at.x*2.88 + at.y*3.14 + .9*sin(at.y*1.35-at.x*.57))
	return clampf(.42*exp(-rib_bed*2.) + .42*exp(-neck_bed*2.) + .53*ripple, 0., 1.)

static func strand(surface: SurfaceTool, path: PackedVector2Array, widths: PackedFloat32Array,
		density: float, lift := 0.) -> void:
	const CROSS := [-1., -.86, -.54, -.17, .17, .53, .86, 1.]
	var last: Array[Vector3] = []
	var last_pigment: Array[Color] = []
	for i in path.size():
		var tangent := (path[mini(i+1, path.size()-1)] - path[maxi(0,i-1)]).normalized()
		var side := Vector2(-tangent.y, tangent.x)
		var row: Array[Vector3] = []
		var pigment: Array[Color] = []
		var deposit := sediment(path[i])
		var twist := sin(path[i].x*4.83 - path[i].y*3.32)
		for across: float in CROSS:
			var erosion := sin(path[i].x*31.7+path[i].y*20.8+across*2.7)
			var width := widths[i] * (1. + .069*erosion + .085*twist*across)
			var at := path[i] + side * across * width
			var dome := sqrt(maxf(0., 1.-across*across))
			var crown := lerpf(.024,.068,smoothstep(.04,.17,width)) * (1. + .09*twist*across)
			var y := -.018 + crown*dome + lift - .025*smoothstep(.35,.91,deposit) + .0018*erosion*dome
			y = minf(y,.054)
			row.append(Vector3(at.x, y, at.y))
			pigment.append(Color(clampf(density*(.55+.45*dome)+.07*erosion,0.,1.),
					clampf(deposit+.28*(1.-dome)+.04*erosion,0.,1.), dome))
		if i > 0:
			for j in CROSS.size()-1:
				face(surface,last[j],last[j+1],row[j+1],last_pigment[j],last_pigment[j+1],pigment[j+1])
				face(surface,last[j],row[j+1],row[j],last_pigment[j],pigment[j+1],pigment[j])
		last=row
		last_pigment=pigment

static func face(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,ca: Color,cb: Color,cc: Color) -> void:
	var normal := (c-a).cross(b-a)
	if normal.length_squared()<.00000000001: return
	normal = normal.normalized()
	if normal.y < 0.:
		var point := b
		b = c
		c = point
		var tint := cb
		cb = cc
		cc = tint
		normal = -normal
	for p in [[a,ca],[b,cb],[c,cc]]:
		surface.set_color(p[1])
		surface.set_normal(normal)
		surface.add_vertex(p[0])

static func axis(t: float, index: int) -> Vector2:
	var bend := [.71,1.08,-.83][index] as float
	return Vector2(-2.70+7.58*t,-.55+bend*sin(t*PI*1.72-.16)+.50*t*t)

static func vertebral_column(bone: SurfaceTool, enamel: SurfaceTool, index: int) -> void:
	for i in 30:
		if (index == 1 and i in [3,20,21,24]) or (index == 2 and i in [10,23,24]): continue
		var t := float(i)/30.
		var p := axis(t,index)
		var tangent := (axis(t+.012,index)-p).normalized()
		var normal := Vector2(-tangent.y,tangent.x)
		var roll := sin(i*1.72 + index*.69)
		var half_width := (.055+.11*pow(1.-t,.70))*(1.+.14*sin(PI*t)+.12*roll)
		var scale_x := (1.-.30*t)*(1.+.11*sin(i*1.37+.7))
		var drift := .021*sin(i*2.8)
		p += normal*.018*roll
		if index == 1 and i > 21: p += Vector2(.04,-.24-.15*(t-.7))
		var back := p + tangent*.110*scale_x
		strand(bone,[p-tangent*.111*scale_x,p-tangent*.074*scale_x,p+normal*drift,p+tangent*.063*scale_x,back],
				[half_width*.79,half_width,half_width*(.66+.10*roll),half_width*.99,half_width*.83],.73+.09*roll)
		if t < .76:
			strand(bone,[p+normal*half_width*.25,p+tangent*.056+normal*half_width*.68,
					p+tangent*.119+normal*half_width*(1.41+.22*roll)],[.039,.044,.010],.63,.002)
		if i < 10:
			# The broad anterior vertebrae retain an offset articular facet.
			var facet := p - normal*half_width*.68
			strand(bone, [facet-tangent*.08, facet, facet+tangent*.076-normal*.04,
					facet+tangent*.093-normal*(.09+.025*roll)], [.036,.070,.056,.019], .73,.003)
		if i%4 == 1 and t < .72:
			strand(enamel,[p-tangent*.067-normal*half_width*.83,p-tangent*.083+normal*.01,
					p-tangent*.056+normal*half_width*.90],[.009,.020,.008],.72,.003)

static func ribs(bone: SurfaceTool, enamel: SurfaceTool, index: int) -> void:
	for j in 12:
		var t := (.12+j*.0265)
		var p := axis(t,index)
		var reach := .50+sin((float(j)+1.)*PI/14.)*.94
		for flank: float in [-1.,1.]:
			if (flank<0 and j==2+index) or (index==2 and flank>0 and j in [3,8]):continue
			var cut: bool = (flank<0. and j in [5,9]) or (flank>0. and j==7+index)
			var end := .61 if cut else .91+.080*sin(j*2.46+flank*1.4)
			var compression := 1. + .085*sin(j*2.05+flank*1.84)
			var row := PackedVector2Array()
			var widths := PackedFloat32Array()
			for k in 10:
				var u := float(k)/9.*end
				var out := reach*sin(u*1.54)*compression
				var sweep := (.30+.22*float(j)/11.)*sin(u*2.78)-.40*u*u+.058*sin(u*PI)*sin(j*2.3+flank)
				row.append(p+Vector2(sweep + .10*u*flank,flank*(.07+out)) )
				widths.append(lerpf(.089,.022,u)*(.73+.24*sin(u*PI))*compression + .014*exp(-20.*u))
			strand(bone,row,widths,.64+.10*sin(j*2.31+flank))
			if cut and j%2==1:
				var tip := row[-1]
				var away := (tip-row[-2]).normalized()
				strand(enamel,[tip+away*.058,tip+away*.13+Vector2(.035,.013),
						tip+away*.22+Vector2(.044,.014)],[.017,.026,.008],.62)

static func skull(bone: SurfaceTool, enamel: SurfaceTool, index: int) -> void:
	# Premaxilla, orbit, jugal and postorbital bar enclose two real apertures.
	# One ramus separated from the skull as the head settled into the seabed.
	var offset := Vector2(0., axis(0.,index).y+.55)
	var outline := PackedVector2Array([Vector2(-4.78,-.46),Vector2(-4.56,-.56),Vector2(-4.22,-.62),
		Vector2(-3.92,-.80),Vector2(-3.65,-.96),Vector2(-3.40,-1.03),Vector2(-3.10,-1.06),
		Vector2(-2.92,-.95),Vector2(-2.71,-.72),Vector2(-2.64,-.59)])
	shift(outline,offset)
	strand(bone,outline,[.020,.051,.080,.072,.126,.184,.146,.094,.122,.067],.83)
	var mid := PackedVector2Array([Vector2(-4.76,-.44),Vector2(-4.44,-.45),Vector2(-4.11,-.48),
		Vector2(-3.87,-.48),Vector2(-3.59,-.36),Vector2(-3.36,-.30),Vector2(-3.11,-.32),
		Vector2(-2.89,-.43),Vector2(-2.68,-.58)])
	shift(mid,offset)
	strand(bone,mid,[.016,.050,.073,.049,.081,.114,.088,.100,.042],.66)
	strand(bone,[Vector2(-3.94,-.77)+offset,Vector2(-3.85,-.68)+offset,Vector2(-3.78,-.49)+offset],
			[.064,.053,.041],.66)
	strand(bone,[Vector2(-3.29,-1.01)+offset,Vector2(-3.24,-.80)+offset,Vector2(-3.16,-.59)+offset,
			Vector2(-3.14,-.33)+offset],[.109,.079,.052,.095],.77)
	# The rear of the skull carries paired condyles and a cleft in the battered
	# cheek plate. Keep the orbit open against the darker stone inside it.
	strand(bone,[Vector2(-3.07,-.99)+offset,Vector2(-3.02,-.88)+offset,
			Vector2(-2.87,-.75)+offset,Vector2(-2.74,-.70)+offset],[.045,.142,.118,.043],.73,.004)
	strand(bone,[Vector2(-2.98,-.53)+offset,Vector2(-2.82,-.51)+offset,
			Vector2(-2.70,-.54)+offset,Vector2(-2.63,-.58)+offset],[.036,.092,.077,.022],.78)
	strand(enamel,[Vector2(-3.10,-1.03)+offset,Vector2(-3.03,-.96)+offset,
			Vector2(-2.99,-.89)+offset],[.013,.024,.009],.69,.019)
	strand(enamel,[Vector2(-3.62,-.965)+offset,Vector2(-3.45,-1.03)+offset,Vector2(-3.32,-1.04)+offset],
			[.012,.025,.009],.82,.003)
	var drop := .34 if index==2 else .0
	var jaw := PackedVector2Array([Vector2(-4.72,.19+drop),Vector2(-4.43,.17+drop),Vector2(-4.14,.11+drop),
		Vector2(-3.80,.05+drop),Vector2(-3.44,.05+drop),Vector2(-3.19,.086+drop),
		Vector2(-2.97,-.01+drop*.6),Vector2(-2.89,-.35+drop*.5)])
	shift(jaw,offset)
	strand(bone,jaw,[.016,.044,.038,.071,.061,.109,.155,.040],.70)
	for i in 7:
		if i==4 or (index==2 and i==1):continue
		var at := jaw[1].lerp(jaw[4],i/7.)
		strand(enamel,[at+Vector2(0,-.025),at+Vector2(.019,-.088),
				at+Vector2(.056,-.128-.035*sin(i*1.7))],[.025,.018,.004],.73,.001)

static func shift(points: PackedVector2Array, by: Vector2) -> void:
	for i in points.size(): points[i] += by

static func paddle(bone: SurfaceTool, index: int) -> void:
	var shoulder := axis(.146,index)+Vector2(-.21,.56)
	var elbow := shoulder + Vector2(-.37,.48)
	var wrist := elbow + Vector2(-.15,.42)
	strand(bone,[shoulder,shoulder+Vector2(-.09,.16),elbow],[.099,.066,.107],.70)
	strand(bone,[elbow+Vector2(.018,.056),elbow+Vector2(.023,.22),wrist+Vector2(.05,0.)],
			[.044,.035,.057],.61)
	strand(bone,[elbow+Vector2(-.098,.041),elbow+Vector2(-.13,.25),wrist+Vector2(-.06,.02)],
			[.033,.026,.042],.55)
	for finger in 4:
		var drift := float(finger)-1.5
		var origin := wrist+Vector2(drift*.092,.060)
		for k in (3 if finger in [1,2] else 2):
			var aim := Vector2(-.28+drift*.22,.91).normalized()
			var length := .22-.037*k
			strand(bone,[origin,origin+aim*length*.45,origin+aim*length],
					[.035-.005*k,.024-.003*k,.028-.005*k],.65)
			origin += aim*(length+.034)
