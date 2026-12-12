extends Node3D

# Two small wind-pruned trees frame the court. Everything, including the
# hanging lights and drifting seeds, shares a single indexed surface.
const SHADE := Color("#233849")
const LICHEN := Color("#4c7276")
const BARK := Color("#7d9499")
const ASH := Color("#acc1bf")
const MOSS := Color("#356963")
const SURF := Color("#6aaca0")
const ICE := Color("#8abfcf")
const LAMP := Color("#ffeacc")
const MIST := Color("#a4f3e5")
enum { WOOD, LEAF, STONE, GLASS, SEED }
static var grove: ArrayMesh
var tool: SurfaceTool
var count := 0

func _ready() -> void:
	if grove==null:
		tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tree(Vector3(8.19,-.06,-8.43),1.)
		_tree(Vector3(-8.19,-.06,-8.43),-1.)
		tool.generate_normals()
		tool.set_material(_breeze())
		grove=tool.commit()
		tool=null
	var part:=MeshInstance3D.new()
	part.name="WindwardGarden"
	part.mesh=grove
	part.extra_cull_margin=.72
	add_child(part)

func _v(p: Vector3, dye: Color, kind: int, weight:=0., phase:=0.) -> void:
	tool.set_color(dye.srgb_to_linear())
	tool.set_uv(Vector2(kind,weight))
	tool.set_uv2(Vector2(phase,0.))
	tool.add_vertex(p)
	count+=1

func _join(width: int, ring:=true) -> void:
	var start:=count-2*width
	for i: int in (width if ring else width-1):
		var a:=start+i
		var b:=start+(i+1)%width
		tool.add_index(a)
		tool.add_index(b)
		tool.add_index(b+width)
		tool.add_index(a)
		tool.add_index(b+width)
		tool.add_index(a+width)

func _curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, steps: int) -> PackedVector3Array:
	var path:=PackedVector3Array()
	for i in steps+1:path.append(a.bezier_interpolate(b,c,d,float(i)/steps))
	return path

# Carry the previous cross section along each limb. The silver striations
# spiral with the growth of the wood, fading as the branches taper away.
func _branch(path: PackedVector3Array, wide: float, narrow: float, dye: Color, sides:=6) -> void:
	var guide:=Vector3.BACK
	for i in path.size():
		var t:=float(i)/(path.size()-1)
		var d:=path[maxi(i-1,0)].direction_to(path[mini(i+1,path.size()-1)])
		if absf(guide.dot(d))>.97:guide=Vector3.RIGHT if absf(d.x)<.75 else Vector3.UP
		var u:=d.cross(guide).normalized()
		guide=u.cross(d)
		var r:=lerpf(wide,narrow,t)*(1.+.065*sin(t*16.))
		for k in sides:
			var a:=TAU*k/sides
			var turn:=a+t*1.35
			var ridge:=sin(3.*a+.4*t)+.32*sin(5.*a+.8*t)
			var p:=path[i]+r*(1.+.126*ridge)*(cos(turn)*u+sin(turn)*guide)
			var bark:=dye.lerp(SHADE,.33-.224*ridge).lerp(ASH,.28*maxf(0.,ridge))
			_v(p,bark,WOOD)
		if i>0:_join(sides)

func _bud(at: Vector3, scale3: Vector3, dye: Color, kind: int, phase:=0.) -> void:
	var sides:=5 if kind==SEED else 9
	var steps:=2 if kind==SEED else 5
	for j in steps+1:
		var t:=float(j)/steps
		var y:=-cos(PI*t)
		var r:=maxf(.008,sin(PI*t))
		for k in sides:
			var a:=TAU*k/sides
			var profile:=r
			var color:=dye
			if kind==STONE:
				profile*=1.+.13*sin(3.*a+phase)+.095*cos(a*5.+t)
				color=SHADE.lerp(dye,.19+.76*t)
			elif kind==GLASS:
				profile*=1.-.35*y
			var point:=at+Vector3(cos(a)*profile,y,sin(a)*profile)*scale3
			_v(point,color,kind,t,phase)
		if j>0:_join(sides)

# Fold the blades around a raised, pale midrib. Give the outer half of
# each leaf a separate flutter while keeping the petiole on its twig.
func _blade(at: Vector3, reach: Vector3, width: float, phase: float, tint: Color) -> void:
	var axis:=reach.normalized()
	var across:=axis.cross(Vector3.BACK)
	if across.length_squared()<.07:across=axis.cross(Vector3.UP)
	across=across.normalized().rotated(axis,.94*sin(phase))
	var normal:=across.cross(axis)
	for i in 4:
		var t:=i/3.
		var w:=maxf(.012,sin(PI*t))*width
		var p:=at+reach*t+normal*w*.84+Vector3.UP*(.048*sin(PI*t))
		_v(p-across*w,tint.lerp(SHADE,.38),LEAF,t,phase)
		_v(p+normal*w*.4,tint.lerp(ASH,.28),LEAF,t,phase)
		_v(p+across*w,tint.lerp(SURF,.23),LEAF,t,phase)
		if i>0:_join(3,false)

func _spray(at: Vector3, reach: Vector3, phase: float, hanging: bool) -> void:
	var path:=_curve(at,at+reach*.31+Vector3.UP*.135,at+reach*.7+Vector3.RIGHT*.054,at+reach,8)
	_branch(path,.018,.002,LICHEN,4)
	for i in range(2,9):
		var f:=phase+i*2.39
		var length:=.142+.058*cos(phase+i*.87)
		var d:=Vector3(sin(f)*.96-.55,-.9 if hanging else .52,cos(f)*.97)
		d.y+=.36*cos(f*1.4)
		var tint:=MOSS.lerp(ICE,.48+.46*sin(f*1.85))
		_blade(path[i],d*length,.038+.015*sin(f),f,tint)

func _lantern(anchor: Vector3, drop: float) -> void:
	var p:=anchor+Vector3(-.085,-drop,.015)
	_branch(_curve(anchor,anchor+Vector3(-.09,-drop*.41,.05),p+Vector3.UP*.25,p+Vector3.UP*.105,7),.013,.008,ASH,5)
	_bud(p,Vector3(.095,.159,.095),LAMP,GLASS)
	_bud(p+Vector3.UP*.136,Vector3(.052,.057,.052),LICHEN,WOOD)
	for i in 4:
		var a:=i*PI*.5+.32
		var edge:=Vector3(.155*cos(a),0.,.155*sin(a))
		_branch(_curve(p+Vector3.UP*.147,p+edge+Vector3.UP*.088,p+edge-Vector3.UP*.129,p-Vector3.UP*.163,8),.009,.005,BARK,4)
	_bud(p-Vector3.UP*.199,Vector3(.023,.042,.023),MIST,GLASS)

func _roots(base: Vector3, side: float) -> void:
	var inward:=-base.normalized()
	var across:=inward.cross(Vector3.UP)
	_bud(base,Vector3(.548,.193,.484),LICHEN,STONE,side)
	for i in 12:
		var a:=i*2.39+side
		var ray:=inward*cos(a)+across*sin(a)
		var r:=.56+.33*maxf(0.,cos(a))+.15*sin(i*1.72)
		var p:=base+ray*r
		var size:=.119+.084*cos(2.62*i)
		_bud(p,Vector3(size*1.43,size*.86,size),BARK if i%3==0 else LICHEN,STONE,a)
		if i%2==0:
			_branch(_curve(base+Vector3.UP*.56,base+ray*.19+Vector3.UP*.16,
				p+Vector3.UP*.128+across*.16,p+ray*.205-Vector3.UP*.055,8),.142,.011,LICHEN,7)
		if i%3!=1:
			for k in 6:
				var f:=a+k*2.1
				var d:=Vector3(.18*cos(f)-.054,.211+.147*sin(f*.67),.166*sin(f))
				_blade(p+Vector3.UP*.048,d,.037,f,MOSS.lerp(SURF,.54+.4*sin(f)))
	# A broken seam of pebbles on the inward side of the paving.
	for i in 11:
		var p:=base+inward*(.85+.22*sin(i*1.17))+across*(i*.188-.94)
		var r:=.055+.034*cos(i*2.6)
		_bud(p,Vector3(1.46*r,.72*r,r),BARK,STONE,float(i))

func _tree(base: Vector3, side: float) -> void:
	_roots(base,side)
	var h:=3.96 if side>0. else 3.35
	var trunk:=_curve(base-Vector3.UP*.075,base+Vector3(.78*side,1.52,.38),
		base+Vector3(-.84*side,h*.68,-.46),base+Vector3(-.49,h,.13),19)
	_branch(trunk,.267,.035,BARK,13)
	for j in 3:
		var line:=PackedVector3Array()
		for i in 18:
			var a:=j*TAU/3.+i*.334
			line.append(trunk[i]+Vector3(cos(a),0.,sin(a))*(.245-.011*i))
		_branch(line,.102,.016,ASH if j==1 else LICHEN,7)
	# Opposing forks, combed by the same wind. Preserve the open space
	# around the suspended pearl on the lower western tree.
	for j in 8:
		var start:=trunk[7+j*3%13]
		var phase:=j*2.4+side*.73
		var pull:=-1. if j%2==0 else 1.
		var size:=.91+.43*cos(j*1.73)+.21*side
		var end:=start+Vector3(pull*size-.39,.59+.38*sin(phase),.83*cos(phase))
		var limb:=_curve(start,start+Vector3(.65*pull,.18,.2*cos(phase)),
			end+Vector3(.27,.29,.26*sin(phase)),end,10)
		_branch(limb,.084-.004*j,.008,BARK,7)
		var fork:=limb[6]
		var tip:=fork+Vector3(-.32+.34*pull,.38+.24*sin(j*2.1),-.58*cos(phase))
		_branch(_curve(fork,fork+Vector3(0.,.27,.09),tip+Vector3(.29,.06,.03),tip,7),.032,.004,ASH,5)
		_spray(tip,Vector3(-.47,.05,.22*sin(phase)),phase,false)
		_spray(limb[8],Vector3(-.28,-.48-.24*sin(phase),.13*cos(phase)),phase+.7,true)
		_spray(end,Vector3(-.464,-.267,.2*sin(phase)),phase+2.,true)
		if j in [0,5]:
			_lantern(limb[7],.57 if j==0 else .87)
		if j%3==1:
			var vine:=_curve(fork,fork+Vector3(.16,-.51,0.),fork+Vector3(-.33,-.74,.19),
				fork+Vector3(-.39,-1.15,.095),12)
			_branch(vine,.017,.002,LICHEN,5)
			for k in range(3,12,2):
				_blade(vine[k],Vector3(-.13+.14*cos(k*1.94),-.189,.1*sin(k)),.045,phase+k,SURF)
	_spray(trunk[19],Vector3(-.49,.18,.25),side,false)
	for i in 26:
		var a:=i*2.39+.72*side
		var p:=base+Vector3(cos(a)*1.43-.78*side,.39+fmod(i*1.618,3.43),sin(a)*1.27+.54)
		_bud(p,Vector3.ONE*(.011+.005*sin(a*2.2)),MIST,SEED,a)

func _breeze() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D bark : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wood;
varying float life_glow;
void vertex() {
	wood=VERTEX;
	float t = TIME*.91;
	float phase = UV2.x;
	float gust = sin(t + VERTEX.x*.59 - .86*VERTEX.y + .47*VERTEX.z);
	float crown = smoothstep(.44,4.,VERTEX.y);
	VERTEX.x += crown*(.067*gust + .026*sin(1.96*t-VERTEX.y));
	VERTEX.z += crown*.037*sin(.82*t+VERTEX.x*.58);
	life_glow = .0;
	if (UV.x > 3.5) {
		VERTEX += vec3(.43*cos(t*.62+phase),.245*sin(t*.71+phase*1.73),.16*sin(t+phase));
		life_glow = .0;
	} else if (UV.x > 2.5) {
		life_glow = .31;
	} else if (UV.x > .5 && UV.x < 1.5) {
		float flutter = sin(2.79*t+phase) + gust;
		VERTEX += vec3(-.019,.012,.023)*flutter*UV.y*UV.y;
		life_glow = .035;
	}
}
void fragment() {
	if (UV.x>3.5) discard;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float rim = pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	float pit=texture(bark,vec2(wood.x*.84+wood.z*.67,wood.y*.32)).r;
	float moss=texture(bark,wood.xz*.78+wood.y*vec2(.11,.47)).g;
	vec3 pigment=COLOR.rgb*(.49+.91*pit+.61*moss);
	if (UV.x<.5) pigment=mix(pigment,vec3(.043,.081,.064),smoothstep(.28,.39,moss)*(1.-smoothstep(.27,1.56,wood.y)));
	NORMAL = n;
	ALBEDO = pigment;
	ROUGHNESS = UV.x < .5 ? .47 : .62;
	METALLIC = UV.x < .5 ? .26 : .04;
	EMISSION = pigment*(life_glow+.034+rim*.24);
}
"""
	mat.set_shader_parameter("bark",preload("res://art/ossuary_limestone.webp"))
	return mat
