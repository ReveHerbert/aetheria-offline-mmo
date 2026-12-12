extends Node3D

# Close to the ground the patina follows the grain of cast metal. The six
# suspended pieces lean backwards slightly so their faces read from above.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const V:=Vector3(0.,.96,-.28)
const N:=Vector3(0.,.28,.96)
const HEART:=Vector3(0.,1.128,0.)
const TONES:=[Color("#85dafa"),Color("#98dc78"),Color("#ffc276"),
	Color("#b5baff"),Color("#46e8cf"),Color("#f9d96e")]
const NAMES:=["RimeStar","FirstSeed","SummitSun","MoonPearl","TwinnedCurrent","LanternMoth"]
const DARK:=Color("#453b2f")
const BRASS:=Color("#ac814b")
const GILT:=Color("#e4bf79")
const GREEN:=Color("#315b57")
const PALE:=Color("#dce4dc")
enum {CAST, ENAMEL, GEM, SCRIPTURE, IVORY}
static var _base:ArrayMesh
static var _relics:={}
static var _finishes:={}
static var _shader:Shader
var _gate:=3
var _phase:=0
var _pedestal:MeshInstance3D
var _token:MeshInstance3D
var _floating:=false
var _p:=PackedVector3Array()
var _n:=PackedVector3Array()
var _c:=PackedColorArray()
var _uv:=PackedVector2Array()
var _i:=PackedInt32Array()

func configure(gate:int,stage:int)->void:
	_gate=clampi(gate,3,8)
	if _token:_choose()
	set_stage(stage)

func set_stage(stage:int)->void:
	_phase=clampi(stage,0,2)
	if not _token:return
	var key:=_gate*3+_phase
	if not _finishes.has(key):
		var mat:=ShaderMaterial.new()
		if not _shader:
			_shader=Shader.new()
			_shader.code=FINISH
		mat.shader=_shader
		mat.set_shader_parameter("tint",TONES[_gate-3])
		mat.set_shader_parameter("phase",_phase)
		_finishes[key]=mat
	_pedestal.material_override=_finishes[key]
	_token.material_override=_finishes[key]
	_token.visible=_phase!=2

func _ready()->void:
	if not _base:
		_plinth()
		_base=_commit()
	_pedestal=_piece()
	_pedestal.name="BrazenCradle"
	_pedestal.mesh=_base
	_token=_piece()
	_choose()
	set_stage(_phase)

func _piece()->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin=.066
	add_child(m)
	return m

func _choose()->void:
	_token.name=NAMES[_gate-3]
	if not _relics.has(_gate):
		_floating=true
		match _gate:
			3:_snowflake()
			4:_seed()
			5:_peaks()
			6:_pearl()
			7:_river()
			8:_moth()
		_relics[_gate]=_commit()
	_token.mesh=_relics[_gate]

func _commit()->ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_p
	data[Mesh.ARRAY_NORMAL]=_n
	data[Mesh.ARRAY_COLOR]=_c
	data[Mesh.ARRAY_TEX_UV]=_uv
	data[Mesh.ARRAY_INDEX]=_i
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	_p=PackedVector3Array()
	_n=PackedVector3Array()
	_c=PackedColorArray()
	_uv=PackedVector2Array()
	_i=PackedInt32Array()
	return mesh

func _v(p:Vector3,n:Vector3,c:Color,k:int)->void:
	_p.append(p)
	_n.append(n)
	_c.append(c)
	_uv.append(Vector2(float(k),float(_floating)))

func _tri(a:int,b:int,c:int)->void:
	_i.append(a)
	_i.append(b)
	_i.append(c)

func _face(a:Vector3,b:Vector3,c:Vector3,dye:Color,k:int)->void:
	var n:=(b-a).cross(c-a).normalized()
	var j:=_p.size()
	for q:Vector3 in [a,b,c]:_v(q,n,dye,k)
	_tri(j,j+2,j+1)

func _join(first:int,count:int)->void:
	for j in count:
		var a:=first+j
		var b:=first+(j+1)%count
		_tri(a,b,a-count)
		_tri(a-count,b,b-count)

func _stroke(path:PackedVector3Array,r:float,c:Color,k:=CAST,end:=-1.,sides:=6)->void:
	var frame:=Z if absf(path[0].direction_to(path[1]).z)<.85 else X
	for j in path.size():
		var along:=path[maxi(j-1,0)].direction_to(path[mini(j+1,path.size()-1)])
		frame=frame.slide(along).normalized()
		var side:=frame.cross(along)
		var first:=_p.size()
		var radius:=r if end<0. else lerpf(r,end,float(j)/(path.size()-1))
		for i in sides:
			var a:=TAU*i/sides
			var normal:=side*cos(a)+frame*sin(a)
			_v(path[j]+normal*radius,normal,c,k)
		if j:_join(first,sides)

func _arc(p:Vector3,u:Vector3,v:Vector3,r:float,gauge:float,c:Color,k:=CAST,a:=0.,b:=TAU,steps:=34)->void:
	var path:=PackedVector3Array()
	for i in steps+1:
		var t:=lerpf(a,b,float(i)/steps)
		path.append(p+(u*cos(t)+v*sin(t))*r)
	_stroke(path,gauge,c,k)

func _gem(p:Vector3,axis:Vector3,r:float,length:float,c:Color,k:=GEM,sides:=7)->void:
	var u:=axis.cross(X if absf(axis.x)<.8 else Z).normalized()
	var v:=u.cross(axis)
	for j in sides:
		var a:=TAU*j/sides
		var b:=TAU*(j+1)/sides
		var first:=p+r*(u*cos(a)+v*sin(a))
		var last:=p+r*(u*cos(b)+v*sin(b))
		_face(p+axis*length,first,last,c,k)
		_face(p-axis*length,last,first,c.darkened(.17),k)

func _orb(p:Vector3,r:float,c:Color,k:=GEM,sides:=12)->void:
	var first:=_p.size()
	_v(p-Y*r,-Y,c,k)
	for j in range(1,8):
		var h:=PI*(j/8.-.5)
		var start:=_p.size()
		for i in sides:
			var a:=TAU*i/sides
			var d:=(X*cos(a)+Z*sin(a))*cos(h)+Y*sin(h)
			_v(p+r*d,d,c,k)
		if j>1:_join(start,sides)
	var top:=_p.size()
	_v(p+Y*r,Y,c,k)
	for i in sides:
		var j:=(i+1)%sides
		_tri(first,first+1+i,first+1+j)
		_tri(top,top-sides+j,top-sides+i)

func _leaf(a:Vector3,b:Vector3,c:Vector3,wide:float,dye:Color,normal:=N)->void:
	var rib:=PackedVector3Array()
	var left:=a
	var right:=a
	for j in 10:
		var t:=j/9.
		var at:=a.lerp(b,t).lerp(b.lerp(c,t),t)
		var tangent:=(b-a).lerp(c-b,t).normalized()
		var weight:=wide*sin(t*PI)
		var across:=normal.cross(tangent).normalized()*weight
		var ridge:=at+normal*(weight*.46)
		if j:
			if j>1:
				_face(left,rib[-1],ridge,dye,ENAMEL)
				_face(right,ridge,rib[-1],dye.darkened(.14),ENAMEL)
			if j<9:
				_face(left,ridge,at-across,dye,ENAMEL)
				_face(right,at+across,ridge,dye.darkened(.14),ENAMEL)
		rib.append(ridge)
		left=at-across
		right=at+across
	_stroke(rib,.008,GILT,CAST,.002)

func _plinth()->void:
	# Turned brass foot, dark enamel waist and fluted scallop bowl.
	var shape:=[Vector2(.432,.004),Vector2(.461,.041),Vector2(.442,.078),Vector2(.35,.099),
		Vector2(.338,.136),Vector2(.291,.164),Vector2(.192,.24),Vector2(.146,.351),
		Vector2(.163,.443),Vector2(.273,.502),Vector2(.38,.548),Vector2(.403,.597),
		Vector2(.377,.631),Vector2(.334,.62),Vector2(.21,.56),Vector2(.001,.543)]
	for row in shape.size():
		var first:=_p.size()
		var pt:Vector2=shape[row]
		var slope:Vector2=(shape[mini(row+1,shape.size()-1)]-shape[maxi(0,row-1)]).normalized()
		for j in 48:
			var a:=TAU*j/48.
			var d:=X*cos(a)+Z*sin(a)
			var scallop:=sin(8.*a)*smoothstep(.15,.55,pt.y)
			var p:=d*pt.x*(1.+.041*scallop)+Y*(pt.y+.014*scallop)
			var normal:Vector3=d*slope.y-Y*slope.x
			var c:=BRASS if row in [1,2,4,5,9,10,12,13] else (GREEN if row in [7,11,14] else DARK)
			_v(p,normal,c,CAST)
		if row:_join(first,48)
	for band:Vector3 in [Vector3(.456,.052,.012),Vector3(.34,.134,.015),Vector3(.165,.348,.014)]:
		_arc(Y*band.y,X,Z,band.x,band.z,GILT,CAST,0.,TAU,48)
	_arc(Y*.574,X,Z,.228,.012,PALE,SCRIPTURE)
	for j in 8:
		var a:=TAU*j/8.
		var d:=X*cos(a)+Z*sin(a)
		var side:=d.cross(Y)
		_stroke(PackedVector3Array([d*.363+Y*.114,d*.258+Y*.208,d*.191+Y*.329+side*.063,
			d*.218+Y*.438+side*.059,d*.336+Y*.521,d*.395+Y*.599]),.021,BRASS,CAST,.011)
		_gem(d*.409+Y*.583,d,.034,.021,PALE,SCRIPTURE,4)
		if j%2==1:
			_leaf(d*.337+Y*.482,d*.596+Y*.609,d*.397+Y*.815,.082,GREEN,d)
			_orb(d*.397+Y*.815,.024,GILT,CAST,7)
	_gem(Y*.589,Y,.131,.079,PALE,SCRIPTURE,10)

func _snowflake()->void:
	for j in 6:
		var d:=X*sin(TAU*j/6.)+V*cos(TAU*j/6.)
		var t:=d.cross(N)
		_gem(HEART+d*.273,d,.062,.18,Color("#76bedf"))
		for s:float in [-1.,1.]:
			var v:=(d+s*t*.92).normalized()
			_gem(HEART+d*.202+v*.082,v,.031,.12,PALE)
	_arc(HEART,X,V,.14,.016,GILT)
	_gem(HEART,N,.113,.154,PALE,SCRIPTURE)

func _seed()->void:
	_gem(HEART-V*.072,V,.158,.24,Color("#a3d973"),GEM,11)
	for s:float in [-1.,1.]:
		_leaf(HEART-V*.361,HEART+X*s*.51-V*.051,HEART+V*.19+X*s*.204,.112,Color("#4f925b"))
		_leaf(HEART+V*.089,HEART+V*.349+X*s*.063,HEART+V*(.33+.065*s)+X*s*.348,.089,Color("#83b456"))
		_arc(HEART+X*s*.349+V*.101,X*s,V,.098,.01,GILT,CAST,-1.96,2.4,18)
	_orb(HEART+N*.143-V*.057,.063,GILT,SCRIPTURE)

func _peaks()->void:
	var sun:=HEART+V*.049-N*.076
	_arc(sun,X,V,.334,.027,BRASS)
	_arc(sun,X,V,.285,.008,PALE,SCRIPTURE)
	_orb(sun+V*.134+X*.114,.105,GILT,SCRIPTURE,20)
	for j in 3:
		var p:=HEART+X*(j-1)*.201+V*(-.087+sin(j*3.94)*.05)+N*(j%2)*.084
		var d:=(V+X*.126*(1-j)).normalized()
		var h:=.344 if j==1 else .199
		_gem(p,d,.188,h,Color("#536277"),IVORY,5)
		_gem(p+d*h*.677,d,.074,h*.36,PALE,IVORY,5)
		_gem(p+N*.169,V,.026,.072,GILT,CAST,4)
	for j in 7:
		var d:=X*cos(j*PI/6.)+V*sin(j*PI/6.)
		_gem(sun+d*.378,d,.021,.064,GILT,CAST,4)

func _pearl()->void:
	_orb(HEART+V*.025,.173,Color("#e1e4fe"),GEM,26)
	for j in 11:
		var t:=(j-5)*.242
		var direction:=V*cos(t)+X*sin(t)
		var at:=HEART-V*.241-N*.021
		var tip:=HEART+direction*(.398+.028*cos(3.*t))-N*.091
		_leaf(at,at+direction*.31+V*.16-N*.37,tip,.084,PALE.lerp(Color("#527fa4"),absf(t)*.67))
	_arc(HEART,X,V,.335,.027,GILT,CAST,PI,TAU)
	_arc(HEART+N*.036,X,V,.29,.008,FROST_TINT,SCRIPTURE,PI,TAU)
	_orb(HEART-V*.33,.06,PALE,SCRIPTURE)

const FROST_TINT:=Color("#acddd7")

func _river()->void:
	for j in 2:
		var path:=PackedVector3Array()
		var rim:=PackedVector3Array()
		for i in 34:
			var t:=i/33.
			var a:=PI*j+t*TAU*1.14
			var radius:=.116+.208*sin(PI*t)
			var radial:=X*cos(a)+N*sin(a)
			var q:=HEART+V*(t-.5)*.771+radial*radius
			path.append(q)
			rim.append(q+radial*.036)
		_stroke(path,.058,JADE_TINT,GEM,.008,9)
		_stroke(rim,.014,GILT,CAST,.004)
		for i in 4:
			var q:=path[25+i*2]+X*(.071+.089*i)*(2*j-1)
			_orb(q,.031-i*.005,PALE,SCRIPTURE,8)
	_gem(HEART,V,.127,.308,FROST_TINT)
	_orb(HEART-V*.309,.08,PALE,SCRIPTURE)

const JADE_TINT:=Color("#48b4b1")

func _moth()->void:
	for s:float in [-1.,1.]:
		var root:=HEART+X*s*.037
		var wing:=root+X*s*.457+V*.29
		_leaf(root-V*.061,root+X*s*.41-V*.04,wing,.149,Color("#b68638"))
		_leaf(root,root+X*s*.127+V*.299,wing,.091,Color("#6c9268"))
		_leaf(root,root+X*s*.39-V*.083,root+X*s*.214-V*.361,.14,Color("#537b6f"))
		var eye:=root+X*s*.268+V*.039+N*.084
		_arc(eye,X,V,.063,.012,GILT,CAST,0.,TAU,16)
		_orb(eye,.039,PALE,SCRIPTURE)
		_stroke(PackedVector3Array([root+V*.116,root+X*s*.051+V*.273,root+X*s*.139+V*.371]),.014,GILT,CAST,.004)
		_orb(root+X*s*.139+V*.371,.019,GILT,SCRIPTURE)
	_gem(HEART-V*.082,V,.069,.286,GILT,CAST)
	_orb(HEART+V*.108,.078,GILT,SCRIPTURE)

const FINISH:="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 tint : source_color;
uniform int phase=0;
varying vec3 rest;
void vertex(){
	rest=VERTEX;
	if(phase==1 && UV.y>.5)VERTEX.y+=.028+.016*sin(TIME*1.91);
}
float hash2(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float fleck(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),
		mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),f.x),f.y);
}
void fragment(){
	vec3 n=dot(NORMAL,VIEW)<.0?-NORMAL:NORMAL;
	float rim=pow(1.-clamp(dot(n,VIEW),.0,1.),2.5);
	vec2 uv=rest.xz+rest.y*vec2(.31,-.87);
	float grain=.59*fleck(uv*14.1)+.28*fleck(uv*57.)+.13*fleck(uv*216.);
	float k=UV.x;
	float energy=phase==1?1.26+.2*sin(TIME*1.91-.63):.0;
	vec3 body=pow(COLOR.rgb,vec3(2.2));
	vec3 glow=body*.071;
	if(k<.5){
		body=mix(body,vec3(.028,.12,.105),smoothstep(.63,.89,grain)*.71);
		body*=.63+.8*grain;
		glow+=body*.26*rim;
	}else if(k<1.5){
		body*=.59+.87*grain;
		glow+=body*(.19+rim*.36)*energy;
	}else if(k<3.5){
		body=mix(body,tint.rgb,.46);
		glow=body*(energy*(k>2.5?1.43:.49)+rim*.41);
		if(phase==2)glow=vec3(.074,.042,.011);
	}else{
		body*=.52+.91*grain;
		glow+=tint.rgb*rim*.23*energy;
	}
	if(phase==0 && UV.y>.5)body=mix(body,vec3(.056,.076,.081),.42);
	if(phase==2 && k>2.5)body=vec3(.33,.206,.078);
	NORMAL=n;
	ALBEDO=body;
	EMISSION=glow;
	METALLIC=k<.5?.71:.21;
	ROUGHNESS=k<.5?.24+.26*grain:(k>3.5?.71:.23);
}
"""
