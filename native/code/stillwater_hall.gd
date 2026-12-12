extends Node3D

# Tideglass Hall. The gallery windows mark six tides, from deep green to foam.
# The southern elevation, crossing ribs and lamps lift away with Canopy.
enum {STONE, PALE, DARK, BRASS, GOLD, WOOD, EBONY, GREEN, GLASS, AMBER,
	FLOOR, JADE, PEARL, SLATE, SEA, AQUA, FOAM, LEAD, VAULT, VELLUM, DEEP}
const TONES=["72847f","b7bcaa","334445","bc9255","e1c581","69452c","291f1c","146156","2fe8aa","ffe1a3",
	"626e6b","22514d","cfd3b8","506461","219776","57d6be","c0f2d5","162a30","1d3d40","c9a868","095345"]
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const DEPTH=13.92
const HALF=8.42
const BAY=4.5
const HEIGHT=11.36
const RISE=5.34
static var _batches:Array[ArrayMesh]=[]
var _parts:Array=[]
var _shade:=1.
var _reverse:=false
var _roof:=false
var _rand:=RandomNumberGenerator.new()

class Layer:
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()

func _ready()->void:
	if _batches.is_empty():
		_rand.seed=781163
		for i in TONES.size()*2:_parts.append(Layer.new())
		box(Vector3(0,-.18,0),Vector3(17.16,.31,28.28),DARK)
		_tide_floor()
		_end_wall()
		_north_gate()
		for side in [-1,1]:_aisle(side)
		_roof=true
		_reverse=true
		_end_wall()
		_north_gate()
		_reverse=false
		_vault()
		_bake()
		_parts.clear()
	var canopy:=Node3D.new()
	canopy.name="Canopy"
	add_child(canopy)
	for id in _batches.size():
		if _batches[id].get_surface_count()==0:continue
		var part:=MeshInstance3D.new()
		part.mesh=_batches[id]
		part.name="Tideglass_%02d"%id
		if id%TONES.size() in [GLASS,AQUA,FOAM,AMBER,DEEP,SEA] or id>=TONES.size():
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if id<TONES.size():add_child(part)
		else:canopy.add_child(part)

func _grain(seed_value:int,frequency:float,colors:Array)->Texture2D:
	var field:=FastNoiseLite.new()
	field.seed=seed_value
	field.frequency=frequency
	field.fractal_octaves=5
	field.fractal_gain=.55
	var img:=field.get_seamless_image(256,256,false,false,.15)
	img.convert(Image.FORMAT_L8)
	var lookup:=Gradient.new()
	lookup.offsets=PackedFloat32Array([0.,.36,.48,.56,.67,1.])
	lookup.colors=PackedColorArray(colors)
	var table:=PackedInt32Array()
	for i in 256:table.append(lookup.sample(i/255.).to_abgr32())
	var src:=img.get_data()
	var pixels:=PackedInt32Array()
	pixels.resize(src.size())
	for i in src.size():pixels[i]=table[src[i]]
	var rgba:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,pixels.to_byte_array())
	rgba.generate_mipmaps()
	return ImageTexture.create_from_image(rgba)

func _bake()->void:
	var limestone:=_grain(5109,.048,[Color("696b67"),Color("acb8b2"),Color("deddd3"),Color("c4d2cb"),Color("edead9"),Color.WHITE])
	var grain:=_grain(2438,.039,[Color("544535"),Color("b8a78d"),Color("756c5b"),Color("ddc7a6"),Color("a69779"),Color.WHITE])
	var vein:=_grain(772,.023,[Color("485d59"),Color("99beb3"),Color("cedad6"),Color("fff9e7"),Color("c8d6cc"),Color.WHITE])
	var out:Array[ArrayMesh]=[]
	for idx in _parts.size():
		var p:Layer=_parts[idx]
		var m:=idx%TONES.size()
		var mesh:=ArrayMesh.new()
		out.append(mesh)
		if p.points.is_empty():continue
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=p.points
		arrays[Mesh.ARRAY_NORMAL]=p.normals
		arrays[Mesh.ARRAY_COLOR]=p.colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(TONES[m])
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.81
		if m in [STONE,PALE,DARK,SLATE,VAULT,BRASS,GOLD]:
			mat.albedo_texture=limestone
			mat.uv1_scale=Vector3.ONE*.26
		elif m in [WOOD,EBONY]:
			mat.albedo_texture=grain
			mat.uv1_scale=Vector3(1.13,.14,1.13)
		elif m in [FLOOR,JADE,PEARL,GREEN]:
			mat.albedo_texture=vein
			mat.uv1_scale=Vector3(.32,.08,.23)
			mat.roughness=.37
		if mat.albedo_texture:
			mat.uv1_triplanar=true
			mat.uv1_triplanar_sharpness=4.
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if m in [GOLD,BRASS,LEAD]:
			mat.metallic=.61
			mat.roughness=.32 if m==GOLD else .48
		if m in [AMBER,GLASS,DEEP,FOAM,SEA,AQUA,GOLD,BRASS]:
			mat.emission_enabled=true
			mat.emission=mat.albedo_color
			mat.emission_energy_multiplier={AMBER:2.8,GLASS:1.04,DEEP:.39,FOAM:1.12,SEA:.70,AQUA:.93,GOLD:.14,BRASS:.05}[m]
		mesh.surface_set_material(0,mat)
	_batches=out

func tri(a:Vector3,b:Vector3,c:Vector3,m:int)->void:
	if _reverse:
		a=Vector3(-a.x,a.y,-a.z)
		b=Vector3(-b.x,b.y,-b.z)
		c=Vector3(-c.x,c.y,-c.z)
	var normal:=(c-a).cross(b-a)
	if normal.length_squared()<1e-14:return
	normal=normal.normalized()
	var p:Layer=_parts[m+(TONES.size() if _roof else 0)]
	var shade:=_shade
	if minf(a.y,minf(b.y,c.y))<1.6 and m in [FLOOR,STONE,JADE,SLATE,PALE]:
		shade*=1.-.24*smoothstep(5.,8.5,absf((a.x+b.x+c.x)/3.))
	var color:=Color(shade,shade,shade)
	p.points.append(a)
	p.points.append(b)
	p.points.append(c)
	for i in 3:
		p.normals.append(normal)
		p.colors.append(color)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,m:int)->void:
	tri(a,b,c,m)
	tri(c,d,a,m)

func box(o:Vector3,extent:Vector3,m:int)->void:
	var x:=X*extent.x*.5
	var y:=U*extent.y*.5
	var z:=Z*extent.z*.5
	quad(o-x-y+z,o-x+y+z,o+x+y+z,o+x-y+z,m)
	quad(o+x-y-z,o+x+y-z,o-x+y-z,o-x-y-z,m)
	quad(o+x-y+z,o+x+y+z,o+x+y-z,o+x-y-z,m)
	quad(o-x-y-z,o-x+y-z,o-x+y+z,o-x-y+z,m)
	quad(o-x+y+z,o-x+y-z,o+x+y-z,o+x+y+z,m)
	quad(o-x-y-z,o-x-y+z,o+x-y+z,o+x-y-z,m)

func _taper(a:Vector3,b:Vector3,ra:float,rb:float,m:int,n:int=8)->void:
	var axis:=(b-a).normalized()
	if axis.length_squared()<.5:return
	var u:=axis.cross(U if absf(axis.y)<.9 else X).normalized()
	var v:=axis.cross(u)
	var old:=u
	for i in range(1,n+1):
		var t:=TAU*i/n
		var cur:=u*cos(t)+v*sin(t)
		quad(a+old*ra,b+old*rb,b+cur*rb,a+cur*ra,m)
		old=cur

func beam(a:Vector3,b:Vector3,r:float,m:int,sides:int=6)->void:
	_taper(a,b,r,r,m,sides)

func _band(o:Vector3,x:Vector3,inside:float,outside:float,m:int,n:int=36)->void:
	var old:=x
	for i in range(1,n+1):
		var t:=TAU*i/n
		var p:=x*cos(t)+U*sin(t)
		quad(o+old*inside,o+old*outside,o+p*outside,o+p*inside,m)
		old=p

func _lamp(o:Vector3,s:float)->void:
	# Hammered caps surround six warm panels, each with a bronze leading.
	var a:=o-U*.33*s
	var b:=o+U*.33*s
	_taper(a,b,.148*s,.222*s,AMBER,6)
	for j in 6:
		var t:=TAU*j/6.
		var direction:=Vector3(sin(t),0,cos(t))
		beam(a+direction*.149*s,b+direction*.224*s,.017*s,BRASS,4)
	for k in [-1,1]:
		var end:=a if k<0 else b
		var r:float=(.19 if k<0 else .265)*s
		beam(end,end+U*k*.05*s,r,BRASS,6)
		_taper(end+U*k*.05*s,end+U*k*.255*s,r,.04*s,DARK,6)
		beam(end+U*k*.24*s,end+U*k*.32*s,.05*s,GOLD,6)
	beam(o-U*s*.68,o-U*s*.76,.027*s,BRASS,5)

func _pointed(t:float)->float:
	return sqrt(maxf(0.,1.-absf(t)*(.52+.48*absf(t))))

func _arch(c:Vector3,x:Vector3,wide:float,rise:float,r:float,m:int,n:int=14)->void:
	var old:=c-x*wide
	for i in range(1,n+1):
		var t:=-cos(PI*i/n)
		var p:=c+x*wide*t+U*rise*_pointed(t)
		beam(old,p,r,m,5)
		old=p

func _foil(o:Vector3,x:Vector3,front:Vector3,r:float,n:int)->void:
	# Traceries formed by meeting cusps rather than a solid flat disc.
	_band(o,x,r*.89,r,LEAD,n*5)
	_band(o+front*.012,x,r*.907,r*.935,GOLD,n*5)
	for i in n:
		var a:=TAU*i/n
		var ray:=x*cos(a)+U*sin(a)
		var tangent:=-x*sin(a)+U*cos(a)
		var root:=o+front*.006
		var end:=root+ray*r*.895
		var mid:=root+ray*r*.51
		var span:=tangent*r*.91*sin(PI/n)*.57
		var head:=root+ray*r*.13
		tri(head,mid+span,end,AQUA if i%2 else GLASS)
		tri(end,mid-span,head,SEA if i%2 else FOAM)
		var high:=front*.018
		for s in [-1,1]:
			beam(head+high,mid+span*s+high,.014*r,LEAD,4)
			beam(mid+span*s+high,end+high,.014*r,LEAD,4)
	_band(o+front*.026,x,.096*r,.18*r,BRASS,n*2)
	_band(o+front*.033,x,0.,.102*r,FOAM,n*2)

func _window(o:Vector3,x:Vector3,front:Vector3,w:float,h:float,phase:int)->void:
	# The crown and sill share the same arched coordinate system.
	var r:=w*.5
	var top:=minf(r*1.35,h*.45)
	var stem:=h-top
	var spring:=o+U*stem
	var palette:=[DEEP,DEEP,SEA,SEA,GLASS,SEA,AQUA,DEEP]
	for col in 8:
		var k:=(col-4.)/4.
		var nxt:=k+.25
		var left:=o+x*r*k
		var right:=o+x*r*nxt
		var ltop:=stem+top*_pointed(k)
		var rtop:=stem+top*_pointed(nxt)
		for j in 8:
			var a:=left+U*(ltop*j/8.)
			var b:=right+U*(rtop*j/8.)
			var c:=right+U*(rtop*(j+1)/8.)
			var d:=left+U*(ltop*(j+1)/8.)
			var tint:int=palette[(j*3+phase+mini(col,7-col)*5)%8]
			var ctr:=(a+b+c+d)*.25
			quad(a,b,c,d,DEEP)
			var offset:=front*.009
			quad(ctr.lerp((a+b)*.5,.94)+offset,ctr.lerp((b+c)*.5,.94)+offset,ctr.lerp((c+d)*.5,.94)+offset,ctr.lerp((d+a)*.5,.94)+offset,tint)
		var edge:=front*.018
		if col>0:beam(left+edge,left+U*ltop+edge,.014 if col%2 else .036,LEAD,4)
	for side in [-1,1]:
		var foot:Vector3=o+x*side*r
		beam(foot,spring+x*side*r,.129,PALE,8)
		beam(foot+front*.045-x*side*.155,spring+front*.045-x*side*.155,.034,BRASS,6)
	var sill:=o+U*.058
	beam(sill-x*(r+.18),sill+x*(r+.18),.132,PALE,6)
	beam(sill-x*(r+.195)-U*.12,sill+x*(r+.195)-U*.12,.079,DARK,5)
	_arch(spring,x,r,top,.131,PALE)
	_arch(spring+front*.038,x,r-.15,top-.155,.04,BRASS)
	for i in [-1,1]:
		var tip:Vector3=spring+x*i*r*.468
		_arch(tip-U*r*.27+front*.056,x,r*.414,r*.577,.058,LEAD,10)
		_arch(tip-U*r*.27+front*.076,x,r*.38,r*.543,.023,VELLUM,10)
		var eye:=tip-U*r*.24+front*.084
		_band(eye,x,r*.166,r*.204,LEAD,10)
		_band(eye+front*.01,x,0.,r*.137,GLASS,10)
	var reach:=spring+front*.07
	beam(o+front*.07,reach+U*.18,.057,PALE,6)
	for j in range(1,4):
		var y:=o+front*.052+U*(stem*j*.25)
		beam(y-x*r,y+x*r,.019,LEAD,4)
	_foil(spring+U*top*.39+front*.105,x,front,r*.373,6)

func _rose(o:Vector3)->void:
	# Thirty-two curved seams around a pair of opposed tidal currents.
	_band(o,X,0.,3.08,DEEP,64)
	_band(o+Z*.018,X,2.95,3.27,PALE,64)
	_band(o+Z*.026,X,2.83,3.01,DARK,64)
	_band(o+Z*.051,X,2.82,2.868,GOLD,64)
	for i in 16:
		var theta:=TAU*i/16.
		var old:=o+U*.72+Z*.026
		var old_b:=old
		for j in 10:
			var t:=j/9.
			var r:=.68+2.18*t
			var turn:=theta+.235*sin(t*PI)
			var width:=.174*pow(maxf(0.,sin(t*PI)),.55)
			var a:=o+Z*.041+Vector3(cos(turn+width),sin(turn+width),0)*r
			var b:=o+Z*.041+Vector3(cos(turn-width),sin(turn-width),0)*r
			if j:
				var mid:=(a+b)*.5
				var old_m:=(old+old_b)*.5
				quad(old,old_m,mid,a,GLASS if (i+j)%3 else AQUA)
				quad(old_m,old_b,b,mid,SEA if (i+j)%3 else FOAM)
				beam(old+Z*.022,a+Z*.022,.029,LEAD,4)
				beam(old_b+Z*.022,b+Z*.022,.028,BRASS,4)
			old=a
			old_b=b
		var ray:=X*cos(theta)+U*sin(theta)
		beam(o+ray*3.03+Z*.074,o+ray*3.21+Z*.074,.064,BRASS,5)
	_foil(o+Z*.091,X,Z,.78,8)

func _end_wall()->void:
	var base:=-Z*DEPTH
	box(base+U*5.7-Z*.13,Vector3(17.16,11.4,.26),DARK)
	for i in 32:
		var a:=i/16.-1.
		var b:=a+.0625
		var p:=base+X*HALF*a+U*HEIGHT
		var q:=base+X*HALF*b+U*HEIGHT
		quad(p,q,q+U*RISE*_pointed(b),p+U*RISE*_pointed(a),SLATE)
	for row in 16:
		var y:=(row+.5)*.705
		for j in range(-5,6):
			var x:=(j+.5*(row%2))*1.76
			if absf(x)>8.15 or (absf(x)<1.9 and y<6.):continue
			_shade=_rand.randf_range(.68,.95)
			quad(base+Vector3(x-.873,y-.348,.011),base+Vector3(x-.873,y+.348,.011),base+Vector3(x+.873,y+.348,.011),base+Vector3(x+.873,y-.348,.011),SLATE)
	_shade=1.
	for side in [-1,1]:
		var p:Vector3=base+X*side*5.57
		_window(p+Z*.08+U*.85,X,Z,3.27,5.63,2)
		_window(p+Z*.08+U*7.14,X,Z,3.,5.54,5)
		for j in [3.51,7.48]:
			var root:Vector3=base+X*side*j+Z*.228
			beam(root,root+U*11.52,.194,STONE,8)
			for y in [.12,.39,6.83,7.,11.14]:
				var q:Vector3=root+U*y
				beam(q,q+U*.105,.256,BRASS,8)
		var frame:=p+U*6.86+Z*.154
		beam(frame-X*2.,frame+X*2.,.129,PALE,8)
		var wall:=p+U*3.+Z*.383
		_lamp(wall,.87)
		beam(wall+U*.56,wall+U*.81-Z*.35,.044,BRASS)
	_rose(base+Z*.144+U*10.91)
	_arch(base+Z*.103+U*7.28,X,3.45,7.97,.119,STONE,28)
	_arch(base+Z*.143+U*7.28,X,3.32,7.74,.046,BRASS,28)

func _pier(o:Vector3,inward:Vector3)->void:
	box(o+U*.18,Vector3(1.37,.36,1.37),DARK)
	box(o+U*.395,Vector3(1.31,.076,1.31),BRASS)
	_taper(o+U*.43,o+U*.69,.687,.521,SLATE,12)
	beam(o+U*.67,o+U*10.91,.384,STONE,12)
	for i in 8:
		var a:=TAU*i/8.
		var stem:=o+(X*cos(a)+Z*sin(a))*.384
		beam(stem+U*.71,stem+U*10.87,.112 if i%2 else .158,PALE if i%2==0 else GREEN,7)
	for j in [.69,.805,3.54,4.87,5.21,6.32,9.82,10.68]:
		var p:Vector3=o+U*j
		beam(p,p+U*.096,.548,BRASS,12)
	for y in [4.5,10.84]:
		var p:Vector3=o+U*y
		_taper(p,p+U*.297,.502,.698,PALE,12)
		beam(p+U*.297,p+U*.40,.715,DARK,12)
		beam(p+U*.398,p+U*.455,.726,GOLD,12)
		for i in 8:
			var a:=TAU*i/8.
			var v:=X*cos(a)+Z*sin(a)
			var tip:=p+U*.236+v*.70
			_taper(p-U*.24+v*.445,tip,.037,.089,BRASS,5)
			_taper(tip,tip+U*.091,.089,.009,GOLD,5)
	var pull:=o+inward*.73
	beam(pull+U*4.22,pull+U*4.69-inward*.34,.049,BRASS,6)
	beam(pull+U*4.21,pull+U*4.29-inward*.285,.044,BRASS,6)
	_lamp(pull+U*3.715,.78)

func _aisle(side:int)->void:
	var inward:=-X*side
	var face:=X*side*HALF
	box(face-inward*.132+U*5.73,Vector3(.264,11.46,27.85),SLATE)
	for j in range(7):
		var z:=(j-3)*BAY
		var o:=face+inward*.435+Z*z
		_pier(o,inward)
		if j==6:continue
		var center:=face+Z*(z+BAY*.5)
		var front:=center+inward*.126
		_window(front+U*.605,Z,inward,3.13,3.98,j%3)
		_window(front+U*5.54,Z,inward,3.27,5.45,3+j%3)
		# Segmental gallery with stepped substructure and open bronze fretwork.
		var nose:=center+inward*1.123
		box(center+inward*.52+U*4.993,Vector3(1.231,.23,BAY-.006),DARK)
		box(center+inward*.54+U*5.147,Vector3(1.255,.084,BAY-.008),PALE)
		for y in [4.893,5.107,5.28,5.923,6.01]:
			var p:Vector3=nose+U*y
			beam(p-Z*2.25,p+Z*2.25,.042 if y<5.8 else .054,BRASS if y!=5.923 else DARK)
		var front_arch:=center+inward*.625+U*3.24
		_arch(front_arch,Z,1.955,1.624,.169,STONE,16)
		_arch(front_arch+inward*.116,Z,1.82,1.456,.039,BRASS,16)
		for k in range(-4,5):
			var p:=nose+Z*k*.455
			beam(p+U*5.19,p+U*5.945,.042,BRASS,5)
			if k==4:continue
			var mid:=p+U*5.59+Z*.2275
			for s in [-1,1]:
				beam(mid+U*.301,mid+Z*s*.199,.026,STONE,4)
				beam(mid-U*.301,mid+Z*s*.199,.026,STONE,4)
			_band(mid+inward*.018,Z,.075,.111,GOLD,8)
		for s in [-1,1]:
			var support:Vector3=center+Z*s*1.783+inward*.52+U*3.53
			_taper(support,support+U*1.397+inward*.51,.083,.167,SLATE,7)
			beam(support+U*1.333+inward*.51,support+U*1.63+inward*.51,.137,BRASS,7)
		for y in [.18,.377,11.184,11.331]:
			var p:Vector3=center+inward*.07+U*y
			beam(p-Z*2.25,p+Z*2.25,.121 if y<1. else .177,DARK if y<.3 else PALE)

func _vault()->void:
	# Each bay is cut from a pointed barrel. The diagonal ribs converge at
	# individual keystones, with a continuous brass spine along the crown.
	for j in 6:
		var z0:=-DEPTH if j==0 else (j-3)*BAY
		var z1:=DEPTH if j==5 else (j-2)*BAY
		var middle:=(z0+z1)*.5
		for step in 32:
			var a:=-cos(PI*step/32.)
			var b:=-cos(PI*(step+1)/32.)
			var p:=Vector3(a*HALF,HEIGHT+RISE*_pointed(a),z0)
			var q:=Vector3(b*HALF,HEIGHT+RISE*_pointed(b),z0)
			var dz:=Z*(z1-z0)
			_shade=.8+.2*sin(step*.81+j*.4)
			quad(p,q,q+dz,p+dz,VAULT if step%8 else DARK)
			_shade=1.
			if step%4==0:beam(p-U*.039,p+dz-U*.039,.043,BRASS)
		for side in [-1,1]:
			for end in [-1,1]:
				var old:=Vector3(7.938*side,11.26,middle+end*BAY*.5)
				for k in range(1,13):
					var t:=cos(k*PI/24.)
					var next:=Vector3(t*7.938*side,11.26+5.23*_pointed(t),middle+end*t*BAY*.5)
					beam(old,next,.103,STONE,6)
					beam(old-U*.11,next-U*.11,.028,BRASS,5)
					old=next
		var hub:=Vector3(0,16.33,middle)
		_taper(hub,hub+U*.31,.198,.421,BRASS,10)
		if j%2==0:_corona(hub,4.56 if j!=2 else 5.19)
	for j in 7:
		var p:=Vector3(0,11.22,(j-3)*BAY)
		_arch(p,X,7.99,5.25,.224,PALE,28)
		for s in [-1,1]:_arch(p+Z*s*.199,X,7.99,5.265,.051,BRASS,28)
	beam(Vector3(0,16.52,-DEPTH),Vector3(0,16.52,DEPTH),.134,BRASS)

func _corona(hub:Vector3,drop:float)->void:
	var o:=hub-U*drop
	beam(hub,o,.045,BRASS)
	_lamp(o+U*.287,1.59)
	for i in 12:
		var t:=TAU*i/12.
		var p:=o+Vector3(cos(t),0,sin(t))*1.76
		var q:=o+Vector3(cos(t+PI/6),0,sin(t+PI/6))*1.76
		beam(p,q,.076,BRASS)
		beam(p-U*.19,q-U*.19,.027,GOLD,5)
		beam(p-U*.26,p+U*.26,.037,BRASS)
		if i%2==0:
			_lamp(p-U*.774,.793)
			beam(p,o+U*2.25,.029,BRASS,5)
		else:
			_taper(p+U*.19,p+U*.52,.094,0.,GOLD,5)
			_taper(p-U*.258,p-U*.52,.095,0.,AQUA,5)

func _floor_panel(x0:float, z0:float, x1:float, z1:float, h:float, mat:int)->void:
	quad(Vector3(x0,h,z0),Vector3(x1,h,z0),Vector3(x1,h,z1),Vector3(x0,h,z1),mat)

func _floor_lozenge(x:float, z:float, rx:float, rz:float, h:float, mat:int)->void:
	quad(Vector3(x,h,z-rz),Vector3(x+rx,h,z),Vector3(x,h,z+rz),Vector3(x-rx,h,z),mat)

func _floor_point(angle:float, radius:float, h:float)->Vector3:
	return Vector3(sin(angle)*radius,h,-cos(angle)*radius)

func _floor_band(inside:float, outside:float, h:float, mat:int, count:int=64)->void:
	for i in count:
		var a:=TAU*i/count
		var b:=TAU*(i+1)/count
		if inside==0.0:
			tri(Vector3(0,h,0),_floor_point(a,outside,h),_floor_point(b,outside,h),mat)
		else:
			quad(_floor_point(a,inside,h),_floor_point(a,outside,h),_floor_point(b,outside,h),_floor_point(b,inside,h),mat)

func _floor_current(side:float)->void:
	# Two opposing tides enclose a sequence of mother-of-pearl eyes.
	var axis:=side*3.025
	_floor_panel(axis-.325,-13.52,axis+.325,13.52,-.008,JADE)
	for s in [-1.0,1.0]:
		var edge:float=axis+s*.286
		_floor_panel(edge-.018,-13.52,edge+.018,13.52,-.005,BRASS)
		var thread:float=axis+s*.241
		_floor_panel(thread-.008,-13.52,thread+.008,13.52,-.005,PEARL)
	for i in 12:
		var z0:float=-13.5+2.25*i
		for j in 6:
			var a:=j/6.0
			var b:=(j+1)/6.0
			var za:=z0+2.25*a
			var zb:=z0+2.25*b
			var xa:=side*.175*sin(PI*(i+a))
			var xb:=side*.175*sin(PI*(i+b))
			for s in [-1.0,1.0]:
				var x0:float=axis+s*xa
				var x1:float=axis+s*xb
				var h:float=-.004 if s>0 else -.002
				quad(Vector3(x0-.016,h,za),Vector3(x0+.016,h,za),Vector3(x1+.016,h,zb),Vector3(x1-.016,h,zb),BRASS if s>0 else PEARL)
		_floor_lozenge(axis,z0+1.125,.091,.32,-.004,BRASS)
		_floor_lozenge(axis,z0+1.125,.052,.21,-.002,PEARL)

func _floor_rose()->void:
	# The sounding dial. Long north and south points follow the nave.
	_floor_band(0,2.565,-.007,JADE)
	_floor_band(2.493,2.565,-.004,BRASS)
	_floor_band(2.413,2.438,-.004,PEARL)
	_floor_band(2.196,2.239,-.004,BRASS)
	_floor_band(1.462,1.491,-.004,PEARL)
	_floor_band(.91,.952,-.004,BRASS,32)
	for i in 64:
		var a:=TAU*i/64.0
		var r:=2.263 if i%4==0 else (2.31 if i%2==0 else 2.35)
		var w:=.018 if i%4==0 else .008
		quad(_floor_point(a-w,2.396,-.004),_floor_point(a+w,2.396,-.004),_floor_point(a+w*.35,r,-.004),_floor_point(a-w*.35,r,-.004),GOLD if i%4==0 else BRASS)
	for i in 16:
		var a:=TAU*i/16.0
		var long_ray:=i%4==0
		var r:=2.135 if i%8==0 else (2.03 if long_ray else (1.775 if i%2==0 else 1.33))
		var w:=.188 if i%2==0 else .157
		var base:=_floor_point(a,.26,.000)
		var tip:=_floor_point(a,r,.000)
		var left:=_floor_point(a-w,.73,.000)
		var right:=_floor_point(a+w,.73,.000)
		tri(base,left,tip,GOLD if long_ray else PEARL)
		tri(base,tip,right,BRASS if i%2==0 else FLOOR)
		# Incised ribs leave narrow polished edges along each leaf.
		tri(_floor_point(a-.048,.695,.003),_floor_point(a,r-.27,.003),_floor_point(a+.048,.695,.003),JADE)
		var b:=a+PI/16.0
		quad(_floor_point(b,1.6,.000),_floor_point(b-.046,1.91,.000),_floor_point(b,2.1,.000),_floor_point(b+.046,1.91,.000),BRASS)
	_floor_band(0,.465,.004,BRASS,32)
	_floor_band(0,.366,.006,JADE,32)
	_floor_band(.18,.22,.008,GOLD,24)
	_floor_lozenge(0,0,.088,.145,.008,PEARL)

func _tide_floor()->void:
	# Narrow grout reveals the underlying bed. The nave has its own stone courses.
	for j in 26:
		var z0:float=-13.52+j*1.04
		for i in 6:
			var x0:float=-2.7+i*.9
			var slab:int=PEARL if (i==0 or i==5) and j%4 in [1,2] else FLOOR
			_floor_panel(x0+.009,z0+.009,x0+.891,z0+1.031,-.010,slab)
		for s in [-1.0,1.0]:
			for i in 5:
				var x:float=s*(3.35+(i+.5)*.96)
				var slab:int=JADE if (i+j)%2==0 else FLOOR
				_floor_panel(x-.471,z0+.009,x+.471,z0+1.031,-.010,slab)
	for side in [-1.0,1.0]:
		_floor_current(side)
		var x:float=side*8.30
		var z:float=side*13.735
		_floor_panel(x-.15,-13.52,x+.15,13.52,-.010,JADE)
		_floor_panel(-8.45,z-.215,8.45,z+.215,-.010,JADE)
		_floor_panel(x-.023,-13.735,x+.023,13.735,-.006,BRASS)
		_floor_panel(-8.277,z-.023,8.277,z+.023,-.006,BRASS)
		for d in [-1.0,1.0]:
			_floor_lozenge(x,d*13.735,.139,.159,-.003,BRASS)
			_floor_lozenge(x,d*13.735,.071,.089,.000,PEARL)
		for j in range(1,4):
			var mark:float=side*j*4.16
			_floor_lozenge(0,mark,.38,.73,-.006,BRASS)
			_floor_lozenge(0,mark,.316,.617,-.003,JADE)
			_floor_lozenge(0,mark,.073,.384,.000,PEARL)
			_floor_lozenge(0,mark,.204,.047,.003,GOLD)
			for d in [-1.0,1.0]:
				var center:float=d*1.34
				_floor_panel(center-.841,mark-.016,center+.841,mark+.016,-.006,BRASS)
				_floor_lozenge(d*2.35,mark,.14,.08,-.006,BRASS)
	_floor_rose()

func _north_gate()->void:
	# Eight engraved door panels and a ninth, glazed compass panel above the lintel.
	var o:=Vector3(0,0,-13.7)
	var up:=Vector3.UP
	var front:=Vector3.BACK
	var spring:=o+up*4.21
	box(o+up*2.08-front*.096,Vector3(4.29,4.16,.22),DARK)
	for s in [-1.,1.]:
		var x:Vector3=Vector3.RIGHT*s
		var jamb:=o+x*2.605
		# Three clustered shafts share a deep splayed base and a bronze capital.
		box(jamb+up*2.1-front*.02,Vector3(1.02,4.2,.35),STONE)
		box(jamb+up*.17+front*.122,Vector3(1.27,.34,.70),DARK)
		box(jamb+up*.398+front*.14,Vector3(1.18,.116,.62),PALE)
		box(jamb+up*.493+front*.152,Vector3(1.06,.074,.57),BRASS)
		for k in range(-1,2):
			var shaft:=jamb+x*(k*.323)+front*(.276 if k==0 else .19)
			var radius:=.183 if k==0 else .132
			beam(shaft+up*.51,shaft+up*3.939,radius,DARK if k==0 else PALE,10)
			for y in [.592,.725,3.713,3.837]:
				var ring:Vector3=shaft+up*y
				beam(ring,ring+up*.066,radius+.035,BRASS,10)
			var line:=shaft+front*radius
			beam(line+up*.785,line+up*3.735,.015,GOLD,4)
		box(jamb+up*3.974+front*.168,Vector3(1.12,.14,.56),BRASS)
		box(jamb+up*4.116+front*.155,Vector3(1.28,.144,.70),PALE)
		box(jamb+up*4.221+front*.155,Vector3(1.29,.07,.718),GOLD)
		var seal:=jamb+up*2.27+front*.489
		_gate_kite(seal,x,.154,.407,.031,BRASS)
		_gate_kite(seal+front*.036,x,.105,.313,.025,GREEN)
		_gate_kite(seal+front*.063,x,.042,.212,.018,GLASS)
		# Blackened cedar boards sit behind four running-tide carvings per leaf.
		for k in 11:
			var plank:=o+x*(.114+k*.186)+up*2.077+front*.038
			box(plank,Vector3(.179,4.06,.054),EBONY if k%3 else WOOD)
		for k in 4:
			var field:=o+x*1.041+up*(.615+.988*k)+front*.071
			_gate_panel(field,x,k)
			var strap:=field+x*.969+up*.438+front*.073
			quad(strap-up*.067,strap+up*.067,strap-x*.65+up*.024,strap-x*.65-up*.024,BRASS)
			_gate_kite(strap-x*.646+front*.009,x,.117,.059,.019,GOLD)
			beam(strap-up*.147,strap+up*.147,.062,BRASS,8)
		for k in 2:
			var stile:=o+x*(.069+k*1.935)+up*2.085+front*.118
			box(stile,Vector3(.116,4.043,.089),WOOD)
			box(stile+front*.05,Vector3(.025,4.035,.021),BRASS)
		_gate_knocker(o+x*.425+up*1.832+front*.184,x)
		# Recessed ribs climb from the impost to a broken wave at the apex.
		var radii:=[2.09,2.184,2.247,2.36,2.574,2.659,2.81,2.949,3.095,3.19]
		var depth:=[.133,.289,.302,.35,.254,.382,.398,.315,.373,.172]
		var finish:=[DARK,GOLD,BRASS,PALE,WOOD,BRASS,GREEN,PALE,BRASS]
		var previous:Array[Vector3]=[]
		for i in 17:
			var t:=float(i)/16.
			var curve:=1.-t*t*(1.71-.71*t)
			var row:Array[Vector3]=[]
			for k in radii.size():
				var r:float=radii[k]
				var p:=spring+x*(curve*r)+up*((r+.153)*t)+front*float(depth[k])
				row.append(p)
				if i>0 and k>0:
					quad(previous[k-1],row[k-1],p,previous[k],finish[k-1])
			if i>0:
				var tail:=previous[0]-front*.091
				var head:=row[0]-front*.091
				tri(spring+front*.042,tail,head,GREEN)
				quad(tail,previous[0],row[0],head,EBONY)
				quad(previous[9],row[9],row[9]-front*.39,previous[9]-front*.39,STONE)
				if i%2==0:
					beam(spring+front*.081,head+front*.044,.021,BRASS,5)
					beam(previous[3]+front*.005,previous[4]+front*.006,.012,DARK,4)
					_gate_kite(row[6].lerp(row[7],.5)+front*.036,x,.044,.058,.015,GOLD)
			previous=row
		# Twin curling wave crests on the transom, with a bright edge under each fold.
		var wave:=[Vector2(.44,.235),Vector2(.834,.419),Vector2(1.06,.804),Vector2(1.333,.956),Vector2(1.516,.853),Vector2(1.556,.631),Vector2(1.409,.502),Vector2(1.261,.592),Vector2(1.327,.701)]
		for k in range(1,wave.size()):
			var a:Vector2=wave[k-1]
			var b:Vector2=wave[k]
			var p:=spring+x*a.x+up*a.y+front*.156
			var q:=spring+x*b.x+up*b.y+front*.156
			beam(p,q,.038,BRASS,5)
			beam(p-up*.05,q-up*.05,.013,GLASS,4)
	box(o+up*.066+front*.157,Vector3(4.1,.132,.53),STONE)
	box(o+up*.137+front*.18,Vector3(4.1,.023,.47),BRASS)
	box(spring-up*.098+front*.11,Vector3(4.295,.204,.257),EBONY)
	box(spring-up*.18+front*.255,Vector3(4.28,.037,.048),BRASS)
	box(spring+front*.25,Vector3(4.28,.053,.08),GOLD)
	_gate_compass(spring+up*.929+front*.201)
	_gate_kite(spring+up*2.796+front*.40,Vector3.RIGHT,.279,.451,.078,BRASS)
	_gate_kite(spring+up*2.796+front*.48,Vector3.RIGHT,.133,.29,.034,GLASS)

func _gate_kite(c:Vector3,x:Vector3,w:float,h:float,relief:float,mat:int)->void:
	var y:=Vector3.UP*h
	var tip:=c+Vector3.BACK*relief
	tri(c-x*w,c+y,tip,mat)
	tri(c+y,c+x*w,tip,mat)
	tri(c+x*w,c-y,tip,mat)
	tri(c-y,c-x*w,tip,mat)

func _gate_panel(c:Vector3,x:Vector3,index:int)->void:
	var y:=Vector3.UP
	var f:=Vector3.BACK
	var contour:=[Vector2(-1,-.61),Vector2(-.83,-1),Vector2(.83,-1),Vector2(1,-.61),Vector2(1,.61),Vector2(.83,1),Vector2(-.83,1),Vector2(-1,.61)]
	for k in 8:
		var a:Vector2=contour[k]
		var b:Vector2=contour[(k+1)%8]
		var u:=x*(a.x*.88)+y*(a.y*.421)
		var v:=x*(b.x*.88)+y*(b.y*.421)
		var p:=c+u*.851+f*.024
		var q:=c+v*.851+f*.024
		tri(c+f*.011,p,q,EBONY)
		quad(p,q,c+v*.91+f*.059,c+u*.91+f*.059,BRASS)
		quad(c+u*.91+f*.059,c+v*.91+f*.059,c+v,c+u,WOOD)
	var root:=c+f*.06
	var sign_y:=1. if index%2==0 else -1.
	for j in 2:
		var cursor:=root-x*.685+y*(.048-.104*j)
		for k in range(1,13):
			var t:=k/12.
			var p:=root+x*((t-.5)*1.37)+y*(.048-.104*j+sin(t*TAU)*sin(t*PI)*sign_y*.24)
			quad(cursor,p,p-y*.027,cursor-y*.027,BRASS if j==0 else GREEN)
			cursor=p
	_gate_kite(root+f*.014,x,.129,.232,.023,BRASS)
	_gate_kite(root+f*.04,x,.083,.167,.02,GREEN)

func _gate_knocker(c:Vector3,x:Vector3)->void:
	var y:=Vector3.UP
	var f:=Vector3.BACK
	_gate_kite(c,x,.167,.345,.033,BRASS)
	_gate_kite(c+f*.034,x,.118,.254,.027,EBONY)
	beam(c-f*.089,c+f*.137,.062,BRASS,8)
	var knob:=c+f*.145
	_gate_kite(knob,x,.082,.095,.037,GOLD)
	var ring:=knob-y*.167
	for i in 16:
		var a:=TAU*i/16.
		var b:=TAU*(i+1)/16.
		var p:=ring+(x*cos(a)+y*sin(a))*.167
		var q:=ring+(x*cos(b)+y*sin(b))*.167
		beam(p,q,.036 if i in [11,12] else .025,BRASS,6)

func _gate_compass(c:Vector3)->void:
	var f:=Vector3.BACK
	var y:=Vector3.UP
	var x:=Vector3.RIGHT
	for i in 48:
		var a:=TAU*i/48.
		var b:=TAU*(i+1)/48.
		var p:=x*cos(a)+y*sin(a)
		var q:=x*cos(b)+y*sin(b)
		tri(c,c+p*.79,c+q*.79,DARK)
		quad(c+p*.76,c+q*.76,c+q*.824+f*.026,c+p*.824+f*.026,BRASS)
		quad(c+p*.824+f*.026,c+q*.824+f*.026,c+q*.867,c+p*.867,GOLD if i%3==0 else GREEN)
		quad(c+p*.575+f*.03,c+q*.575+f*.03,c+q*.598+f*.03,c+p*.598+f*.03,GLASS)
		beam(c+p*.745+f*.018,c+p*(.655 if i%3==0 else .69)+f*.018,.009,GOLD,4)
		if i%3==0:
			var tip:=c+p*(.745 if i%12==0 else (.555 if i%6==0 else .369))+f*.067
			var wing:=(x*sin(a)-y*cos(a))*.088
			var inside:=c+p*.189+f*.055
			var pivot:=c+f*.141
			tri(inside+wing,tip,pivot,BRASS)
			tri(inside-wing,tip,pivot,GOLD if i%6==0 else PALE)
	_gate_kite(c+f*.149,x,.16,.207,.04,BRASS)
	_gate_kite(c+f*.191,x,.088,.141,.032,GLASS)
