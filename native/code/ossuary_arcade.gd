extends Node3D

# Local +Z faces the walking terrace. The six bays follow the two actual
# courses of the north parapet; their backs and vault ribs hang over the sea.
const HALF_WIDTH := 16.127
const HALF_BAY := 2.70
const OPENING := 2.29
const SPRING := 1.38
const RISE := 1.99
const FRONT := Vector3(0,0,1)
const BACK := Vector3(0,0,-1)
const ARCH_SECTION := [
	Vector2(0,-.48),Vector2(0,.105),Vector2(.035,.145),Vector2(.063,.180),
	Vector2(.093,.183),Vector2(.124,.147),Vector2(.147,.082),Vector2(.184,.072),
	Vector2(.213,.116),Vector2(.244,.179),Vector2(.285,.203),Vector2(.324,.169),
	Vector2(.346,.125),Vector2(.346,-.48)]
const VAULT_SECTION := [Vector2(0,-.06),Vector2(0,.035),Vector2(.06,.080),
	Vector2(.12,.094),Vector2(.17,.045),Vector2(.17,-.06)]
# Front casing keyed over the original high round moulding, radius .1845 m.
const HIGH_SECTION := [Vector2(-.194,-.012),Vector2(-.194,.065),Vector2(-.147,.141),
	Vector2(-.063,.190),Vector2(.069,.207),Vector2(.145,.169),Vector2(.196,.094),
	Vector2(.205,.030),Vector2(.178,-.013)]
static var bay_models: Dictionary = {}
static var clustered_pier: ArrayMesh
static var slate: ShaderMaterial

func _ready() -> void:
	name = "OssuaryArcade"
	if slate == null:
		slate = stone_finish()
		clustered_pier = make_pier()
	var high_lancets: bool = get_parent().get("chamber_index") != 1
	if not bay_models.has(high_lancets): bay_models[high_lancets] = make_bay(high_lancets)
	var piers: Array[Transform3D] = []
	var bays: Array[Transform3D] = []
	for i in 7:
		var x := lerpf(-HALF_WIDTH,HALF_WIDTH,float(i)/6.)
		var here := shore(x)
		var slope := -.12 if x < -.1 else .12 if x > .1 else 0.
		piers.append(Transform3D(Basis(Vector3.UP,-atan(slope)),here))
		if i == 6: continue
		var next := shore(lerpf(-HALF_WIDTH,HALF_WIDTH,float(i+1)/6.))
		var east := here.direction_to(next)
		var basis := Basis(east*here.distance_to(next)/(2.*HALF_BAY),Vector3.UP,east.cross(Vector3.UP))
		bays.append(Transform3D(basis,(here+next)*.5))
	place_course("NorthBays",bay_models[high_lancets],bays)
	place_course("ClusteredPiers",clustered_pier,piers)

static func shore(x: float) -> Vector3:
	return Vector3(x,0.,-7.047+.12*absf(x+.072)-.49)

func place_course(label: String, geometry: ArrayMesh, positions: Array[Transform3D]) -> void:
	var repeat := MultiMesh.new()
	repeat.transform_format = MultiMesh.TRANSFORM_3D
	repeat.use_custom_data = true
	repeat.mesh = geometry
	repeat.instance_count = positions.size()
	for i in positions.size():
		repeat.set_instance_transform(i,positions[i])
		repeat.set_instance_custom_data(i,Color(fposmod(.43+i*.618,1.),0.,0.,1.))
	var course := MultiMeshInstance3D.new()
	course.name = label
	course.multimesh = repeat
	add_child(course)

static func stone_finish() -> ShaderMaterial:
	var program := Shader.new()
	program.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D slate_grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D limestone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cleavage : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 bed;
varying float course;
void vertex(){
	bed = VERTEX;
	course = INSTANCE_CUSTOM.r;
}
void fragment(){
	vec2 offset = vec2(course*1.83+COLOR.r*1.37,COLOR.r*.83-course*.61);
	vec2 sample_at = UV*.37+offset;
	float raw = texture(limestone,sample_at).r;
	float density = OUTPUT_IS_SRGB ? raw : pow(max(.0001,raw),1.0/2.2);
	float grain = smoothstep(.183,.274,density);
	float bedrock = texture(slate_grain,UV*vec2(.34,.43)+offset*.71).g;
	float quarry = smoothstep(.17,.87,COLOR.r*.82+course*.17+.05*bedrock);
	vec3 schist = mix(vec3(.109,.139,.160),vec3(.296,.309,.303),quarry);
	vec3 carving = mix(vec3(.246,.259,.245),vec3(.364,.366,.331),grain);
	vec3 pigment = mix(schist,carving,COLOR.g)*mix(.73,1.20,grain);
	// Parted beds carry interrupted seams; minute cracks disappear into their mips.
	float strata = bed.y*2.85 + bed.x*.57 - bed.z*.23 + bedrock*1.54 + COLOR.r*2.4;
	float aa = clamp(fwidth(strata),.012,.17);
	float seam = 1.-smoothstep(.023,.055+aa,abs(fract(strata)-.49));
	seam *= smoothstep(.44,.67,bedrock+grain*.07);
	pigment += vec3(.040,.036,.027)*seam;
	float pitting = 1.-smoothstep(.177,.214,density);
	float salt = COLOR.b*smoothstep(.19,.254,density)*(.33+.67*bedrock);
	pigment = mix(pigment,vec3(.361,.363,.333),salt*.61);
	pigment *= 1.-.18*pitting;
	float wet = (1.-smoothstep(.0,.71,bed.y))*(.2+.65*bedrock);
	pigment *= 1.-wet*.32;
	ALBEDO = OUTPUT_IS_SRGB ? pigment : pow(pigment,vec3(1.67));
	NORMAL_MAP = texture(cleavage,sample_at).rgb;
	NORMAL_MAP_DEPTH = .96+.29*pitting-.21*wet;
	ROUGHNESS = clamp(.86+.06*salt-.20*wet-.04*COLOR.g,.62,.94);
	SPECULAR = .22+.08*wet;
}
"""
	var material := ShaderMaterial.new()
	material.shader = program
	material.set_shader_parameter("slate_grain",preload("res://art/slate.webp"))
	material.set_shader_parameter("limestone",preload("res://art/ossuary_limestone.webp"))
	material.set_shader_parameter("cleavage",preload("res://art/ossuary_limestone_normal.png"))
	return material

# Hard planes retain their face normals. All mouldings, keys and individual
# voussoirs are indexed into one stone surface per repeated architectural unit.
static func triangle(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, tint: Color) -> void:
	var n := (b-a).cross(c-a)
	if n.length_squared() < .000000001: return
	var reverse := n.dot(outward)>0.
	var normal := n.normalized() if reverse else -n.normalized()
	for v: Vector3 in [a,c if reverse else b,b if reverse else c]:
		batch.set_normal(normal)
		var axes := normal.abs()
		if axes.y > axes.x and axes.y > axes.z:
			batch.set_uv(Vector2(v.x,v.z))
		elif axes.x > axes.z:
			batch.set_uv(Vector2(v.z,v.y))
		else:
			batch.set_uv(Vector2(v.x,v.y))
		batch.set_color(tint)
		batch.add_vertex(v)

static func quad(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, tint: Color) -> void:
	triangle(batch,a,b,c,outward,tint)
	triangle(batch,a,c,d,outward,tint)

static func ring_cap(batch: SurfaceTool, ring: PackedVector3Array, outward: Vector3, tint: Color) -> void:
	for i in range(1,ring.size()-1):
		triangle(batch,ring[0],ring[i],ring[i+1],outward,tint)

# The centre of each half-arch lies across the bay. Elliptical projection
# shortens the rise for a low ambulatory and preserves the pointed meeting.
static func arch_frame(side: float, t: float, vault: bool, high: bool) -> Transform3D:
	if high:
		# The baked upper rib has eleven chords per half. Its stone facing sits
		# over the existing roll, following the original centreline in elevation.
		var span := 2.*HALF_BAY
		var seat := Vector3(side*HALF_BAY*(1.-t*t),3.15+span*(.807*t-.191*t*t),-.347)
		var rise := span*(.807-.382*t)
		var normal := Vector3(side*rise,span*t,0.).normalized()
		return Transform3D(Basis(normal,Vector3.UP,FRONT),seat)
	var center := OPENING*2.
	var radius := OPENING+center
	var limit := acos(center/radius)
	var angle := t*limit
	var height := RISE/sin(limit)
	var p := Vector3(side*(radius*cos(angle)-center),SPRING+height*sin(angle),0.)
	var tangent := Vector3(-side*radius*sin(angle),height*cos(angle),0.).normalized()
	var radial := Vector3(side*tangent.y,absf(tangent.x),0.)
	if vault:
		p.z = -.37-1.10*t
		p.y -= .04+.10*t
		p.x *= .973
	return Transform3D(Basis(radial,Vector3.UP,FRONT),p)

static func wedge(batch: SurfaceTool, side: float, a: float, b: float, vault: bool, tint: Color,
		high := false, chipped := false) -> void:
	var profile: Array = HIGH_SECTION if high else VAULT_SECTION if vault else ARCH_SECTION
	var previous := PackedVector3Array()
	for cut in 3:
		var t := lerpf(a,b,float(cut)/2.)
		var section := arch_frame(side,t,vault,high)
		var points := PackedVector3Array()
		for p: Vector2 in profile:
			var edge := p
			if chipped and cut == 2 and edge.x > (.065 if high else .24) and edge.y > .11:
				edge -= Vector2(.024,.043)
			points.append(section.origin+section.basis.x*edge.x+FRONT*edge.y)
		if cut == 0:
			var before := section.origin-arch_frame(side,t+.008,vault,high).origin
			ring_cap(batch,points,before,tint)
		else:
			for j in profile.size():
				var k := (j+1)%profile.size()
				var step: Vector2 = profile[k]-profile[j]
				var outward := -step.y*section.basis.x + step.x*FRONT
				var cut_tint := tint
				# Salt and shell powder collect in the hollow between rolls and the
				# underside of the upper coping, away from exposed polished arrises.
				if not high and not vault and j in [5,6,7]: cut_tint.b = .81
				elif high and j in [0,1]: cut_tint.b = .53
				quad(batch,previous[j],previous[k],points[k],points[j],outward,cut_tint)
		if cut == 2:
			var after := section.origin-arch_frame(side,t-.008,vault,high).origin
			ring_cap(batch,points,after,tint)
		previous = points

# Closed polygonal blocks with real front and back faces. The polygon is
# convex and given in the XY elevation; an asymmetric face makes the key taper.
static func block(batch: SurfaceTool, outline: PackedVector2Array, front: float, back: float, tint: Color) -> void:
	var front_ring := PackedVector3Array()
	var back_ring := PackedVector3Array()
	var middle := Vector2.ZERO
	for p in outline:
		front_ring.append(Vector3(p.x,p.y,front))
		back_ring.append(Vector3(p.x,p.y,back))
		middle += p
	middle /= outline.size()
	ring_cap(batch,front_ring,FRONT,tint)
	ring_cap(batch,back_ring,BACK,tint)
	for i in outline.size():
		var j := (i+1)%outline.size()
		var towards := (outline[i]+outline[j])*.5-middle
		quad(batch,front_ring[i],front_ring[j],back_ring[j],back_ring[i],Vector3(towards.x,towards.y,0.),tint)

static func leaf(batch: SurfaceTool, root: Vector3, tip: Vector3, width: float, tint: Color) -> void:
	var along := root.direction_to(tip)
	var wing := Vector3(along.y,-along.x,0.)*width
	var middle := root.lerp(tip,.57)
	var left := middle-wing
	var right := middle+wing
	var vein := middle+FRONT*width*.70
	triangle(batch,root,left,vein,FRONT,tint)
	triangle(batch,left,tip,vein,FRONT,tint)
	triangle(batch,tip,right,vein,FRONT,tint)
	triangle(batch,right,root,vein,FRONT,tint)

static func make_bay(high_lancets: bool) -> ArrayMesh:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(slate)
	for side: float in [-1.,1.]:
		for i in 8:
			var a := i*.965/8.+.0017
			var b := (i+1)*.965/8.-.0017
			var tint := Color(.24+.54*fposmod(i*.618+.26*side,1.),.05,0.)
			wedge(batch,side,a,b,false,tint,false,i==4 and side<0.)
		for i in 5:
			wedge(batch,side,i/5.+.001,(i+1)/5.-.001,true,Color(.42,.12,0.))
		if high_lancets:
			for i in 9:
				var tint := Color(.25+.51*fposmod(i*.537-.20*side,1.),.075,0.)
				wedge(batch,side,i/9.+.003,(i+1)/9.-.003,false,tint,true,i==6 and side>0.)
	var crown := SPRING+RISE
	block(batch,PackedVector2Array([Vector2(-.258,crown+.375),Vector2(.257,crown+.349),
		Vector2(.185,crown+.012),Vector2(.062,crown-.177),Vector2(-.078,crown-.177),
		Vector2(-.164,crown-.041)]),.245,-.50,Color(.68,.46,0.))
	# A carved scallop completes the locked joint. The leaf ribs fan out
	# from one weathered hinge and catch the existing raking moonlight.
	for i in range(-2,3):
		leaf(batch,Vector3(i*.019,crown-.097,.249),Vector3(i*.086,crown+.268-absf(i)*.041,.249),
			.027 if i!=0 else .035,Color(.60,.66,0.))
	block(batch,PackedVector2Array([Vector2(-.13,crown-.090),Vector2(.13,crown-.090),
		Vector2(.075,crown-.165),Vector2(-.069,crown-.165)]),.276,.24,Color(.52,.46,0.))
	# Low half-bonded ashlar courses behind the two surviving shell shrines.
	for course in 2:
		var left := -HALF_BAY
		for j in 6:
			if left>=HALF_BAY-.007: break
			var right := minf(HALF_BAY,left+(.63 if j==0 and course==1 else 1.11))
			var low := -.11+.259*course
			var high := low+.246
			var x0 := left+.009
			var x1 := right-.009
			block(batch,PackedVector2Array([Vector2(x0,low+.014),Vector2(x0,high-.027),
				Vector2(x0+.031,high),Vector2(x1-.018,high),Vector2(x1,high-.016),
				Vector2(x1,low+.016),Vector2(x1-.012,low),Vector2(x0+.018,low)]),
				-.23+.012*sin(float(j*7+course)),-.92,Color(.38+.055*j,.03,0.))
			left = right
	batch.index()
	batch.generate_tangents()
	return batch.commit()

# Courses of an engaged octagonal pier and its smaller attached colonnettes.
# The torus, scotia and sloping bell are explicit changes in stone profile.
static func turn(batch: SurfaceTool, center: Vector3, profile: Array, sides: int, depth: float, tint: Color) -> void:
	var previous := PackedVector3Array()
	for row in profile.size():
		var ring := PackedVector3Array()
		var current: Vector2 = profile[row]
		for j in sides:
			var angle := TAU*(j+.5)/sides
			ring.append(center+Vector3(cos(angle)*current.y,current.x,sin(angle)*current.y*depth))
		if row==0: ring_cap(batch,ring,Vector3.DOWN,tint)
		else:
			var last: Vector2 = profile[row-1]
			var step := current-last
			for j in sides:
				var k := (j+1)%sides
				var angle := TAU*(j+1.)/sides
				var outward := Vector3(cos(angle)*step.x,-step.y,sin(angle)*step.x/depth)
				quad(batch,previous[j],previous[k],ring[k],ring[j],outward,tint)
		if row==profile.size()-1: ring_cap(batch,ring,Vector3.UP,tint)
		previous = ring

static func make_pier() -> ArrayMesh:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(slate)
	turn(batch,Vector3.ZERO,[Vector2(-.26,.68),Vector2(.040,.68),Vector2(.084,.64),
		Vector2(.089,.615),Vector2(.187,.615),Vector2(.247,.546),Vector2(.260,.50)],8,.89,Color(.42,.045,0.))
	turn(batch,Vector3.ZERO,[Vector2(.255,.448),Vector2(.335,.414),Vector2(1.217,.395),
		Vector2(1.294,.427),Vector2(1.347,.498)],8,.86,Color(.31,.06,0.))
	for i in 5:
		var angle := PI*(i/4.)
		var origin := Vector3(cos(angle)*.34,0.,sin(angle)*.31+.048)
		turn(batch,origin,[Vector2(.214,.163),Vector2(.284,.163),Vector2(.309,.147),
			Vector2(.326,.123),Vector2(.349,.121),Vector2(.370,.141),Vector2(.399,.136),
			Vector2(.425,.108),Vector2(.855,.116),Vector2(1.134,.103),Vector2(1.165,.134),
			Vector2(1.204,.137),Vector2(1.214,.111),Vector2(1.292,.144),Vector2(1.348,.174)],
			10,1.,Color(.43+i*.042,.17,0.))
	turn(batch,Vector3.ZERO,[Vector2(1.317,.49),Vector2(1.376,.626),Vector2(1.397,.64),
		Vector2(1.426,.601),Vector2(1.469,.656),Vector2(1.524,.65),Vector2(1.542,.602)],
		8,.93,Color(.59,.22,0.))
	for i in range(-2,3):
		var x := .146*i
		var z := .470-.045*absf(i)
		leaf(batch,Vector3(x*.86,1.203,z),Vector3(x,1.354,z),.044,Color(.55,.39,0.))
	batch.index()
	batch.generate_tangents()
	return batch.commit()
