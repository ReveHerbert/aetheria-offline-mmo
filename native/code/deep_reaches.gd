extends Node3D

# Five court silhouettes. All dimensions are local meters. The mesh contains
# scenery only. Collision, ground marks, lighting and the sky belong to the court.
const INK := Color("#172a40")
const SLATE := Color("#425971")
const BLUE := Color("#304e6c")
const PEARL := Color("#b1c9ca")
const TEAL := Color("#397477")
const BRONZE := Color("#818574")
const GLASS := Color("#527f9a")
const GLOW := Color("#82d0bf")
const ROCK := preload("res://art/slate.webp")
const FINISH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
void vertex(){
	pos = VERTEX;
}
void fragment(){
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.0) n = -n;
	NORMAL = n;
	vec2 coord = vec2(pos.x - pos.z * 0.63, pos.y + pos.z * 0.47 + pos.x * 0.22);
	float strata = texture(slate,coord*vec2(0.065,0.21)).r;
	float grain = texture(slate,coord.yx*0.52).g;
	float line = pos.y + (strata - 0.5)*0.43;
	float wet = 1.0 - smoothstep(0.0,1.42,line);
	float salt = 1.0 - smoothstep(0.025,0.115,abs(line-1.42));
	float rim = pow(1.0 - clamp(dot(n,VIEW),0.0,1.0),3.0);
	float polish = smoothstep(0.2,0.65,COLOR.a);
	float vein = smoothstep(0.88,0.97,COLOR.a);
	float bronze = 1.0 - smoothstep(0.04,0.08,abs(COLOR.a-0.4));
	vec3 paint = COLOR.rgb * (0.66 + strata*0.37 + grain*0.27);
	paint *= mix(vec3(1.0),vec3(0.52,0.73,0.82),wet);
	paint += vec3(0.06,0.085,0.081)*salt;
	ALBEDO = paint + vec3(0.045,0.098,0.125)*rim*polish;
	ROUGHNESS = clamp(0.84 - 0.41*polish - 0.16*wet - 0.2*bronze + (grain-0.5)*0.14,0.26,0.96);
	METALLIC = bronze*0.58;
	EMISSION = paint * (0.032 + vein*0.43 + rim*polish*0.065);
}
"""

static var _cache: Dictionary = {}
static var _finish: ShaderMaterial
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _instance: MeshInstance3D

func build(site:int) -> void:
	if site<0 or site>4:
		if is_instance_valid(_instance): _instance.visible=false
		return
	if not _cache.has(site):
		_shelf(site)
		match site:
			0: _belfry()
			1: _glass()
			2: _stair()
			3: _choir()
			4: _crown()
		_tidemarks(site)
		if _finish==null:
			var shader:=Shader.new()
			shader.code=FINISH
			_finish=ShaderMaterial.new()
			_finish.shader=shader
			_finish.set_shader_parameter("slate",ROCK)
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=_v
		data[Mesh.ARRAY_NORMAL]=_n
		data[Mesh.ARRAY_COLOR]=_c
		var rock:=ArrayMesh.new()
		rock.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		rock.surface_set_material(0,_finish)
		_cache[site]=rock
		_v=PackedVector3Array()
		_n=PackedVector3Array()
		_c=PackedColorArray()
	if not is_instance_valid(_instance):
		_instance=MeshInstance3D.new()
		_instance.name="OuterArchitecture"
		_instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_instance.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		add_child(_instance)
	_instance.mesh=_cache[site]
	_instance.visible=true

func _face(a:Vector3,b:Vector3,c:Vector3,color:Color) -> void:
	var normal:=(c-a).cross(b-a)
	if normal.length_squared()<0.00000000001:return
	normal=normal.normalized()
	var tint:=color.srgb_to_linear()
	tint.a=1. if color==GLOW else .72 if color==PEARL or color==GLASS else .4 if color==BRONZE else .08
	_v.append(a)
	_v.append(b)
	_v.append(c)
	for i in 3:
		_n.append(normal)
		_c.append(tint)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color) -> void:
	_face(a,b,c,color)
	_face(a,c,d,color)

func _block(p:Vector3,full_size:Vector3,color:Color,yaw:float=0.,roll:float=0.) -> void:
	var f:=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)
	var x:=f.x*full_size.x*.5
	var y:=f.y*full_size.y*.5
	var z:=f.z*full_size.z*.5
	for s:float in [-1.,1.]:
		var q:=p+z*s
		_quad(q-x-y,q+x-y,q+x+y,q-x+y,color)
		q=p+x*s
		_quad(q-z-y,q+z-y,q+z+y,q-z+y,color)
		q=p+y*s
		_quad(q-x-z,q+x-z,q+x+z,q-x+z,color)

func _beam(a:Vector3,b:Vector3,r0:float,r1:float,color:Color,n:int=8) -> void:
	var axis:=a.direction_to(b)
	if axis==Vector3.ZERO:return
	var u:=axis.cross(Vector3.UP if absf(axis.y)<.94 else Vector3.RIGHT).normalized()
	var v:=axis.cross(u)
	var prev:=u
	for j in range(1,n+1):
		var t:=TAU*j/n
		var cur:=u*cos(t)+v*sin(t)
		_quad(a+prev*r0,b+prev*r1,b+cur*r1,a+cur*r0,color)
		if r0>.001:_face(a,a+prev*r0,a+cur*r0,color)
		if r1>.001:_face(b,b+cur*r1,b+prev*r1,color)
		prev=cur

func _strand(points:Array,r:float,color:Color,n:int=6) -> void:
	if points.size()<2:return
	var old:=PackedVector3Array()
	var u:=Vector3.ZERO
	for i in points.size():
		var p:Vector3=points[i]
		var a:Vector3=points[maxi(i-1,0)]
		var b:Vector3=points[mini(i+1,points.size()-1)]
		var tangent:=a.direction_to(b)
		if tangent==Vector3.ZERO:continue
		u=u.slide(tangent)
		if u.length_squared()<.001:u=tangent.cross(Vector3.UP if absf(tangent.y)<.94 else Vector3.RIGHT)
		u=u.normalized()
		var v:=tangent.cross(u)
		var ring:=PackedVector3Array()
		for j in n:
			var t:=TAU*j/n
			ring.append(p+(u*cos(t)+v*sin(t))*r)
		if not old.is_empty():
			for j in n:_quad(old[j-1],old[j],ring[j],ring[j-1],color)
		old=ring

func _torus(center:Vector3,axis:Vector3,rad:float,tube:float,color:Color,n:int=32) -> void:
	var w:=axis.normalized()
	var u:=w.cross(Vector3.UP if absf(w.y)<.94 else Vector3.RIGHT).normalized()
	var v:=w.cross(u)
	var prev:=PackedVector3Array()
	for i in n+1:
		var t:=TAU*i/n
		var radial:=u*cos(t)+v*sin(t)
		var ring:=PackedVector3Array()
		for j in 6:
			var s:=TAU*j/6.
			ring.append(center+radial*(rad+tube*cos(s))+w*(tube*sin(s)))
		if i>0:
			for j in 6:_quad(prev[j-1],prev[j],ring[j],ring[j-1],color)
		prev=ring

func _lathe(center:Vector3,profile:Array,color:Color,n:int=24) -> void:
	var prev:=Vector3.RIGHT
	for i in range(1,n+1):
		var t:=TAU*i/n
		var radial:=Vector3(cos(t),0,sin(t))
		for j in range(1,profile.size()):
			var a:Vector2=profile[j-1]
			var b:Vector2=profile[j]
			var p:=center+Vector3.UP*a.y
			var q:=center+Vector3.UP*b.y
			_quad(p+prev*a.x,p+radial*a.x,q+radial*b.x,q+prev*b.x,color)
		prev=radial

# Water cuts back the toe of the shelf, leaving two salt seams.
func _shelf(site:int) -> void:
	for side in 2:
		var across:=Vector3.RIGHT if side==0 else Vector3.BACK
		var forward:=Vector3.BACK if side==0 else Vector3.LEFT
		var origin:=Vector3(-24.,0,-17.1) if side==0 else Vector3(24.2,0,-12.)
		var count:=34 if side==0 else 15
		var old:Array[Vector3]=[]
		var shades:=[INK,BLUE,TEAL,INK,SLATE,PEARL,TEAL,BLUE,SLATE,INK]
		for i in count+1:
			var t:=float(i)/count
			var phase:=i*.59+site*1.37+side
			var h:=1.68+.46*sin(phase)+.29*cos(phase*1.91)+.13*sin(phase*4.48)
			var p:=origin+across*(t*(48. if side==0 else 21.))
			var lip:=p+forward*(2.64+.44*sin(phase-.73)+.16*cos(phase*3.69))
			var drift:=across*(.43+.17*cos(phase*2.3))
			var crest:=lip+drift+Vector3.UP*h
			var row:Array[Vector3]=[lip-Vector3.UP*2.8,lip-forward*.45+Vector3.UP*(h*.22),
				lip-forward*.29+drift*.18+Vector3.UP*(h*.31),lip-forward*.17+drift*.27+Vector3.UP*(h*.33+.026),
				lip-forward*.25+drift*.42+Vector3.UP*(h*.54),crest-forward*.04-Vector3.UP*.28,
				crest+forward*.09-Vector3.UP*.24,crest+forward*.14-Vector3.UP*.14,crest-forward*.16,
				p-forward*1.24+Vector3.UP*(h+.33),p-forward*1.32-Vector3.UP*2.8]
			if i>0:
				for k in shades.size():_quad(old[k],row[k],row[k+1],old[k+1],shades[k])
			if i==0 or i==count:
				for k in range(1,row.size()-1):_face(row[0],row[k],row[k+1],INK)
			old=row


# A cutwater-section arch. Each station is (span, rise, depth), with a
# pale forward arris and a much deeper, wave-darkened back.
func _belf_cut(t:Transform3D, path:Array, widths:Array, stone:Color, depth:float=1.) -> void:
	var prev:Array[Vector3]=[]
	for j in path.size():
		var p:Vector3=path[j]
		var along:Vector3=path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]
		var h:float=widths[j]
		var edge:=Vector3(along.y,-along.x,0.).normalized()*h
		var fin:=Vector3.BACK*h*depth
		var row:Array[Vector3]=[t*(p-edge),t*(p+fin),t*(p+edge),t*(p-fin*1.35)]
		if j>0:
			_quad(prev[0],prev[1],row[1],row[0],stone)
			_quad(prev[1],prev[2],row[2],row[1],stone.lerp(PEARL,.32))
			_quad(prev[2],prev[3],row[3],row[2],stone.lerp(INK,.53))
			_quad(prev[3],prev[0],row[0],row[3],stone.lerp(BLUE,.47))
		prev=row

func _belfry() -> void:
	_belf_chime(Transform3D(Basis.IDENTITY,Vector3(-1.,0.,-19.4)),24)
	_belf_chime(Transform3D(Basis(Vector3.UP,-PI*.5).scaled(Vector3.ONE*.72),Vector3(26.5,0.,-.8)),16)

func _belf_chime(t:Transform3D,n:int) -> void:
	var k:float=t.basis.x.length()
	var metal:Color=BRONZE.lerp(TEAL,.44)
	# Hollow bronze with a returned lip. The shadow bell is open below.
	_lathe(t.origin,[Vector2(4.62,6.65)*k,Vector2(4.68,6.91)*k,Vector2(4.34,7.14)*k,
		Vector2(3.76,7.98)*k,Vector2(3.13,9.78)*k,Vector2(2.77,12.77)*k,
		Vector2(2.58,13.38)*k,Vector2(2.08,13.98)*k,Vector2(.86,14.4)*k,
		Vector2(.05,14.42)*k],metal,n)
	_lathe(t.origin,[Vector2(1.25,12.6)*k,Vector2(2.64,9.5)*k,Vector2(4.08,6.58)*k,Vector2(4.62,6.65)*k],INK,n)
	for datum:Vector3 in [Vector3(4.14,7.48,.13),Vector3(2.86,12.53,.1),Vector3(2.55,13.55,.14)]:
		_lathe(t.origin,[Vector2(datum.x-.19,datum.y-datum.z)*k,Vector2(datum.x+.11,datum.y)*k,Vector2(datum.x-.19,datum.y+datum.z)*k],BRONZE,n)
	# Running mineral deposits follow the flare rather than a vertical cylinder.
	for j in n:
		var a:=TAU*float(j)/float(n)
		var d:=Vector3(cos(a),0,sin(a))
		var e:=Vector3(-sin(a),0,cos(a))
		var w:=.08+.16*absf(sin(a*3.1))
		var foot:=t*(d*3.82+Vector3.UP*7.98)
		var mid:=t*(d*3.19+Vector3.UP*9.78)
		var left:=t*(d*2.9-e*w+Vector3.UP*12.49)
		var right:=t*(d*2.9+e*w+Vector3.UP*12.49)
		_face(left,right,mid,TEAL if j%3 else BRONZE)
		_face(left,mid,foot,TEAL.lerp(INK,.32))
		_face(t*(d*4.68-e*.19+Vector3.UP*6.86),t*(d*4.68+e*.19+Vector3.UP*6.86),t*(d*4.23+Vector3.UP*7.48),PEARL if j%4==0 else TEAL)
	_beam(t*Vector3(0,11.,0),t*Vector3(0,4.87,0),.21*k,.3*k,BRONZE,10)
	_lathe(t.origin,[Vector2(.08,3.54)*k,Vector2(.47,3.86)*k,Vector2(.88,4.66)*k,
		Vector2(.78,5.08)*k,Vector2(.25,5.6)*k],BRONZE,12)
	_lathe(t.origin,[Vector2(.78,4.5)*k,Vector2(.94,4.7)*k,Vector2(.84,4.97)*k],GLOW,12)
	for s:float in [-1.,1.]:
		_belf_cut(t,[Vector3(8.9*s,-1,0),Vector3(8.4*s,4,0),Vector3(7.5*s,9,0),Vector3(7.7*s,13,0),
			Vector3(8.8*s,17,0),Vector3(9.*s,20,0),Vector3(8.4*s,22.7,0)],[2.25,1.98,1.53,1.12,.91,.45,.025],SLATE,1.44)
		_belf_cut(t,[Vector3(10.*s,0,1.7),Vector3(8.75*s,6,1.7),Vector3(7.4*s,10,1.9),
			Vector3(7.58*s,13,1.38),Vector3(8.85*s,17,1.14),Vector3(9.03*s,19.92,.48)],[1.32,.88,.62,.44,.28,.035],TEAL)
		_belf_cut(t,[Vector3(7.8*s,7,-.5),Vector3(6.11*s,11.44,-.3),Vector3(5.7*s,16,0),
			Vector3(6.29*s,19.2,.36)],[1.1,.89,.52,.025],PEARL)
		# Two swept suspension forks clasp a common pin in the bell crown.
		for f:float in [-1.,1.]:
			_belf_cut(t,[Vector3(8.93*s,18.3,.57*f),Vector3(7.2*s,16.9,1.08*f),
				Vector3(5.*s,16.26,1.26*f),Vector3(2.86*s,16.05,1.17*f),Vector3(.34*s,15.23,.7*f),
				Vector3(.12*s,14,.32*f)],[.19,.33,.32,.27,.54,.39],BRONZE)
		for j in (3 if n==24 else 1):
			var x:float=11.6+3.1*j
			var h:float=14.9-j*3.19
			_belf_cut(t,[Vector3(x*s,-1,-1.7),Vector3((x-.3)*s,.42*h,-2),
				Vector3((x-1.6)*s,.76*h,-2.62),Vector3((x-1.9)*s,h,-2.8)],[1.7,1.55,.71,.025],BLUE)
			_belf_cut(t,[Vector3(x*s,1,-.28),Vector3((x-.52)*s,.48*h,-.45),
				Vector3((x-1.58)*s,.78*h,-2.)],[.72,.4,.03],BRONZE)
	_beam(t*Vector3(0,15.24,-1.55),t*Vector3(0,15.24,1.55),.45*k,.45*k,TEAL,12)
	_beam(t*Vector3(0,15.24,1.54),t*Vector3(0,15.24,1.71),.35*k,.28*k,GLOW,10)

func _glass() -> void:
	_iris_vault(Transform3D(Basis.IDENTITY,Vector3(0,0,-19.8)),32)
	_iris_vault(Transform3D(Basis(Vector3.UP,-PI*.5).scaled(Vector3.ONE*.65),Vector3(26.5,0.,-1.)),20)

func _iris_point(a:float,r:float,h:float) -> Vector3:
	return Vector3(6.23*r*cos(a),10.75+5.25*r*sin(a),h)

func _iris_vault(t:Transform3D,n:int) -> void:
	# Two convex shells close on the same perimeter. A dark inner aperture
	# cuts the radiating glass prisms, with one offset reflected crescent.
	for f:float in [-1.,1.]:
		for i in n:
			var a:=TAU*float(i)/float(n)
			var b:=TAU*float(i+1)/float(n)
			var c:=t*Vector3(0,10.75,2.77*f)
			var d:=t*_iris_point(a,.26,2.63*f)
			var e:=t*_iris_point(b,.26,2.63*f)
			var u:=t*_iris_point(a,.32,2.54*f)
			var v:=t*_iris_point(b,.32,2.54*f)
			var x:=t*_iris_point(a,.75,1.56*f)
			var y:=t*_iris_point(b,.75,1.56*f)
			var q:Color=TEAL.lerp(BLUE,.49+.43*cos(a*7.))
			_face(c,d,e,INK)
			_quad(d,e,v,u,GLOW)
			_face(u,v,x,q)
			_face(v,y,x,q.lerp(GLASS,.42))
			_quad(x,y,t*_iris_point(b,1.,0.),t*_iris_point(a,1.,0.),BLUE.lerp(GLASS,.42+.3*sin(3.*a)))
			if i%2==0:
				_face(t*_iris_point(a,.34,2.56*f),t*_iris_point(a+.043,.36,2.53*f),t*_iris_point(a+.061,.7,1.76*f),GLASS)
			if a>1.63 and a<2.77:
				_quad(t*_iris_point(a,.79,1.48*f),t*_iris_point(b,.79,1.48*f),
					t*_iris_point(b,.83,1.25*f),t*_iris_point(a,.83,1.25*f),PEARL)
	var rim:Array=[]
	var width:Array=[]
	for i in n+1:
		rim.append(_iris_point(TAU*float(i)/float(n),1.,0.))
		width.append(.52)
	_belf_cut(t,rim,width,BRONZE,1.8)
	for s:float in [-1.,1.]:
		# Opposing arcs weave over and under the equator of the lens.
		for f:float in [-1.,1.]:
			var rail:Array=[]
			var radii:Array=[]
			for i in 17:
				var a:=PI*float(i)/16.
				rail.append(Vector3(8.42*cos(a),10.75+f*5.61*sin(a)+s*2.15*cos(a),s*f*1.35+1.23*sin(2.*a)))
				radii.append(.14+.34*sin(a))
			_belf_cut(t,rail,radii,PEARL if f*s>0. else TEAL,1.44)
		for j in (6 if n==32 else 4):
			var x:float=1.87+j*1.57
			var y:float=23.45-1.45*j
			var z:float=-3.6+.89*j
			_belf_cut(t,[Vector3(4.6*s,-1,z),Vector3(6.62*s,4,z),Vector3(7.5*s,9,z),
				Vector3((7.74+j*.49)*s,13,z),Vector3((x+1.)*s,y-2.6,z-.5),
				Vector3(x*s,y,z-.75)],[1.38,.95,.57,.45,.28,.018],GLASS if j%2==0 else PEARL,1.42)
		_belf_cut(t,[Vector3(.1*s,-1,0),Vector3(1.33*s,3.,0),Vector3(4.9*s,5.3,1.2),
			Vector3(7.5*s,8.75,2.6),Vector3(9.*s,13.,2.8),Vector3(9.44*s,16.,2.5)],
			[2.3,1.62,1.2,.83,.5,.035],SLATE)
		_belf_cut(t,[Vector3(1.*s,0,2.9),Vector3(3.2*s,3.8,2.89),Vector3(6.3*s,6.1,3.18),
			Vector3(8.42*s,10,3.55)],[1.11,.79,.51,.018],TEAL)
		for j in (4 if n==32 else 1):
			var span:float=12.+j*2.8
			var top:float=16.5-j*2.02
			_belf_cut(t,[Vector3(span*s,-1,-1),Vector3((span+.34)*s,5,-1),
				Vector3((span-.5)*s,top*.72,-1.7),Vector3((span-3.1)*s,top,-2.),
				Vector3((span-6.2)*s,top+1.,-2.8)],[1.59,1.13,.77,.39,.024],BLUE)
			_belf_cut(t,[Vector3(span*s,.3,.2),Vector3((span+.51)*s,5,.25),
				Vector3((span-.68)*s,top*.74,-.98),Vector3((span-3.)*s,top,-1.64)],[.45,.32,.18,.016],GLASS)

# The Wyrm Stair. Treads are cut from radial wedges. The exposed vertebrae
# turn with the stair and the ribs sweep from the forecourt to its rear.
func _stair() -> void:
	var north := Transform3D(Basis.IDENTITY, Vector3(.5,0.,-20.1))
	var east := Transform3D(Basis(Vector3.UP,-PI*.5).scaled(Vector3.ONE*.65), Vector3(29.,0.,-1.6))
	_wyrm_flight(north,55,1.)
	_wyrm_flight(east,34,-1.)
	for side: float in [-1.,1.]:
		for i in 6:
			_wyrm_rib(north,side,i)
		for i in 3:
			_wyrm_rib(east,side,i)
		# The outer stone teeth run back between the exposed rib ends.
		for i in 5:
			var x := side*(9.6+2.93*i)
			var h := 5.3+2.5*sin(2.41*i+side)+.86*i
			_wyrm_tooth(north,Vector3(x,-1.7,-4.88+.67*sin(i)),h,1.18+.34*cos(i*2.7),side)
		for i in 3:
			_wyrm_tooth(east,Vector3(side*(7.95+2.3*i),-1.6,-4.84+.7*i),6.2+1.52*i,1.03,side)
	# Pieces of the missing outer turns still hang in the same rising plane.
	for i in 9:
		var t := i/8.
		var p := Vector3(-17.2+11.9*t,.24+t*2.55,-15.86+1.37*sin(PI*t))
		_block(p,Vector3(1.34+.1*cos(i),.84,2.52),SLATE if i%3 else BLUE,-.31*cos(t*PI),.053*sin(i*3.1))

func _wyrm_flight(frame: Transform3D, count: int, spin: float) -> void:
	var scale3 := frame.basis.x.length()
	var top := .33*count
	_beam(frame*Vector3(0.,-1.72,0.),frame*Vector3(0.,top+.47,0.),1.79*scale3,.78*scale3,INK,10)
	for i in range(0,count,4):
		var h := .33*i
		var r := 1.76-.95*i/float(count)
		var p := frame*Vector3(0.,h,0.)
		_lathe(p,[Vector2(r,-.19)*scale3,Vector2(r+.54,.11)*scale3,Vector2(r+.26,.48)*scale3,Vector2(r,.72)*scale3],SLATE if i%3 else BLUE,7)
	var tendon: Array = []
	for i in count:
		var a := spin*(-.87+i*.236)
		var b := a+spin*.228
		var x := Vector3(sin(a),0.,cos(a))
		var z := Vector3(sin(b),0.,cos(b))
		var h := .29+.33*i
		var center := Vector3.UP*h
		var inner := 1.49-.74*i/float(count)
		var outer := 5.27+.32*cos(i*.37)+.19*sin(i*2.6)
		var broken := i in [8,19,20,36,49,52]
		if broken:
			outer -= 1.07 if i!=20 else 2.16
		var r := outer+.083*sin(1.7*i)
		var a0 := frame*(center+x*inner)
		var a1 := frame*(center+x*outer)
		var b1 := frame*(center+z*r)
		var b0 := frame*(center+z*inner)
		var deep := Vector3.DOWN*scale3*(1.07+.34*cos(1.17*i))
		var lip := Vector3.DOWN*scale3*(.53+.12*sin(2.23*i))
		_quad(a0,a1,b1,b0,SLATE if broken else PEARL.darkened(.17+.05*sin(i)))
		_quad(a0+deep,b0+deep,b1+lip,a1+lip,INK)
		_quad(a0,a0+deep,a1+lip,a1,BLUE)
		_quad(b0,b1,b1+lip,b0+deep,SLATE)
		_quad(a1,a1+lip,b1+lip,b1,SLATE if broken else BLUE)
		_quad(a0,b0,b0+deep,a0+deep,INK)
		if not broken:
			var edge := Vector3.UP*.018*scale3
			_quad(a0.lerp(a1,.73)+edge,a0.lerp(a1,.79)+edge,b0.lerp(b1,.79)+edge,b0.lerp(b1,.73)+edge,GLOW if i%4==0 else TEAL)
		if i%2==0:
			tendon.append(frame*(center+x*2.27-Vector3.UP*.97))
		if i%6==1:
			var base := a1.lerp(b1,.5)
			var tip := base+frame.basis*(Vector3.UP*(.79+.29*sin(i))+z*.21)
			_beam(base,tip,.175*scale3,.043*scale3,PEARL,5)
	_strand(tendon,.201*scale3,TEAL,5)
	# A broken split fang continues the last turn above the core.
	for side: float in [-1.,1.]:
		_wyrm_tooth(frame,Vector3(side*.62,top-.56,0.),4.34+side*.74,.77,-side)

func _wyrm_rib(frame: Transform3D, side: float, index: int) -> void:
	var phase := index*2.127+side*.66
	var x := 6.73+index*2.68
	var h := 16.91-index*1.76+1.46*sin(phase)+.63*side
	var depth := 3.2+.63*cos(phase)
	var prev := PackedVector3Array()
	var crest: Array = []
	for i in 9:
		var t := i/8.
		# The long outside curve leans past vertical before hooking inward.
		var reach := x+2.27*sin(t*PI*.97)-pow(t,3.8)*(4.66+.86*sin(phase))
		var y := -1.29+h*sin(t*1.59)+1.08*t*t
		var p := Vector3(side*reach,y,depth-5.64*t+.53*sin(t*PI+phase))
		var dx := side*(6.92*cos(t*PI*.97)-3.8*pow(t,2.8)*(4.66+.86*sin(phase)))
		var dy := h*1.59*cos(t*1.59)+2.16*t
		var across := Vector3(dy,-dx,0.).normalized()
		var width := (.81+.147*cos(index*2.4))*(1.-.98*pow(t,1.65))
		var row := PackedVector3Array()
		for j in 6:
			var b := TAU*j/6.
			var v := across*(cos(b)*width)+Vector3.BACK*(sin(b)*width*.74)
			row.append(frame*(p+v))
		if i>0:
			for j in 6:
				var k := (j+1)%6
				var tint: Color = PEARL.darkened(.18*(1.-t)) if j<3 else SLATE
				if j==1:
					tint = PEARL if i>2 else TEAL
				_quad(prev[j],prev[k],row[k],row[j],tint)
		if i<8:
			crest.append(frame*(p+Vector3.BACK*width*.651))
		prev = row
	if index%2==0:
		_strand(crest,.043*frame.basis.x.length(),GLOW,4)

func _wyrm_tooth(frame: Transform3D, base: Vector3, height: float, width: float, side: float) -> void:
	var prev := PackedVector3Array()
	for i in 3:
		var t := 0. if i==0 else .7 if i==1 else 1.
		var p := base+Vector3(side*width*(.13*t-.84*t*t),height*t,.32*t)
		var ring := PackedVector3Array()
		for j in 5:
			var a := j*TAU/5.+.16*t
			var r := width*(1.-.72*t*t)
			var bevel := .102*height*sin(a) if i==2 else .0
			ring.append(frame*(p+Vector3(cos(a)*r,bevel,sin(a)*r*.77)))
		if i:
			for j in 5:
				var k := (j+1)%5
				_quad(prev[j],ring[j],ring[k],prev[k],TEAL if j==1 and i==2 else BLUE if j==0 else SLATE if i==2 else INK)
		prev = ring
	for j in range(1,4):
		_face(prev[0],prev[j],prev[j+1],PEARL)

# Choir of Salt. The north rank describes a broken shell. The eastern
# rank answers in a different register. The pipes stand on separate
# feet, with narrow glimpses of sky between their pinched waists.
func _choir() -> void:
	var north: Array[Vector3] = [
		Vector3(-18.75,8.35,-16.71),Vector3(-14.86,12.76,-18.48),
		Vector3(-10.73,10.15,-20.47),Vector3(-6.48,16.78,-21.42),
		Vector3(-1.91,22.26,-22.05),Vector3(2.94,19.35,-21.56),
		Vector3(7.43,13.32,-20.35),Vector3(11.62,15.46,-18.89),
		Vector3(15.85,9.79,-17.21)]
	var east: Array[Vector3] = [
		Vector3(24.34,9.37,-8.84),Vector3(26.77,14.54,-5.13),
		Vector3(27.47,17.92,-1.23),Vector3(26.42,11.26,2.77),
		Vector3(24.02,7.88,6.14)]
	_salt_rank(north,Vector3.BACK)
	_salt_rank(east,Vector3.LEFT)

func _salt_rank(score: Array[Vector3], forward: Vector3) -> void:
	var across:=Vector3.UP.cross(forward)
	for i in score.size():
		var note:=score[i]
		var foot:=Vector3(note.x,0.,note.z)
		var offset:=float(i)-.5*(score.size()-1)
		var front:=forward.rotated(Vector3.UP,-offset*.11)
		var width:=.934+note.y*.027
		var curl:float=1. if offset>=0. else -1.
		_salt_pipe(foot,front,note.y,width,curl)
		if i>0:
			var other:=score[i-1]
			var low:=minf(other.y,note.y)
			var left:=Vector3(other.x,0.,other.z)
			_salt_vault(left,foot,forward,low)
			if (score.size()==9 and i==5) or (score.size()==5 and i==2):
				_salt_tuning(left,foot,forward,low)
			# The narrow satellite tubes sit further back. Their dark lips
			# read between the larger bells even from a high camera.
			var stem:Vector3=left.lerp(foot,.54)-forward*2.17
			var h:=low*(.67+.19*sin(i*2.65))
			var r:=.45+.081*sin(i*1.72)
			_lathe(stem,[Vector2(r*1.23,-.52),Vector2(r*.71,h*.32),
				Vector2(r*.75,h*.8),Vector2(r*1.25,h),Vector2(r*.94,h),
				Vector2(r*.55,h-.81)],SLATE if i%2==0 else BLUE,6)
			_beam(stem+Vector3.UP*(h-.89),stem+Vector3.UP*(h-.77),r*.57,r*.57,INK,6)
		# Chipped salt fans, growing out of the heel of each great pipe.
		for k in 3:
			var side:float=-1. if k%2==0 else 1.
			var base:=foot+across*width*side*.85+forward*width*(.32+.41*k)
			var a:=base-Vector3.UP*.43
			var tip:=base+across*(.48+.18*k)*side+Vector3.UP*(1.73+.79*cos(i*2.71+k)+.47*k)
			var edge:=forward*.387
			var breadth:=across*.42
			_face(a-breadth,a+edge,tip,SLATE)
			_face(a+edge,a+breadth,tip,TEAL if k==1 else PEARL)
			_face(a+breadth,a-edge,tip,BLUE)
			_face(a-edge,a-breadth,tip,SLATE)

# Each bell has a low chin and a high shell-shaped crest. The throat
# continues down inside the open rim, so it remains deep from above.
func _salt_pipe(foot: Vector3, front: Vector3, h: float, w: float, curl: float) -> void:
	var side:=Vector3.UP.cross(front)
	var radii: Array[float]=[1.13,1.04,.861,.884,.758,.747,.806,1.252,1.068,.78,.453]
	var heights: Array[float]=[-.047,.096,.18,.197,.54,.67,.686,.915,.915,.783,.634]
	var shell: Array[PackedVector3Array]=[]
	for j in radii.size():
		var hoop:=PackedVector3Array()
		for i in 12:
			var angle:=i*TAU/12.
			var t:=heights[j]
			var flare:=smoothstep(.65,.94,t)
			var crown:float=1. if j==7 or j==8 else .38 if j==9 else 0.
			var crest:float=h*(t-.073*crown*cos(angle))
			crest+=w*crown*(.234*sin(angle)*curl-.253*cos(angle)+.079*cos(angle*3.))
			var radial:=side*sin(angle)+front*cos(angle)
			var shift:=side*curl*.29*sin(t*5.2)+front*(flare*.564-.24*sin(t*PI))
			var ridge:float=1.038 if i%2==0 else .944
			var point:=foot+Vector3.UP*crest+w*(shift+radial*radii[j]*ridge)
			hoop.append(point)
		shell.append(hoop)
	for j in 10:
		var low:PackedVector3Array=shell[j]
		var high:PackedVector3Array=shell[j+1]
		for i in 12:
			var k:=(i+1)%12
			if j==3 and i in [0,11]:continue
			var tint:Color
			match j:
				0:tint=SLATE if i%2 else BLUE
				1:tint=BLUE if i%2 else SLATE
				2,5:tint=BRONZE
				3,4:tint=BLUE if i%2==0 else SLATE
				6:tint=PEARL if i%2 else TEAL
				7:tint=PEARL
				8:tint=TEAL if i%2==0 else BLUE
				_:tint=INK
			_quad(low[i],low[k],high[k],high[i],tint)
	for i in 12:
		var sink:=foot+Vector3.UP*h*.619-front*w*.138
		_face(shell[10][i],shell[10][(i+1)%12],sink,INK)
	# Four raised nacre flutes grow wider above the brass collar.
	for k in [2,4,8,10]:
		var edge:int=k
		for j in range(3,7):
			var a:Vector3=shell[j][edge]
			var b:Vector3=shell[j+1][edge]
			var cut:float=.143 if j==6 else .067
			var c:Vector3=b.lerp(shell[j+1][edge+1],cut)
			var d:Vector3=a.lerp(shell[j][edge+1],.067)
			var lift:=w*.024*(side*sin(edge*TAU/12.)+front*cos(edge*TAU/12.))
			_quad(a+lift,d+lift,c+lift,b+lift,PEARL if j!=5 else BRONZE)
	_salt_windway(shell[3],shell[4],front,w)

# A cut through the front two facets, with a projecting lower lip,
# a dark, recessed windway and a thin suspended tongue of green glass.
func _salt_windway(base: PackedVector3Array, head: PackedVector3Array, front: Vector3, w: float) -> void:
	var direction:=Vector3.UP.cross(front)
	var heel:=base[0]+front*w*.187
	var edge:=base[0].lerp(head[0],.46)+front*w*.147
	var seat:=base[0].lerp(head[0],.028)-front*.469*w
	var roof:=base[0].lerp(head[0],.731)-front*.469*w
	var core:=seat.lerp(roof,.52)+front*.049*w
	var point:=seat.lerp(roof,.125)+front*.057*w
	for s: float in [-1.,1.]:
		var j:=11 if s<0. else 1
		var b:=base[j]
		var t:=head[j]
		var lip:=b.lerp(t,.09)+front*w*.129
		var nick:=b.lerp(t,.672)
		var rear:=seat+s*direction*.384*w
		var peak:=roof+s*direction*.294*w
		_quad(base[0],b,lip,heel,BRONZE)
		_quad(heel,lip,rear,seat,TEAL)
		_quad(lip,nick,peak,rear,BLUE)
		_quad(rear,peak,roof,seat,INK)
		_quad(edge,roof,peak,nick,SLATE)
		_quad(edge,nick,t,head[0],PEARL if s<0. else TEAL)
		_face(b,lip,nick,BRONZE)
		# The bevel turns a corner at each end of the windway. Keeping
		# the two cuts separate leaves a blade of shadow underneath.
		var crest:=edge.lerp(head[0],.087)
		_quad(edge+front*.016,nick+front*.016,nick.lerp(t,.087)+front*.016,crest+front*.016,BRONZE)
		var spur:=core+s*direction*.067*w
		_face(roof+front*.058,spur,point,GLOW if s>0. else TEAL)
		# One curved cheek lifts clear of the pipe wall.
		var claw:=nick.lerp(lip,.44)+front*.185*w+s*direction*.064*w
		var seam:=lip.lerp(nick,.43)+front*.104*w
		_face(claw,lip,seam,PEARL)
		_face(claw,seam,nick,BRONZE)

# A folded septum grows between each pair. The blue soffit is visible
# from the floor and its silver arris draws a second, much lower rhythm.
func _salt_vault(left: Vector3, right: Vector3, front: Vector3, h: float) -> void:
	var prev_under:=Vector3.ZERO
	var prev_edge:=Vector3.ZERO
	var prev_back:=Vector3.ZERO
	var prev_ridge:=Vector3.ZERO
	for i in 8:
		var t:=i/7.
		var a:=PI*t
		var mid:=left.lerp(right,.5-.5*cos(a))-front*.41
		var under:=mid+Vector3.UP*(.115*h+.208*h*sin(a))
		var edge:=under+Vector3.UP*(.17+.293*sin(a))+front*.154
		var ridge:=under+Vector3.UP*(.58+.21*sin(a))+front*.037
		var back:=under-front*.605+Vector3.UP*.044
		if i>0:
			_quad(prev_back,back,under,prev_under,BLUE)
			_quad(prev_under,under,edge,prev_edge,TEAL)
			_quad(prev_edge,edge,ridge,prev_ridge,PEARL if i%2 else SLATE)
		prev_under=under
		prev_edge=edge
		prev_back=back
		prev_ridge=ridge

# Just the leading pair of voices carries a suspended set of tuning reeds.
func _salt_tuning(left: Vector3, right: Vector3, forward: Vector3, h: float) -> void:
	var line: Array[Vector3]=[]
	var across:=Vector3.UP.cross(forward)
	for i in 7:
		var t:=i/6.
		var arc:=left.lerp(right,t)+forward*.25+Vector3.UP*h*(.689+.115*sin(PI*t))
		line.append(arc)
	_strand(line,.092,BRONZE,5)
	for j in range(2,5):
		var length:float=h*(.251 if j==3 else .198 if j==2 else .163)
		var lower:Vector3=line[j]-Vector3.UP*length
		_beam(line[j],lower,.053,.079,BRONZE,5)
		var bead:=lower-Vector3.UP*.285
		for k in 4:
			var a:=k*TAU/4.
			var b:=(k+1)*TAU/4.
			var v:=bead+(forward*cos(a)+across*sin(a))*.157
			var w:=bead+(forward*cos(b)+across*sin(b))*.157
			_face(lower,w,v,PEARL)
			_face(bead-Vector3.UP*.446,v,w,GLOW if k%2==0 else TEAL)

func _crown() -> void:
	# A hollow tide, in two halves. The long nacre flukes follow the current
	# rather than pointing to a vanishing point behind the player.
	_crown_wheel(Transform3D(Basis(Vector3.RIGHT,-.16),Vector3(-1.,10.4,-20.4)),22)
	_crown_wheel(Transform3D(Basis(Vector3.UP,-1.47).scaled(Vector3.ONE*.66),Vector3(26.5,7.,-1.6)),14)
	for s:float in [-1.,1.]:
		for i in 4:
			var p:=Vector3(-1.+s*(11.2+2.55*i),-2.6,-18.3-1.3*sin(float(i)))
			var rise:=11.8+6.6*sin(i*.88+.32*s)
			var edge:=p+Vector3(-s*2.7,rise,-2.8)
			var bow:=p+Vector3(s*.82,rise*.55,-.55)
			_beam(p,bow,1.94,1.23,BLUE,7)
			_beam(bow,edge,1.31,.09,SLATE,7)
			_strand([p+Vector3.BACK*2.,bow+Vector3.BACK*1.22,edge+Vector3.BACK*.14],.13,PEARL,5)
			_beam(bow+Vector3.BACK*1.26,edge+Vector3(-s*.5,1.52,.23),.31,.015,TEAL,5)

func _crown_wheel(frame:Transform3D,count:int) -> void:
	var axis:=frame.basis.z.normalized()
	var scale_factor:=frame.basis.x.length()
	_torus(frame*Vector3(0,0,-.8),axis,5.05*scale_factor,.33*scale_factor,BRONZE,36)
	_torus(frame*Vector3(.51,-.14,.28),axis,4.24*scale_factor,.083*scale_factor,TEAL,36)
	_torus(frame*Vector3(-.25,.25,-.28),axis,3.98*scale_factor,.061*scale_factor,GLOW,36)
	for i in count:
		# Three breaths of empty air in the outer ring.
		if i==1 or i==count-3 or i==int(count*.5):continue
		var phase:=TAU*i/count+.08
		var skew:=.28*sin(i*1.71)
		var reach:=1.52+1.94*maxf(0.,sin(phase))+.72*sin(phase*5.)+.64*cos(i*11.)
		var base_color:=GLASS if i%4==0 else SLATE
		var last:Array[Vector3]=[]
		var seam:=[]
		for k in 6:
			var t:=k*.2
			var angle:=phase+.09*t+.22*t*t
			var radius:=4.68+(2.32+reach)*t
			var radial:=Vector3(cos(angle),sin(angle),0)
			var span:=Vector3(-sin(angle),cos(angle),0)
			var center:=radial*radius+Vector3.BACK*(skew-.24+sin(PI*t)*1.41-.63*t*t)
			var width:=13.7/count*(1.0+.37*sin(PI*t)-.98*t*t)
			var outer:=center+Vector3.BACK*(.41+.84*sin(t*PI)-.38*t)
			var row:Array[Vector3]=[frame*(center-span*width),frame*outer,frame*(center+span*width),
				frame*(center-Vector3.BACK*(1.03-.91*t))]
			seam.append(frame*(outer+Vector3.BACK*.028))
			if k==0:_quad(row[0],row[1],row[2],row[3],BRONZE)
			else:
				_quad(last[0],row[0],row[1],last[1],PEARL if i%3==0 else base_color)
				_quad(last[1],row[1],row[2],last[2],TEAL if i%3==0 else BLUE)
				_quad(last[2],row[2],row[3],last[3],INK)
				_quad(last[3],row[3],row[0],last[0],SLATE)
			if k==5:_quad(row[0],row[1],row[2],row[3],PEARL)
			last=row
		_strand(seam,.062*scale_factor,BRONZE if i%3 else GLOW,4)
		if i%2==0:
			var foot:=Vector3(cos(phase),sin(phase),0.)
			_beam(frame*(foot*5.2-Vector3.BACK*.84),frame*(foot*3.86+Vector3.BACK*.12),
				.29*scale_factor,.056*scale_factor,PEARL,6)
	for i in 7:
		var x:=(i-3)*.84
		var p:=Vector3(x,3.78-.155*x*x,.06)
		var q:=p+Vector3(-.08,-1.32-.79*cos(i*1.85),.11)
		_beam(frame*p,frame*q,.046*scale_factor,.026*scale_factor,BRONZE,4)
		_beam(frame*q,frame*(q+Vector3.DOWN*.64),.122*scale_factor,0.,PEARL if i%2 else GLOW,6)

# Fragments worn down at the waterline. The steep camera sees only this
# last course of the north wall. Leave the broad dark seams between groups.
func _tidemarks(site:int) -> void:
	for i in 9:
		var phase:=float(i)*2.39996
		var p:=Vector3(-17.2+3.46*i+.19*sin(phase),0,-13.55-.08*cos(phase))
		var h:=1.52+.29*sin(phase+site)+.19*cos(2.17*i)
		var f:=Transform3D(Basis.IDENTITY,p)
		match site:
			0:
				# Rolled bronze lips of bells lost to the flood, nested in pairs.
				for k in 2:
					if k==1 and i%3==2:continue
					var r:=1.55-.39*k
					var path:=[]
					var widths:=[]
					for j in 11:
						var a:=.08+2.99*j/10.
						var x:=cos(a)
						path.append(Vector3(r*x,(h-.44*k)*sin(a)+.21*x-.12,-.36*x*x+.05*k))
						widths.append((.18 if k==0 else .085)*(.82+.22*sin(a)))
					_belf_cut(f,path,widths,BRONZE if k==0 else TEAL,1.08)
				if i%3!=2:
					_beam(p+Vector3(.1,h-.56,0),p+Vector3(-.14,.28,.07),.054,.102,BRONZE,6)
					_beam(p+Vector3(-.14,.34,.07),p+Vector3(-.19,.07,.07),.176,.108,PEARL,6)
			1:
				# A fan with alternating polished and oxided bevels.
				for j in range(-2,3):
					var tip:=p+Vector3(.69*j+.25*sin(phase),h+.39*cos(j*1.25+phase),-.45-.14*absf(j))
					var foot:=p+Vector3(j*.11-.24,-.24,-.3)
					var hip:=foot.lerp(tip,.64)
					var front:=hip+Vector3(.04,.04,.48)
					var a:=hip+Vector3(-.26,.092*j,0)
					var b:=hip+Vector3(.25,-.092*j,0)
					_quad(a,tip,front,foot,GLASS if j%2 else TEAL)
					_quad(front,tip,b,foot,PEARL if j==0 else BLUE)
					_quad(b,tip,a,foot,INK)
					if j%2==0:_beam(tip,front,.025,.048,BRONZE,5)
			2:
				# Successive hooked ribs change direction across a buried spine.
				var sign_x:=1. if i<5 else -1.
				for j in 3:
					var x:=(j-1.)*.95
					var y:=h+.32*cos(phase+.82*j)
					var socket:=Vector3(x-.42*sign_x,-.24,-.58)
					var arc:=[socket,Vector3(x-.35*sign_x,.34*y,-.04),Vector3(x,.66*y,.12),
						Vector3(x+.55*sign_x,.93*y,.057),Vector3(x+.88*sign_x,y,-.28)]
					_belf_cut(f,arc,[.32,.29,.19,.106,.019],PEARL if j!=1 else SLATE,.87)
					_beam(p+socket,p+Vector3(x-.36*sign_x,.35,-.056),.337,.256,TEAL,6)
			3:
				# Wind channels carved through paired ranks of salt.
				for j in 4:
					var q:=p+Vector3((j-1.5)*.705,-.42,-.19+.129*sin(j+phase))
					var head:=q+Vector3(.28*cos(phase),h+.39+.42*sin(j*1.17+phase),-.028)
					_beam(q,head-Vector3.UP*.135,.37,.216,SLATE if j==0 else TEAL,7)
					_lathe(head,[Vector2(.21,-.19),Vector2(.274,.04),Vector2(.143,.065)],PEARL,7)
					_lathe(head,[Vector2(.143,.065),Vector2(.108,-.106)],INK,7)
			4:
				# Broken nacre crescents, with a second curve visible through the gaps.
				for k in 2:
					var path:=[]
					var widths:=[]
					for j in 9:
						var a:=float(j)/8.
						var x:=a*2.-1.
						var y:=h*(1.-sin(PI*a)*.79)+.39*x*sin(phase)-.26*k
						path.append(Vector3(x*(1.67-.32*k)+.21*k,y,-.46*x*x+.12*k))
						widths.append(.019+(.285-.145*k)*pow(maxf(0.,sin(PI*a)),1.24))
					_belf_cut(f,path,widths,PEARL if k==0 else TEAL,.69)
				var drop:=p+Vector3(.22,.96+.3*cos(phase),-.03)
				_beam(drop-Vector3.UP*.43,drop,.017,.19,BRONZE,6)
				_beam(drop+Vector3.UP*.46,drop-Vector3.UP*.032,.014,.194,GLASS,6)
