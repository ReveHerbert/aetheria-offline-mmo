extends Node3D
## Wild Sanctuary • The Orchard of Rain
## All coordinates local to the portal destination. The host owns the sky, lights and traversal.

static var _compiled: Array = []
var _catalog: Dictionary = {}
var _positions: Dictionary = {}
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()

const _KINDS := ["earth","bark","leaf","flower","beast","butterfly","mote","rock","water","fall","grass","distant"]
const _SKIN := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int kind = 0;
varying vec3 place;
varying float light_pulse;

float scatter(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float stain(vec2 p) {
	vec2 a = floor(p);
	vec2 b = fract(p);
	b = b*b*(3.0-2.0*b);
	return mix(mix(scatter(a), scatter(a+vec2(1.,0.)), b.x),
		mix(scatter(a+vec2(0.,1.)),scatter(a+1.),b.x), b.y);
}
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float phase = dot(MODEL_MATRIX[3].xz, vec2(3.721,7.127));
	light_pulse = 1.;
	if (kind==2 || kind==3 || kind==10) {
		float local_wind = sin(dot(place.xz,vec2(.72,.33)) + TIME*1.39)
			+ .33*sin(dot(place.xz,vec2(1.7,-1.23)) + TIME*2.15);
		float sway = kind==10 ? .12*max(VERTEX.y,0.) : .034*clamp(VERTEX.y,0.,2.8);
		VERTEX.xz += vec2(1.,.43)*sway*local_wind;
	} else if (kind==5) {
		float flap = .26 + .98*sin(32.*TIME+phase);
		float angle = sign(VERTEX.x)*flap;
		mat2 spin = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		VERTEX.xy = spin*VERTEX.xy;
		NORMAL.xy = spin*NORMAL.xy;
		float t = TIME*(.75+.17*sin(phase))+phase;
		VERTEX += vec3(.56*sin(t), .19*sin(2.13*t)+.06*cos(3.5*t), .47*cos(1.27*t));
	} else if (kind==6) {
		float t = TIME*.59+phase;
		VERTEX += vec3(.35*sin(t),.27*cos(1.3*t),.17*sin(1.7*t));
		light_pulse = .0;
	} else if (kind==4) {
		// Inhalation, weighted away from the hoof line.
		VERTEX.y += .005*smoothstep(.48,.97,VERTEX.y)*sin(TIME*2.2+phase);
	} else if (kind==8) {
		VERTEX.y += .017*sin(TIME*1.56+place.z*2.8+place.x);
	}
}
void fragment() {
	vec3 pigment = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {pigment = pow(max(pigment,vec3(0.)),vec3(2.2));}
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) {n = -n;}
	float wet = 0.;
	float glow = 2.45*(1.-COLOR.a);
	if (kind==0 || kind==1 || kind==7) {
		vec2 s = place.xz + place.y*vec2(.49,.81);
		if (kind==1) {s = vec2(place.x+.78*place.z,place.y*.18)*3.2;}
		float wash = stain(s*1.9);
		float grit = stain(s*12.7 + wash);
		float grain = stain(s*52.+grit);
		float pores = wash*.52 + grit*.3 + grain*.18;
		pigment *= .59 + .78*pores;
		pigment += vec3(.016,.03,.004)*smoothstep(.59,.86,pores);
		wet = .34*smoothstep(.58,.77,pores);
		vec3 slope = cross(dFdx(VERTEX),dFdy(VERTEX));
		float side = sign(dot(slope,n));
		vec3 relief = dFdx(pores)*cross(dFdy(VERTEX),n)+dFdy(pores)*cross(n,dFdx(VERTEX));
		n = normalize(n - side*.008*relief/max(abs(dot(slope,n)),.000001));
	} else if (kind==8 || kind==9) {
		vec2 flow = kind==8 ? place.xz*vec2(1.2,4.6) : vec2(place.x+.29*place.z,place.y*.15)*3.;
		float crest = stain(flow+vec2(.0,TIME*1.62));
		float glint = stain(3.*flow+vec2(crest,TIME*3.32));
		pigment *= .64+.39*crest+.52*glint;
		pigment += vec3(.29,.49,.43)*smoothstep(.68,.89,glint*.65+crest*.35);
		wet = .99;
		glow += .19;
	} else if (kind==6) {
		glow = 7.5*light_pulse;
		pigment *= .45+.55*light_pulse;
	} else if (kind==2 || kind==3 || kind==10 || kind==5) {
		wet = .36;
		glow += .095*(1.-abs(dot(n,VIEW)));
	}
	NORMAL = n;
	ALBEDO = pigment;
	ROUGHNESS = mix(.87,.21,wet);
	SPECULAR = mix(.22,.62,wet);
	EMISSION = pigment*(.045+glow);
}
"""

func _ready() -> void:
	if _compiled.is_empty():
		_land_build()
		_meadow_build()
		_tree_build()
		_bloom_build()
		_fauna_build()
		_compile()
	for entry in _compiled:
		var batch := MultiMeshInstance3D.new()
		batch.name = entry[0]
		batch.multimesh = entry[1]
		batch.extra_cull_margin = entry[2]
		if not entry[3]:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)

func _compile() -> void:
	var skin := Shader.new()
	skin.code = _SKIN
	var paints: Dictionary = {}
	for key in _positions:
		var group: Array = _catalog[key]
		var mode: String = group[1]
		if mode=="mote":continue # Keep subsequent seeded scenery in the same locations.
		if not paints.has(mode):
			var paint := ShaderMaterial.new()
			paint.shader = skin
			paint.set_shader_parameter("kind", _KINDS.find(mode))
			paints[mode] = paint
		var field := MultiMesh.new()
		field.transform_format = MultiMesh.TRANSFORM_3D
		field.mesh = group[0]
		field.mesh.surface_set_material(0,paints[mode])
		var poses: Array = _positions[key]
		field.instance_count = poses.size()
		for i in poses.size():
			field.set_instance_transform(i,poses[i])
		var margin := 2.2 if mode in ["butterfly","mote"] else .45
		_compiled.append([key,field,margin,mode in ["flower","beast","bark","rock","leaf"]])
	_positions.clear()
	_catalog.clear()
	_begin()

func _begin() -> void:
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_indices = PackedInt32Array()

func _finish(key:String,mode:String="leaf") -> void:
	var geo := ArrayMesh.new()
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = _vertices
	parts[Mesh.ARRAY_NORMAL] = _normals
	parts[Mesh.ARRAY_COLOR] = _colors
	parts[Mesh.ARRAY_INDEX] = _indices
	geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	_catalog[key] = [geo,mode]

func _put(key:String,at:Vector3,yaw:float=0.,size:float=1.) -> void:
	if not _positions.has(key):
		_positions[key] = []
	_positions[key].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),at))

func _v(p:Vector3,n:Vector3,c:Color) -> int:
	_vertices.append(p)
	_normals.append(n if n.length_squared()>.1 else Vector3.UP)
	_colors.append(c)
	return _vertices.size()-1

func _idx(i:int,j:int,k:int) -> void:
	_indices.append(i)
	_indices.append(j)
	_indices.append(k)

func _tri(a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color) -> void:
	var n := (c-a).cross(b-a).normalized()
	var start := _v(a,n,ca)
	_v(b,n,cb)
	_v(c,n,cc)
	_idx(start,start+1,start+2)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,ca:Color,cb:Color,cc:Color,cd:Color) -> void:
	var n := (d-b).cross(c-a).normalized()
	var start := _v(a,n,ca)
	_v(b,n,cb)
	_v(c,n,cc)
	_v(d,n,cd)
	_idx(start,start+1,start+2)
	_idx(start,start+2,start+3)

func _tube(a:Vector3,b:Vector3,ra:float,rb:float,ca:Color,cb:Color,sides:int=7) -> void:
	var delta := b-a
	if delta.length_squared()<.000000001:
		return
	var axis := delta.normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y)<.94 else Vector3.RIGHT).normalized()
	var w := axis.cross(u)
	var start := _vertices.size()
	var slope := (ra-rb)/delta.length()
	for k in sides:
		var r := TAU*k/sides
		var p := u*cos(r)+w*sin(r)
		var n := (p+axis*slope).normalized()
		var i := _v(a+p*ra,n,ca)
		_v(b+p*rb,n,cb)
		var j := start+2*((k+1)%sides)
		if ra>0.:
			_idx(i,i+1,j)
		if rb>0.:
			_idx(j,i+1,j+1)

func _oval(center:Vector3,radii:Vector3,col:Color,seg:int=10,rings:int=6,basis:Basis=Basis.IDENTITY) -> void:
	var start := _v(center-basis.y*radii.y,-basis.y,col)
	var inv := Vector3.ONE/radii.abs().max(Vector3.ONE*.00001)
	for i in range(1,rings):
		var lat := PI*i/rings-PI*.5
		for j in seg:
			var a := TAU*j/seg
			var n := Vector3(cos(a)*cos(lat),sin(lat),sin(a)*cos(lat))
			var k := _v(center+basis*(n*radii),(basis*(n*inv)).normalized(),col)
			var q := start+1+(i-1)*seg+((j+1)%seg)
			if i==1:
				_idx(start,q,k)
			else:
				_idx(k-seg,q-seg,k)
				_idx(k,q-seg,q)
	var tip := _v(center+basis.y*radii.y,basis.y,col)
	for j in seg:
		_idx(tip-seg+j,tip-seg+((j+1)%seg),tip)

# The rain bowl lies beyond the north lip. Even the final row of meadow
# triangles outside the playable circle is flat to avoid edge interpolation.
func _ground(x:float,z:float) -> float:
	var r := sqrt(x*x+z*z)
	if r<13.:
		return 0.
	var roll := .56*sin(x*.32+sin(z*.4))+.36*cos(z*.47+x*.18)+.16*sin(z*.72-x*.61)
	var ridge := .48+.26*cos(.22*x-.143*z)+.26*sin(.14*x+.072*z)
	var rear := smoothstep(13.,31.,-z)+smoothstep(22.,43.,absf(x))
	var hills := roll*(.22+minf(1.,rear))+minf(1.,rear)*ridge*4.4
	hills += smoothstep(33.,80.,r)*(4.+ridge*13.+roll*4.)
	var bowl := Vector2((x-1.6*sin(.37*z))/12.,(z+24.)/10.6).length()
	var rim := smoothstep(.71,1.08,bowl+.043*roll)
	return lerpf(-2.2+.22*roll,hills,rim)*smoothstep(13.,17.,r)

func _glade(x:float,z:float) -> float:
	var river := absf(x-1.21*sin(z*.54)-.49*cos(z*.21))
	var step := Vector2(x*.69,(z-3.)*.92).length()
	return minf(smoothstep(.42,2.2,river),smoothstep(.85,3.8,step))

func _soil(x:float,z:float,y:float) -> Color:
	var m := sin(x*.89+cos(.78*z))*cos(.77*z+.39*x)*.28+.47+.19*sin(z*1.54-x*2.35)
	var c := Color("#163e33").lerp(Color("#699551"),m)
	c = c.lerp(Color("#758361"),(1.-_glade(x,z))*.47)
	c = c.lerp(Color("#294942"),smoothstep(.1,2.3,-y))
	c = c.lerp(Color("#294c4f"),smoothstep(15.,43.,sqrt(x*x+z*z))*.68)
	return c.lerp(Color("#698294"),smoothstep(4.,24.,y)*.73)

func _basin() -> void:
	_begin()
	const SIDES := 144
	var rings := PackedFloat32Array()
	for i in range(1,28):
		rings.append(.5*i)
	for i in range(1,32):
		rings.append(13.5+.66*i)
	for i in range(1,28):
		rings.append(33.96+1.91*i+.089*i*i)
	_v(Vector3.ZERO,Vector3.UP,_soil(0.,0.,0.))
	for k in rings.size():
		var r := rings[k]
		for j in SIDES:
			var a := TAU*j/SIDES+.007*sin(k*.85)
			var x := r*cos(a)
			var z := r*sin(a)
			var h := _ground(x,z)
			var n := Vector3.UP
			if r>13.:
				n = Vector3(_ground(x-.19,z)-_ground(x+.19,z),.38,_ground(x,z-.19)-_ground(x,z+.19)).normalized()
			var v := _v(Vector3(x,h,z),n,_soil(x,z,h))
			var next := 1+k*SIDES+((j+1)%SIDES)
			if k==0:
				_idx(0,v,next)
			else:
				_idx(v-SIDES,v,next)
				_idx(v-SIDES,next,next-SIDES)
	_finish("RainBowl","earth")
	_put("RainBowl",Vector3.ZERO)

# Each rib is a continuation of the rock's footprint. The oldest exposed
# edge pales, the sheltered shelf gathers moss and breaks toward the sea.
func _scarp(key:String,seed_value:int,far:bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var levels := [-.32,.08,.36,.51,.55,.79,.91,.97,1.]
	var widths := [1.32,1.,.98,.86,.92,.72,.69,.52,.06]
	var n := 17 if not far else 12
	var arc := rng.randf_range(-.62,.62)
	_begin()
	for j in n:
		var rails: Array = []
		for edge in [j,(j+1)%n]:
			var line := PackedVector3Array()
			var a:float = TAU*edge/n
			for i in levels.size():
				var t:float = levels[i]
				var r:float = widths[i]*(1.+.145*cos(a*5.+arc)+.081*sin(a*7.+t*.75))
				var bend := arc*t*t+.06*sin(t*4.2)
				var h := t+.061*sin(a*2.+t*3.)+.1*cos(a)*t
				line.append(Vector3(bend+r*sin(a+t*.35),h*2.8,r*.71*cos(a+t*.35)))
			rails.append(line)
		var hue := Color("#1b323f").lerp(Color("#537177"),rng.randf_range(.15,.83))
		if far:
			hue = hue.lerp(Color("#728391"),.38)
		for i in levels.size()-1:
			var c := hue.lerp(Color("#8bafae"),.17*maxf(0.,levels[i]))
			var tip := c
			if i in [2,5,6]:
				tip = c.lightened(.13)
			if i>=6 and not far:
				tip = Color("#628356")
				c = Color("#2f583b")
			_quad(rails[0][i],rails[1][i],rails[1][i+1],rails[0][i+1],c,c,tip,tip)
		_tri(rails[0][-1],rails[1][-1],Vector3(arc,2.86,0.),hue,hue,hue)
	_finish(key,"distant" if far else "rock")

func _headwaters() -> void:
	_begin()
	for i in 25:
		var z := -38.+i
		for j in 28:
			var x := j-14.
			var c := Color("#143d49").lerp(Color("#3a8b7b"),.48+.38*sin(.6*x+z*.13)*cos(z*.54))
			var p := Vector3(x,-.38,z)
			_quad(p,p+Vector3.RIGHT,p+Vector3(1.,0.,1.),p+Vector3.BACK,c,c,c,c)
	_finish("GreenMirror","water")
	_put("GreenMirror",Vector3.ZERO)
	# A broken curtain of falling rain. The top curves back over a ledge,
	# while the bottom separates into threads and foam at water level.
	_begin()
	for j in 39:
		var u := float(j)/38.
		var x := -4.7+u*7.7
		var thick := .056+.094*pow(cos(2.4*j),2.)
		var h := 8.6+.54*cos(4.5*u)+.18*sin(6.7*u)
		var col := Color("#5b979b").lerp(Color("#c5eee0"),.4+.28*cos(j*2.17))
		for k in 14:
			var t := k/14.
			var v := (k+1)/14.
			var p := _fall_arc(x,t,h)
			var q := _fall_arc(x,v,h)
			var b := Vector3.RIGHT*thick*(1.+.35*sin(t*9.+j*3.1))
			var low := col.lerp(Color("#d1ecdd"),.55*smoothstep(.83,1.,t))
			_quad(p-b,p+b,q+b,q-b,col,col,low,low)
		_oval(Vector3(x,-.35,-26.+.65*sin(j*3.1)),Vector3(.32,.08+.08*sin(j*.7),.53),col,7,3)
	_finish("RainThreads","fall")
	_put("RainThreads",Vector3.ZERO)
	_begin()
	for i in 24:
		var angle := i*.71
		var home := Vector3(3.41*sin(angle*1.69)-.72,-.328,-26.24+cos(angle)*1.31)
		var r := .43+.15*(i%9)
		var pearl := Color("#97ccb8")
		for j in 15:
			var a := angle+.133*j
			var d := Vector3(cos(a),0.,sin(a))
			var e := Vector3(cos(a+.133),0.,sin(a+.133))
			_quad(home+d*r,home+e*r,home+e*(r+.032),home+d*(r+.032),pearl,pearl,pearl,pearl)
	_finish("RainRings","water")
	_put("RainRings",Vector3.ZERO)

func _fall_arc(x:float,t:float,h:float) -> Vector3:
	return Vector3(x+.09*t*sin(t*8.+x*3.5),h-(h+.54)*t*t,-32.6+6.6*t+.28*cos(1.7*x))

func _land_build() -> void:
	_basin()
	_headwaters()
	var rng := RandomNumberGenerator.new()
	rng.seed = 702613
	for k in 4:
		_scarp("Fold%d"%k,k*56291+238,k>1)
	for i in 73:
		var a := i*2.39996
		var d := rng.randf_range(52.,107.)
		var size := rng.randf_range(4.6,13.)*(.98+.23*cos(a*5.))
		var pos := Vector3(cos(a)*d,0.,sin(a)*d)
		pos.y = _ground(pos.x,pos.z)-size*.39
		_put("Fold%d"%(2+i%2),pos,a*2.,size)
	for side:float in [-1.,1.]:
		for i in 16:
			var x := side*(5.+i*.93+rng.randf_range(-1.,1.))
			var z := -32.+i*.56+2.6*cos(i*.96)
			var s := rng.randf_range(2.,5.8)
			_put("Fold%d"%(i%2),Vector3(x,_ground(x,z)-.59,z),rng.randf_range(-1.3,1.3),s)
	# Behind the falling veil a scalloped lip conceals the source.
	for j in 6:
		_put("Fold%d"%(j%2),Vector3(-5.4+j*1.83,-.58,-33.5),.09*j,3.73+.16*cos(j*1.37))
	_begin()
	for k in 4:
		var p := Vector3(.28*sin(3.9*k),.029*k,.34*cos(3.9*k))
		var tint := Color("#375250").lerp(Color("#71907b"),.2*k)
		_oval(p,Vector3(.32,.135,.2)*(1.-.094*k),tint,8,4,Basis(Vector3.UP,k*.88))
	_finish("WetPebbles","rock")
	for j in 178:
		var a := rng.randf()*TAU
		var r := rng.randf_range(12.7,23.) if j>53 else rng.randf_range(3.,12.)
		var p := Vector2.from_angle(a)*r
		var y := _ground(p.x,p.y)
		if _glade(p.x,p.y)<.53 or y<-.48:
			continue
		var size := rng.randf_range(.34,.84) if r<12.5 else rng.randf_range(.61,2.7)
		_put("WetPebbles",Vector3(p.x,y-.056*size,p.y),r*3.,size)

# Ribs turn through a shallow bow. Two staggered rows of pinnae follow
# the changing tangent, with a tighter fold on the unrolling top leaves.
func _fern_axis(dir:Vector3,w:Vector3,t:float,len:float,rise:float) -> Vector3:
	return dir*len*t*(.52+.48*t)+w*.07*t*t+Vector3.UP*(rise*t*(1.93-1.42*t)-.016)

func _fern(key:String,rng:RandomNumberGenerator,light:bool) -> void:
	_begin()
	for branch in 7:
		var theta := branch*2.39996+rng.randf_range(-.27,.27)
		var d := Vector3(cos(theta),0.,sin(theta))
		var w := Vector3(-d.z,0.,d.x)
		var len := rng.randf_range(.41,.72)*(1.-.091*branch)
		var rise := rng.randf_range(.36,.51)+branch*.039
		var deep := Color("#143b30") if light else Color("#0c3028")
		var pale := Color("#81b35b") if light else Color("#40a37a")
		pale = pale.lerp(Color("#bbd88b"),rng.randf_range(.0,.21))
		for k in 9:
			var u := k/9.
			var t := (k+1)/9.
			var a := _fern_axis(d,w,u,len,rise)
			var b := _fern_axis(d,w,t,len,rise)
			var ca := deep.lerp(pale,.26+u*.58)
			var cb := deep.lerp(pale,.26+t*.58)
			_quad(a-w*.006,a+w*.006,b+w*.004,b-w*.004,ca,ca,cb,cb)
			for side:float in [-1.,1.]:
				var c := a.lerp(b,.43+.147*side)
				var span := (.027+.088*sin(pow(t,.87)*PI))*(1.-branch*.034)
				var tangent := (b-a).normalized()
				var tip := c+w*span*side+tangent*(.062+.037*t)+Vector3.DOWN*span*.27
				var spine := c.lerp(tip,.46)+Vector3.UP*.024
				var half_width := tangent*(.008+.017*sin(PI*t))
				var ca2 := deep.lerp(pale,u*.72)
				var apex := ca2.lerp(pale,.72)
				_tri(c,spine+half_width,tip,ca2,cb,apex)
				_tri(c,tip,spine-half_width,ca2,apex,ca)
	_finish(key,"leaf")

func _sward(key:String,rng:RandomNumberGenerator,index:int) -> void:
	_begin()
	var tone:Color = [Color("#639844"),Color("#3d9265"),Color("#609e6f"),Color("#9db766")][index]
	for j in 17:
		var angle := rng.randf_range(0.,TAU)
		var d := Vector3(cos(angle),0.,sin(angle))
		var width := Vector3(-d.z,0.,d.x)*rng.randf_range(.009,.025)
		var root := d*.36*sqrt(rng.randf())-Vector3.UP*.018
		var h := rng.randf_range(.119,.317)
		var bend := rng.randf_range(.063,.22)*d+Vector3(.028,0.,.04)
		var mid := root+Vector3.UP*h*.62+bend*.28
		var tip := root+Vector3.UP*h+bend
		var base := Color("#0d3223")
		var end := tone.lerp(Color("#b3ca72"),rng.randf_range(.04,.31))
		var shoulder := base.lerp(end,.48)
		_quad(root-width,root+width,mid+width*.69,mid-width*.69,base,base,shoulder,shoulder)
		_tri(mid-width*.69,mid+width*.69,tip,shoulder,shoulder,end)
	_finish(key,"grass")

func _seedheads() -> void:
	_begin()
	for i in 5:
		var d := Vector3(cos(2.4*i),0.,sin(2.4*i))
		var origin := d*.106-Vector3.UP*.016
		var shoulder := origin+Vector3.UP*(.16+.032*i)
		var tip := shoulder+Vector3.UP*.15+d*.119
		var base := Color("#27573a")
		var stalk := Color("#89a86e")
		_tube(origin,shoulder,.006,.004,base,stalk,3)
		_tube(shoulder,tip,.004,.002,stalk,stalk,3)
		for j in 8:
			var c := shoulder.lerp(tip,.46+.071*j)
			var out := d.rotated(Vector3.UP,2.4*j)*(.034-.0026*j)
			var w := out.cross(Vector3.UP)*.29
			var hue := Color("#85b6d6").lerp(Color("#b3e1cf"),j*.125)
			_tri(c,c+out+w+Vector3.UP*.028,c+out-w+Vector3.UP*.032,Color("#326695"),hue,hue)
	_finish("RainOats","grass")

func _motes(rng:RandomNumberGenerator) -> void:
	_begin()
	_oval(Vector3.ZERO,Vector3(.013,.022,.013),Color("#f4ffaf"),5,3)
	_finish("LanternFlies","mote")
	for j in 157:
		var p := Vector3.ZERO
		if j<96:
			var anchor:Vector3 = [Vector3(-9.32,4.,-11.25),Vector3(12.35,3.8,-7.5),Vector3(-14.85,3.4,2.4)][j%3]
			p = anchor+Vector3(rng.randf_range(-2.2,2.2),rng.randf_range(-2.,1.88),rng.randf_range(-2.1,2.1))
		else:
			var q := Vector2.from_angle(2.4*j)*rng.randf_range(3.,11.9)
			p = Vector3(q.x,rng.randf_range(.62,2.2),q.y)
		_put("LanternFlies",p,0.,rng.randf_range(.56,1.26))

func _meadow_build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 789315
	_fern("FernBronze",rng,true)
	_fern("FernGlass",rng,false)
	_seedheads()
	for k in 4:
		_sward("Sward%d"%k,rng,k)
	for j in 4580:
		var theta := rng.randf()*TAU
		var r := sqrt(rng.randf())*(13. if j<2590 else 21.)
		var p := Vector2.from_angle(theta)*r
		var y := _ground(p.x,p.y)
		if y<-.22:
			continue
		var cover := _glade(p.x,p.y)
		var patch := .5+.5*sin(p.x*1.52+cos(2.*p.y))*cos(.86*p.y+.4*p.x)
		var k := rng.randi_range(0,1)+(2 if patch>.63 else 0)
		var h := (.22+.71*cover)*(.74+.46*patch)*rng.randf_range(.58,1.23)
		if r>12.:
			h *= 1.+.64*smoothstep(12.,17.,r)
		_put("Sward%d"%k,Vector3(p.x,y,p.y),theta*3.1,h)
		if j%23==0 and cover>.7:
			_put("RainOats",Vector3(p.x,y,p.y),theta,h*.9)
	for j in 171:
		var r := rng.randf_range(4.,12.) if j<94 else rng.randf_range(12.2,21.5)
		var bank := Vector2.from_angle(2.39996*j)*r
		var key := "FernGlass" if j%3!=1 else "FernBronze"
		for k in 3:
			var p := bank+Vector2.from_angle(k*2.4+j)*rng.randf_range(.17,.79)
			var y := _ground(p.x,p.y)
			if y<-.2 or _glade(p.x,p.y)<.53:
				continue
			var size := rng.randf_range(.46,1.06)
			if r>12.:
				size *= 1.53
			if p.y>0.:
				size *= .64
			if p.distance_to(Vector2(-8.,-6.))<1.6 or p.distance_to(Vector2(6.6,-4.))<1.7:
				size *= .41
			_put(key,Vector3(p.x,y,p.y),rng.randf()*TAU,size)
	_motes(rng)

func _tree_build() -> void:
	var wind:=RandomNumberGenerator.new()
	wind.seed=983107
	for index in 3:
		var hand:float=-1. if index==0 else 1.
		var phase:=wind.randf_range(.3,5.9)
		var light:=index==2
		var key:="Elder%d"%index
		_begin()
		_tree_roots(hand,phase,light)
		_tree_trunk(hand,phase,light)
		_tree_crown(hand,phase,light,false)
		_finish(key+"Wood","bark")
		_begin()
		_tree_crown(hand,phase,light,true)
		_finish(key+"Fronds","leaf")
	_tree_place(0,-14.,-12.,0.,1.)
	_tree_place(1,16.,-16.,0.,1.09)
	# Keep the entire front and the corridor behind the clearing open.
	# Stagger the outer stands so the skyline never becomes a hedge.
	for side:float in [-1.,1.]:
		for i in 12:
			var lane:=i%3
			var x:=side*(20.8+lane*5.43+wind.randf_range(-1.3,1.3))
			var z:=-8.26-floorf(i/3.)*8.46-wind.randf_range(0.,4.14)
			if i in [6,9]:x=side*(11.7+wind.randf_range(.76,3.54))
			_tree_place(2,x,z,wind.randf_range(-PI,PI),wind.randf_range(.51,.89))

func _tree_place(index:int,x:float,z:float,yaw:float,size:float) -> void:
	var foot:=Vector3(x,_ground(x,z)-.06,z)
	var key:="Elder%d"%index
	_put(key+"Wood",foot,yaw,size)
	_put(key+"Fronds",foot,yaw,size)

# Wind folds only the very longest tips back toward their parent. This
# leaves a clear twelve-metre walking circle even at the western root.
func _tree_fold(p:Vector3) -> Vector3:
	var r:=sqrt(p.x*p.x+p.z*p.z)
	if r<=5.55:return p
	var shrink:=(5.55+.58*(1.-exp(-(r-5.55)/.58)))/r
	return Vector3(p.x*shrink,p.y,p.z*shrink)

func _tree_tri(a:Vector3,b:Vector3,c:Vector3,hue:Color) -> void:
	_tri(_tree_fold(a),_tree_fold(b),_tree_fold(c),hue,hue,hue)

func _tree_face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,hue:Color) -> void:
	var lit:=hue.lerp(Color("#b4bfae"),.044)
	_quad(_tree_fold(a),_tree_fold(b),_tree_fold(c),_tree_fold(d),hue,hue,lit,lit)


# Two old trees on opposite banks of the clearing. Each section carries
# its ridges continuously around the bend, from the roots into the crown.
func _tree_path(a:Vector3,b:Vector3,c:Vector3,d:Vector3,steps:int) -> PackedVector3Array:
	var pts:=PackedVector3Array()
	for i in steps+1:pts.append(a.bezier_interpolate(b,c,d,float(i)/steps))
	return pts

func _tree_axis(angle:float) -> Vector3:
	return Vector3(cos(angle),0.,sin(angle))

func _tree_spine(t:float, hand:float, phase:float) -> Vector3:
	var shear:=sin(t*TAU*1.14+.48)-sin(.48)
	return Vector3(hand*(1.17*shear+.165*sin(1.7+t*16.)-.16)+.85*t*t,
		-.43+15.35*t,-.58*sin(t*8.+phase)*t-2.85*t*t)

func _tree_bole(t:float, angle:float, phase:float) -> Vector3:
	var groove:=.103*cos(angle*5.+.44*sin(t*11.+phase))+.058*sin(angle*8.+t*4.)
	var r:float=(1.34*pow(maxf(0.,1.-t),.75)+.085+.49*exp(-16.*t))*(1.+groove)
	var twist:=angle+1.94*t+.23*sin(8.*t+phase)
	return _tree_axis(twist)*r

func _tree_sweep(anchor:Vector3,angle:float,phase:float,height:float,length:float) -> PackedVector3Array:
	var out:=_tree_axis(angle)
	var tangent:=out.cross(Vector3.UP)
	var end:=anchor+length*out+tangent*.59*sin(phase)+Vector3.UP*height
	return _tree_path(anchor,anchor+.24*length*out+tangent*.72*cos(phase)+Vector3.UP*height*.82,
		end-length*.47*out-tangent*.81*sin(phase)+Vector3.UP*.43,end,8)

# A tapered branch with fluted, uneven exposed wood along the high side.
func _tree_limb(path:PackedVector3Array,root:float,tip:float,sides:int,dye:Color,phase:float) -> void:
	var guide:=Vector3.FORWARD
	var prev:=PackedVector3Array()
	for i in path.size():
		var t:=float(i)/(path.size()-1)
		var heading:=path[maxi(i-1,0)].direction_to(path[mini(path.size()-1,i+1)])
		if absf(heading.dot(guide))>.966:guide=Vector3.RIGHT if absf(heading.x)<.8 else Vector3.UP
		var cross:=heading.cross(guide).normalized()
		guide=cross.cross(heading)
		var ring:=PackedVector3Array()
		for j in sides:
			var a:=TAU*j/sides+1.31*t+.225*sin(6.7*t+phase)
			var r:=lerpf(root,tip,t)*(.98+.086*sin(a*3.+phase)+.066*cos(t*11.+phase))
			ring.append(path[i]+(cross*cos(a)+guide*sin(a))*r)
		if i>0:
			for j in sides:
				var k:=(j+1)%sides
				var tint:=dye.lerp(Color("#9ba99f"),.132+.13*sin(3.13*j+phase))
				_tree_face(prev[j],prev[k],ring[k],ring[j],tint)
		prev=ring

# Blades grow in two alternating rows. Their folded midribs catch an
# occasional stripe of light between the dark faces of a spray.
func _tree_leaf(p:Vector3,d:Vector3,width:float,dye:Color,phase:float) -> void:
	var axis:=d.normalized()
	var across:=axis.cross(Vector3.BACK if absf(axis.z)<.87 else Vector3.RIGHT).normalized()
	across=across.rotated(axis,.94*sin(phase))*width
	var bow:=across.cross(axis)
	var mid:=p+.34*d+.54*bow
	var bend:=p+.74*d+.36*bow+across*.12
	var tip:=p+d
	var high:=mid+bow*.36
	var low:=bend+bow*.2
	var shade:=dye.lerp(Color("#162e32"),.33)
	_tree_tri(p,mid-across,high,shade)
	_tree_tri(p,high,mid+across,dye)
	_tree_face(mid-across,bend-across*.61,low,high,shade)
	_tree_face(high,low,bend+across*.61,mid+across,dye)
	_tree_tri(low,bend-across*.61,tip,shade)
	_tree_tri(low,tip,bend+across*.61,dye)

func _tree_roots(hand:float,phase:float,light:bool) -> void:
	var total:=6 if light else 9
	for i in total:
		var a:=TAU*i/total+.215*sin(i*1.98+phase)
		var out:=_tree_axis(a)
		var cross:=out.cross(Vector3.UP)
		var foot:=out*(3.46+.76*sin(a*2.7+phase))+cross*.36
		var b:=_tree_spine(.205,hand,phase)+out*.59
		var root:=_tree_path(b,b+out*.91+cross*.36-Vector3.UP*2.51,
			foot+Vector3.UP*.85-cross*.73,foot-Vector3.UP*.72,8)
		_tree_limb(root,.68,.102,5 if light else 8,Color("#4b534e"),a)
		if light:continue
		var tail:=_tree_path(root[4],root[4]+out*.72+cross*.32,foot+cross*1.36+Vector3.UP*.36,foot+cross*1.49-Vector3.UP*.56,6)
		_tree_limb(tail,.245,.031,5,Color("#6b7364"),a)
		for j in 5:
			var p:=root[5]+out*(.29+.047*j)
			_tree_leaf(p,Vector3.UP*(.33+.14*sin(j*2.36))+cross*(j-2.)*.18+out*.28,.081,Color("#598577"),j+a)

func _tree_trunk(hand:float,phase:float,light:bool) -> void:
	var sides:=12 if light else 23
	var steps:=16 if light else 28
	var prev:=PackedVector3Array()
	for i in steps+1:
		var t:=float(i)/steps
		var p:=_tree_spine(t,hand,phase)
		var ring:=PackedVector3Array()
		for j in sides:
			ring.append(p+_tree_bole(t,TAU*j/sides,phase))
		if i>0:
			for j in sides:
				var k:=(j+1)%sides
				var tint:=Color("#343e42").lerp(Color("#849894"),.51+.31*sin(j*2.15+phase)+.12*sin(i*.61))
				_tree_face(prev[j],prev[k],ring[k],ring[j],tint)
		prev=ring
	if light:return
	for i in 9:
		var seam:=PackedVector3Array()
		var a:=TAU*i/9.
		for j in 17:
			var t:=j*.043+.008
			var p:=_tree_spine(t,hand,phase)
			var radial:=_tree_bole(t,a+.16*sin(8.*t+phase+a),phase)
			seam.append(p+radial*.987)
			if j in [3,6,9,10]:
				var bark:=p+radial*1.025
				var across:=Vector3.UP.cross(radial).normalized()
				for q in 5:
					var f:=q*1.62+a
					var end:=bark+across*.16*cos(f)+Vector3.UP*.13*sin(f)
					_tree_tri(bark, end, end+across*.087+radial*.045,Color("#648273"))
		_tree_limb(seam,.139,.014,5,Color("#8eaaa8") if i%4==0 else Color("#4c6660"),a)

func _tree_spray(origin:Vector3,aim:Vector3,phase:float,light:bool) -> void:
	var tip:=origin+aim
	var path:=_tree_path(origin,origin+aim*.32+Vector3.UP*.43,tip+Vector3.UP*.55,tip,5)
	_tree_limb(path,.052,.004,3,Color("#475a4d"),phase)
	var tone:=Color("#143d39").lerp(Color("#548874"),.44+.38*cos(phase))
	for j: int in (7 if light else 12):
		var a:=phase+j*2.39
		var point:=path[1+j%5]
		var d:=_tree_axis(a)*(.34+.169*sin(a*1.72))+aim*.15+Vector3.DOWN*(.36+.268*cos(a*.81))
		var tint:=tone.lerp(Color("#b3c5af"),.135+.12*sin(a*3.1))
		_tree_leaf(point,d,.106+.036*sin(a),tint,a)

func _tree_crown(hand:float,phase:float,light:bool,leaves:bool) -> void:
	var n:=6 if light else 9
	for i in n:
		var t:=.32+.655*i/(n-1)
		var a:=phase+i*2.39
		var anchor:=_tree_spine(t,hand,phase)
		var reach:=(4.17+.59*cos(a*3.))*(1.15-.43*t)
		var limb:=_tree_sweep(anchor,a,a*1.73,2.38+.96*sin(a*1.87),reach)
		if not leaves:_tree_limb(limb,.539-.274*t,.039,5 if light else 8,Color("#566763"),a)
		for j: int in (2 if light else 3):
			var angle:=a+(.87 if j%2==0 else -.78)+.27*sin(a+j)
			var fork:=limb[4+j*2]
			var tip:=fork+_tree_axis(angle)*(1.04+.56*sin(angle*1.95))+Vector3.UP*(.33+.63*cos(a+j))
			var frond:=_tree_path(fork,fork+Vector3.UP*.72,tip+Vector3.UP*.62+_tree_axis(a)*.32,tip,6)
			if not leaves:
				_tree_limb(frond,.138,.016,4,Color("#66736b"),angle)
				continue
			for k: int in (2 if light else 4):
				var side:=angle+1.23*sin(2.71*k+angle)
				_tree_spray(frond[3+k],_tree_axis(side)*.849-Vector3.UP*(.262+.442*sin(a+k)),side,light)
		if light or not leaves:continue
		var anchor2:=limb[6]
		var end:=anchor2+Vector3(-.72,-2.62-.91*cos(a*3.),.215)
		var vine:=_tree_path(anchor2,anchor2+Vector3(.32,-1.47,.08),end+Vector3(.146,.45,.24),end,12)
		_tree_limb(vine,.035,.005,4,Color("#748977"),a)
		for j in range(1,12):
			var d:=_tree_axis(j*1.76+a)*.217+Vector3.DOWN*(.31+.092*cos(a+j))
			_tree_leaf(vine[j],d,.079,Color("#689788") if i%3 else Color("#a5c1a8"),j+a)

# Two interleaved rows let adjacent quads share exactly the same colours.
var _bloom_positions := PackedVector3Array()
var _bloom_paints := PackedColorArray()

func _bloom_vertex(p: Vector3, c: Color, glow: float, cols: int, i: int, j: int) -> void:
	if i == 0 and j == 0:
		_bloom_positions.resize(2*cols)
		_bloom_paints.resize(2*cols)
	var now := (i%2)*cols+j
	var last := ((i+1)%2)*cols+j
	_bloom_positions[now] = p
	_bloom_paints[now] = Color(c.r,c.g,c.b,1.-clampf(glow,0.,.99))
	if i>0 and j>0:
		_quad(_bloom_positions[last-1],_bloom_positions[last],_bloom_positions[now],_bloom_positions[now-1],
			_bloom_paints[last-1],_bloom_paints[last],_bloom_paints[now],_bloom_paints[now-1])

func _bloom_tube(points: PackedVector3Array, r0: float, r1: float, c0: Color, c1: Color, n: int, glow: float) -> void:
	var across := Vector3.RIGHT
	for i in points.size():
		var axis := points[maxi(i-1,0)].direction_to(points[mini(i+1,points.size()-1)])
		if absf(across.dot(axis)) > .95:
			across = Vector3.UP if absf(axis.y)<.8 else Vector3.BACK
		across = across.slide(axis).normalized()
		var lateral := axis.cross(across)
		var t := float(i)/(points.size()-1)
		for j in n+1:
			var a := TAU*j/n
			var ridge := .5+.5*cos(a*3.+t*4.)
			var p := points[i]+(across*cos(a)+lateral*sin(a))*lerpf(r0,r1,t)*(1.+.065*ridge)
			_bloom_vertex(p,c0.lerp(c1,t).darkened(.14*ridge),glow*(.35+.65*t),n+1,i,j)

func _bloom_seed(frame: Transform3D, r: Vector3, c: Color, glow: float, sides: int) -> void:
	for i in 6:
		var a := lerpf(-1.554,1.554,i/5.)
		for j in sides+1:
			var b := TAU*j/sides
			var p := Vector3(sin(b)*cos(a),sin(a),cos(b)*cos(a))*r
			_bloom_vertex(frame*p,c.darkened(.21*(1.-sin(a))),glow*(.77+.23*sin(a)),sides+1,i,j)

# Firefly lilies. Their necks bend into a light-seeking axis. The wide outer
# whorl falls away from the narrower, more upright inner one.
func _bloom_neck(t: float, bud: bool) -> Vector3:
	var h := 3.36 if bud else 4.12
	return Vector3(.38*sin(4.88*t)+.64*t*t,h*t-.16,.23*sin(5.1*t)+.42*t*t)

func _bloom_point(kind: int, t: float, s: float, phase: float) -> Vector3:
	# Local +Y along the pistil, +Z out along the blade, X across.
	var open := pow(maxf(.0004,sin(PI*t)),.73)
	var reach := 1.+.085*sin(phase*3.1)
	var width := .49
	var radius := .098+1.79*pow(t,1.34)
	var lift := .66*sin(PI*t*.84)+.28*t-.87*pow(t,4.)
	var twist := .52*t*t*sin(phase*2.7)+.13*sin(PI*t)
	match kind:
		1: # Nacreous inner cup.
			width = .409
			radius = .057+1.26*pow(t,1.52)
			lift = 1.32*sin(t*1.65)-.21*pow(t,5.)
		2: # Recurved sepal.
			width = .194
			radius = .11+1.05*t-.32*pow(t,4.)
			lift = -.057-.83*t*t+.117*sin(PI*t)
			twist += .38*t
		3: # A lance leaf bows under the weight of the soft tip.
			width = .29
			radius = .046+1.21*pow(t,1.31)
			lift = .9*sin(2.59*t)+.38*t-.71*pow(t,4.)
			twist += .59*t
		4: # Bud, the overlaps meet again at the very top.
			width = .244
			radius = .056+.366*open-.038*t
			lift = 1.36*t
			twist = .24*sin(4.*t)
	var edge := absf(s)
	var fan := width*(.039+open*(.71+.56*t))
	var flute := .054*cos(3.14*s*3.+t*1.8)*edge+.11*s*s+.052*exp(-48.*s*s)
	var fold := fan*(flute+.22*edge+.055*edge*edge*sin(16.*t+phase*2.+s))
	var sweep := .149*t*t*sin(phase*2.+.63)+.022*t*sin(8.*t+phase)
	var x := sweep+fan*s*cos(twist)-fold*sin(twist)
	var y := lift*reach+fan*s*sin(twist)+fold*cos(twist)
	if kind == 4:
		x = fan*s*cos(twist)+.046*open
		y = lift+fold*.29
	return Vector3(x,y,radius*reach)

func _bloom_pigment(kind: int, t: float, s: float, phase: float) -> Color:
	var leaf := kind == 2 or kind == 3
	var base := Color("#0c293f") if leaf else Color("#12395a")
	var throat := Color("#287069") if leaf else Color("#54a89e")
	var rim := Color("#74a48b") if leaf else Color("#e6ecda")
	if kind == 1:
		rim = Color("#c3ebc3")
	if kind == 4:
		rim = Color("#a1dbc2")
	var edge := absf(s)
	var pigment := base.lerp(throat,smoothstep(.02,.39,t))
	pigment = pigment.lerp(rim,smoothstep(.25,.87,t+.12*edge))
	pigment = pigment.darkened(.094*(.5+.5*cos(s*10.+2.8*t+phase))+.055*edge)
	var light := Color("#b0dbac") if leaf else Color("#eeffe9")
	return pigment.lerp(light,.36*pow(edge,5.)+.16*exp(-42.*s*s))

func _bloom_blade(frame: Transform3D, kind: int, phase: float, small: bool) -> void:
	var rows := 7 if small else 16 if kind<2 else 11
	var cols := 4 if small else 12 if kind<2 else 8
	for i in rows+1:
		var t := i/float(rows)
		for j in cols+1:
			var s := j*2./cols-1.
			var p := frame*_bloom_point(kind,t,s,phase)
			var glow := (.055 if kind in [2,3] else .18)+.21*pow(absf(s),6.)*t
			_bloom_vertex(p,_bloom_pigment(kind,t,s,phase),glow,cols+1,i,j)
	if small:
		return
	# Ribs stand proud of the blade and fork into fine threads at the edge.
	var spine := PackedVector3Array()
	for i in rows+1:
		var t := i/float(rows)
		spine.append(frame*(_bloom_point(kind,t,0.,phase)+Vector3.UP*.004))
	var ink := Color("#89cda0") if kind in [2,3] else Color("#dcffd0")
	_bloom_tube(spine,.016,.0024,Color("#326877"),ink,4,.45)
	if kind>1:
		return
	for side: float in [-1.,1.]:
		for branch in 3:
			for i in 7:
				var u := i/6.
				var t := .19+.185*branch+.24*u
				for j in 2:
					var s := side*(.83*pow(u,1.42)+(.033 if j else -.033)*(1.-u*.91))
					var p := _bloom_point(kind,t,s,phase)+Vector3.UP*.009
					_bloom_vertex(frame*p,ink,.31,2,i,j)

func _bloom_sculpt(key: String, bud: bool, small: bool) -> void:
	_begin()
	var stem := PackedVector3Array()
	var steps := 9 if small else 20
	for k in steps+1:
		stem.append(_bloom_neck(k/float(steps),bud))
	_bloom_tube(stem,.13,.076,Color("#0c293d"),Color("#478b78"),6 if small else 12,.08)
	for i in (4 if small else 6):
		var basis := Basis(Vector3.UP,2.4*i+.31)*Basis(Vector3.RIGHT,-.061*i)
		var origin := _bloom_neck(.087+.115*i,bud)
		_bloom_blade(Transform3D(basis.scaled(Vector3.ONE*(1.17-.083*i)),origin),3,i*1.73,small)
	var axis := Basis(Vector3.RIGHT,.32 if bud else .78)*Basis(Vector3.BACK,-.13)
	var flower := Transform3D(axis,stem[-1])
	for i in 6:
		var angle := TAU*i/6.
		var turn := Basis(Vector3.UP,angle)
		var scale := .74 if bud else 1.
		_bloom_blade(flower*Transform3D(turn.scaled(Vector3.ONE*scale),Vector3.ZERO),2,angle*1.2,small)
		var spin := Basis(Vector3.UP,angle+.36)
		_bloom_blade(flower*Transform3D(spin,Vector3.ZERO),4 if bud else 0,angle+.36,small)
	if not bud:
		for i in 5:
			var angle := TAU*i/5.+.79
			_bloom_blade(flower*Transform3D(Basis(Vector3.UP,angle),Vector3.ZERO),1,angle,small)
		_bloom_pollen(flower,small)
	else:
		_bloom_seed(flower.translated_local(Vector3.UP*.72),Vector3(.289,.643,.289),Color("#8ce6b8"),.69,10)
	_finish(key,"flower")

func _bloom_pollen(frame: Transform3D, small: bool) -> void:
	var tip := frame.translated_local(Vector3.UP*.51)
	_bloom_seed(tip,Vector3(.284,.46,.284),Color("#74d9b2"),.96,9 if small else 16)
	_bloom_seed(frame.translated_local(Vector3.UP*.899),Vector3(.145,.129,.145),Color("#edffae"),1.87,8)
	var count := 7 if small else 15
	for i in count:
		var a := i*2.39996
		var radial := Vector3(sin(a),0.,cos(a))
		var tangent := Vector3(cos(a),0.,-sin(a))
		var high := 1.01+.35*cos(3.84*i)+.14*sin(a)
		var sweep := .47+.12*cos(3.84*i+.33)
		var filament := PackedVector3Array()
		for k in 7:
			var t := k/6.
			var p := Vector3.UP*(.1+high*t)+radial*(.092+sweep*t*t)+tangent*(.098*sin(3.89*t))
			filament.append(frame*p)
		var glow := 1.04+.48*sin(1.71*i)
		var seed := Color("#a2edbd").lerp(Color("#f4ffae"),.5+.5*cos(a*3.1))
		_bloom_tube(filament,.026,.012,Color("#22645e"),seed,3 if small else 5,.52)
		var pose := Transform3D(frame.basis*Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,.75),filament[-1])
		_bloom_seed(pose,Vector3(.056,.097,.05),seed,glow,4 if small else 7)

func _bloom_plant(key: String, x: float, z: float, yaw: float, size: float) -> void:
	_put(key,Vector3(x,_ground(x,z),z),yaw,size)

func _bloom_build() -> void:
	_bloom_sculpt("FireflyLily",false,false)
	_bloom_sculpt("ClosedLily",true,false)
	_bloom_sculpt("DewLily",false,true)
	# Tilt the blooms toward the meadow. Keep the distant view open between
	# the two tall stands and leave a smaller, lower grouping by the bank.
	_bloom_plant("FireflyLily",-9.32,-11.25,.64,1.11)
	_bloom_plant("FireflyLily",12.35,-7.5,-1.11,.96)
	_bloom_plant("FireflyLily",-14.85,2.4,1.59,.87)
	_bloom_plant("FireflyLily",-10.8,-8.6,1.4,.51)
	_bloom_plant("FireflyLily",13.7,-4.5,-1.69,.55)
	var rng := RandomNumberGenerator.new()
	rng.seed = 974383
	for bank: Vector2 in [Vector2(-9.32,-11.25),Vector2(12.35,-7.5),Vector2(-14.85,2.4)]:
		for side: float in [-1.,1.]:
			var p := bank+bank.orthogonal().normalized()*side*1.35
			_bloom_plant("ClosedLily",p.x,p.y,rng.randf_range(-PI,PI),rng.randf_range(.43,.75))
	for patch: Vector2 in [Vector2(-6.8,-4.1),Vector2(7.5,-1.8),Vector2(-5.3,4.7),Vector2(5.8,5.4),Vector2(-8.5,.9),Vector2(6.6,-7.2)]:
		for j in 5:
			var p := patch+Vector2.RIGHT.rotated(j*2.39996)*sqrt(float(j))*.29
			_bloom_plant("DewLily",p.x,p.y,rng.randf_range(-PI,PI),rng.randf_range(.062,.132))

# The fallow deer face local +X. Each section describes sagittal and lateral
# radii independently, so the withers, hocks and jaw can taper in profile.

func _fauna_tube(path: Array, widths: Array, pelt: Color, n: int = 7, underside: Color = Color.TRANSPARENT, side: Vector3 = Vector3.BACK) -> void:
	var ids := PackedInt32Array()
	for i in path.size():
		var a := maxi(0,i-1)
		var b := mini(path.size()-1,i+1)
		var d: Vector3 = path[b]-path[a]
		var along := d.normalized()
		var up := side.cross(along).normalized()
		if up.length_squared()<.5:up=Vector3.RIGHT.cross(along).normalized()
		var lateral := along.cross(up)
		var r: Vector2 = widths[i] if widths[i] is Vector2 else Vector2.ONE*float(widths[i])
		var ra: Vector2 = widths[a] if widths[a] is Vector2 else Vector2.ONE*float(widths[a])
		var rb: Vector2 = widths[b] if widths[b] is Vector2 else Vector2.ONE*float(widths[b])
		for j in n:
			var angle := TAU*j/n
			var h := cos(angle)
			var w := sin(angle)
			var slope := ((rb.x-ra.x)*h*h+(rb.y-ra.y)*w*w)/maxf(.001,d.length())
			var norm := ((up*h/r.x+lateral*w/r.y).normalized()-along*slope).normalized()
			var c := pelt if underside.a==0. else pelt.lerp(underside,smoothstep(.22,.96,-h))
			ids.append(_v(path[i]+up*r.x*h+lateral*r.y*w,norm,c.darkened(.055*(1.-absf(w)))))
		if i==0:continue
		for j in n:
			var k := (i-1)*n+j
			var l := (i-1)*n+(j+1)%n
			_idx(ids[k],ids[k+n],ids[l+n])
			_idx(ids[k],ids[l+n],ids[l])

func _fauna_bead(p: Vector3, r: Vector3, c: Color, n: int = 6) -> void:
	var x := Vector3.RIGHT*r.x
	var yz := Vector2(r.y,r.z)
	_fauna_tube([p-x,p-x*.55,p+x*.38,p+x],[.0005,yz*.89,yz,.0005],c,n)

func _fauna_legs(s: float, rest: bool, grazing: bool, coat: Color) -> void:
	var hoof := Color("242926")
	var sock := Color("514d40")
	var f := .43+s*(.138 if grazing else .047)
	var h := -.43-s*.071
	var z := s*.117
	if rest:
		_fauna_tube([Vector3(-.44,.86,z),Vector3(-.37,.68,z*1.25),Vector3(-.22,.58,z*1.3),Vector3(-.44,.55,z*1.37),Vector3(-.16,.54,z*1.35)], [.108,Vector2(.16,.103),.088,.055,.033],coat,9)
		_fauna_tube([Vector3(.34,.92,z),Vector3(.32,.68,z),Vector3(.69,.538,z*1.14),Vector3(.43,.518,z*1.43),Vector3(.18,.521,z*1.32)], [.088,.073,.042,.032,.024],coat,8)
		_fauna_bead(Vector3(.143,.52,z*1.32),Vector3(.071,.032,.033),hoof)
		return
	# Upper thigh slopes forward to the stifle, then back to the hock.
	_fauna_tube([Vector3(-.455,1.005,z*.73),Vector3(-.438,.899,z*.84),Vector3(-.423,.763,z),Vector3(-.347,.611,z),Vector3(-.438,.507,z),Vector3(h-.113,.337,z*1.1),Vector3(h-.1,.292,z*1.1)], [.048,Vector2(.143,.098),Vector2(.164,.106),Vector2(.097,.075),.052,.036,.022],coat,10)
	_fauna_tube([Vector3(.34,1.025,z*.69),Vector3(.387,.882,z*.92),Vector3(.334,.683,z),Vector3(.355,.563,z),Vector3((f+.35)*.5,.455,z),Vector3(f,.339,z),Vector3(f,.299,z)], [.043,Vector2(.114,.083),Vector2(.094,.071),.051,.034,.035,.021],coat,9)
	for x: float in [f,h-.11]:
		var shift := .023 if x>0 else .046
		var zz := z if x>0 else z*1.1
		var foot := Vector3(x+shift,.088,zz)
		_fauna_tube([Vector3(x,.358,zz),Vector3(x,.307,zz),Vector3(x+shift*.6,.17,zz),foot,foot+Vector3(.018,-.033,0)], [.029,.026,.018,.026,.02],sock)
		for toe: float in [-.013,.013]:
			_fauna_tube([foot+Vector3(.009,-.013,toe),foot+Vector3(.021,-.043,toe),foot+Vector3(.024,-.079,toe),foot+Vector3(.024,-.081,toe)], [Vector2(.022,.012),Vector2(.039,.015),Vector2(.048,.014),.001],hoof,6)

func _fauna_crown(p: Vector3, s: float) -> void:
	var horn := Color("928973")
	var frost := Color("d8d8c3")
	var outward := Vector3.BACK*s
	var root := p+outward*.056
	var brow := root+Vector3(.013,.113,.054*s)
	var fork := root+Vector3(-.054,.224,.175*s)
	var palm := root+Vector3(-.19,.385,.295*s)
	_fauna_tube([root,brow,fork,palm+Vector3(.071,-.046,-.024*s),palm,palm+Vector3(-.058,.062,.032*s),palm+Vector3(-.142,.122,.037*s)],[.027,.023,.02,Vector2(.046,.016),Vector2(.079,.014),Vector2(.057,.009),.001],horn,10,frost)
	_fauna_tube([brow,brow+Vector3(.083,.066,.029*s),brow+Vector3(.123,.167,.033*s)],[.016,.01,.001],frost)
	_fauna_tube([fork,fork+Vector3(.041,.094,.045*s),fork+Vector3(.045,.182,.056*s)],[.016,.01,.001],horn)
	for i in 4:
		var base := palm+Vector3(.052-.041*i,-.041+.031*i,.012*i*s)
		_fauna_tube([base,base+Vector3(.019-.015*i,.079,.011*s),base+Vector3(.018-.031*i,.156-.018*i+.011*s,.002*s)],[.023,.014,.001],frost)

func _fauna_deer(pose: int) -> void:
	_begin()
	var buck := pose==0
	var down := pose==1
	var rest := pose==2
	var coat: Color = [Color("756d58"),Color("958468"),Color("827b68")][pose]
	var pale := Color("cdcbb3")
	var dark := Color("3c4038")
	var ink := Color("101917")
	var back := [Vector3(-.632,.841,0),Vector3(-.56,.86,0),Vector3(-.42,.845,0),Vector3(-.255,.829,0),Vector3(-.095,.804,0),Vector3(.112,.796,0),Vector3(.297,.824,0),Vector3(.398,.852,0),Vector3(.512,.851,0),Vector3(.573,.832,0)]
	var r := [Vector2(.075,.067),Vector2(.159,.141),Vector2(.198,.19),Vector2(.165,.154),Vector2(.19,.178),Vector2(.227,.197),Vector2(.228,.18),Vector2(.179,.171),Vector2(.147,.127),Vector2(.05,.061)]
	_fauna_tube(back,r,coat,16,pale)
	_fauna_tube([Vector3(-.52,1,0),Vector3(-.643,.933,0),Vector3(-.672,.787,0),Vector3(-.665,.728,.023)], [.028,.045,.033,.001],dark,8,pale)
	_fauna_tube([Vector3(-.603,.899,0),Vector3(-.632,.845,0),Vector3(-.613,.738,0)],[.072,Vector2(.048,.104),.023],pale)
	var head := Vector3(.637,1.376,0) if not down else Vector3(.928,.367,0)
	var bend := Vector3(.54,1.114,0) if not down else Vector3(.769,.65,0)
	var bulk := 1.15 if buck else 1.
	_fauna_tube([Vector3(.29,.855,0),Vector3(.462,.904,0),bend,bend.lerp(head,.57),head],[.155,Vector2(.159,.127)*bulk,Vector2(.127,.094)*bulk,Vector2(.095,.075)*bulk,.078],coat.darkened(.13 if buck else .03),13,pale)
	var snout := Vector3.RIGHT.rotated(Vector3.BACK,-1.23 if down else -.47)
	var top := Vector3(-snout.y,snout.x,0)
	var nose := head+snout*.321
	_fauna_tube([head-snout*.058,head,head+snout*.09,head+snout*.162,head+snout*.25,nose],[.043,Vector2(.104,.09),Vector2(.105,.083),Vector2(.074,.067),Vector2(.056,.05),Vector2(.046,.047)],coat,12,pale)
	_fauna_tube([nose-snout*.016,nose+snout*.009,nose+snout*.033],[.04,Vector2(.048,.051),.015],ink,9)
	for s: float in [-1.,1.]:
		_fauna_legs(s,rest,down,coat)
		var lat := Vector3.BACK*s
		var ear := head+lat*.05+top*.046
		var tip := ear+Vector3(-.103,.078+.035*s,.158*s)
		_fauna_tube([ear,ear.lerp(tip,.42),ear.lerp(tip,.74),tip],[.019,Vector2(.049,.021),Vector2(.038,.017),.001],coat,8,pale,Vector3.RIGHT)
		_fauna_tube([ear.lerp(tip,.16)+Vector3.RIGHT*.016,ear.lerp(tip,.54)+Vector3.RIGHT*.02,tip+Vector3.RIGHT*.002],[.004,Vector2(.031,.005),.001],dark,6,Color.TRANSPARENT,Vector3.RIGHT)
		var eye := head+snout*.115+top*.027+lat*.075
		_fauna_bead(eye,Vector3(.025,.018,.012),ink,8)
		_fauna_bead(eye+lat*.011+Vector3(.005,.005,0),Vector3.ONE*.004,pale)
		_fauna_tube([eye-snout*.041+top*.013,eye+top*.023,eye+snout*.064+top*.007-lat*.015],[.003,.009,.001],pale,5)
		_fauna_tube([nose-snout*.097+lat*.043-top*.027,nose+lat*.044-top*.018,nose+snout*.018+lat*.025-top*.023],[.001,.005,.002],dark,5)
		if buck:_fauna_crown(head+top*.07,s)
		# Two broken rows follow the actual rib cage, avoiding a regular dot grid.
		for j in 17:
			var section := 2+j%5
			var w := .18+.61*fmod(j*.617,1.)
			var mid: Vector3 = back[section].lerp(back[section+1],w)
			var radius: Vector2 = r[section].lerp(r[section+1],w)
			var a := .58+floorf(float(j)/5.)*.274+.087*sin(float(j)*1.37)
			var loc := mid+Vector3(0,radius.x*cos(a),s*radius.y*sin(a))
			_fauna_bead(loc,Vector3(.022,.012,.009)*(.8+.24*cos(j*2.35)),coat.lerp(pale,.51),4)
	_finish("Fallow%d"%pose,"beast")

func _fauna_wings() -> void:
	_begin()
	_fauna_tube([Vector3(0,0,-.045),Vector3(0,0,-.017),Vector3(0,0,.011),Vector3(0,0,.068)],[.001,.008,.006,.001],Color("162632"),6,Color.TRANSPARENT,Vector3.RIGHT)
	for s: float in [-1.,1.]:
		_fauna_tube([Vector3(0,0,-.031),Vector3(.013*s,.014,-.056),Vector3(.024*s,.018,-.068)],[.0013,.0007,.0014],Color("182d32"),4)
		var border := [Vector2(.05,.01),Vector2(.18,-.34),Vector2(.64,-.64),Vector2(.93,-.7),Vector2(1.,-.66),Vector2(.98,-.38),Vector2(.91,-.21),Vector2(.93,-.17),Vector2(.84,-.044),Vector2(.84,.018),Vector2(.66,.144),Vector2(.72,.235),Vector2(.64,.36),Vector2(.69,.64),Vector2(.57,.423),Vector2(.49,.48),Vector2(.406,.807),Vector2(.361,.854),Vector2(.352,.536),Vector2(.247,.529),Vector2(.143,.45),Vector2(.028,.114)]
		var center := Vector3(.055*s,0.,.012)*.1
		var rings := [.0,.26,.68,.78,.85,.96,1.]
		for i in border.size()-1:
			var a: Vector2 = border[i]
			var b: Vector2 = border[i+1]
			var shades := [Color("101c2a"),Color("175085"),Color("1b7fac"),Color("1e5362"),Color("7cbca6") if i%3==0 else Color("194959"),Color("0d2038"),Color("427079")]
			var pa := Vector3(a.x*s,.06*sin(a.y*6.),a.y)*.101
			var pb := Vector3(b.x*s,.06*sin(b.y*6.),b.y)*.101
			_tri(center,center.lerp(pa,.26),center.lerp(pb,.26),shades[0],shades[1],shades[1])
			for k in range(1,6):
				_quad(center.lerp(pa,rings[k]),center.lerp(pa,rings[k+1]),center.lerp(pb,rings[k+1]),center.lerp(pb,rings[k]),shades[k],shades[k+1],shades[k+1],shades[k])
			if i%2==0:
				_fauna_tube([center,center.lerp(pa,.68),pa],[.0015,.00083,.0002],Color("0f3346"),3)
	_finish("TideSwallowtail","butterfly")

func _fauna_build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=451009
	var places := [Vector2(6.6,-4.),Vector2(8.4,-5.),Vector2(-8.,-6.)]
	for i in 3:
		var p: Vector2 = places[i]
		_fauna_deer(i)
		var size: float = [1.13,.97,1.01][i]
		var at := Vector3(p.x,_ground(p.x,p.y)-(.493*size if i==2 else .009),p.y)
		_put("Fallow%d"%i,at,[-2.67,-1.03,-.57][i],size)
	_fauna_wings()
	var glades := [Vector2(-5.84,-4.32),Vector2(-3.71,.14),Vector2(4.5,-2.59),Vector2(7.46,-6.76),Vector2(2.56,2.38)]
	for i in 30:
		var patch: Vector2 = glades[i%glades.size()]
		patch+=Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*1.61
		var place := Vector3(patch.x,_ground(patch.x,patch.y)+rng.randf_range(.36,1.37),patch.y)
		_put("TideSwallowtail",place,TAU*rng.randf(),rng.randf_range(.52,.96))
