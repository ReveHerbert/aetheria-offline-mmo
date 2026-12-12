extends Node3D

# West refectory. The ship in the northern glass sails above a carved oak hearth.
# The southern entrance, roof timbers and chandeliers lift away with Canopy.
enum {STONE, PALE, DARK, BRASS, GOLD, WOOD, EBONY, GREEN, GLASS, AMBER,
	FLOOR, JADE, PEARL, SLATE, SEA, AQUA, FOAM, LEAD, VAULT, VELLUM, DEEP, CLOTH, WAX, LINEN, BREAD, OAK, SILVER, INK}
const TONES=["72847f","b7bcaa","334445","bc9255","e1c581","724531","291f1c","146156","47d8c6","ffe1a3",
	"626e6b","22514d","cfd3b8","506461","28888c","79cddd","d4f5ea","162a30","1c2e3a","c9a868","104d5e","166269","f2e3b9","dfd6b8","bf813f","965a32","a4babc","172e43"]
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const DEPTH=13.02
const HALF=10.6
const BAY=4.34
const HEIGHT=9.4
const RISE=4.8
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
		_rand.seed=53479
		for i in TONES.size()*2:_parts.append(Layer.new())
		_parquet()
		_gable(false)
		_hearth()
		_star_ship(Vector3(0,8.48,-DEPTH+.36))
		for s in [-1,1]:
			_long_wall(s)
			_feast(s)
		_roof=true
		_reverse=true
		_gable(true)
		_south_door()
		_rose(Vector3(0,10.88,-DEPTH+.16))
		_reverse=false
		_hammer_beams()
		_bake()
		_parts.clear()
	var canopy:=Node3D.new()
	canopy.name="Canopy"
	add_child(canopy)
	for id in _batches.size():
		if _batches[id].get_surface_count()==0:continue
		var part:=MeshInstance3D.new()
		part.mesh=_batches[id]
		part.name="Refectory_%02d"%id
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
		if m in [STONE,PALE,DARK,SLATE,VAULT,BRASS,GOLD,CLOTH,LINEN,INK]:
			mat.albedo_texture=limestone
			mat.uv1_scale=Vector3.ONE*.26
		elif m in [WOOD,EBONY,OAK]:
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
		if m in [GOLD,BRASS,LEAD,SILVER]:
			mat.metallic=.61
			mat.roughness=.32 if m==GOLD else .48
		if m in [AMBER,GLASS,DEEP,FOAM,SEA,AQUA,GOLD,BRASS]:
			mat.emission_enabled=true
			mat.emission=mat.albedo_color
			mat.emission_energy_multiplier={AMBER:3.1,GLASS:1.04,DEEP:.39,FOAM:1.12,SEA:.70,AQUA:.93,GOLD:.14,BRASS:.05}[m]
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


func _floor_panel(x0:float, z0:float, x1:float, z1:float, h:float, mat:int)->void:
	quad(Vector3(x0,h,z0),Vector3(x1,h,z0),Vector3(x1,h,z1),Vector3(x0,h,z1),mat)

func _floor_lozenge(x:float, z:float, rx:float, rz:float, h:float, mat:int)->void:
	quad(Vector3(x,h,z-rz),Vector3(x+rx,h,z),Vector3(x,h,z+rz),Vector3(x-rx,h,z),mat)


func _south_door()->void:
	# Eight engraved door panels and a ninth, glazed compass panel above the lintel.
	var o:=Vector3(0,0,-12.8)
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



func _disc(o:Vector3,r:float,m:int,n:int=12)->void:
	var old:=o+X*r
	for i in range(1,n+1):
		var a:=TAU*i/n
		var p:=o+(X*cos(a)+Z*sin(a))*r
		tri(o,old,p,m)
		old=p

func _candle(base:Vector3,h:float)->void:
	# Two nested, asymmetric flame facets. No animated material or lights.
	var end:=base+U*h
	beam(base,end,.036,WAX,7)
	_disc(end,.036,WAX,7)
	_taper(end,end+U*.052,.013,.036,AMBER,6)
	_taper(end+U*.052,end+U*.15+X*.016,.036,0.,AMBER,6)
	_taper(base,base+U*.034,.062,.047,BRASS,6)

func _parquet()->void:
	box(Vector3(0,-.17,0),Vector3(21.33,.30,26.16),DARK)
	for j in 24:
		var z:=j*1.085-DEPTH
		for i in 20:
			var x:=i*1.06-HALF
			_shade=_rand.randf_range(.83,1.)
			var mat:=SLATE if (i+j)%2==0 else FLOOR
			if i in [3,16]:mat=JADE
			_floor_panel(x+.008,z+.008,x+1.052,z+1.077,-.012,mat)
			if i in [3,4,15,16]:
				_floor_lozenge(x+.53,z+.542,.25,.25,-.009,BRASS)
				_floor_lozenge(x+.53,z+.542,.215,.215,-.006,JADE)
				_floor_lozenge(x+.53,z+.542,.053,.155,-.003,PEARL)
	_shade=1.
	# Long woven field, paired running waves and compass stars.
	_floor_panel(-2.39,-11.63,2.39,12.76,-.008,INK)
	_floor_panel(-1.88,-11.61,1.88,12.74,-.005,CLOTH)
	for s in [-1.,1.]:
		for t in [1.84,1.92,2.31,2.36,5.32]:
			var x:float=t*s
			_floor_panel(x-.014,-11.6,x+.014,12.76,-.002,VELLUM)
		for j in 48:
			var z:float=-11.54+.5*j
			var x:float=2.115*s
			_floor_lozenge(x,z+.236,.168,.233,-.002,VELLUM)
			_floor_lozenge(x,z+.236,.12,.175,.001,INK)
			_floor_lozenge(x,z+.236,.046,.09,.004,LINEN)
	for j in range(-4,5):
		var o:=Vector3(0,-.002,j*2.65+.35)
		for i in 12:
			var a:=i*PI/6.
			var d:=X*cos(a)+Z*sin(a)
			var n:=Z*cos(a)-X*sin(a)
			var tip:=o+d*(1.12 if i%3==0 else .734)
			tri(o,d*.435+o-n*.093,tip,VELLUM if i%3==0 else INK)
			tri(o,tip,o+d*.435+n*.093,INK)
			var p:=o+d*1.23
			_floor_lozenge(p.x,p.z,.042,.053,.002,LINEN)
		_disc(o+U*.003,.22,VELLUM,16)
		_disc(o+U*.006,.16,INK,16)
		_disc(o+U*.009,.046,LINEN,10)

func _banner(p:Vector3,x:Vector3,face:Vector3,w:float,h:float,k:int)->void:
	var a:=p-x*(w*.5+.106)
	var b:=p+x*(w*.5+.106)
	beam(a,b,.042,BRASS)
	for q in [a,b]:
		beam(q,q-face*.47,.029,BRASS,5)
		_taper(q-U*.063,q+U*.096,.067,.012,GOLD,6)
	_hang_cloth(p,x,face,w,h,k)

func _long_wall(s:int)->void:
	var front:=-X*s
	var plane:=X*s*HALF
	box(plane-front*.145+U*HEIGHT*.5,Vector3(.29,HEIGHT+.04,DEPTH*2+.18),DARK)
	for i in 6:
		var mid:=plane+Z*(i-2.5)*BAY
		_window(mid+front*.088+U*2.09,Z,front,3.06,6.51,i+2)
		box(mid+front*.073+U*.99,Vector3(.14,1.99,BAY-.01),EBONY)
		for j in 5:
			var a:=mid+Z*(j-2)*.73+front*.162
			box(a+U*.99,Vector3(.087,1.39,.664),WOOD)
			box(a+front*.053+U*.952,Vector3(.048,1.17,.527),OAK)
			var c:=a+front*.081+U*.972
			for b in [-1.,1.]:
				var p:Vector3=c+Z*b*.211
				beam(c-U*.475,p,.029,BRASS,4)
				beam(c+U*.475,p,.029,BRASS,4)
		for y in [.16,1.84,1.96,9.14]:
			box(mid+front*.172+U*y,Vector3(.379,.102,BAY),BRASS if y==1.96 else WOOD)
		var chord:=mid+front*.401+U*6.28
		_arch(chord,Z,1.976,2.81,.16,OAK)
		_arch(chord+front*.116,Z,1.852,2.654,.041,GOLD)
	for i in 7:
		var z:float=clampf((i-3)*BAY,-12.58,12.58)
		var o:=plane+Z*z+front*.42
		box(o+U*4.63,Vector3(.617,9.29,.666),WOOD)
		for j in [-1,1]:
			var a:Vector3=o+Z*j*.287+front*.266
			beam(a+U*.355,a+U*9.38,.139,OAK,8)
			beam(a+U*.38+front*.122,a+U*9.33+front*.122,.032,BRASS,5)
		for y in [.24,.49,2.12,6.48,8.81,9.18]:
			box(o+U*y,Vector3(.918,.159,.987),BRASS if y==.49 or y==8.81 else EBONY)
		if i in [0,6]:continue
		var hook:=o+front*.516+U*8.46
		_banner(hook,Z,front,1.18,4.32,(i+s)%3)
		var lamp:=o+front*.765+U*3.13
		_lamp(lamp,.78)
		beam(lamp+U*.53,lamp+U*.53-front*.62,.046,BRASS)
		beam(lamp+U*.53,lamp+U*.935-front*.62,.032,BRASS)

func _gable(south:bool)->void:
	var wall:=-Z*DEPTH
	box(wall-Z*.135+U*HEIGHT*.5,Vector3(21.28,HEIGHT+.021,.27),SLATE)
	for i in 32:
		var t:=-cos(i*PI/32.)
		var t1:=-cos((i+1)*PI/32.)
		var p:=wall+X*t*HALF+U*HEIGHT
		var q:=wall+X*t1*HALF+U*HEIGHT
		quad(p,q,q+U*_pointed(t1)*RISE,p+U*_pointed(t)*RISE,VAULT)
	for s in [-1.,1.]:
		var axis:Vector3=X*s
		var bay:=wall+axis*6.236
		_window(bay+Z*.107+U*1.18,X,Z,3.37,8.15,4)
		for j in [3.97,8.544,9.92]:
			var pier:Vector3=wall+axis*j+Z*.262
			var ht:float=HEIGHT+RISE*_pointed(j/HALF)-.08
			beam(pier,pier+U*ht,.277,WOOD,10)
			beam(pier+Z*.266,pier+Z*.266+U*ht,.075,OAK,7)
			for y in [.245,.52,3.277,8.92]:
				beam(pier+U*y,pier+U*(y+.123),.38,BRASS,10)
		_banner(wall+Z*.481+axis*9.16+U*8.95,X,Z,1.54,5.08,1 if s>0 else 0)
		var p:=bay+U*.474+Z*.379
		box(p,Vector3(4.,.949,.719),EBONY)
		box(p+U*.51,Vector3(4.095,.102,.858),OAK)
		for i in 11:
			var c:=p+X*(i-5)*.341
			box(c+Z*.375,Vector3(.30,.697,.063),WOOD)
			_candle(c+U*.566,.12+.079*(i%3))
		if not south:
			_banner(wall+axis*3.623+U*7.9+Z*.716,X,Z,1.23,4.53,2)
	_arch(wall+Z*.346+U*8.112,X,3.819,5.386,.197,WOOD,22)
	_arch(wall+Z*.454+U*8.112,X,3.693,5.219,.053,GOLD,22)

func _hearth()->void:
	var o:=Vector3(0,0,-DEPTH+.146)
	box(o+U*2.35,Vector3(5.96,4.7,.396),EBONY)
	box(o+U*.153+Z*.66,Vector3(6.194,.306,1.444),DARK)
	box(o+U*.317+Z*.636,Vector3(6.037,.091,1.333),PALE)
	box(o+U*1.737+Z*.209,Vector3(3.92,2.788,.076),LEAD)
	for s in [-1.,1.]:
		var a:Vector3=o+X*s*2.341+Z*.498
		box(a+U*1.746,Vector3(1.13,3.012,.824),STONE)
		box(a+U*1.76+Z*.446,Vector3(.889,2.668,.114),JADE)
		for j in [-1.,1.]:
			var p:Vector3=a+X*.393*j+Z*.541
			beam(p+U*.46,p+U*3.104,.108,PALE,8)
			for y in [.49,.661,2.87,3.004]:
				var q:Vector3=p+U*y
				beam(q,q+U*.088,.147,BRASS,8)
		for i in 3:
			var p:=a+U*(.955+i*.768)+Z*.536
			_gate_kite(p,X,.215,.334,.059,BRASS)
			_gate_kite(p+Z*.06,X,.108,.216,.038,DARK)
			_gate_kite(p+Z*.101,X,.051,.141,.029,AMBER)
		for i in 7:
			var p:Vector3=o+Z*.595+X*(2.61+.106*i)*s+U*4.25
			_taper(p,p+U*(1.55-.172*i),.058,.046,BRASS,8)
			_taper(p+U*(1.55-.172*i),p+U*(1.736-.172*i),.066,.007,OAK,7)
	var arch:=o+Z*.86+U*2.026
	_arch(arch,X,1.886,1.145,.202,PALE,24)
	_arch(arch+Z*.175,X,1.875,1.139,.058,GOLD,24)
	for i in 24:
		var t:=-cos(i*PI/24.)
		var b:=-cos((i+1)*PI/24.)
		var a:=arch+X*1.886*t+U*1.145*_pointed(t)
		var d:=arch+X*1.886*b+U*1.145*_pointed(b)
		quad(a,d,d-Z*.607,a-Z*.607,DARK)
		quad(a,d,arch+U*1.398+X*1.886*b,arch+U*1.398+X*1.886*t,SLATE)
	for y in [3.286,3.424,4.17,4.292]:
		var edge:bool=y>4.22 or y<3.36
		box(o+U*y+Z*.6,Vector3(6.251 if edge else 6.09,.14,1.15 if edge else 1.074),OAK if edge else BRASS)
	box(o+U*3.797+Z*.702,Vector3(5.96,.68,.641),WOOD)
	for j in range(-9,10):
		var p:=o+X*(j*.301)+U*3.795+Z*1.04
		_gate_kite(p,X,.124,.273,.074,OAK)
		_gate_kite(p+Z*.08,X,.054,.148,.037,GOLD)
	# Tapered logs and a low bed of steady magical embers.
	for i in 5:
		var p:=o+U*(.455+.101*i)+Z*(.69+.206*cos(i*2.6))
		var d:=X*(1.23-.05*i)+Z*.161*sin(i*2.8)+U*.089*cos(i)
		beam(p-d,p+d,.159,WOOD if i%2 else EBONY,9)
	for i in 29:
		var p:=o+X*_rand.randf_range(-1.305,1.305)+Z*_rand.randf_range(.467,.987)+U*.568
		var h:=_rand.randf_range(.58,1.382)*(1.-absf(p.x)*.276)
		var mid:=p+U*h*.553
		var tip:=p+U*h+X*.138
		_taper(p,mid,.067,.135,VELLUM if i%3==0 else AMBER,6)
		_taper(mid,tip,.135,0.,AMBER,6)
	for i in 15:
		var p:=o+Z*1.095+U*.356+X*(i-7)*.208
		beam(p,p+U*.53,.023,LEAD,5)
		_taper(p+U*.491,p+U*.734,.064,0.,BRASS,6)
	for y in [.465,.804]:
		var p:Vector3=o+Z*1.099+U*y
		beam(p-X*1.689,p+X*1.689,.043,LEAD)
	for s in [-1.,1.]:
		for i in 6:
			var a:Vector3=o+Z*.877+U*4.366+X*s*(.985+i*.243)
			_candle(a,.18+.355*sin(.626*i))

func _star_ship(o:Vector3)->void:
	# Leaded medallion. The sails and stars sit in front of the glass.
	_band(o,X,0.,3.222,DEEP,80)
	for i in 48:
		var a:=i*TAU/48.
		var b:=(i+1)*TAU/48.
		var d:=X*cos(a)+U*sin(a)
		var e:=X*cos(b)+U*sin(b)
		var p:=o+Z*.023
		tri(p,p+d*2.723,p+e*2.723,SEA if i%4==0 else DEEP)
		quad(p+d*2.752,p+d*3.168,p+e*3.168,p+e*2.752,AQUA if i%2 else GLASS)
		beam(p+d*2.735+Z*.022,p+d*3.326+Z*.022,.029,BRASS,5)
		beam(p+d*2.703,p+d*.987,.013,LEAD,4)
		var q:=p+(d+e)*1.48+Z*.035
		tri(q-d*.158,q+e*.147,q+(e-d)*.804,FOAM)
		tri(q-d*.158,q+e*.147,q+(d-e)*.804,GOLD)
	_band(o+Z*.06,X,3.14,3.37,WOOD,72)
	_band(o+Z*.071,X,3.206,3.296,GOLD,72)
	_band(o+Z*.059,X,2.647,2.757,LEAD,72)
	_band(o+Z*.068,X,2.672,2.706,BRASS,72)
	for i in 5:
		var h:=1.263+i*.236
		var r:=sqrt(6.76-h*h)
		var origin:=o+Z*.077-U*h
		for j in 28:
			var p:=origin+X*r*(j/14.-1.)+U*.084*sin(.4*i+j*1.178)
			var q:=origin+X*r*((j+1)/14.-1.)+U*.084*sin(.4*i+(j+1)*1.178)
			quad(p,q,q-U*.094,p-U*.094,AQUA if i%2 else FOAM)
	var deck:=o+Z*.127-U*.776
	var bow:=deck+X*2.275+U*.261
	var stern:=deck-X*1.82+U*.179
	quad(stern,bow,deck+X*1.357-U*.529,deck-X*1.102-U*.529,EBONY)
	beam(stern,bow,.053,BRASS,6)
	beam(deck-X*1.361-U*.33,deck+X*1.574-U*.33,.039,GOLD,5)
	for j in range(-5,6):
		var p:=deck+X*(.253*j)+Z*.048-U*.117
		_band(p,X,0.,.069,AMBER,8)
		_band(p+Z*.011,X,.064,.091,BRASS,8)
	for i in 3:
		var mast:=deck+X*(i-1)*1.028+Z*.038
		var peak:=mast+U*(2.913 if i==1 else 2.134)
		beam(mast,peak,.055,LEAD)
		beam(peak,stern+Z*.024,.017,BRASS,4)
		beam(peak,bow+Z*.024,.017,BRASS,4)
		tri(peak,peak-U*.278,peak-X*.677-U*.138,GOLD)
		for j in 2:
			var base:=mast+U*(.352+.98*j if i==1 else .371+.646*j)
			var h:=.914 if i==1 else .588
			var w:=.441-.066*j
			var spar:=base+U*h
			beam(spar-X*(w+.084),spar+X*(w+.084),.028,WOOD)
			for f in 7:
				var a:=f/7.
				var b:=(f+1)/7.
				var p:=base+U*h*a+Z*(.061+.15*sin(PI*a))+X*.12*sin(PI*a)
				var q:=base+U*h*b+Z*(.061+.15*sin(PI*b))+X*.12*sin(PI*b)
				quad(p-X*w,p+X*w,q+X*w,q-X*w,FOAM if f>0 else VELLUM)
				beam(p-X*w,q-X*w,.026,BRASS,5)
				beam(p+X*w,q+X*w,.023,LEAD,5)
				quad(p-X*.044+Z*.014,p+X*.044+Z*.014,q+X*.044+Z*.014,q-X*.044+Z*.014,BRASS)
	for s in [-1.,1.]:
		_foil(o+Z*.096+X*s*1.588+U*1.528,X,Z,.317,8)

func _hammer_beams()->void:
	for j in 6:
		var dz:=Z*BAY
		for step in 32:
			var a:=-cos(PI*step/32.)
			var b:=-cos(PI*(step+1)/32.)
			var p:=Vector3(a*HALF,HEIGHT+RISE*_pointed(a),(j-3)*BAY)
			var q:=Vector3(b*HALF,HEIGHT+RISE*_pointed(b),(j-3)*BAY)
			_shade=.81+.18*cos(step*.93+j*.65)
			quad(p,q,q+dz,p+dz,VAULT if step%5 else EBONY)
			_shade=1.
			beam(p-U*.044,p+dz-U*.044,.071,OAK if step%4 else BRASS,6)
			if step%2==1:
				var mid:=(p+q+dz)*.5-U*.11
				var tangent:=(q-p).normalized()
				for s in [-1.,1.]:
					tri(mid-Z*.25,mid+tangent*s*.103,mid+Z*.25,VELLUM)
	for j in 7:
		var z:=clampf((j-3)*BAY,-12.799,12.799)
		var root:=Vector3(0,9.272,z)
		_arch(root,X,10.155,4.724,.209,OAK,32)
		for s in [-1.,1.]:
			_arch(root+Z*s*.195,X,10.155,4.724,.053,BRASS,32)
			if j in [0,6]:continue
			var x:Vector3=X*s
			var post:=root+x*10.
			var tip:=root+x*6.124
			box((post+tip)*.5,Vector3(4.29,.34,.399),WOOD)
			box((post+tip)*.5+U*.167,Vector3(4.36,.063,.423),GOLD)
			var start:=post-U*2.564
			var curve:=start
			for i in range(1,13):
				var t:=i*PI/24.
				var next:=start+U*2.448*sin(t)-x*3.65*(1.-cos(t))
				beam(curve,next,.136,OAK,7)
				beam(curve-U*.166,next-U*.166,.027,BRASS,5)
				curve=next
			for i in 6:
				var a:=tip+x*(.63*i)
				var radius:=.194 if i==0 else .085
				var high:=4.724*_pointed(absf(a.x)/10.155)
				beam(a,a+U*high,radius,WOOD,7)
				_taper(a+U*.13,a+U*.58,radius*1.69,radius,BRASS,7)
			_taper(tip-U*.61,tip,.019,.237,OAK,8)
			_taper(tip-U*.634,tip-U*.41,.017,.108,GOLD,8)
	beam(Vector3(0,13.983,-DEPTH),Vector3(0,13.983,DEPTH),.214,WOOD)
	for j in [-2,0,2]:
		_candle_wheel(Vector3(0,9.87 if j else 9.327,j*BAY),1.85 if j==0 else 1.467,14.)
	for s in [-1.,1.]:
		for j in [-1,0,1]:
			_candle_wheel(Vector3(s*7.42,5.63,BAY*j),.858,11.44)

func _candle_wheel(o:Vector3,r:float,h:float)->void:
	var anchor:=Vector3(o.x,h,o.z)
	var joint:=o+U*r*1.58
	beam(anchor,joint,.035,BRASS)
	beam(joint,o-U*.286,.031,GOLD)
	_lamp(o-U*.142,r*.673)
	var count:=16 if r>1. else 10
	for i in count:
		var a:=TAU*i/count
		var b:=TAU*(i+1)/count
		var dir:=X*cos(a)+Z*sin(a)
		var p:=o+dir*r
		var q:=o+(X*cos(b)+Z*sin(b))*r
		quad(p-U*.165,p,q,q-U*.165,WOOD)
		beam(p,q,.046,BRASS)
		beam(p-U*.146,q-U*.146,.029,GOLD)
		beam(p-U*.174,p+U*.066,.048,BRASS)
		_taper(p+U*.045,p+U*.127,.037,.106,GOLD,6)
		_disc(p+U*.126,.106,BRASS,6)
		_candle(p+U*.127,.285+.116*(i%2))
		if i%2==0:
			beam(joint,p-dir*.12-U*.093,.021,BRASS,5)
			beam(o,p-U*.115,.023,BRASS,4)
			_taper(p-U*.158,p-U*.535,.068,0.,AQUA,6)



# The bell of a nautilus doubles as an instrument for measuring the tide.
# The ground and the embroidery share exactly the same pleat stations.
func _cloth_point(frame:Transform3D,uv:Vector2,lift:float=0.)->Vector3:
	var station:=uv.x*24.
	var a:=floorf(station)
	var f:=station-a
	var ridge:=lerpf(cos(a*TAU/6.),cos((a+1.)*TAU/6.),f)
	var ripple:=lerpf(sin(a*TAU/12.+.8),sin((a+1.)*TAU/12.+.8),f)
	return frame*Vector3(uv.x,uv.y,.063+.036*ridge+.009*ripple+lift)

func _cloth_stitch(frame:Transform3D,a:Vector2,b:Vector2,width:float,m:int,lift:float=.016)->void:
	var across:=Vector2(a.y-b.y,b.x-a.x).normalized()*width*.5
	quad(_cloth_point(frame,a-across,lift),_cloth_point(frame,b-across,lift),
		_cloth_point(frame,b+across,lift),_cloth_point(frame,a+across,lift),m)

func _cloth_gem(frame:Transform3D,uv:Vector2,rx:float,ry:float,m:int)->void:
	var left:=_cloth_point(frame,uv-Vector2(rx,0),.023)
	var right:=_cloth_point(frame,uv+Vector2(rx,0),.023)
	var tip:=_cloth_point(frame,uv-Vector2(0,ry),.023)
	var foot:=_cloth_point(frame,uv+Vector2(0,ry),.023)
	tri(left,tip,foot,m)
	tri(tip,right,foot,LINEN if m==GOLD else GOLD)

func _cloth_shell(frame:Transform3D,c:Vector2,phase:int)->void:
	for i in 48:
		var ray:=Vector2.from_angle(i*TAU/48.)
		var tail:=Vector2.from_angle((i+1)*TAU/48.)
		_cloth_stitch(frame,c+ray*.345,c+tail*.345,.017,GOLD)
		_cloth_stitch(frame,c+ray*.286,c+tail*.286,.009,LINEN)
		if i%2==0:
			_cloth_stitch(frame,c+ray*.296,c+ray*(.376 if i%6==0 else .324),.014 if i%6==0 else .008,BRASS,.021)
		if i%6==0:_cloth_gem(frame,c+ray*.376,.022,.025,GOLD)
	var spin:=-1. if phase%2 else 1.
	var bearing:=.56+float(posmod(phase,3))*.11
	# Each spoke joins successive turns of the shell, not its centre.
	for i in 68:
		var r:=.258*exp(-.037*i)
		var ray:=Vector2.from_angle(bearing+spin*i*TAU/36.)
		var tail:=Vector2.from_angle(bearing+spin*(i+1)*TAU/36.)
		_cloth_stitch(frame,c+ray*r,c+tail*(r*exp(-.037)),.009+.052*r,GOLD)
		if i<32 and i%2==0:
			var last:=c+ray*r
			for j in range(1,5):
				var f:=j/4.
				var angle:=spin*f*.32
				var p:=c+ray.rotated(angle)*(r*lerpf(1.,.248,f))
				_cloth_stitch(frame,last,p,.0085,LINEN,.023)
				last=p
	_cloth_gem(frame,c,.024,.029,GOLD)

func _hang_cloth(o:Vector3,x:Vector3,front:Vector3,w:float,h:float,phase:int)->void:
	if x.cross(U).dot(front)<0.:x=-x
	var frame:=Transform3D(Basis(x*w,-U*w,front),o)
	var length:=(h-.137)/w
	var ground:=INK if phase%2 else CLOTH
	var accent:=CLOTH if phase%2 else INK
	var columns:=PackedFloat32Array([-.5,-.481])
	for i in range(-11,12):columns.append(i/24.)
	columns.append(.481)
	columns.append(.5)
	var prior:=PackedVector3Array()
	for index in columns.size():
		var t:=columns[index]
		# Two short outboard tongues flank a longer central point.
		var hem:=length-minf(.10+.80*(.5-absf(t)),1.04*absf(t))
		var edge:=PackedVector3Array()
		for v in [0.,.062,.081,hem-.064,hem-.041,hem-.024,hem]:
			edge.append(_cloth_point(frame,Vector2(t,v)))
		if index>0:
			var mats:=[accent,GOLD,ground,accent,GOLD,accent]
			if index in [2,25]:mats[2]=GOLD
			if index in [1,26]:mats[2]=accent
			for j in mats.size():quad(prior[j],edge[j],edge[j+1],prior[j+1],mats[j])
		if index in [0,13,26]:
			var end:=edge[-1]
			_taper(end,end-U*.041,.012,.033,GOLD,6)
			_taper(end-U*.041,end-U*.132,.018,.036,BRASS,6)
		prior=edge
	for i in range(-2,3):
		var u:=i*.22
		var eye:=_cloth_point(frame,Vector2(u,0))
		var left:=x*w*.035
		var top:=o+x*w*u
		var knots:=[eye-U*.042,eye+U*.038,top+U*.064,top-front*.039,top-U*.045]
		for j in 4:quad(knots[j]-left,knots[j+1]-left,knots[j+1]+left,knots[j]+left,accent)
	var centre:=Vector2(0,length*.411)
	_cloth_shell(frame,centre,phase)
	for direction in [-1,1]:
		var start:float=centre.y+.397*direction
		var finish:=.123 if direction<0 else length-.149
		_cloth_stitch(frame,Vector2(0,start),Vector2(0,finish),.009,GOLD)
		_cloth_gem(frame,Vector2(0,finish),.034,.051,GOLD)
		for sign_x in [-1,1]:
			var old:=centre+Vector2(.252*sign_x,.259*direction)
			for j in range(1,13):
				var f:=j/12.
				var p:=Vector2(.252*sign_x*pow(1.-f,1.56),lerpf(centre.y+.259*direction,finish,f))
				_cloth_stitch(frame,old,p,.013,BRASS)
				old=p
		for i in range(1,4):
			_cloth_gem(frame,Vector2(0,lerpf(start,finish,i/4.)),.019,minf(.047,absf(finish-start)*.08),LINEN)




# The two long boards are joined over trestles carved like the ribs of a hull.
# The centre strip is kept for the serving silver and the brass candle trees.
func _feast(side:int)->void:
	var foot:=X*7.48*side
	var top:=foot+U*.87
	box(top-U*.108,Vector3(1.52,.092,17.49),EBONY)
	for plank in 5:
		box(top+X*(plank-2)*.328-U*.036,Vector3(.326,.072,17.6),OAK if plank%2==0 else WOOD)
	box(foot+U*.191,Vector3(.13,.135,16.9),WOOD)
	for k in 9:
		_table_trestle(foot+Z*(k-4)*2.09)
	_table_runner(top)
	for edge in [-1,1]:
		var outward:Vector3=X*edge
		box(top+outward*.794-U*.071,Vector3(.047,.046,17.58),WOOD)
		box(top+outward*.818-U*.063,Vector3(.006,.011,17.58),BRASS)
		for i in 4:
			_table_bench(foot+outward*1.221+Z*(i-1.5)*4.36,outward)
		for i in 16:
			var z:float=(i-7.5)*1.086
			var place:=top+outward*.549+Z*z
			_table_setting(place,outward,(i+side+edge+4)%4)
			# Walnut apron, pierced scallops and a brass keystone.
			var end:=top+outward*.706+Z*z-U*.142
			for hand in [-1,1]:
				var d:Vector3=Z*hand
				var tip:=end+d*.543-U*.139
				var bend:=end+d*.39-U*.023
				tri(end+d*.543,bend,tip,WOOD)
				tri(end,end+d*.543,bend,OAK)
				beam(end,bend,.021,EBONY,4)
				beam(bend,tip,.021,WOOD,4)
			_taper(end+U*.01,end-U*.086,.047,.016,BRASS,5)
	for k in 5:
		_table_candelabrum(top+U*.009+Z*(k-2)*4.05,k==2)
	for k in 4:
		var centre:=top+U*.009+Z*(k-1.5)*4.05
		_table_platter(centre,(k+side+1)%3)
		_table_jug(centre+Z*1.092*side,side)
		_table_platter(centre-Z*1.085*side,(k+2)%3)

func _table_trestle(o:Vector3)->void:
	box(o+U*.085,Vector3(1.25,.093,.198),EBONY)
	box(o+U*.142,Vector3(1.16,.045,.181),OAK)
	box(o+U*.667,Vector3(1.394,.116,.193),WOOD)
	_taper(o+U*.144,o+U*.282,.224,.117,WOOD,8)
	_taper(o+U*.282,o+U*.448,.117,.086,OAK,8)
	_taper(o+U*.448,o+U*.615,.086,.211,WOOD,8)
	beam(o+U*.247,o+U*.279,.157,BRASS,8)
	beam(o+U*.471,o+U*.502,.142,OAK,8)
	for edge in [-1,1]:
		var d:Vector3=X*edge
		box(o+d*.526+U*.044,Vector3(.177,.085,.23),WOOD)
		var p:=o+d*.13+U*.211
		var q:=o+d*.287+U*.477
		var r:=o+d*.597+U*.622
		_taper(p,q,.072,.054,OAK,6)
		_taper(q,r,.054,.096,WOOD,6)
		beam(q-U*.043,q+U*.046,.068,BRASS,6)
		beam(p+Z*.056,q+Z*.05,.013,BRASS,4)
		beam(q+Z*.05,r+Z*.07,.013,BRASS,4)

func _table_bench(o:Vector3,outward:Vector3)->void:
	box(o+U*.431,Vector3(.418,.092,4.2),OAK)
	box(o+U*.375,Vector3(.365,.055,4.13),EBONY)
	box(o+U*.194,Vector3(.062,.075,3.83),WOOD)
	for signum in [-1,1]:
		var rim:Vector3=o+outward*.21*signum
		box(rim+U*.415,Vector3(.009,.013,4.18),BRASS)
	for slot in 4:
		var c:=o+Z*(slot-1.5)*1.045
		box(c+U*.49,Vector3(.361,.026,.964),CLOTH)
		for end in [-1,1]:
			box(c+U*.504+Z*.443*end,Vector3(.352,.004,.014),VELLUM)
	for leg in 3:
		var p:=o+Z*(leg-1)*1.89
		box(p+U*.042,Vector3(.483,.084,.144),WOOD)
		for i in [-1,1]:
			var d:Vector3=X*i
			_taper(p+U*.079+d*.163,p+U*.248+d*.028,.062,.047,WOOD,5)
			_taper(p+U*.248+d*.028,p+U*.372+d*.15,.047,.062,OAK,5)
		beam(p+U*.19,p+U*.237,.098,BRASS,6)

func _table_runner(top:Vector3)->void:
	box(top+U*.004,Vector3(.489,.008,17.63),CLOTH)
	for s in [-1,1]:
		var rim:Vector3=top+X*.216*s
		box(rim+U*.009,Vector3(.012,.002,17.63),GOLD)
		box(rim-X*.025*s+U*.009,Vector3(.006,.002,17.63),LINEN)
		var end:Vector3=top+Z*8.81*s
		box(end-U*.187,Vector3(.489,.39,.01),CLOTH)
		var face:Vector3=end+Z*.006*s
		tri(face-X*.2445-U*.382,face+X*.2445-U*.382,face-U*.547,CLOTH)
		for i in [-1,1]:
			var d:Vector3=X*i
			beam(face+d*.216,face+d*.216-U*.371,.009,GOLD,4)
			beam(face+d*.216-U*.371,face-U*.513,.009,GOLD,4)
		_band(face-U*.257,X,.086,.1,BRASS,16)
		for i in 8:
			var angle:=i*PI*.25
			var a:=X*cos(angle)+U*sin(angle)
			var b:=X*sin(angle)-U*cos(angle)
			var c:Vector3=face-U*.257+Z*s*.004
			tri(c-b*.017,c+b*.017,c+a*(.077 if i%2 else .143),LINEN if i%2 else GOLD)
		for i in range(-5,6):
			var p:=face+X*.045*i-U*(.545-.03*absf(i))
			_taper(p,p-U*.064,.006,.014,BRASS,5)
	for i in 40:
		var c:=top+U*.011+Z*(i-19.5)*.436
		for s in [-1,1]:
			var d:Vector3=X*s
			var k:=c+d*.157
			quad(k-Z*.139,k+d*.024,k+Z*.139,k-d*.024,VELLUM)

func _table_setting(p:Vector3,outward:Vector3,style:int)->void:
	var right:Vector3=-Z*outward.x
	var dish:=p+U*.014
	_disc(dish,.117,PEARL,12)
	_taper(dish,dish+U*.022,.116,.154,PEARL,12)
	_taper(dish+U*.022,dish+U*.027,.154,.165,GOLD,12)
	_taper(dish+U*.027,dish+U*.024,.165,.173,PEARL,12)
	# Two folded planes and a silver clasp, oriented towards the guest.
	var cloth:=dish+U*.004
	var point:=cloth-outward*.086+U*.078
	var left:=cloth+outward*.065-right*.08
	var far:=cloth+outward*.065+right*.08
	var fold:=cloth+outward*.087+U*.033
	tri(left,point,fold,LINEN)
	tri(point,far,fold,WAX)
	tri(fold,far,left,LINEN)
	beam(left.lerp(point,.38),far.lerp(point,.38)+U*.008,.009,BRASS,4)
	# Dark saltwater glaze inside a silver cup.
	var cup:=p-outward*(.191+.012*(style%2))+right*.328
	_taper(cup,cup+U*.025,.058,.015,SILVER,6)
	beam(cup+U*.025,cup+U*.094,.014,BRASS,6)
	_taper(cup+U*.094,cup+U*.146,.022,.064,SILVER,6)
	_taper(cup+U*.146,cup+U*.207,.064,.071,BRASS,6)
	_taper(cup+U*.207,cup+U*.218,.071,.074,GOLD,6)
	_disc(cup+U*.201,.07,INK,6)
	for side in [-1,1]:
		var c:Vector3=p+right*.227*side+U*.011
		var a:=c+outward*.14
		_taper(a,c,.013,.008,WOOD,5)
		beam(c,c-outward*.057,.009,SILVER,4)
		if side==1:
			var tip:=c-outward*.135
			quad(c-outward*.056+right*.006,c-outward*.056-right*.006,tip-right*.023,tip+right*.023,SILVER)
			for i in range(-1,2):beam(tip+right*.016*i,tip+right*.016*i-outward*.046,.004,SILVER,3)
		else:
			var bowl:=c-outward*.093
			_disc(bowl,.039,SILVER,8)
			_taper(bowl,bowl+U*.009,.038,.045,SILVER,8)

func _table_candelabrum(o:Vector3,high:bool)->void:
	var lift:=.146 if high else 0.
	_taper(o,o+U*.043,.164,.109,BRASS,10)
	_taper(o+U*.043,o+U*.159,.109,.032,GOLD,10)
	beam(o+U*.159,o+U*(.614+lift),.032,BRASS,8)
	beam(o+U*.221,o+U*.269,.062,GOLD,8)
	for i in range(-2,3):
		var k:=absf(i)
		var p:=o+Z*i*.203+U*(.613+lift-.079*k)
		if i!=0:
			var a:=o+U*(.27+lift-.026*k)
			var b:=a+Z*i*.146+U*.057
			beam(a,b,.021,BRASS,6)
			beam(b,p,.021,BRASS,6)
			_taper(b,b+U*.079+Z*i*.021,.036,.004,GOLD,6)
		_taper(p-U*.04,p,.035,.075,GOLD,8)
		_disc(p,.075,BRASS,8)
		_candle(p,.214+(.047 if i==0 else .015*sin(i*3.7)))

func _table_jug(o:Vector3,side:int)->void:
	_taper(o,o+U*.038,.103,.08,BRASS,10)
	_taper(o+U*.038,o+U*.144,.08,.137,DEEP,10)
	_taper(o+U*.144,o+U*.206,.137,.134,JADE,10)
	_taper(o+U*.206,o+U*.322,.134,.061,DEEP,10)
	_taper(o+U*.322,o+U*.408,.061,.092,GOLD,10)
	_disc(o+U*.389,.086,INK,10)
	var neck:=o+U*.339
	var d:=Z*side
	_band(neck-U*.089+d*.117,Z,.08,.097,BRASS,12)
	tri(neck-d*.051,neck-d*.163+U*.094,neck-d*.072+U*.072,GOLD)

func _table_platter(o:Vector3,style:int)->void:
	_disc(o+U*.013,.149,SILVER,14)
	_taper(o+U*.013,o+U*.05,.148,.206,SILVER,14)
	_taper(o+U*.05,o+U*.057,.206,.223,GOLD,14)
	var centre:=o+U*.016
	if style==1:
		_taper(o+U*.05,o+U*.165,.208,.164,SILVER,12)
		_taper(o+U*.165,o+U*.225,.164,.024,SILVER,12)
		beam(o+U*.218,o+U*.252,.033,GOLD,8)
		_disc(o+U*.252,.033,GOLD,8)
		return
	for i in 5:
		var angle:=TAU*i/5.
		var d:=X*cos(angle)+Z*sin(angle)
		var p:=centre+d*.106+U*.025
		var crust:=BREAD if style==0 else (GREEN if i%2 else DEEP)
		_taper(p-U*.02,p+U*.037,.047,.073,crust,7)
		_taper(p+U*.037,p+U*.094,.073,.018,crust,7)
		_disc(p+U*.094,.018,crust,7)
		if style==0:
			beam(p+U*.067+d*.039,p+U*.094,.008,VELLUM,4)
		else:
			tri(p+U*.085,p+U*.104-d*.051,p+U*.13-d*.018,SEA)
	_taper(centre+U*.061,centre+U*.119,.052,.082,BREAD,8)
	_taper(centre+U*.119,centre+U*.181,.082,.022,BREAD,8)
	_disc(centre+U*.181,.022,BREAD,8)
