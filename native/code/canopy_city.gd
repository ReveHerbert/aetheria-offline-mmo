extends Node3D
# The Hushed Boughs. All positions are in the local travelling frame.
# Surface batches are immutable once built and can be shared by subsequent visits.
enum { STONE, SLAB, INK, WOOD, BARK, BRASS, TRIM, ROOF, GLASS, DARK, GLOW, MOSS, LEAF, TIPS, DISTANT, WATER, ROCK, LIGHT }
const PALETTE = ["b2a488","deccab","344c43","634927","715838","eabf6e","decd9d","296756","ffb74d","193a3c","ffe69c","5c7935","537d40","a6bf4f","355851","488f88","576458","ecffad"]
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
static var _cache:Array[ArrayMesh]=[]
var _rng:=RandomNumberGenerator.new()
var _batch:Array=[]
var _shade:=1.0

class Part:
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var c:=PackedColorArray()
	var tint:Color
	func put(p:Vector3,normal:Vector3,color:Color)->void:
		v.append(p)
		n.append(normal)
		c.append(color)

func _ready()->void:
	if not _cache.size():
		_rng.seed=8294137
		for hex in PALETTE:
			var bucket:=Part.new()
			bucket.tint=Color(hex).srgb_to_linear()
			_batch.append(bucket)
		_land()
		_court()
		_skyline()
		_citadel()
		_gardens()
		_gate()
		_upper_gardens()
		_bake()
		_batch.clear()
	for i in _cache.size():
		var mesh_node:=MeshInstance3D.new()
		mesh_node.mesh=_cache[i]
		mesh_node.name="Boughs_%02d"%i
		if i in [DISTANT,WATER,GLASS,GLOW,LIGHT]:mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh_node)

# The same light pattern crosses the joints and metal inlay. Separate, more
# tightly scaled grain runs up trunks and fades down to lichen on the rocks.
func _grain(size:int,seed_value:int,freq:float,colors:Array,steps:PackedFloat32Array)->Texture2D:
	var noise:=FastNoiseLite.new()
	noise.seed=seed_value
	noise.frequency=freq
	noise.fractal_octaves=5
	noise.fractal_gain=.56
	var img:=noise.get_seamless_image(size,size,false,false,.15)
	img.convert(Image.FORMAT_L8)
	var ramp:=Gradient.new()
	ramp.colors=PackedColorArray(colors)
	ramp.offsets=steps
	var lut:=PackedInt32Array()
	for i in 256:lut.append(ramp.sample(i/255.).to_abgr32())
	var src:=img.get_data()
	var pixels:=PackedInt32Array()
	pixels.resize(src.size())
	for i in src.size():pixels[i]=lut[src[i]]
	var rgba:=Image.create_from_data(size,size,false,Image.FORMAT_RGBA8,pixels.to_byte_array())
	rgba.generate_mipmaps()
	return ImageTexture.create_from_image(rgba)

func _bake()->void:
	var sun:=_grain(512,147,.016,[Color("696e77"),Color("a7b3b0"),Color("c0cac0"),Color("fff8df"),Color("fff9e7"),Color.WHITE],PackedFloat32Array([0.,.31,.48,.60,.73,1.]))
	var fiber:=_grain(256,51,.054,[Color("393237"),Color("968878"),Color("ddcda9"),Color.WHITE],PackedFloat32Array([0.,.34,.53,.9]))
	var leaf:=_grain(256,37,.083,[Color("495965"),Color("769378"),Color("cccba3"),Color("fffed0"),Color.WHITE],PackedFloat32Array([0.,.38,.49,.61,1.]))
	var result:Array[ArrayMesh]=[]
	for i in _batch.size():
		var p:Part=_batch[i]
		var mesh:=ArrayMesh.new()
		if p.v.size():
			var arrays:=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=p.v
			arrays[Mesh.ARRAY_NORMAL]=p.n
			arrays[Mesh.ARRAY_COLOR]=p.c
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var mat:=StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo=true
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mat.roughness=.88
			if i in [STONE,SLAB,INK,BRASS,TRIM]:
				mat.albedo_texture=sun
				mat.uv1_scale=Vector3.ONE/23.
			elif i in [BARK,WOOD,ROOF,ROCK]:
				mat.albedo_texture=fiber
				mat.uv1_scale=Vector3(.34,.048,.34) if i==BARK else Vector3(.38,.16,.38)
			elif i in [MOSS,LEAF,TIPS,DISTANT]:
				mat.albedo_texture=leaf
				mat.uv1_scale=Vector3.ONE/(9. if i==DISTANT else 4.2)
			if mat.albedo_texture:
				mat.uv1_triplanar=true
				mat.uv1_triplanar_sharpness=3.0
				mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if i==BRASS:
				mat.metallic=.63
				mat.roughness=.36
			if i in [ROOF,DARK,WATER]:mat.roughness=.32
			if i in [GLASS,GLOW,LIGHT,TIPS,LEAF,DISTANT,WATER]:
				mat.emission_enabled=true
				mat.emission=Color(PALETTE[i])
				mat.emission_energy_multiplier=1.55 if i==GLASS else (2.5 if i in [LIGHT,GLOW] else .10)
			mesh.surface_set_material(0,mat)
		result.append(mesh)
	_cache=result

func _r(a:float,b:float)->float:return _rng.randf_range(a,b)
func _dir(t:float)->Vector3:return Vector3(cos(t),0,sin(t))

# Godot front faces use clockwise winding.
func _tri(m:int,a:Vector3,b:Vector3,c:Vector3)->void:
	var normal:=(c-a).cross(b-a)
	if normal.length_squared()<1e-14:return
	normal=normal.normalized()
	var p:Part=_batch[m]
	var color:=p.tint*_shade
	color.a=1.
	p.put(a,normal,color)
	p.put(b,normal,color)
	p.put(c,normal,color)

func _quad(m:int,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	_tri(m,a,b,c)
	_tri(m,c,d,a)

func _taper(m:int,a:Vector3,b:Vector3,r:float,s:float,n:int=6)->void:
	var axis:=(b-a).normalized()
	if axis.length_squared()<.5:return
	var x:=axis.cross(U if absf(axis.y)<.9 else X).normalized()
	var y:=axis.cross(x)
	var old:=x
	for i in range(1,n+1):
		var t:=TAU*i/n
		var v:=x*cos(t)+y*sin(t)
		_quad(m,a+old*r,b+old*s,b+v*s,a+v*r)
		old=v

func _beam(m:int,a:Vector3,b:Vector3,r:float,n:int=5)->void:
	_taper(m,a,b,r,r,n)

func _band(m:int,o:Vector3,r:float,s:float,h:float,k:float,n:int=32)->void:
	for i in n:
		var a:=_dir(TAU*i/n)
		var b:=_dir(TAU*(i+1)/n)
		_quad(m,o+a*r+U*h,o+a*s+U*k,o+b*s+U*k,o+b*r+U*h)

func _strip(m:int,a:Vector3,b:Vector3,w:float)->void:
	var v:=(b-a).cross(U).normalized()*w
	_quad(m,a-v,b-v,b+v,a+v)

# Two tones of serpentine stone, split by a single engraved midrib.
func _inlay(a:Vector3,b:Vector3,w:float)->void:
	var v:=(b-a).cross(U).normalized()*w
	var l:=a.lerp(b,.32)
	var h:=a.lerp(b,.63)
	var c:=a.lerp(b,.46)
	for s in [-1.,1.]:
		var m:=INK if s>0. else ROOF
		var u:Vector3=v*s
		_tri(m,a,l+u*.88,c)
		_tri(m,c,l+u*.88,h+u*.76)
		_tri(m,c,h+u*.76,b)
	_strip(BRASS,a+U*.003,b+U*.003,.012)

func _court()->void:
	# Hand set stones, inset bronze compass and radiating marquetry.
	_band(INK,O,0,13.4,-.038,-.038,112)
	var rings:=[0.,.78,1.05,2.77,3.0,3.27,4.76,6.17,7.36,8.52,8.81,10.03,11.06,12.32,12.87,13.41]
	for j in range(1,rings.size()):
		var r:float=rings[j-1]
		var s:float=rings[j]
		var n:=8*maxi(3,roundi(s*.68))
		var ledge:=j in [2,4,10,14,15]
		for i in n:
			var a:=TAU*(i+.5*(j%2))/n+.005/s
			var b:=TAU*(i+1+.5*(j%2))/n-.005/s
			var d:=_dir(a)
			var e:=_dir(b)
			var height:=U*_r(-.009,-.001)
			_shade=_r(.80,1.07)
			var p:=d*r+height
			var q:=d*(s-.012)+height
			var v:=e*(s-.012)+height
			var w:=e*r+height
			_quad(INK if ledge else (SLAB if j in [1,5,9,13] else STONE),p,q,v,w)
			_quad(STONE,q,q-U*.035,v-U*.035,v)
			_quad(STONE,p,p-U*.035,q-U*.035,q)
	_shade=1.
	for a in [.76,.83,1.02,2.8,2.97,3.24,8.56,8.77,12.38,12.8,13.18]:
		_band(BRASS,O,a,a+.036,.004,.004,128)
	for i in 16:
		var d:=_dir(PI*i/8.)
		var t:=d.cross(U)
		var far:=7.99 if i%2==0 else 5.86
		var foot:=d*1.12+U*.008
		var end:=d*far+U*.008
		var left:=d*2.15+t*.322+U*.008
		var right:=left-t*.644
		_quad(INK,foot,left,end,right)
		for edge in [left,right]:
			_strip(BRASS,foot+U*.004,edge+U*.004,.021)
			_strip(BRASS,edge+U*.004,end+U*.004,.018)
		_tri(BRASS,foot+U*.005,d*2.2+t*.18+U*.014,end+U*.005)
		var angle:=PI*(i+.5)/8.
		var axis:=_dir(angle)
		var side:=axis.cross(U)
		var twig:=axis*3.35+U*.011
		for k in 16:
			var f:float=(k+1)/16.
			var tip:=axis*(3.35+4.18*f)+side*.21*sin(f*TAU)+U*.011
			_strip(BRASS,twig,tip,.028)
			if k%2==1 and k<14:
				var sense:=1. if k%4==1 else -1.
				var bud:=twig+axis*.65+side*sense*(.32+f*.42)
				_inlay(twig+U*.002,bud+U*.002,.092+.058*f)
			twig=tip
		_inlay(twig,axis*8.34+U*.011,.17)
		twig=d*9.15+U*.011
		for k in 24:
			var f:float=(k+1)/24.
			var tip:=_dir(PI*i/8.+f*PI/8.)*(9.15+sin(PI*f)*2.52)+U*.011
			_strip(BRASS,twig,tip,.043)
			if k%2==1:
				var along:=(tip-twig).normalized()
				var sprout:=along*.54+along.cross(U)*(.52 if k%4==1 else -.52)
				_inlay(twig+U*.002,twig+sprout+U*.002,.152)
			twig=tip
		_inlay(axis*9.06+U*.017,axis*10.84+U*.017,.32)
		for s in [-1.,1.]:
			_inlay(axis*9.09+U*.014,axis*10.33+side*.81*float(s)+U*.014,.18)
		_inlay(d*.23+U*.01,d*.73+U*.01,.069)
	_band(BRASS,O,0.,.22,.016,.016)
	_band(ROCK,O,13.35,13.1,-.04,-.48,112)
	_band(ROCK,O,13.1,10.2,-.48,-4.,112)
	_band(ROCK,O,10.2,8.,-4.,-16.,112)

# Broken hills surround a bowl of cascading woodland.
func _terrain(d:Vector3,r:float)->Vector3:
	var x:=d.x*r
	var z:=d.z*r
	return Vector3(x,-10.+maxf(0.,r-28.)*.215+sin(x*.14+z*.07)*2.8+cos(z*.131-x*.17)*1.6+sin(x*.32-z*.24)*.73,z)

func _land()->void:
	_band(WATER,O,0,104,-9.6,-9.6,100)
	for i in 112:
		var a:=_dir(TAU*i/112.)
		var b:=_dir(TAU*(i+1)/112.)
		for j in 35:
			var r:=float(j)*3.65
			var p:=_terrain(a,r)
			var q:=_terrain(b,r+3.65)
			_shade=_r(.65,1.2)
			_quad(DISTANT if r>45 else MOSS,p,_terrain(a,r+3.65),q,_terrain(b,r))
		_shade=_r(.64,1.24)
		var c:=a*_r(88.,107.)
		_taper(ROCK,c-U*8,c+U*_r(19,46),_r(10.,22.),_r(.3,4.),7)
	_shade=1.

func _cluster(c:Vector3,r:Vector3,m:int,n:int)->void:
	var phase:=_r(-3.,3.)
	var top:=c+U*r.y
	var low:=c-U*r.y*.73
	var side:=c+_dir(phase)*r
	var edge:=c+_dir(phase)*r*.76+U*r.y*.64
	var old_shade:=_shade
	for i in range(1,n+1):
		var d:=_dir(phase+TAU*i/n)*r
		var v:=c+d*_r(.8,1.1)+U*r.y*_r(-.24,.23) if i!=n else c+_dir(phase)*r
		var w:=c+d*_r(.64,.91)+U*r.y*_r(.43,.79) if i!=n else c+_dir(phase)*r*.76+U*r.y*.64
		_shade=old_shade*_r(.45,.65)
		_tri(m,low,v,side)
		_shade=old_shade*_r(.69,1.)
		_quad(m,side,v,w,edge)
		_shade=old_shade*_r(1.,1.34)
		_tri(m,top,edge,w)
		side=v
		edge=w
	_shade=old_shade

func _skyline()->void:
	for i in 174:
		var a:=i*2.399963
		var d:=_dir(a)
		var r:=_r(39,94)
		if d.z>-.18:r=maxf(52.,r)
		var p:=_terrain(d,r)-U*2.
		var high:=_r(10,26)
		var tip:=p+U*high+X*_r(-2.,2.)
		_shade=_r(.48,.97)
		_taper(DISTANT,p,tip,high*.067,.37,7)
		for j in 4:
			var v:=tip+_dir(j*2.4+i)*_r(1,4)-U*j*1.47
			_cluster(v,Vector3(5,2.8,5)*_r(.69,1.42),DISTANT if r>66 else LEAF,7)
	_shade=1.

# Rounded trunk with twisting flutes, earthward roots and living crooks.
func _giant(root:Vector3,w:float,h:float,phase:float)->void:
	var rings:Array=[]
	var count:=32
	for j in 17:
		var t:=j/16.
		var center:=root+U*(h*t-12.)+X*(sin(t*5+phase)-sin(phase))*w*.24+Z*sin(t*7)*w*.17
		var section:=PackedVector3Array()
		for i in count:
			var a:=TAU*i/count
			var radius:=w*(1.15-.73*t+.13*sin(7.*a+9.*t)+.048*cos(11*a-5*t)+.06*sin(3*a+phase))
			var v:=center+_dir(a+.37*t)*radius
			section.append(v)
		if j>0:
			var prior:PackedVector3Array=rings[j-1]
			for i in count:
				var k:=(i+1)%count
				_shade=.66+.24*sin(5.3*i+phase)+.22*absf(sin(i*3.1))+.19*t
				_quad(BARK,prior[i],section[i],section[k],prior[k])
				if i%4==0:
					_beam(BARK,prior[i],section[i],w*.034,4)
		rings.append(section)
	_shade=1.
	for i in 9:
		var d:=_dir(TAU*i/9.+phase)
		var knee:=root+d*w*1.35+U*_r(-1.,2.)
		_taper(BARK,root+U*7.,knee,w*.39,w*.34,8)
		_taper(BARK,knee,root+d*w*2.7-U*9.,w*.38,w*.11,7)
	for i in 9:
		var d:=_dir(i*2.399+phase)
		var c:=root+U*(h-12.-_r(7.,15.))
		var elbow:=c+d*w*1.46+U*_r(2.,6.)
		var main:=elbow+d*w*1.47+U*_r(2.,5.)
		_taper(BARK,c,elbow,w*.5,w*.31,9)
		_taper(BARK,elbow,main,w*.33,w*.17,8)
		for j in 3:
			var twig:=main+_dir(i*2.399+phase+j-1.)*_r(1.6,4.7)+U*_r(1.7,5.1)
			if root.z> -12.:
				twig.x=minf(twig.x,-18.3) if root.x<0 else maxf(twig.x,22.9)
			_taper(BARK,main,twig,w*.19,.093,6)
			var m:=TIPS if (j+i)%7==0 else LEAF
			var size:=Vector3(3.54,1.87,3.54)*_r(.79,1.28)
			_cluster(twig,size,m,9)
			for k in 6:
				var p:=twig+_dir(k*1.047)*size*.75+U*_r(-.6,.6)
				_cluster(p,size*_r(.31,.53),m if k!=1 else MOSS,6)
			if j==1:
				_vines(twig+X*1.6,6,_r(2.,6.))

func _vines(o:Vector3,num:int,length:float)->void:
	for k in num:
		var p:=o+Vector3(_r(-1.,1.),0,_r(-.44,.44))
		var l:=length*_r(.48,1.07)
		var q:=p
		for j in 7:
			var tip:=p+Vector3(sin(k+j*.69)*.13,-l*(j+1)/7.,.1*cos(k+j*.6))
			_strip(MOSS,q,tip,.022)
			var lean:=X*(.12 if j%2==0 else -.12)
			_tri(LEAF,q,tip,tip+lean-U*.14)
			q=tip

# Gallery ring with a copper rim and corbelled brackets.
func _terrace(o:Vector3,r:float,gates:bool)->void:
	_band(WOOD,o,0,r,0.,0.,32)
	_band(WOOD,o,r,r*.91,0.,-.32)
	_band(BRASS,o,r+.015,r+.015,0.,-.069)
	_band(TRIM,o,r*.92,r*.81,-.29,-.44)
	_band(WOOD,o,r*.81,r*.39,-.44,-1.23)
	for i in 24:
		var t:=TAU*i/24.
		var a:=o+_dir(t)*r
		var b:=o+_dir(t+TAU/24.)*r
		if i%2==0:_taper(WOOD,a-U*.14,o+_dir(t)*r*.23-U*1.94,.087,.17)
		if gates and i%6 in [0,5]:continue
		_beam(TRIM,a,a+U*.83,.047,5)
		_beam(WOOD,a+U*.81,b+U*.81,.067)
		_beam(BRASS,a+U*.29,b+U*.29,.024,4)
		if i%6==2:_lantern(a-U*.12,.97)

# Ribbed copper roofs with upswept eaves, overlapping courses, a needle finial.
func _spire(o:Vector3,r:float,h:float)->void:
	var n:=24
	var last:=PackedVector3Array()
	for j in 10:
		var t:=j/9.
		var section:=PackedVector3Array()
		for i in n:
			var d:=_dir(TAU*i/n)
			var edge:=.155*(1.-t)*(1.-t) if i%3==0 else 0.
			var p:=o+U*(h*t+r*edge)+d*r*(.047+.953*pow(1.-t,2.1)+edge*.24)
			section.append(p)
		for i in n:
			var k:=(i+1)%n
			if j>0:
				_shade=.77+.13*cos(i*4.3)+.14*(j%2)
				_quad(ROOF,last[i],last[k],section[k],section[i])
				if i%3==0:_beam(BRASS,last[i],section[i],.023*r,4)
			else:
				_tri(WOOD,section[i],section[k],o-U*.33)
				_beam(BRASS,section[i],section[k],.032*r,5)
		last=section
	_shade=1.
	var apex:=o+U*h
	_taper(BRASS,apex-U*.16,apex+U*r*.62,r*.087,.007,8)
	_cluster(apex+U*r*.21,Vector3(.087,.132,.087)*r,GLOW,7)

func _house(o:Vector3,r:float,h:float,phase:float)->void:
	_terrace(o,r*1.46,true)
	var n:=10
	var wall:=r*cos(PI/n)
	for i in n:
		var t:=TAU*i/n
		var a:=o+_dir(t-PI/n)*r
		var b:=o+_dir(t+PI/n)*r
		var d:=_dir(t)
		var top:=U*h
		_quad(TRIM,a,b,b+top,a+top)
		_taper(WOOD,a,a+top,r*.064,r*.043,7)
		_window(o+d*(wall+.012)+U*.28,d.cross(U),d,r*.515,h*.79,sin(i*3.6+phase)>-.44)
		_beam(WOOD,a+top*.71,a+top+d*r*.28,.062)
		if i%3==0:_lantern(o+d*r*1.24+top,.84)
	_band(WOOD,o,r+.04,r+.04,.02,.22,n)
	_band(WOOD,o,r*1.07,r*1.09,h-.14,h+.04,n)
	_spire(o+U*h,r*1.39,h*_r(.88,1.27))

func _bridge(a:Vector3,b:Vector3,width:float,sag:float)->void:
	var count:=ceili(a.distance_to(b)/.48)
	var right:=(b-a).cross(U).normalized()
	var p:=a
	for j in range(1,count+1):
		var t:=float(j)/count
		var q:=a.lerp(b,t)-U*4.*sag*t*(1.-t)
		var l:=right*width
		_shade=_r(.66,1.1)
		_quad(WOOD,p-l,p+l,q+l,q-l)
		for k in [-1,1]:
			var u:Vector3=p+l*k
			var v:Vector3=q+l*k
			_beam(WOOD,u-U*.15,v-U*.15,.151,5)
			_beam(TRIM,u+U*.96,v+U*.96,.053,4)
			_beam(BRASS,u+U*.51,v+U*.51,.026,4)
			if j%2:
				_beam(WOOD,u,u+U*1.02,.049)
				if j%8==1:_lantern(u-U*.18,1.06)
		p=q
	_shade=1.

func _citadel()->void:
	var roots:=[Vector3(-21,0,-8),Vector3(-14,0,-23),Vector3(1.,0,-30),Vector3(16,0,-22),Vector3(23,0,-6)]
	var plazas:=[Vector3(-17.7,2.1,-7.),Vector3(-11.,4.7,-20.),Vector3(0.,3.2,-26.),Vector3(13.1,2.7,-19.),Vector3(20.,5.3,-5.7)]
	for i in roots.size():
		var p:Vector3=roots[i]
		var o:Vector3=plazas[i]
		_giant(p,3.45 if i==2 else 2.71,42. if i==2 else 36.+sin(i*4.)*2.,i*1.69)
		var r:=3.14 if i==2 else 2.37
		_house(o,r,r*1.3,i*1.7)
		var second:=p+U*(o.y+7.86)+_dir(i*2.1+.4)*2.93
		_house(second,1.86,2.67,i)
		_bridge(o-U*.78,p+U*(o.y-1.),.89,0.)
		_taper(BARK,p-U*4,o,.85,.58,9)
		_taper(BARK,p+U*(second.y-5.),second,.79,.43,9)
		if i>0:
			var before:Vector3=plazas[i-1]
			_bridge(before,o,.82,1.35)
			if i in [2,3]:
				var upper:Vector3=roots[i-1]+U*(before.y+7.86)+_dir((i-1)*2.1+.4)*2.93
				_bridge(upper,second,.61,1.03)
		for j in 3:
			_vines(p+U*12.+_dir(j*2.1)*2.4,5,4.3)
	# Processional stair with a sweeping outer stringer up to the heart tree.
	for i in 24:
		var z:=-13.-i*.433
		var a:=Vector3(0,(i+1)*.133,z)
		var l:=X*(2.43-.026*i)
		_quad(SLAB,a-l,a+l,a+l-Z*.44,a-l-Z*.44)
		_quad(STONE,a-l,a-l-U*.17,a+l-U*.17,a+l)
		for side in [-1,1]:
			var b:Vector3=a+l*side
			var end:=b-Z*.433+U*.133-X*.026*float(side)
			_quad(WOOD,b,end,end-U*.87,b-U*.87)
			_beam(BRASS,b+U*.83,end+U*.83,.046)
			if i%3==0:_beam(TRIM,b,b+U*.87,.078)
			if i%6==0:_lantern(b+U*1.74,.81)
			if i%6==0:_taper(BRASS,b,b+U*1.76,.066,.027)
	# A shadowed landing connects the upper steps to the sanctuary.
	_quad(WOOD,Vector3(-1.9,3.18,-23.),Vector3(1.9,3.18,-23.),Vector3(1.9,3.18,-26.),Vector3(-1.9,3.18,-26.))

func _gardens()->void:
	for i in 106:
		var d:=_dir(i*2.39996)
		var s:=_r(1.1,3.7)
		var p:=d*_r(17.,37.)-U*_r(3.7,8.)
		_cluster(p,Vector3(s,1.74,s),LEAF if i%3 else MOSS,7)
		_taper(BARK,p-U*12.,p,.6,.34,6)
	for i in 60:
		var a:=-PI+.09+i*.0498
		if absf(a+PI*.5)<.205:continue
		var d:=_dir(a)
		var p:=d*_r(13.5,13.97)
		_cluster(p-U*.24,Vector3(.82,_r(.39,.92),.94),ROCK,7)
		for j in 3:
			var c:=p+_dir(_r(0,TAU))*.39
			_cluster(c,Vector3(.53,_r(.31,.87),.59),MOSS if j==0 else LEAF,7)
			for k in 9:
				var v:=_dir(k*2.4)
				var high:=c+U*_r(.57,1.43)+v*.41
				var side:=v.cross(U)*.078
				_quad(TIPS if k%4==0 else LEAF,c,high+side,high+v*.31-U*.08,high-side)
		if i%6==0:
			_taper(TRIM,p,p+U*1.87,.2,.11,8)
			_taper(BRASS,p+U*1.76,p+U*2.24,.23,.03,8)
			_beam(BRASS,p+U*1.93,p+U*1.93-d*.81,.046)
			_lantern(p+U*1.93-d*.81,.86)
	for i in 235:
		var center:=_dir(_r(-PI,0))*_r(14.,27.)+U*_r(.83,16.)
		var s:=_r(.012,.049)
		_quad(LIGHT,center-X*s,center+U*s*1.31,center+X*s,center-U*s*1.31)

# Layering smaller sprays against the large crowns breaks up their silhouette
# without a separate mesh instance or a transparent plane per leaf.
func _spray(base:Vector3,d:Vector3,length:float)->void:
	var side:=d.cross(U).normalized()
	var last:=base
	for i in 7:
		var t:=(i+1)/7.
		var p:=base+length*(d*t+U*(.56*t-.69*t*t)+side*.08*sin(4.*t))
		_taper(LEAF,last,p,.024*(1.15-t),.018*(1.1-t),3)
		for s in [-1.,1.]:
			var leaf:Vector3=(side*s+d*(.26+t*.71)+U*(.48-.65*t))*length*(.23-.13*t)
			var ridge:=last+leaf*.54+U*.086
			var wing:=leaf.cross(U)*.33
			var m:=TIPS if (i%3==2 or i==6) else MOSS
			_quad(m,last,ridge+wing,last+leaf,ridge)
			_quad(LEAF,last,ridge,last+leaf,ridge-wing)
		last=p

func _upper_gardens()->void:
	_rng.seed=4819
	var back:=[Vector3(-14.,0,-23.),Vector3(1.,0,-30.),Vector3(16.,0,-22.)]
	for i in back.size():
		var o:Vector3=back[i]
		var crown:=o+U*(30. if i==1 else 24.+sin((i+1)*4.)*2.)
		_cluster(crown,Vector3(5.2,3.8,4.7),LEAF,11)
		for k in 6:
			var d:=_dir(k*1.047+.43*i)
			var low:=o+U*_r(10.,17.3)
			var elbow:=low+d*3.93+U*_r(.61,1.9)
			var fork:=elbow+d*2.15+U*_r(.12,1.43)
			_taper(BARK,low,elbow,.68,.32,9)
			_taper(BARK,elbow,fork,.36,.15,7)
			for j in 3:
				var a:=_dir(k*1.047+.43*i+(j-1)*.92)
				var tip:=fork+a*_r(.82,2.4)+U*_r(.16,1.67)
				_taper(BARK,fork,tip,.174,.034,5)
				_cluster(tip,Vector3(1.95,.94,1.97),MOSS if j==2 else LEAF,8)
				for m in 3:
					var b:=_dir(k*1.047+.43*i+(j-1)*.92+(m-1)*1.44)
					var p:=tip+b*1.36
					_cluster(p,Vector3(.87,.64,.87),LEAF if m==0 else MOSS,6)
					if k%3!=0:_spray(p,b,1.22)
			if k in [0,1,2,3]:_vines(fork+Z*1.11,4,_r(1.9,3.85))
	# Pale, narrow upper belfries flank the main trunk above the first gallery.
	for j in [-1.,1.]:
		var x:Vector3=X*j
		var seat:=Vector3(.5,8.85,-28.25)+x*4.68
		_taper(BARK,Vector3(1.,1.,-30.),seat,.91,.32,9)
		_taper(BARK,Vector3(1.,4.,-30.),seat+x*.87,.83,.31,8)
		_terrace(seat,1.83,false)
		for k in 8:
			var d:=_dir(PI*k/4.)
			var foot:=seat+d*1.39
			var cap:=foot+U*3.95
			_taper(TRIM,foot,cap,.144,.082,8)
			_taper(BRASS,cap-U*.49,cap,.084,.217,7)
			var below:=seat+d*.99+U*.33
			_window(below,d.cross(U),d,.807,3.43,k%3!=0)
		_band(WOOD,seat,.95,.95,.0,4.01,8)
		_band(TRIM,seat,1.6,1.63,3.83,4.04,16)
		_spire(seat+U*4.,1.96,4.58 if j<0. else 3.21)
	# Ferns nearest the player are outside the floor disc, at the garden edge.
	for i in 40:
		var angle:=-PI+.16+i*.071
		if absf(angle+PI*.5)<.225:continue
		var d:=_dir(angle)
		for k in 2:
			var toward:=_dir(angle+PI+_r(-.88,.88))
			_spray(d*13.74+U*_r(.3,.78),toward,_r(.88,1.18))

# Twin lancets under a carved ogee, with a lozenge of blown glass in the crown.
func _window(o:Vector3,right:Vector3,out:Vector3,w:float,h:float,lit:bool) -> void:
	var up:=Vector3.UP*h
	var across:=right*w
	var relief:=out*minf(w,h*.55)
	var heart:=o+up*.42+relief*.018
	var pane:int=GLASS if lit else DARK
	var rim:=[Vector2(.5,0),Vector2(.5,.52),Vector2(.478,.632),Vector2(.416,.72),Vector2(.294,.805),Vector2(.123,.898),Vector2(0,1)]
	var foil:=[Vector2(0,.553),Vector2(.078,.638),Vector2(.214,.718),Vector2(.334,.621),Vector2(.432,.536)]
	for sign_x in [-1.,1.]:
		var x:Vector3=across*sign_x
		var last_a:Vector3
		var last_b:Vector3
		var last_c:Vector3
		var last_d:Vector3
		for i in rim.size():
			var q:Vector2=rim[i]
			var p:=o+x*q.x+up*q.y
			var a:=heart+(p+relief*.018-heart)*.86
			var b:=o+x*q.x*.90+up*(.042+q.y*.90)+relief*.072
			var c:=p+relief*.096
			var d:=p
			if i>0:
				_tri(pane,heart,last_a,a)
				_quad(BRASS,last_a,last_b,b,a)
				_quad(TRIM,last_b,last_c,c,b)
				_quad(WOOD,last_c,last_d,d,c)
			else:
				_tri(pane,heart,a,o+up*.0588+relief*.018)
			last_a=a
			last_b=b
			last_c=c
			last_d=d
		var lead:=o+relief*.042
		for k in range(1,foil.size()):
			var f:Vector2=foil[k-1]
			var g:Vector2=foil[k]
			var edge:=lead+x*f.x+up*f.y
			var end:=lead+x*g.x+up*g.y
			_quad(WOOD,edge,end,end+up*.018,edge+up*.018)
		var gem:=o+up*.778+relief*.048
		_tri(BRASS,gem-up*.073,gem+x*.094,gem+up*.073)
		gem+=relief*.012
		_tri(GLOW if lit else DARK,gem-up*.05,gem+x*.059,gem+up*.05)
		var rib:=o+x*.208+relief*.035
		_quad(BRASS,rib+up*.052,rib+up*.718,rib+up*.718+x*.014,rib+up*.052+x*.014)
	var base:=o+relief*.05
	_quad(WOOD,base-across*.019,base+across*.019,base+across*.019+up*.59,base-across*.019+up*.59)
	base+=relief*.006+up*.325
	_quad(WOOD,base-across*.43,base+across*.43,base+across*.43+up*.012,base-across*.43+up*.012)
	var ledge:=o+up*.061
	_quad(TRIM,ledge-across*.535,ledge+across*.535,ledge+across*.535+relief*.14,ledge-across*.535+relief*.14)
	ledge+=relief*.14
	_quad(WOOD,ledge-across*.535,ledge+across*.535,ledge+across*.475-up*.061,ledge-across*.475-up*.061)

# Suspended hexagonal seed lantern. The cage casts a diamond across each facet.
func _lantern(top:Vector3,s:float) -> void:
	var drop:=Vector3.DOWN*s
	var finial:=top+drop*.27
	_beam(BRASS,top,finial,.012*s,4)
	for i in 6:
		var a:=TAU*i/6.0
		var b:=TAU*(i+1)/6.0
		var u:=Vector3(cos(a),0,sin(a))*s
		var v:=Vector3(cos(b),0,sin(b))*s
		var l:=top+drop*.455+u*.181
		var r:=top+drop*.455+v*.181
		var j:=top+drop*.745+u*.126
		var k:=top+drop*.745+v*.126
		_tri(BRASS,finial,l,r)
		_quad(GLOW,l,r,k,j)
		_quad(GLASS,j,k,top+drop*.857+v*.065,top+drop*.857+u*.065)
		_tri(BRASS,top+drop*.857+u*.065,top+drop*.857+v*.065,top+drop)
		var lift:=(u+v)*.004
		var crown:=(l+r)*.5+lift
		var low:=(j+k)*.5+lift
		var flank:=(l+j)*.5+lift
		var other:=(r+k)*.5+lift
		_quad(BRASS,l+lift,r+lift,r+lift+drop*.025,l+lift+drop*.025)
		_quad(BRASS,crown,flank,crown+drop*.018,other)
		_quad(BRASS,low,other,low-drop*.018,flank)



# The keeper's door. A deep porch bridges the two forward facets of the rotunda.
func _gate()->void:
	var o:=Vector3(0,3.2,-22.125)
	var old_shade:=_shade
	_shade=1.
	var peak:=o+U*3.99
	var spring:=o+U*2.18
	# Cheek walls return into the decagonal house. Close the porch above the arch.
	for side in [-1.,1.]:
		var x:Vector3=X*side
		var shoe:=o+x*1.82
		var elbow:=shoe+U*3.34
		_quad(WOOD,shoe,shoe-Z*1.65,elbow-Z*1.65,elbow)
		_quad(ROOF,elbow,elbow-Z*1.65,peak-Z*1.65,peak)
		_quad(INK,o,peak,elbow,shoe)
		_beam(BRASS,elbow,peak,.043)
		# Square-set fluted piers, block feet, bronze collars, projecting sconces.
		var post:=o+x*1.565+Z*.13
		_taper(STONE,post,post+U*.35,.267,.233,8)
		_taper(TRIM,post+U*.35,post+U*.48,.233,.15,8)
		_taper(WOOD,post+U*.48,post+U*2.36,.15,.126,10)
		for k in range(-1,2):
			var radial:=_dir(PI*.5+k*.91)
			_beam(TRIM,post+U*.45+radial*.14,post+U*2.27+radial*.12,.031,5)
		for h in [.33,.48,2.24,2.39]:
			var p:Vector3=post+U*h
			_taper(BRASS,p,p+U*.056,.177 if h>.36 else .24,.179 if h>.36 else .23,10)
		_taper(TRIM,post+U*2.30,post+U*2.54,.136,.212,8)
		_taper(ROOF,post+U*2.54,post+U*3.31,.212,.023,8)
		var hook:=post+U*2.49+Z*.43
		_beam(BRASS,post+U*2.47,hook,.038)
		_beam(BRASS,post+U*2.10,hook,.025)
		_lantern(hook,.83)
		# Hollow-cut arch with a gilded arris and hammered ivory surround.
		var inner:=spring+x*1.13+Z*.13
		var outer:=spring+x*1.49+Z*.18
		for k in 13:
			var t:=float(k)/12.
			var sweep:=1.-t*t*(1.71-.71*t)
			var a:=spring+x*(1.13*sweep)+U*(1.23*t)+Z*.13
			var b:=spring+x*(1.49*sweep)+U*(1.67*t)+Z*.18
			if k>0:
				_shade=1. if k%2 else .83
				_quad(TRIM,inner,a,b,outer)
				_shade=1.
				_quad(WOOD,inner,inner-Z*.106,a-Z*.106,a)
				_beam(BRASS,inner,a,.032)
				_beam(BRASS,outer,b,.035)
				_beam(ROOF,inner.lerp(outer,.5),a.lerp(b,.5),.059)
				_tri(GLASS,spring+Z*.039,inner-Z*.091,a-Z*.091)
				if k%3==0:_beam(WOOD,spring+Z*.077,a-Z*.046,.022)
			inner=a
			outer=b
		_quad(TRIM,o+x*1.13+Z*.13,spring+x*1.13+Z*.13,spring+x*1.49+Z*.18,o+x*1.49+Z*.18)
		_beam(BRASS,o+x*1.13+Z*.13,spring+x*1.13+Z*.13,.032)
		# Two quarter-sawn green leaves. Bronze strap hinges branch into the grain.
		for k in 7:
			var a:=o+x*(.014+k*.159)+Z*.061
			var b:=a+x*.154
			_shade=.76+.12*cos(k*2.27)
			_quad(ROOF,a,a+U*2.18,b+U*2.18,b)
		_shade=1.
		var root:=o+x*.25+U*.18+Z*.102
		for k in 9:
			var t:=float(k+1)/9.
			var twig:=o+x*(.25+.17*sin(t*4.3))+U*(.18+t*1.88)+Z*.102
			_taper(BRASS,root,twig,.047-.026*t,.044-.026*t,5)
			if k%2==1:
				var bud:=twig+x*(.37+.19*t)+U*.29
				_taper(BRASS,twig,bud,.026,.008,5)
				_quad(BRASS,bud-U*.06,bud+x*.054,bud+x*.147+U*.15,bud-x*.025+U*.06)
			root=twig
		for h in [.19,1.96]:
			var p:Vector3=o+U*h+Z*.119
			_taper(BRASS,p+x*1.14,p+x*.11,.053,.019,6)
		var hub:=o+x*.172+U*1.066+Z*.143
		_quad(BRASS,hub-x*.087,hub+U*.153,hub+x*.087,hub-U*.153)
		var knob:=hub+Z*.039
		_taper(BRASS,hub-Z*.067,knob,.052,.044,8)
		for k in 10:
			var a:=TAU*k/10.
			var b:=TAU*(k+1)/10.
			_beam(BRASS,knob+(x*cos(a)+U*(sin(a)-1.))*.075,knob+(x*cos(b)+U*(sin(b)-1.))*.075,.013,4)
	_beam(BRASS,o+Z*.09,spring+Z*.09,.022,5)
	_beam(WOOD,spring-X*1.155+Z*.085,spring+X*1.155+Z*.085,.054,8)
	_beam(BRASS,spring+Z*.143,spring+Z*.143+U*1.24,.024,5)
	var crest:=spring+Z*.175+U*.467
	_quad(BRASS,crest-X*.244,crest+U*.369,crest+X*.244,crest-U*.307)
	crest+=Z*.022
	_quad(DARK,crest-X*.187,crest+U*.289,crest+X*.187,crest-U*.239)
	crest+=Z*.018
	_quad(GLOW,crest-X*.073,crest+U*.211,crest+X*.073,crest-U*.146)
	var sill:=o+Z*.40
	_quad(SLAB,sill-X*1.41,sill-X*1.41+U*.096,sill+X*1.41+U*.096,sill+X*1.41)
	_quad(TRIM,sill-X*1.41+U*.096,o-X*1.41+U*.096,o+X*1.41+U*.096,sill+X*1.41+U*.096)
	_shade=old_shade
