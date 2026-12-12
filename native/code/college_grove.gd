extends Node3D
# The forest shares the lake's local origin. Trees retain their own scale.
const Plan:=preload("res://code/college_plan.gd")
const OFFSET:=Plan.WOOD
const BANK:=Vector2(15.5,17.)
const WATER:=Vector2(8.5,7.25)
const ROOT:=Color("#423b30")
const BARK:=Color("#62533e")
const LICHEN:=Color("#657738")
const MOSS:=Color("#425d30")
const PINE:=Color("#214a38")
const NEEDLE:=Color("#527c43")
const DEEP:=Color("#245235")
const LEAF:=Color("#508642")
const TIP:=Color("#9db95d")
const LIGHT:=Color("#f5cb6b")
const SPIRIT:=Color("#71e8bf")
enum { TIMBER, FOLIAGE, SEED, MOTE, EARTH }
enum { ELM, FIR, WILLOW, BRACKEN, SEDGE, SEEDLING }
static var _models:Array[ArrayMesh]=[]
static var _plots:Array=[]
var _spread:=PackedFloat32Array()
var _p:=PackedVector3Array()
var _n:=PackedVector3Array()
var _c:=PackedColorArray()
var _uv:=PackedVector2Array()
var _idx:=PackedInt32Array()
var _rng:=RandomNumberGenerator.new()

func _ready() -> void:
	name="Lanternwood"
	position=OFFSET
	if _models.is_empty():
		var ink:=_material()
		for i in 6:
			_rng.seed=58011+71*i
			match i:
				ELM:_elm(false)
				FIR:_fir()
				WILLOW:_elm(true)
				BRACKEN:_fern()
				SEDGE:_reeds()
				SEEDLING:_sprouts()
			if i<=WILLOW:
				var span:=.0
				for v in _p:span=maxf(span,Vector2(v.x,v.z).length())
				_spread.append(span)
			_models.append(_commit(ink))
		_scatter()
	for i in _models.size():
		var crowd:=MultiMesh.new()
		crowd.transform_format=MultiMesh.TRANSFORM_3D
		crowd.use_custom_data=true
		crowd.mesh=_models[i]
		crowd.instance_count=_plots[i].size()
		for j in crowd.instance_count:
			crowd.set_instance_transform(j,_plots[i][j])
			crowd.set_instance_custom_data(j,Color(.48+.48*sin(6.119*j+i),.5+.49*cos(1.167*j),0.,1.))
		var group:=MultiMeshInstance3D.new()
		group.name=["CrownElms","SpiralFirs","LanternWillows","HartFerns","ShoreGrass","WakingSeeds"][i]
		group.multimesh=crowd
		group.extra_cull_margin=.31
		if i>=BRACKEN:group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(group)

func _place(kind:int,at:Vector3,w:float,h:float) -> void:
	if kind<=WILLOW:
		# The whole crown, not just the trunk, stays outside the strolling
		# circuit. This also leaves room for wind deflection on both axes.
		var margin:=((Vector2(at.x,at.z)/WATER).length()-1.32)*WATER.y
		var airway:=minf(absf(at.x)-3.35,absf(at.z)-3.81)
		var terrace:=(at+OFFSET).length()-(Plan.TERRACE+.06)
		w=minf(w,minf(terrace,minf(margin,airway))/_spread[kind])
		h=minf(h,1.93*w)
	var basis:=Basis(Vector3.UP,_rng.randf_range(-PI,PI)).scaled_local(Vector3(w,h,w))
	_plots[kind].append(Transform3D(basis,at))

func _land(p:Vector3,pad:float) -> bool:
	var q:=Vector2(p.x,p.z)
	return (q/BANK).length()<1.-pad/BANK.x and (q/WATER).length()>1.+pad/WATER.y

func _tree_site(p:Vector3,pad:float) -> bool:
	return _land(p,pad) and (p+OFFSET).length()>Plan.TERRACE+.06+pad and (Vector2(p.x,p.z)/WATER).length()>1.29+pad/WATER.y

func _scatter() -> void:
	_rng.seed=873124
	for i in 6:_plots.append([])
	# Use a wide primary flyway through the entire lake. The narrower cross
	# flight and the two open spits make the banks readable from above.
	var trees:=PackedVector3Array()
	for sx:float in [-1.,1.]:
		for sz:float in [-1.,1.]:
			for spec:Vector3 in [Vector3(8.83,2,9.14),Vector3(11.62,0,6.53),Vector3(6.86,0,12.23),
					Vector3(4.74,1,10.64),Vector3(10.49,1,10.79),Vector3(4.32,1,14.33)]:
				var p:=Vector3(sx*spec.x,0.,sz*spec.z)
				if not _tree_site(p,1.14):continue
				_place(int(spec.y),p,_rng.randf_range(.882,1.021)*(.89 if spec.y==WILLOW else 1.),_rng.randf_range(.844,1.014))
				trees.append(p)
	for i in 1700:
		if trees.size()>=48:break
		var p:=Vector3(_rng.randf_range(-14.65,14.65),0.,_rng.randf_range(-16.1,16.1))
		if absf(p.x)<3.94 or absf(p.z)<5.19 or not _tree_site(p,.839):continue
		var free:=true
		for other in trees:
			if p.distance_squared_to(other)<3.934:
				free=false
				break
		if not free:continue
		var kind:=FIR if i%3 or absf(p.z)<5.65 else ELM
		_place(kind,p,_rng.randf_range(.482,.704),_rng.randf_range(.478,.864))
		trees.append(p)
	for t in trees:
		for j in 2:
			var a:=_rng.randf_range(.0,TAU)
			var p:=t+Vector3(cos(a),0,sin(a))*.546
			if _tree_site(p,.416):
				_place(BRACKEN if j==0 else SEEDLING,p,_rng.randf_range(.66,1.171),_rng.randf_range(.829,1.263))
	for i in 94:
		var a:=(i+_rng.randf_range(.0,.47))*TAU/94.
		var r:=_rng.randf_range(.38,.816)
		var p:=Vector3(cos(a)*(WATER.x+r),0.,sin(a)*(WATER.y+r))
		if absf(p.x)<2.689 or absf(p.z)<3.78:continue
		_place(SEDGE,p,_rng.randf_range(.707,1.026),_rng.randf_range(.581,1.216))
		if i%4==0:_place(SEEDLING,p*1.078,.788,.738)
	# Ferns at the feet of the two older college trees, beyond the book
	# tables. The bridge and the sightline to the floating pearl stay clear.
	for side:float in [-1.,1.]:
		var origin:=Vector3(side*13.9,0.,-10.85)
		for j in 6:
			var a:=j*TAU/6.+.183
			var p:=origin+Vector3(.774*cos(a),0,.794*sin(a))
			if p.length()<=Plan.RADIUS:_place(BRACKEN if j%2==0 else SEEDLING,p-OFFSET,.816,.818)

func _commit(mat:ShaderMaterial) -> ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=_p
	a[Mesh.ARRAY_NORMAL]=_n
	a[Mesh.ARRAY_COLOR]=_c
	a[Mesh.ARRAY_TEX_UV]=_uv
	a[Mesh.ARRAY_INDEX]=_idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,mat)
	_p=PackedVector3Array()
	_n=PackedVector3Array()
	_c=PackedColorArray()
	_uv=PackedVector2Array()
	_idx=PackedInt32Array()
	return mesh

func _v(p:Vector3,n:Vector3,c:Color,kind:int,bend:=.0) -> int:
	_p.append(p)
	_n.append(n.normalized() if n.length_squared()>.000001 else Vector3.UP)
	_c.append(c.srgb_to_linear())
	_uv.append(Vector2(float(kind),bend))
	return _p.size()-1

func _triangle(a:int,b:int,c:int) -> void:
	_idx.append(a)
	_idx.append(b)
	_idx.append(c)

func _cell(k:int,stride:int) -> void:
	_triangle(k-stride-1,k-stride,k)
	_triangle(k-stride-1,k,k-1)

func _dir(a:float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

# Transport the bark ridges around every bend. The first runner is buried
# so the root stays seated even when it flares out along the bank.
func _wood(a:Vector3,b:Vector3,c:Vector3,d:Vector3,w:float,end:float,col:Color,steps:int,sides:int) -> void:
	var across:=Vector3.RIGHT if absf(a.direction_to(b).x)<.84 else Vector3.BACK
	for i in steps+1:
		var t:=float(i)/steps
		var p:=a.bezier_interpolate(b,c,d,t)
		var axis:=a.bezier_derivative(b,c,d,t).normalized()
		across=across.slide(axis).normalized()
		var up:=axis.cross(across)
		var r:=lerpf(w,end,t)
		for j in sides+1:
			var u:=j*TAU/sides
			var n:=across*cos(u)+up*sin(u)
			var ridge:=sin(u*5.+t*1.333)
			var k:=_v(p+n*r*(1.+.096*ridge),n,col.darkened(.116*ridge),TIMBER)
			if i and j:_cell(k,sides+1)

func _blade(p:Vector3,reach:Vector3,w:float,fold:Vector3,col:Color,kind:=FOLIAGE) -> void:
	var side:=reach.cross(fold)
	if side.length_squared()<.000001:side=reach.cross(Vector3.RIGHT)
	side=side.normalized()
	var n:=side.cross(reach).normalized()
	var tip:=p+reach
	var mid:=p+reach*.458+fold.normalized()*w*.438
	var a:=_v(p,n,col.darkened(.271),kind)
	_v(mid-side*w,n-side*.433,col,kind,.45)
	_v(mid+n*w*.286,n,col.lightened(.089),kind,.48)
	_v(mid+side*w,n+side*.433,col.darkened(.061),kind,.45)
	_v(tip,n,col.lightened(.083),kind,1.)
	_triangle(a,a+1,a+2)
	_triangle(a,a+2,a+3)
	_triangle(a+1,a+4,a+2)
	_triangle(a+2,a+4,a+3)

func _bud(p:Vector3,r:Vector3,col:Color,kind:int) -> void:
	var a:=_v(p+Vector3.UP*r.y,Vector3.UP,col.lightened(.118),kind)
	for j in 6:
		var d:=_dir(j*TAU/6.)
		_v(p+d*r,d,col,kind)
	_v(p-Vector3.UP*r.y,Vector3.DOWN,col.darkened(.278),kind)
	for j in 6:
		var next:=a+(j+1)%6+1
		_triangle(a,a+j+1,next)
		_triangle(a+7,next,a+j+1)

func _foot(w:float) -> void:
	for i in 7:
		var n:=_dir(2.399*i)
		var r:=w*(.784+.172*sin(i*1.63))
		_wood(Vector3.UP*.681,n*.277+Vector3.UP*.081,n*r*.744+Vector3.UP*.194,n*r-Vector3.UP*.067,
			.183,.016,BARK.lerp(MOSS,.31),5,5)
		_bud(n*r*.51,Vector3(.287,.129,.229),MOSS.lerp(LICHEN,.438+.317*cos(i)),EARTH)

func _spray(center:Vector3,d:Vector3,r:float,h:float,count:int,green:Color) -> void:
	# Several offset whorls, folded blades, and dark leaf undersides.
	for j in count:
		var a:=j*2.39996+center.x
		var f:=sqrt((j+.591)/count)
		var n:=_dir(a)
		var reach:=n*r*(.469+.758*f)+d*(.124+r*.136)+Vector3.UP*h*(.603-f*f)
		_blade(center,reach,r*(.146+.098*sin(1.72*j)),Vector3.UP+n*.167,green.lerp(TIP,.157+.169*cos(j*2.74)))

func _elm(willow:bool) -> void:
	_foot(1.079)
	var height:=4.47 if willow else 5.94
	var root:=Vector3(0,-.183,0)
	var a:=Vector3(.382,1.848,-.127)
	var b:=Vector3(-.72,height*.646,.346)
	var crown:=Vector3(.073,height,.015)
	_wood(root,a,b,crown,.438,.057,ROOT,14,12)
	for j in 4:
		var p:=root
		var d:=_dir(j*PI*.5)
		_wood(p+d*.339,a+d*.27,b+_dir(j*PI*.5+.621)*.177,crown+d*.046,
			.109,.011,BARK.lerp(MOSS,.183*j),11,6)
	for i in 12:
		var f:=(i+.811)/13.
		var t:=.364+.548*f
		var p:=root.bezier_interpolate(a,b,crown,t)
		var d:=_dir(2.399*i+.233)
		var side:=d.cross(Vector3.UP)
		var span:=(1.288+.311*sin(i*3.1))*(1.-.643*f*f)
		var q:=p+d*span*.515-Vector3.UP*.024
		var r:=p+d*span+Vector3.UP*(.79+.356*f)
		var tip:=r+side*(.326*cos(i*1.95))+Vector3.UP*(.17+.301*f)
		_wood(p,q,r,tip,.131-.063*f,.012,BARK,6,6)
		for j in 3:
			var step:=.454+.217*j
			var joint:=p.bezier_interpolate(q,r,tip,step)
			var v:=d*.338+side*(.468*(j-1.))
			var end:=joint+v+Vector3.UP*(.313+.167*cos(i+j))
			_wood(joint,joint+v*.605,end-v*.19,end,.043,.005,BARK,3,4)
			var tone:=DEEP.lerp(LEAF,.183+.608*f)
			_spray(end,v,.661+.139*sin(i*4.86+j),.762,19,tone)
			if willow or (i+j*3)%8==0:
				var length:=(1.36 if willow else .721)+.49*cos(i*1.46+j)
				_cascade(end,v.normalized(),length,i*3+j)
		_spray(tip,d,.591,.514,13,LEAF)
	_spray(crown,Vector3.ZERO,.664,.674,22,TIP)

func _cascade(start:Vector3,d:Vector3,length:float,seed_id:int) -> void:
	var last:=start+Vector3.DOWN*length+d*.332
	var a:=start+d*.479
	var b:=last-d*.239+Vector3.UP*.259
	_wood(start,a,b,last,.014,.003,MOSS,6,3)
	for j in 9:
		var p:=start.bezier_interpolate(a,b,last,(j+.83)/10.)
		_blade(p,d*(.15*cos(2.431*j))-.213*Vector3.UP,.037,d.cross(Vector3.UP),LEAF.lerp(TIP,.211+j*.048))
	if seed_id%4==0:
		_bud(last,Vector3(.059,.128,.059),LIGHT,SEED)
		for i in 3:
			_blade(last+Vector3.UP*.096,_dir(i*TAU/3.)*.087-Vector3.UP*.123,.026,d,LICHEN)

func _fir() -> void:
	var top:=Vector3(-.216,7.93,.137)
	var root:=Vector3(0,-.136,0)
	_foot(.901)
	_wood(root,Vector3(.314,3.,0),Vector3(-.388,5.27,.064),top,.254,.017,ROOT,13,9)
	for i in 44:
		var t:=(i+.67)/45.
		var a:=i*2.399+.29*sin(i*1.224)
		var d:=_dir(a)
		var side:=d.cross(Vector3.UP)
		var width:=(1.268+.187*sin(i*1.571))*(1.-.874*t)
		var p:=root.bezier_interpolate(Vector3(.314,3.,0),Vector3(-.388,5.27,.064),top,.197+.782*t)
		var q:=p+d*width+Vector3.UP*(-.37+.53*t)
		_wood(p,p+d*width*.404-Vector3.UP*.314,q-Vector3.UP*.322,q,.062-.048*t,.006,ROOT,4,4)
		var green:=PINE.lerp(NEEDLE,.181+.574*t)
		for j in 5:
			var u:=.196*j+.171
			var joint:=p.bezier_interpolate(p+d*width*.404-Vector3.UP*.314,q-Vector3.UP*.322,q,u)
			for s:float in [-1.,1.]:
				var f:=d*.45+side*s*(.761-u*.403)
				_blade(joint,f*width*.676+Vector3.UP*(.221+.079*cos(i+j)),.148*(1.-.622*t),
					Vector3.UP,green.lerp(TIP,.087*sin(3.21*j+i)))
		if i%11==0:_bud(q,Vector3(.054,.132,.054),SPIRIT,SEED)

func _fern() -> void:
	for i in 5:
		var d:=_dir(i*2.39)
		_bud(d*.159,Vector3(.302,.112,.297)*(1.-.061*i),MOSS.lerp(LICHEN,.147*i),EARTH)
	for i in 7:
		var n:=_dir(i*2.399)
		var side:=n.cross(Vector3.UP)
		var root:=Vector3.UP*.04
		var a:=root+Vector3.UP*(.328+.148*cos(i*2.99))
		var b:=a+n*.396
		var tip:=root+n*(.481+.138*cos(1.476*i))+Vector3.UP*(.191+.089*sin(i))
		_wood(root,a,b,tip,.01,.002,LICHEN,5,3)
		for j in 8:
			var u:=(j+.933)/9.
			var p:=root.bezier_interpolate(a,b,tip,u)
			var r:=.143*sin(pow(u,.772)*PI)
			for s:float in [-1.,1.]:
				var tone:=LEAF.lerp(TIP,.121+.559*u+.08*s)
				_blade(p,(side*s+n*.416)*r+Vector3.UP*.023,.028*sin(u*PI),Vector3.UP,tone)
		_blade(tip,n*.073+Vector3.DOWN*.039,.016,Vector3.UP,TIP)

func _reeds() -> void:
	for i in 29:
		var a:=i*2.39
		var outward:=_dir(a)
		var root:=outward*(.048+.205*fmod(i*.673,1.))-Vector3.UP*.024
		var reach:=Vector3.UP*(.291+.165*sin(4.127*i))+outward*(.181+.076*cos(2.17*i))
		_blade(root,reach,.026+.012*sin(i*1.63),outward,LICHEN.lerp(LEAF,.451+.325*sin(a)))
		if i%8==0:
			var stalk:=root+Vector3.UP*(.357+.113*cos(1.67*i))+outward*.062
			_wood(root,root+Vector3.UP*.15,stalk-Vector3.UP*.096,stalk,.008,.005,LICHEN,3,3)
			_bud(stalk,Vector3(.018,.087,.018),BARK,EARTH)

func _sprouts() -> void:
	_bud(Vector3.ZERO,Vector3(.337,.091,.267),MOSS,EARTH)
	for i in 7:
		var n:=_dir(i*2.4)
		var p:=n*.166+Vector3.UP*.042
		var tip:=p+Vector3.UP*(.174+.073*cos(1.977*i))+n*.049
		_wood(p,p+Vector3.UP*.066,tip-n*.048,tip,.008,.004,MOSS,3,3)
		for k in 4:
			_blade(p,_dir(k*1.571+i)*.132+Vector3.UP*.091,.033,Vector3.UP,LEAF)
			_blade(tip,_dir(k*1.571+i)*.041+Vector3.UP*.049,.017,Vector3.UP,SPIRIT,SEED)
		_bud(tip+Vector3.UP*.031,Vector3(.021,.028,.021),LIGHT,SEED)

func _material() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D lichen: filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 branch;
varying float pulse;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	branch=VERTEX;
	float gust=sin(.91*TIME+.48*p.x-.11*p.z-.36*p.y);
	float flutter=sin(3.13*TIME+p.z*1.41+p.x*2.14);
	float sway=smoothstep(.22,5.2,VERTEX.y);
	VERTEX.xz+=sway*vec2(.093*gust,.048*sin(1.29*TIME+p.z*.411));
	COLOR.rgb*=mix(vec3(.79,.88,.79),vec3(1.193,1.064,.913),INSTANCE_CUSTOM.x);
	pulse=.0;
	if(UV.x>.5 && UV.x<1.5){
		VERTEX+=vec3(.023,.011,.029)*(flutter+.6*gust)*UV.y*UV.y;
	} else if(UV.x>1.5 && UV.x<3.5){
		pulse=.12;
		if(UV.x>2.5)VERTEX+=vec3(.157*gust,.089*flutter,.171*sin(TIME*.67+p.z*1.23));
	}
}
void fragment(){
	vec3 n=dot(NORMAL,VIEW)>0.?NORMAL:-NORMAL;
	NORMAL=n;
	vec2 bark=vec2(dot(branch.xz,vec2(.787,.673)),branch.y*.28);
	vec3 grain=texture(lichen,bark*2.1).rgb;
	vec3 leaf=COLOR.rgb;
	float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	float mark=.52+.93*grain.r+.49*grain.g;
	vec3 glow=leaf*.036;
	if(UV.x<.5){
		float moss=(1.-smoothstep(.0,.917,branch.y))*smoothstep(.16,.535,grain.g);
		leaf=mix(leaf,vec3(.057,.102,.018),moss*.71);
	}else if(UV.x<1.5){
		mark+=.131*UV.y;
		glow=leaf*(.133+.34*rim+.069*UV.y);
	}else if(UV.x<3.5){
		glow=leaf*(.22+pulse);
	}
	ALBEDO=leaf*mark;
	ROUGHNESS=.812;
	SPECULAR=.172;
	EMISSION=glow;
}
"""
	mat.set_shader_parameter("lichen",preload("res://art/ossuary_limestone.webp"))
	return mat


