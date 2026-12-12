extends Node3D
# The Meridian laboratory. The same sea chart crosses the inlaid floor,
# the great scale at the north end, and the hands of the floating orrery.
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const DEPTH:=13.02
const WIDTH:=10.60
const BAY:=4.34
const EQUINOX:=Vector3(0,8.15,-9.41)

enum { MASONRY, MARBLE, TIMBER, METAL, VITREOUS, FLAME, PORCELAIN, WATER }
const ROCK:=Color("62767a")
const PALE:=Color("c7c5aa")
const NIGHT:=Color("111e31")
const INK:=Color("142f39")
const PINE:=Color("17615a")
const JADE:=Color("247970")
const HAZE:=Color("5ba6b2")
const LAPIS:=Color("224370")
const WOOD:=Color("78513a")
const EBONY:=Color("33262a")
const COPPER:=Color("ac6742")
const BRASS:=Color("b88948")
const GOLD:=Color("edc47a")
const PAPER:=Color("dbc99b")
const PEARL:=Color("d9e6d9")
const HONEY:=Color("ffcc7d")
const MINT:=Color("69f5d6")
const FROST:=Color("a7eaff")
const DRAUGHT:=[Color("48f0b0"),Color("53cde7"),Color("ffa864"),Color("b8a4ff"),Color("bde77a"),Color("449ed2")]

class Batch:
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()

static var _compiled:={}
var _layers:={}
var _work:={}
var _rng:=RandomNumberGenerator.new()
var _moving:Array[Node3D]=[]
var _rates:=PackedFloat32Array()
var _inclinations:Array[Basis]=[]
var _clock:=0.

func _ready()->void:
	if _compiled.is_empty():
		_rng.seed=47329
		_layer("Laboratory")
		_meridian()
		_north()
		for s:float in [-1.,1.]:
			_gallery(s)
			_class(s)
		_layer("Canopy")
		_south()
		_vault()
		_orrery()
		_bake()
		_layers.clear()
		_work={}
	for title:String in _compiled:
		var frame:=Node3D.new()
		frame.name=title
		add_child(frame)
		for material:int in _compiled[title]:
			var item:=MeshInstance3D.new()
			item.name="Surface%d"%material
			item.mesh=_compiled[title][material]
			if material in [VITREOUS,FLAME,WATER] or title=="Canopy":
				item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			frame.add_child(item)
		if title in ["Laboratory","Canopy"]:continue
		var i:=_moving.size()
		_moving.append(frame)
		_rates.append([.093,-.126,.165,-.329,.217,-.129,.097][i])
		_inclinations.append(Basis.from_euler(Vector3([.18,.99,-.29,.21,-.19,.25,-.17][i],
			[.08,.56,-.11,.15,-.11,.25,-.12][i],[.04,.56,.27,-.32,.37,-.31,.24][i])))
	_process(0.)

func _process(dt:float)->void:
	_clock=fmod(_clock+dt,TAU*1000.)
	for i in _moving.size():
		var wheel:=_moving[i]
		wheel.position=EQUINOX+U*(.084*sin(_clock*.764))
		wheel.basis=_inclinations[i]*Basis(U,_rates[i]*_clock)

func _layer(title:String)->void:
	_work={}
	_layers[title]=_work

func _material(kind:int)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=[.84,.38,.69,.32,.23,.26,.45,.16][kind]
	if kind==METAL:
		m.metallic=.61
		m.rim_enabled=true
		m.rim=.24
		m.rim_tint=.68
	if kind in [MASONRY,MARBLE,TIMBER]:
		var noise:=FastNoiseLite.new()
		noise.seed=1804+kind*181
		noise.frequency=.041 if kind==MARBLE else .076
		noise.fractal_octaves=5
		var img:=noise.get_seamless_image(128,128,false,false,.15)
		img.convert(Image.FORMAT_L8)
		var data:=img.get_data()
		for j in data.size():
			var d:=data[j]/255.
			var vein:=smoothstep(.0,.11,absf(d-.47)) if kind==MARBLE else d
			data[j]=clampi(roundi(144.+60.*d+50.*vein),0,255)
		var tint:=Image.create_from_data(128,128,false,Image.FORMAT_L8,data)
		tint.generate_mipmaps()
		m.albedo_texture=ImageTexture.create_from_image(tint)
		m.uv1_triplanar=true
		m.uv1_triplanar_sharpness=4.
		m.uv1_scale=[Vector3.ONE*.36,Vector3(.34,.21,.23),Vector3(1.09,.131,.73)][kind]
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	elif kind in [VITREOUS,FLAME]:
		m.emission_enabled=true
		m.emission=Color.WHITE
		m.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_energy_multiplier=1.28 if kind==VITREOUS else 3.42
	elif kind==WATER:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color=Color(1,1,1,.28)
		m.rim_enabled=true
		m.rim=.61
		m.rim_tint=.47
	return m

func _bake()->void:
	var materials:={}
	for title:String in _layers:
		var result:={}
		for k:int in _layers[title]:
			var b:Batch=_layers[title][k]
			var arrays:=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=b.points
			arrays[Mesh.ARRAY_NORMAL]=b.normals
			arrays[Mesh.ARRAY_COLOR]=b.colors
			arrays[Mesh.ARRAY_INDEX]=b.indices
			var mesh:=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			if not materials.has(k):materials[k]=_material(k)
			mesh.surface_set_material(0,materials[k])
			result[k]=mesh
		_compiled[title]=result

# Clockwise faces. A fourth vertex equal to C produces a triangular facet.
func _facet(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,k:int)->void:
	var normal:=(c-a).cross(b-a)
	if normal.length_squared()<1.e-14:return
	normal=normal.normalized()
	if not _work.has(k):_work[k]=Batch.new()
	var batch:Batch=_work[k]
	var start:=batch.points.size()
	batch.points.append(a)
	batch.points.append(b)
	batch.points.append(c)
	var quad:=d!=c
	if quad:batch.points.append(d)
	for i in (4 if quad else 3):
		batch.normals.append(normal)
		batch.colors.append(col)
		batch.indices.append(start+i)
	if quad:
		batch.indices.append(start)
		batch.indices.append(start+2)

func _box(p:Vector3,size:Vector3,col:Color,k:=MASONRY,axes:=Basis.IDENTITY)->void:
	var x:=axes.x*size.x*.5
	var y:=axes.y*size.y*.5
	var z:=axes.z*size.z*.5
	_facet(p-x-y+z,p-x+y+z,p+x+y+z,p+x-y+z,col,k)
	_facet(p+x-y-z,p+x+y-z,p-x+y-z,p-x-y-z,col,k)
	_facet(p+x-y+z,p+x+y+z,p+x+y-z,p+x-y-z,col,k)
	_facet(p-x-y-z,p-x+y-z,p-x+y+z,p-x-y+z,col,k)
	_facet(p-x+y+z,p-x+y-z,p+x+y-z,p+x+y+z,col,k)
	_facet(p-x-y-z,p-x-y+z,p+x-y+z,p+x-y-z,col,k)

func _cone(a:Vector3,b:Vector3,r:float,h:float,col:Color,k:=METAL,n:=8)->void:
	var axis:=a.direction_to(b)
	var x:=axis.cross(X if absf(axis.y)>.9 else U).normalized()
	var y:=axis.cross(x)
	var prev:=x
	for j in range(1,n+1):
		var theta:=TAU*j/n
		var p:=x*cos(theta)+y*sin(theta)
		if h<.00001:_facet(b,a+p*r,a+prev*r,a+prev*r,col,k)
		else:_facet(a+prev*r,b+prev*h,b+p*h,a+p*r,col,k)
		prev=p

func _rod(a:Vector3,b:Vector3,r:float,col:=BRASS,k:=METAL,n:=6)->void:
	_cone(a,b,r,r,col,k,n)

func _band(o:Vector3,x:Vector3,y:Vector3,r:float,w:float,col:Color,k:=METAL,n:=36)->void:
	var prev:=x
	for j in range(1,n+1):
		var t:=TAU*j/n
		var p:=x*cos(t)+y*sin(t)
		if w>=r:_facet(o,o+prev*r,o+p*r,o+p*r,col,k)
		else:_facet(o+prev*(r-w),o+prev*r,o+p*r,o+p*(r-w),col,k)
		prev=p

func _hoop(o:Vector3,x:Vector3,y:Vector3,r:float,w:float,col:Color,k:=METAL,n:=36)->void:
	var prev:=o+x*r
	for j in range(1,n+1):
		var t:=TAU*j/n
		var q:=o+(x*cos(t)+y*sin(t))*r
		_rod(prev,q,w,col,k,5)
		prev=q

func _orb(o:Vector3,r:float,col:Color,k:int,n:=10,flat:=1.)->void:
	var levels:=maxi(4,n/2)
	var prev:=o-U*r*flat
	var radius:=.0001
	for j in range(1,levels+1):
		var theta:=PI*j/levels
		var next:=o-U*(cos(theta)*r*flat)
		var q:=r*sin(theta)
		_cone(prev,next,radius,q,col,k,n)
		prev=next
		radius=q

func _star(o:Vector3,x:Vector3,y:Vector3,r:float,col:Color,k:=FLAME,arms:=4)->void:
	for j in arms:
		var t:=TAU*j/arms
		var q:=o+(x*cos(t)+y*sin(t))*r
		var a:=o+(x*cos(t-PI/arms)+y*sin(t-PI/arms))*r*.209
		var b:=o+(x*cos(t+PI/arms)+y*sin(t+PI/arms))*r*.209
		_facet(o,a,q,b,col,k)

func _curve(a:Vector3,b:Vector3,c:Vector3,d:Vector3,width:float,col:Color,k:=METAL,n:=8)->void:
	var p:=a
	for i in range(1,n+1):
		var q:=a.bezier_interpolate(b,c,d,i/float(n))
		_rod(p,q,width,col,k,5)
		p=q

# Compass rose with decans around the outside, and a chain of lunar phases.
func _meridian()->void:
	_box(-U*.23,Vector3(21.54,.414,26.4),NIGHT,MARBLE)
	for i in range(-9,9):
		for j in range(-11,11):
			var p:=Vector3((i+.5)*1.18,-.045,(j+.5)*1.184)
			var col:=ROCK.lerp(INK,.32+.148*((i+j+30)%2))
			if i in [-6,5] or j in [-10,9]:col=JADE.lerp(INK,.54)
			if absf(p.x)>7.:col=INK
			_box(p,Vector3(1.165,.09,1.169),col.lightened(_rng.randf_range(-.041,.03)),MARBLE)
	for s:float in [-1.,1.]:
		for d:float in [4.78,4.87,5.91]:
			_box(X*d*s,Vector3(.034,.009,26.),GOLD if d==4.87 else BRASS,METAL)
		for j in range(-10,11):
			var p:=X*5.31*s+Z*1.184*j+U*.011
			_facet(p+X*.342,p+Z*.46,p-X*.342,p-Z*.46,JADE,MARBLE)
			_star(p+U*.003,X,Z,.228,GOLD,METAL)
	var o:=U*.013
	_band(o,X,Z,4.46,4.46,INK,MARBLE,96)
	_band(o+U*.002,X,Z,3.54,3.54,Color("214649"),MARBLE,96)
	for r:float in [4.466,4.348,3.958,3.616,3.554,2.351,2.215,1.741,.615]:
		_band(o+U*.006,X,Z,r,.029 if r>2. else .049,BRASS,METAL,96)
	for j in 96:
		var t:=TAU*j/96.
		var v:=X*cos(t)+Z*sin(t)
		var w:=Z*cos(t)-X*sin(t)
		var p:=o+v*4.299+U*.007
		var h:=.28 if j%4==0 else .132
		_facet(p-w*.017,p+w*.017,p+w*.013-v*h,p-w*.013-v*h,GOLD,METAL)
		if j%4:continue
		var d:=o+v*3.794+U*.008
		if j%8==0:_star(d,v,w,.146,FROST if j%24==0 else GOLD,VITREOUS if j%24==0 else METAL)
		else:_band(d,v,w,.081,.026,GOLD,METAL,12)
	for j in 16:
		var t:=j*TAU/16.
		var v:=X*cos(t)+Z*sin(t)
		var w:=Z*cos(t)-X*sin(t)
		var p:=o+U*(.012 if j%2==0 else .009)
		var tip:=p+v*(3.46 if j%4==0 else 2.92 if j%2==0 else 2.14)
		var left:=p+w*.448+v*.723
		var right:=p-w*.448+v*.723
		_facet(p,left,tip,tip,GOLD if j%4==0 else HAZE,METAL)
		_facet(p,tip,right,right,BRASS if j%4==0 else PINE,METAL)
	_band(o+U*.016,X,Z,.611,.611,NIGHT,MARBLE)
	_band(o+U*.018,X,Z,.578,.045,GOLD,METAL)
	_star(o+U*.022,X,Z,.514,MINT,VITREOUS,8)
	for s:float in [-1.,1.]:
		for j in 6:
			var p:=o+Z*s*(5.2+j*1.12)
			_band(p,X,Z,.274,.023,BRASS,METAL,24)
			_band(p+U*.002,X,Z,.201,.201,PAPER,MARBLE,24)
			if j!=5:
				_band(p+U*.004,X,Z,.196,.196,INK,MARBLE,24)
				for k in 16:
					var alpha:=PI*k/16.-PI*.5
					var beta:=PI*(k+1)/16.-PI*.5
					var a:=p+U*.007
					var b:=a+X*.185*cos(alpha)+Z*.185*sin(alpha)
					var c:=a+X*.185*cos(beta)+Z*.185*sin(beta)
					var d:=a+X*.185*cos(beta)*(1.-j*.371)+Z*.185*sin(beta)
					var e:=a+X*.185*cos(alpha)*(1.-j*.371)+Z*.185*sin(alpha)
					_facet(e,b,c,d,PEARL,MARBLE)

# The figures of the shipwrights' sky. Chain links also define the drawings
# on the slates and in the little round instruments beside the workbooks.
const CHARTS:=[
	[Vector2(-1,-.03),Vector2(-.84,.22),Vector2(-.4,.33),Vector2(.16,.27),Vector2(.55,.02),Vector2(.8,.21),
	Vector2(.68,.46),Vector2(1,.38),Vector2(.94,.083),Vector2(.8,.21),Vector2(.55,.02),Vector2(.11,-.16),
	Vector2(-.13,-.39),Vector2(-.19,-.148),Vector2(-.76,-.28),Vector2(-1,-.03)],
	[Vector2(-.96,-.09),Vector2(-.58,.2),Vector2(-.2,.09),Vector2(0,-.17),Vector2(.21,.17),Vector2(.51,.28),
	Vector2(1,.029),Vector2(.49,.05),Vector2(.18,-.148),Vector2(-.03,-.39),Vector2(-.44,-.06),Vector2(-.96,-.09)],
	[Vector2(-.89,-.11),Vector2(-.56,-.39),Vector2(.53,-.39),Vector2(.91,-.06),Vector2(-.89,-.11),
	Vector2(-.17,.54),Vector2(-.17,-.09),Vector2(.48,.067),Vector2(-.17,.54)]]

func _chart(o:Vector3,x:Vector3,y:Vector3,r:float,pattern:int,dim:=false)->void:
	var last:=Vector3.ZERO
	for pt:Vector2 in CHARTS[pattern]:
		var here:=o+(x*pt.x+y*pt.y)*r
		if last!=Vector3.ZERO:_rod(last,here,.0054*r,HAZE if dim else GOLD,METAL if dim else VITREOUS,4)
		_star(here,x,y,r*(.027+.034*absf(sin(pt.x*63.1))),PAPER if dim else FROST,METAL if dim else FLAME)
		last=here

func _arch(c:Vector3,x:Vector3,w:float,h:float,r:float,col:Color,k:=MASONRY,n:=20)->void:
	var p:=c-w*x
	for i in range(1,n+1):
		var a:=-cos(PI*i/n)
		var q:=c+x*w*a+U*h*sqrt(maxf(.0,1.-absf(a)*(.64+.36*absf(a))))
		_rod(p,q,r,col,k,7)
		p=q

func _lancet(o:Vector3,x:Vector3,face:Vector3,w:float,h:float,phase:int)->void:
	# Hand-leaded windows gradate from deep ocean glass into dawn.
	var top:=h-w*1.43
	var base:=o+U*top
	var offset:=face*.026
	for col in 8:
		var t:=col*.25-1.
		var u:=t+.25
		var a:=o+x*w*t
		var b:=o+x*w*u
		var y:=top+1.43*w*sqrt(1.-absf(t)*(.64+.36*absf(t)))
		var z:=top+1.43*w*sqrt(1.-absf(u)*(.64+.36*absf(u)))
		for j in 8:
			var left:=a+U*j*y*.125
			var right:=b+U*j*z*.125
			var hi:=right+U*z*.125
			var lo:=left+U*y*.125
			var center:=(left+right+lo+hi)*.25
			var tone:=LAPIS.lerp(PINE,j/9.).lerp(HAZE,.318+.128*cos(phase+j*4.07+col*.694))
			_facet(left,right,hi,lo,tone.darkened(.367),VITREOUS)
			var f:=face*.008
			_facet(center.lerp((left+lo)*.5,.948)+f,center.lerp((left+right)*.5,.948)+f,
					center.lerp((hi+right)*.5,.948)+f,center.lerp((lo+hi)*.5,.948)+f,tone,VITREOUS)
		if col%2==0:_rod(a+offset,a+U*y+offset,.028,INK,METAL,4)
	for s:float in [-1.,1.]:
		_rod(o+s*x*w,base+s*x*w,.121,PALE,MASONRY,8)
		_rod(o+s*x*(w-.12)+offset,base+s*x*(w-.12)+offset,.032,GOLD)
		var spring:=base+x*s*w*.485-U*.318*w
		_arch(spring+offset,x,w*.461,w*.793,.049,BRASS,METAL,10)
	_arch(base,x,w,w*1.43,.133,PALE)
	_arch(base+offset,x,w-.116,w*1.43-.134,.032,GOLD,METAL)
	var eye:=base+face*.06+U*w*.612
	for j in 4:
		var d:=x*cos(PI*j*.5)+U*sin(PI*j*.5)
		_band(eye+d*w*.21,x,U,w*.184,.027,GOLD,METAL,16)
	_star(eye+face*.017,x,U,w*.334,FROST if phase%2 else HONEY,VITREOUS,8)
	_chart(o+face*.092+U*top*.638,x,U,w*.864,phase%3)

func _lantern(o:Vector3,scale_factor:float)->void:
	var h:=scale_factor
	_cone(o-U*h*.34,o+U*h*.34,.13*h,.21*h,HONEY,FLAME,6)
	for i in 6:
		var p:=(X*cos(TAU*i/6.)+Z*sin(TAU*i/6.))*h
		_rod(o-U*h*.34+p*.13,o+U*h*.34+p*.21,.017*h,BRASS,METAL,4)
	for s:float in [-1.,1.]:
		var p:=o+U*s*h*.34
		_cone(p,p+U*s*h*.249,(.246 if s>0 else .171)*h,.036*h,BRASS,METAL,8)
		_orb(p+U*s*h*.266,.061*h,GOLD,METAL,6)

func _gallery(s:float)->void:
	var face:=-X*s
	var plane:=X*s*WIDTH
	_box(plane-face*.154+U*4.72,Vector3(.31,9.52,26.34),INK)
	for j in 6:
		var base:=plane+Z*(j-2.5)*BAY
		_lancet(base+face*.043+U*2.08,Z,face,1.57,6.83,j+int(2.+s))
		_box(base+face*.094+U*.986,Vector3(.186,1.976,BAY-.014),EBONY,TIMBER)
		for h:float in [.19,1.867,2.022,9.136]:
			_box(base+face*.12+U*h,Vector3(.47,.115,BAY),BRASS if h==2.022 else WOOD,TIMBER if h!=2.022 else METAL)
		if j%2==int((s+1.)*.5):_cabinet(base+face*.277,face)
		else:
			for n in 6:
				var p:=base+face*.262+Z*(n-2.5)*.564
				_box(p+U*.992,Vector3(.121,1.467,.532),WOOD,TIMBER)
				_box(p+U*.991+face*.062,Vector3(.071,1.291,.419),EBONY,TIMBER)
				_star(p+U*1.036+face*.12,Z,U,.173,BRASS,METAL)
			_box(base+face*.556+U*.939,Vector3(.53,.087,3.393),WOOD,TIMBER)
			for k in range(-2,3):_flask(base+face*.586+U*.982+Z*k*.553,(k+4+j)%6,.86+.18*cos(j+k*6.))
	for i in 7:
		var post:=plane+face*.44+Z*clampf((i-3.)*BAY,-12.52,12.52)
		_box(post+U*4.623,Vector3(.738,9.262,.683),ROCK)
		for n in range(-1,2):
			var p:=post+Z*n*.301+face*(.287 if n else .397)
			_rod(p+U*.376,p+U*9.38,.146 if n else .196,PALE if n else PINE,MARBLE,10)
			_rod(p+U*.531+face*.139,p+U*9.12+face*.139,.023,BRASS,METAL,4)
		for h:float in [.17,.351,.589,3.696,8.921,9.19,9.354]:
			_box(post+face*.047+U*h,Vector3(1.123,.133,1.089),BRASS if h in [.589,3.696,8.921] else PALE,METAL if h in [.589,3.696,8.921] else MASONRY)
		if i in [0,6]:continue
		var lamp:=post+face*1.05+U*4.04
		_rod(lamp+U*.511,lamp+U*.511-face*.638,.044,BRASS)
		_curve(lamp+U*.504,lamp+U*.92,lamp+U*.849-face*.564,lamp+U*1.32-face*.548,.029,GOLD)
		_lantern(lamp,.896)
		var pediment:=post+face*.722+U*6.624
		_band(pediment,Z,U,.402,.402,NIGHT,MARBLE)
		_band(pediment+face*.009,Z,U,.403,.043,BRASS)
		_star(pediment+face*.018,Z,U,.344,GOLD,METAL,i+3)


func _gable(s:float)->void:
	var wall:=Z*DEPTH*s
	var face:=-Z*s
	_box(wall-face*.139+U*4.68,Vector3(21.28,9.392,.28),INK)
	for j in 28:
		var t:=PI*j/28.
		var a:=wall+X*WIDTH*cos(t)+U*9.36
		var b:=wall+X*WIDTH*cos(t+PI/28.)+U*9.36
		_facet(a,b,b+U*4.886*sin(t+PI/28.),a+U*4.886*sin(t),NIGHT,MASONRY)
	for side:float in [-1.,1.]:
		var axis:=X*side
		_lancet(wall+axis*6.084+U*.97+face*.054,X,face,1.614,8.06,5+int(side))
		_lancet(wall+axis*9.055+U*1.35+face*.054,X,face,.72,6.41,7+int(side))
		for w:float in [4.063,8.032]:
			var p:=wall+axis*w+face*.239
			_rod(p,p+U*11.424,.257,PALE,MASONRY,10)
			_rod(p+face*.242,p+U*11.422+face*.242,.072,BRASS,METAL)
			for y:float in [.19,.423,1.07,8.41,8.724]:
				_rod(p+U*y,p+U*(y+.123),.369,BRASS,METAL,10)
		var desk:=wall+axis*6.141+face*.546
		_box(desk+U*.435,Vector3(3.82,.869,1.04),EBONY,TIMBER)
		_box(desk+U*.896,Vector3(3.921,.103,1.191),WOOD,TIMBER)
		for j in 7:
			var p:=desk+X*(j-3.)*.496
			_box(p+U*.463+face*.537,Vector3(.456,.631,.076),WOOD,TIMBER)
			_orb(p+U*.512+face*.592,.043,GOLD,METAL,6)
			if j%2:_flask(p+U*.951,j,.79)
			else:_candle(p+U*.951,.27+.072*cos(j*61.))
	_arch(wall+face*.209+U*8.15,X,3.98,5.201,.181,PALE)
	_arch(wall+face*.334+U*8.15,X,3.827,4.968,.057,BRASS,METAL)

func _north()->void:
	_gable(-1.)
	var p:=-Z*12.914+U*6.963
	_band(p,X,U,3.914,3.914,NIGHT,MARBLE,80)
	for j in range(1,8):
		var r:=j*.477
		_band(p+Z*.019,X,U,r,.012 if j<7 else .064,JADE if j<7 else GOLD,METAL,72)
	for j in 120:
		var t:=TAU*j/120.
		var v:=X*cos(t)+U*sin(t)
		_rod(p+Z*.054+v*3.509,p+Z*.054+v*(3.836 if j%5==0 else 3.626),.014 if j%5 else .026,GOLD,METAL,4)
		if j%10==0:
			_rod(p+Z*.022+v*.45,p+Z*.022+v*3.287,.008,JADE,METAL,4)
			_star(p+Z*.066+v*3.025,X,U,.197,HONEY,VITREOUS,6)
	for i in 145:
		var theta:=_rng.randf()*TAU
		var q:=p+Z*.045+(X*cos(theta)+U*sin(theta))*_rng.randf_range(.41,2.966)
		_star(q,X,U,_rng.randf_range(.015,.068),HAZE if i%4 else FROST,VITREOUS)
	_chart(p+U*1.422+Z*.088,X,U,1.496,0)
	_chart(p-U*.34+Z*.088-X*1.401,X,U,.925,1)
	_chart(p-U*.647+Z*.088+X*1.151,X,U,1.08,2)
	_hoop(p+Z*.058,X,U,3.914,.091,BRASS,METAL,72)
	for s:float in [-1.,1.]:
		var stem:=X*2.554*s-Z*12.151
		_box(stem+U*.166,Vector3(1.195,.336,1.01),ROCK)
		_cone(stem+U*.342,stem+U*2.398,.453,.291,PINE,MARBLE,10)
		_cone(stem+U*2.389,stem+U*2.716,.322,.571,BRASS,METAL,10)
		_lantern(stem+U*3.421,1.13)
		for j in 3:
			var a:=stem+U*(1.726+j*.161)
			_curve(a,a-X*s*.527+Z*.24,a-X*s*.396+Z*.77,a-X*s*1.03+Z*(.73-j*.121)+U*(.831+j*.109),.047,GOLD)
	var lectern:=-Z*12.075
	_box(lectern+U*.494,Vector3(3.569,.981,1.236),EBONY,TIMBER)
	_box(lectern+U*1.023,Vector3(3.723,.118,1.36),BRASS,METAL)
	_box(lectern+U*1.108,Vector3(3.744,.078,1.391),PINE,MARBLE)
	for j in range(-2,3):
		_star(lectern+U*.498+Z*.629+X*j*.665,X,U,.215,GOLD,METAL,8)
	_book(lectern+U*1.152,Basis.IDENTITY,1.31)
	for s:float in [-1.,1.]:_candle(lectern+U*1.151+X*1.389*s,.429)

func _south()->void:
	_gable(1.)
	var p:=Z*12.8
	for s:float in [-1.,1.]:
		var x:=X*s
		var post:=p+x*2.419
		_box(post+U*2.086,Vector3(.84,4.18,.709),PALE)
		_rod(post-Z*.34,post-Z*.34+U*4.37,.234,PINE,MARBLE,10)
		for height:float in [.104,.598,3.933,4.269]:
			_box(post+U*height,Vector3(.989,.19,.972),BRASS,METAL)
		for j in 4:
			var q:=p+x*(.257+j*.501)
			_box(q+U*2.073,Vector3(.482,4.151,.179),WOOD,TIMBER)
			for i in 3:
				_box(q+U*(.745+i*1.319)-Z*.117,Vector3(.351,1.109,.121),EBONY,TIMBER)
				_star(q+U*(.745+i*1.319)-Z*.188,X,U,.142,BRASS,METAL,6)
		for y:float in [.196,1.338,2.792,4.025]:
			_box(p+x*1.015-Z*.188+U*y,Vector3(2.011,.092,.121),BRASS,METAL)
		var handle:=p+x*.465+U*1.946-Z*.28
		_hoop(handle,X,U,.196,.035,GOLD)
		_orb(handle+U*.211,.106,BRASS,METAL)
		_lantern(post+U*2.641-Z*.76,1.03)
	_arch(p+U*4.128,X,2.395,3.214,.351,PALE)
	_arch(p+U*4.128-Z*.317,X,2.223,3.039,.098,BRASS,METAL)
	_band(p+U*5.481,X,U,.999,.998,PINE,MARBLE)
	_star(p+U*5.481-Z*.032,X,U,.827,MINT,VITREOUS,12)
	_band(p+U*5.481-Z*.058,X,U,.994,.065,GOLD)
	_lancet(p+U*7.962,X,-Z,1.528,4.053,5)

func _vault()->void:
	for j in 7:
		var o:=U*9.39+Z*clampf((j-3)*BAY,-12.731,12.731)
		for i in 32:
			var angle:=PI*i/32.
			var a:=o+X*10.616*cos(angle)+U*4.847*sin(angle)
			var b:=o+X*10.616*cos(angle+PI/32.)+U*4.847*sin(angle+PI/32.)
			_rod(a,b,.209,PALE,MASONRY,8)
			_rod(a-U*.178,b-U*.178,.061,GOLD,METAL,5)
			if j==6:continue
			var span:=Z*(BAY+.293)
			var lift:=U*.068
			_facet(a+lift,b+lift,b+span+lift,a+span+lift,NIGHT.lerp(LAPIS,.328+.174*cos(i*.586)),MASONRY)
			_rod(a,a+span,.036,BRASS,METAL,5)
			for k in 4:
				var p:=a.lerp(b,_rng.randf())+span*_rng.randf()-U*.046
				_star(p,a.direction_to(b),Z,_rng.randf_range(.025,.121),HAZE if k%3 else FROST,VITREOUS)
		if j==6:continue
		for s:float in [-1.,1.]:
			var anchor:=o+X*5.567*s+Z*BAY*.5
			_rod(anchor-U*.578,anchor+U*4.09,.025,BRASS)
			_lantern(anchor-U*1.153,1.097)
		_chart(o+Z*BAY*.5+U*4.621,X,Z,1.84,j%3)

# Brass meridians, engraved equator and a charted sea globe each rotate
# in their own plane. Everything is batched once per moving frame.
func _orrery()->void:
	var o:=Vector3.ZERO
	_layer("Meridian")
	for r:float in [2.019,2.284]:
		_hoop(o,X,Z,r,.039,BRASS,METAL,72)
	_band(o,X,Z,2.264,.238,EBONY,TIMBER,72)
	for j in 96:
		var t:=TAU*j/96.
		var d:=X*cos(t)+Z*sin(t)
		_rod(d*2.046,d*(2.236 if j%4==0 else 2.157),.016 if j%4 else .028,GOLD,METAL,4)
		if j%8==0:
			_orb(d*2.292,.063,MINT,VITREOUS,6)
			_star(d*2.431,d,d.cross(U),.144,GOLD,METAL,6)
	_layer("Solstice")
	_hoop(o,X,Z,1.746,.047,GOLD,METAL,64)
	_hoop(o,X,U,1.691,.032,BRASS,METAL,64)
	for s:float in [-1.,1.]:
		_orb(X*1.713*s,.146,BRASS,METAL)
		_orb(X*1.856*s,.066,HONEY,FLAME)
		_cone(U*1.082*s,U*1.726*s,.103,.028,GOLD,METAL,10)
	_layer("Ocean")
	_orb(o,1.053,Color("176374"),VITREOUS,32)
	_rod(-U*1.316,U*1.316,.064,GOLD)
	for j in range(-3,4):
		var t:=PI*j/8.
		_hoop(U*1.054*sin(t),X,Z,1.054*cos(t),.012,BRASS,METAL,48)
	for j in 6:_hoop(o,X.rotated(U,PI*j/6.),U,1.056,.012,BRASS,METAL,48)
	for j in 13:
		var axis:=(X*cos(j*2.4)+Z*sin(j*2.4)+U*_rng.randf_range(-1.,1.)).normalized()
		var a:=axis.cross(U).normalized()
		var b:=a.cross(axis).normalized()
		var last:=axis+a*.241
		for i in range(1,21):
			var t:=TAU*i/20.
			var next:=axis+a*cos(t)*(.256+.127*sin(j+t*3.))+b*sin(t)*(.432+.124*cos(t*5.))
			var c:=next.normalized()*1.073
			var d:=last.normalized()*1.073
			_facet(axis*1.081,c,d,d,JADE.lerp(PALE,.283+.123*sin(i*.713)),VITREOUS)
			_rod(d,c,.011,GOLD,METAL,4)
			last=next
	for i in 4:
		_layer(["Ember","Shoal","Vesper","Dawn"][i])
		var r:=1.357+i*.527
		var p:=(X*cos(i*2.237)+Z*sin(i*2.237))*r
		var size:float=[.118,.197,.279,.164][i]
		_hoop(o,X,Z,r,.018,BRASS,METAL,64)
		_orb(p,size,[HONEY,FROST,Color("cc9053"),MINT][i],VITREOUS,14)
		_hoop(p,X,Z,size*1.046,.016,GOLD,METAL,20)
		if i==2:_band(p,X,U.lerp(Z,.61).normalized(),size*1.974,size*.62,GOLD,METAL,36)
		for j in 8:
			var a:=(.115+.068*j)*(1. if i%2==0 else -1.)
			_orb(p.rotated(U,a),.031-.0025*j,MINT if i%2 else HONEY,FLAME,6)


func _candle(base:Vector3,h:float)->void:
	var top:=base+U*h
	_cone(base,base+U*.068,.089,.059,BRASS,METAL)
	_rod(base+U*.063,top,.048,PAPER,PORCELAIN,7)
	_cone(top,top+U*.042,.022,.042,HONEY,FLAME,6)
	_cone(top+U*.042,top+X*.028+U*.163,.042,.0,HONEY,FLAME,6)

func _cabinet(o:Vector3,face:Vector3)->void:
	# Two courses of small apothecary drawers below a scalloped recess.
	_box(o+U*1.126,Vector3(.289,2.24,3.713),EBONY,TIMBER)
	for j in 7:
		for i in 2:
			var p:=o+Z*(j-3)*.466+U*(.357+i*.367)+face*.429
			_box(p,Vector3(.698,.341,.44),WOOD,TIMBER)
			_box(p+face*.354,Vector3(.039,.162,.264),BRASS,METAL)
			_orb(p+face*.378,.051,GOLD,METAL,6)
	for s:float in [-1.,1.]:
		var post:=o+Z*s*1.734+face*.391
		_box(post+U*1.213,Vector3(.644,2.427,.16),WOOD,TIMBER)
		_rod(post+face*.28+U*.876,post+face*.28+U*2.381,.117,BRASS)
	_arch(o+face*.612+U*2.267,Z,1.719,.616,.099,WOOD,TIMBER,14)
	for i in 3:
		var plank:=o+U*(.966+.712*i)+face*.397
		_box(plank,Vector3(.921,.108,3.785),WOOD,TIMBER)
		_rod(plank+face*.452-Z*1.812,plank+face*.452+Z*1.812,.032,GOLD)
		if i<2:
			for j in 7:
				var p:=plank+Z*(j-3)*.435+U*.054
				_flask(p,_rng.randi_range(0,5),.64+.193*_rng.randf())

func _flask(base:Vector3,style:int,scale_factor:float)->void:
	var dye:Color=DRAUGHT[style%6]
	var w:=scale_factor*(.211 if style%3==0 else .154)
	var h:=scale_factor*(.538 if style%3==0 else .689)
	var shoulder:=.481 if style%3==2 else .623
	var profile:=[Vector2(.0,.617),Vector2(.089,.861),Vector2(.316,1.),
			Vector2(shoulder,.801 if style%3 else .982),Vector2(.718,.309),Vector2(.886,.296)]
	var n:=6 if style%2 else 9
	var fill:=.386+.067*cos(style*32.)
	for i in range(1,profile.size()):
		var a:Vector2=profile[i-1]
		var b:Vector2=profile[i]
		var p:=base+U*h*a.x
		var q:=base+U*h*b.x
		_cone(p,q,w*a.y,w*b.y,FROST,WATER,n)
		if a.x<fill:
			var t:=clampf((fill-a.x)/(b.x-a.x),0.,1.)
			var top:=p.lerp(q,t)
			var radius:=lerpf(a.y,b.y,t)*w*.941
			_cone(p,top,w*a.y*.941,radius,dye.darkened(.18 if i<2 else .0),VITREOUS,n)
			if b.x>=fill:_band(top,X,Z,radius,radius,dye.lightened(.291),VITREOUS,n)
	for f:float in [.056,.172,.747,.863]:
		var p:=base+U*f*h
		var radius:=w*(.847 if f<.11 else .966 if f<.32 else .39)
		_rod(p,p+U*.019,radius,BRASS if f<.8 else GOLD,METAL,n)
	_cone(base+U*h*.887,base+U*h,.272*w,.338*w,WOOD,TIMBER,n)
	_band(base+U*h,X,Z,.34*w,.34*w,BRASS,METAL,n)
	var a:=base+U*.194*h+X*w*.916
	_rod(a,a+U*h*.224-X*w*.067,.009,FROST,VITREOUS,4)
	if style%3==0:
		_hoop(base+U*h*.58+Z*w*.775,Z,U,w*.532,.022,BRASS,METAL,10)

func _book(p:Vector3,axis:Basis,r:float)->void:
	var across:=axis.x*r
	var along:=axis.z*r
	for side:float in [-1.,1.]:
		var board:=axis*Basis.from_euler(Vector3(0,0,side*.132))
		var pad:=p+across*side*.216+U*.039*r
		_box(pad,Vector3(.456,.036,.592)*r,PINE,TIMBER,board)
		_box(pad+U*.047*r,Vector3(.414,.067,.548)*r,PAPER,PORCELAIN,board)
		var page:=pad+U*.084*r
		if side<0:
			_chart(page,board.x,-board.z,.17,1,true)
			_band(page,board.x,board.z,.191,.006,BRASS,METAL,18)
		else:
			for i in 9:
				var line:=page+along*(i-4.)*.044
				_box(line,Vector3(.247+.064*sin(i*2.73),.004,.012)*r,INK,PORCELAIN,board)
	_rod(p+along*.307+U*.04,p-along*.307+U*.04,.036*r,BRASS,METAL,6)

func _retort(o:Vector3,face:Vector3)->void:
	# A hammered copper kettle, enclosed spirit flame and a swan-neck
	# condenser which empties into a second blue vessel.
	var kettle:=o-Z*.638
	for i in 3:
		var d:=X*cos(TAU*i/3.)+Z*sin(TAU*i/3.)
		_rod(kettle+d*.41,kettle+d*.321+U*.339,.049,BRASS)
	_cone(kettle,kettle+U*.239,.148,.027,HONEY,FLAME,7)
	_cone(kettle+U*.236,kettle+U*.53,.291,.421,COPPER,METAL,14)
	_cone(kettle+U*.53,kettle+U*.806,.421,.249,BRASS,METAL,14)
	_cone(kettle+U*.806,kettle+U*.959,.249,.077,COPPER,METAL,14)
	for y:float in [.328,.551,.621,.784]:
		_hoop(kettle+U*y,X,Z,.36 if y<.4 else .423 if y<.6 else .381 if y<.7 else .274,.029,GOLD,METAL,14)
	var receiver:=o+Z*.681
	_curve(kettle+U*.946,kettle+U*1.918,receiver+U*1.662,receiver+U*.691,.042,GOLD,METAL,16)
	_rod(o+face*.277,o+face*.277+U*1.542,.033,BRASS)
	for j in 21:
		var t:=TAU*j/7.
		var a:=o+U*(1.008+j*.021)+(face*cos(t)+Z*sin(t))*.179
		var b:=o+U*(1.029+j*.021)+(face*cos(t+TAU/7.)+Z*sin(t+TAU/7.))*.179
		_rod(a,b,.018,COPPER,METAL,5)
	_flask(receiver,1,1.033)
	for j in 7:
		var p:=kettle+U*(1.06+j*.093)+face*(.106+.153*sin(j*2.6))+Z*.118*cos(j*.741)
		_orb(p,.016+.018*_rng.randf(),MINT,VITREOUS,5)

func _instrument(o:Vector3,face:Vector3)->void:
	var p:=o+U*.946
	_cone(o,o+U*.114,.409,.293,BRASS,METAL,10)
	_rod(o+U*.104,p,.053,GOLD)
	_hoop(p,Z,U,.583,.043,BRASS,METAL,28)
	_band(p,Z,U,.552,.551,INK,MARBLE,28)
	_chart(p+face*.039,Z,U,.417,2)
	for j in 12:
		var d:=Z*cos(TAU*j/12.)+U*sin(TAU*j/12.)
		_rod(p+d*.436+face*.024,p+d*.534+face*.024,.013,GOLD,METAL,4)
	_rod(p+face*.089-U*.318-Z*.281,p+face*.089+U*.387+Z*.343,.021,GOLD)
	_orb(p+face*.113,.062,HONEY,FLAME,8)

func _class(s:float)->void:
	var face:=-X*s
	for j in 4:
		var o:=X*s*7.694+Z*(j-1.5)*5.248
		for d:float in [-1.,1.]:
			var foot:=o+Z*d*1.819
			_box(foot+U*.083,Vector3(1.539,.163,.281),WOOD,TIMBER)
			for k:float in [-1.,1.]:
				var post:=foot+X*k*.527
				_cone(post+U*.163,post+U*.972,.116,.085,EBONY,TIMBER,8)
				for y:float in [.18,.27,.810,.886]:_rod(post+U*y,post+U*(y+.047),.129,BRASS)
				_rod(post+U*.617,post+U*.976-Z*d*.456,.059,WOOD,TIMBER)
			var seat:=o+Z*d*1.209+face*1.351
			for i in 3:
				var ray:=X*cos(TAU*i/3.)+Z*sin(TAU*i/3.)
				_rod(seat+ray*.318,seat+ray*.207+U*.563,.049,WOOD,TIMBER)
			_rod(seat+U*.509,seat+U*.609,.346,WOOD,TIMBER,10)
			_band(seat+U*.611,X,Z,.344,.344,PINE,PORCELAIN,10)
			_band(seat+U*.613,X,Z,.298,.021,BRASS,METAL,10)
		_box(o+U*.936,Vector3(1.739,.187,4.521),WOOD,TIMBER)
		_box(o+U*1.033,Vector3(1.798,.068,4.552),BRASS,METAL)
		_box(o+U*1.103,Vector3(1.815,.077,4.569),INK,MARBLE)
		var top:=o+U*1.142
		if j%2==int((s+1.)*.5):_retort(top,face)
		else:_instrument(top,face)
		for d:float in [-1.,1.]:
			var p:=top+Z*d*1.397
			_book(p+face*.414,Basis(U,-s*PI*.5+d*.148),.947)
			_candle(p-face*.571+Z*d*.398,.472)
			_flask(p-face*.323-Z*d*.202,_rng.randi_range(0,5),.841)
			_flask(p-face*.609-Z*d*.377,_rng.randi_range(0,5),.704)
			var inkwell:=p+face*.495+Z*d*.56
			_cone(inkwell,inkwell+U*.152,.12,.064,EBONY,PORCELAIN,7)
			_rod(inkwell+U*.151,inkwell+U*.178,.079,GOLD)
			var tip:=inkwell+Z*d*.307+U*.667
			_rod(inkwell+U*.079,tip,.008,GOLD,METAL,4)
			var mid:=inkwell.lerp(tip,.627)
			_facet(inkwell.lerp(tip,.419),mid+Z*.069,tip,mid-Z*.073,PAPER,PORCELAIN)

