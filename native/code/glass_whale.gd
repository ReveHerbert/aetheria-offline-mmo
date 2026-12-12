extends RefCounted

# A little winter firmament under a whale's wet skin. The two shoulders
# follow the ray's animation clips. The caudal stroke travels from spine
# to flukes in the material, including the lights and the silver lip.
const SKIN=preload("res://code/glass_whale.gdshader")
const VEIL=preload("res://code/glass_whale_veil.gdshader")
const SILK=preload("res://art/membrane.webp")
const ICE=preload("res://art/etching.webp")
const DARK=Color("#14213e")
const BLUE=Color("#345887")
const PEARL=Color("#bcd9dc")
const GILT=Color("#81999c")
const OPAL=Color("#74b4b1")
const INK=Color("#081325")
enum { SKIN_WET, PLEAT, METAL, LIGHT, INSET, FIN, IRIS, LID, CALLUS, TISSUE, VENT, WHISKER, BONE }
static var forms:=[]
static var dyes:={}
var verts:=PackedVector3Array()
var colors:=PackedColorArray()
var normals:=PackedVector3Array()
var chart:=PackedVector2Array()
var weights:=PackedVector2Array()
var indices:=PackedInt32Array()

static func dress(figure: Node3D, style: int) -> void:
	var chest:=figure.get_node("Joint0/Joint1") as Node3D
	var port:=chest.get_node("Joint2") as Node3D
	var starboard:=chest.get_node("Joint5") as Node3D
	if forms.is_empty():
		var artist:=new()
		artist._body()
		forms.append(artist._finish())
		for side in [-1.,1.]:
			artist._sail(side,false)
			forms.append(artist._finish())
		artist._tack()
		forms.append(artist._finish())
		artist._lights()
		forms.append(artist._finish())
	style=clampi(style,0,2)
	if not dyes.has(style):
		var mats:=[]
		for source in [SKIN,VEIL]:
			var mat:=ShaderMaterial.new()
			mat.shader=source
			mat.set_shader_parameter("style",style)
			mat.set_shader_parameter("silk",SILK)
			if source==SKIN:
				mat.set_shader_parameter("etch",ICE)
				mat.set_shader_parameter("limestone",preload("res://art/ossuary_limestone.webp"))
				mat.set_shader_parameter("marbling",preload("res://art/slate.webp"))
				mat.set_shader_parameter("crevice",preload("res://art/ossuary_limestone_normal.png"))
			mats.append(mat)
		dyes[style]=mats
	# Keep every animation track path alive, including the original fin
	# meshes. The hull and tack are shared across skins, the dyes are not.
	for old:MeshInstance3D in chest.find_children("*","MeshInstance3D",true,false):
		old.hide()
	var sockets:=[chest,port,starboard,chest,chest]
	var names:=["Starwhale","MoonFin","MoonFin","PortraitTack","SkyVeil"]
	for i in names.size():
		var part:=sockets[i].get_node_or_null(names[i]) as MeshInstance3D
		if not part:
			part=MeshInstance3D.new()
			part.name=names[i]
			sockets[i].add_child(part)
		part.mesh=forms[i]
		part.material_override=dyes[style][int(i==4)]
		part.extra_cull_margin=.87
		if i==4:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.show()

func _finish()->ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_INDEX]=indices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=chart
	data[Mesh.ARRAY_TEX_UV2]=weights
	data[Mesh.ARRAY_COLOR]=colors
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	verts=PackedVector3Array()
	indices=PackedInt32Array()
	normals=PackedVector3Array()
	chart=PackedVector2Array()
	weights=PackedVector2Array()
	colors=PackedColorArray()
	return mesh

func _put(p:Vector3,n:Vector3,c:Color,uv:Vector2,kind:int,flex:=0.) -> void:
	verts.append(p)
	normals.append(n.normalized())
	chart.append(uv)
	weights.append(Vector2(kind,flex))
	colors.append(c.srgb_to_linear())

func _tile(step:int,reverse:=false)->void:
	var k:=verts.size()-1
	indices.append(k-step-1)
	indices.append(k if reverse else k-step)
	indices.append(k-step if reverse else k)
	indices.append(k-step-1)
	indices.append(k-1 if reverse else k)
	indices.append(k if reverse else k-1)

func _bead(p:Vector3,r:Vector3,c:Color,kind:int,k:=8,flex:=0.)->void:
	for i in k+1:
		var v:=i*PI/k
		for j in 2*k+1:
			var u:=j*PI/k
			var n:=Vector3(cos(u)*sin(v),cos(v),-sin(u)*sin(v))
			_put(p+r*n,n/r,c,Vector2(u,v),kind,flex)
			if i and j:_tile(2*k+1)

func _cord(path:PackedVector3Array,start:float,end:float,c:Color,kind:int,sides:=7,drift:=false) -> void:
	var axis:=Vector3.UP
	var last:=path.size()-1
	for i in path.size():
		var t:=float(i)/last
		var forward:=path[maxi(0,i-1)].direction_to(path[mini(last,i+1)])
		axis=axis.slide(forward)
		if axis.length_squared()<.0001:axis=Vector3.RIGHT.slide(forward)
		axis=axis.normalized()
		var up:=forward.cross(axis)
		for j in sides+1:
			var a:=TAU*j/sides
			var n:=axis*sin(a)+up*cos(a)
			_put(path[i]+n*lerpf(start,end,t),n,c,Vector2(a,t),kind,t if drift else 0.)
			if i and j:_tile(sides+1)

# Dark dorsal saddle, a long bow-shaped jaw, and flukes that
# carry the stroke a full body-width behind the narrow tail stock.
# Each station gives depth, height, half breadth and half height.
const HULL:=[
	Vector4(-2.87,1.14,.033,.026),Vector4(-2.67,1.126,.196,.118),
	Vector4(-2.19,1.01,.176,.141),Vector4(-1.83,.863,.236,.207),
	Vector4(-1.45,.793,.356,.282),Vector4(-1.067,.758,.504,.362),
	Vector4(-.613,.767,.598,.427),Vector4(-.244,.773,.629,.425),
	Vector4(.0,.772,.649,.426),Vector4(.48,.764,.685,.421),
	Vector4(.799,.785,.758,.478),Vector4(1.09,.838,.819,.573),
	Vector4(1.371,.867,.83,.642),Vector4(1.644,.905,.815,.634),
	Vector4(1.908,.917,.753,.552),Vector4(2.162,.913,.63,.459),
	Vector4(2.343,.884,.483,.355),Vector4(2.466,.861,.314,.228),
	Vector4(2.522,.852,.149,.106),Vector4(2.54,.851,.003,.003)
]

func _station(t:float)->Vector4:
	var i:=clampi(floori(t),0,HULL.size()-2)
	var u:=clampf(t-i,0.,1.)
	var a:Vector4=HULL[maxi(i-1,0)]
	var b:Vector4=HULL[i]
	var c:Vector4=HULL[i+1]
	var d:Vector4=HULL[mini(i+2,HULL.size()-1)]
	return b+.5*u*((c-a)+u*(2.*a-5.*b+4.*c-d+u*(3.*(b-c)+d-a)))

func _angle(s:Vector4)->float:
	var t:=smoothstep(.97,2.51,s.x)
	return 1.837+.068*sin(t*PI*1.72)-.277*t

func _ring(s:Vector4,a:float)->Vector3:
	var h:=cos(a)
	var lat:=sin(a)
	var m:=absf(wrapf(a,-PI,PI))
	var brow:=smoothstep(.73,1.3,s.x)
	var prow:=smoothstep(1.91,2.54,s.x)
	var slope:=exp(-pow((s.x-1.552)/.177,2.)-pow((m-1.338)/.151,2.))
	var flare:=exp(-pow((s.x-1.448)/.49,2.)-pow((m-1.102)/.151,2.))
	var fold:=exp(-pow((m-_angle(s))/.059,2.))
	var ventral:=smoothstep(.29,.64,-h)*smoothstep(-.78,1.21,s.x)
	var ripple:=.023*cos(48.*a+.24*sin(s.x*4.+a))
	var ridge:=.028*exp(-pow((m-.35)/.09,2.)-pow((s.x-1.877)/.563,2.))
	var nicks:=.012*sin(a*19.+s.x*2.7)*cos(8.*s.x+a*7.)+.004*sin(a*26.+s.x*11.)
	var depth:=1.+ripple*ventral+ridge+nicks*brow-.071*slope+.032*flare-.038*fold*brow
	var broad:=lat*(1.+brow*(.154-.072*prow)*h*h)
	var center:=h*(1.+.23*brow*lat*lat)
	return Vector3(s.z*broad*depth,s.y+s.w*center*depth,s.x)

func _out(s:Vector4,a:float)->Vector3:
	# Gradually turn toward the frontal plane around the rostrum.
	return Vector3(sin(a),cos(a),.074+1.79*smoothstep(1.79,2.55,s.x)).normalized()

func _body()->void:
	var step:=(HULL.size()-1)*4
	const SIDES:=168
	# Reuse neighbouring stations for the shading frame. The first
	# and last vertices of each ring share the same normal at the seam.
	var grid:=PackedVector3Array()
	grid.resize((step+1)*SIDES)
	for i in step+1:
		var s:=_station(i*.25)
		for j in SIDES:grid[i*SIDES+j]=_ring(s,TAU*j/SIDES)
	for i in step+1:
		var t:=i*.25
		var s:=_station(t)
		for j in SIDES+1:
			var a:=TAU*j/SIDES
			var p:=grid[i*SIDES+j%SIDES]
			var dx:=grid[i*SIDES+(j+1)%SIDES]-grid[i*SIDES+(j+SIDES-1)%SIDES]
			var dz:=grid[mini(i+1,step)*SIDES+j%SIDES]-grid[maxi(i-1,0)*SIDES+j%SIDES]
			var n:=dz.cross(dx)
			var flank:=smoothstep(.07,.589,-cos(a)+.082*sin(s.x*3.4))
			var c:=DARK.lerp(BLUE,.43+.38*flank+.19*cos(a*3.))
			var fold:=exp(-pow((absf(wrapf(a,-PI,PI))-_angle(s))/.051,2.))
			c=c.lerp(PEARL,flank*.751)
			c=c.darkened(.44*fold*smoothstep(.86,1.32,s.x))
			_put(p,n,c,Vector2(a,s.x),SKIN_WET)
			if i and j:_tile(SIDES+1)
	for side:float in [-1.,1.]:
		_sail(side,true)
		_face(side)
		_gaze(side)
		_rostrum(side)
		_sounding(side)
	# Ribbed throat. The channels converge slowly at the sternum
	# and disappear into the pale lower jaw just before its front edge.
	for j in range(-9,10):
		var line:=PackedVector3Array()
		for i in 47:
			var u:=i/46.
			var a:=PI+j*lerpf(.044,.144,smoothstep(.0,.89,u))
			var s:=_station(4.79+u*(12.67-.28*cos(j*2.68)))
			var p:=_ring(s,a)
			line.append(p+Vector3(sin(a),cos(a),0)*(.001+.003*sin(u*PI)))
		_cord(line,.003,.011,PEARL,PLEAT,5)
	# A low blade rises just aft of the wizard.
	for i in 20:
		var u:=i/19.
		var s:=_station(1.1+u*4.43)
		var p:=_ring(s,0.)
		var h:=.22*pow(maxf(.0,sin(u*PI)),1.28)*(.67+.41*sin(5.*u))
		for j in 17:
			var a:=j*TAU/16.
			var q:=p+Vector3(.059*sin(a)*sin(u*PI),h*cos(a),-.24*cos(a)*sin(PI*u))
			_put(q,Vector3(sin(a),cos(a)*.37,.07),DARK.lerp(BLUE,.29+.23*cos(a)),Vector2(u,j/16.),TISSUE)
			if i and j:_tile(17)

func _skin_at(station:float,angle:float,depth:float)->Vector3:
	var section:=_station(station)
	return _ring(section,angle)+_out(section,angle)*depth

func _sounding(side:float)->void:
	# The broken brass spiral sits just behind the eye, following the skull
	# rather than a flat projection. The dark edge is a separate inset.
	for j in 3:
		var line:=PackedVector3Array()
		for i in 82:
			var t:=i/81.
			var a:=t*TAU*1.72-.93
			var r:=.042+.321*t+.014*j
			var u:=10.89+cos(a)*r*3.13
			var v:=side*(.83+sin(a)*r)
			line.append(_skin_at(u,v,.013+.004*j))
		_cord(line,.014 if j==0 else .004,.021 if j==0 else .007,[INK,Color("d9b677"),PEARL][j],INSET if not j else METAL,6)
	var pearl:=_skin_at(10.89,side*.83,.036)
	_bead(pearl,Vector3(.028,.028,.028),PEARL,LIGHT,5)
	for j in 13:
		var t:=j*.083
		var a:=t*TAU+.47
		var crown:=PackedVector3Array()
		for i in 7:
			var q:=i/6.
			var r:=.408+q*(.058+.044*cos(3.*a))
			crown.append(_skin_at(10.89+cos(a+.12*q)*r*3.11,side*(.83+sin(a+.12*q)*r),.019+.013*sin(PI*q)))
		_cord(crown,.016,.002,PEARL,METAL,5)
	# Interleaved lenticular shell teeth down the caudal ridge. Each
	# overlapping seam narrows as the tail stock approaches the flukes.
	for j in 3:
		for i in 11:
			var k:=i/10.
			var u:=1.52+k*4.77+j*.119
			var a:=.45+.32*j+.089*sin(k*7.8+.65*j)
			for row in 9:
				var t:=row/8.
				var depth:=sin(PI*t)
				var station:=u+.66*t
				var section:=_station(station)
				for col in 7:
					var d:=col/3.-1.
					var v:=side*(a+.2*t+d*(.014+.17*depth))
					var n:=_out(section,v)
					var h:=depth*(.027-.019*absf(d))+.003
					var p:=_ring(section,v)+n*h
					var dye:=BLUE.lerp(OPAL,.09+.48*depth+.18*cos(i*2.7+j*.39)).lerp(PEARL,.41*t*t)
					_put(p,n+Vector3(side*cos(v),-sin(v),0.)*d*.51,dye,Vector2(t,d*.5+.5),CALLUS)
					if row and col:_tile(7,side<0.)

func _face(side:float)->void:
	# The two softened lip edges overhang short, salt-stained baleen.
	# Each tooth of the comb vanishes into the recess under the lip.
	for i in 95:
		var t:=i/94.
		var s:=_station(10.731+t*8.265)
		var taper:=smoothstep(0.,.137,t)*(1.-smoothstep(.86,1.,t))
		var a:=_angle(s)
		var shape:=[Vector2(-.183,-.029),Vector2(-.131,.015),Vector2(-.093,.036),
			Vector2(-.069,.043),Vector2(-.051,.039),Vector2(-.037,.018),Vector2(-.023,.008),
			Vector2(.034,.009),Vector2(.046,.029),Vector2(.072,.048),Vector2(.128,.051),
			Vector2(.182,.022),Vector2(.217,-.033)]
		for j in shape.size():
			var q:Vector2=shape[j]
			var alpha:=side*(a+q.x)
			var n:=_out(s,alpha)
			var offset:=taper*(q.y+.005*cos(51.*t+1.3*j+side))
			var p:=_ring(s,alpha)+n*offset
			var tint:=INK if j in [5,6,7] else (DARK.lerp(BLUE,.45) if j<5 else BLUE.lerp(PEARL,.41))
			var inward:float=[.0,.02,-.1,-.28,-.48,-.4,.0,.0,1.1,.38,.04,.0,-.2][j]
			_put(p,n+Vector3.UP*inward,tint,Vector2(t,j/12.),TISSUE)
			if i and j:_tile(shape.size(),side<0.)
	for i in 61:
		var t:=(i+.23*sin(i*7.53+side))/60.
		var s:=_station(11.57+t*5.464)
		var alpha:=side*_angle(s)
		var air:=_out(s,alpha)
		var start:=_ring(s,alpha)+air*(.028+.004*cos(i*3.2))
		var l:=.024+.016*pow(maxf(0.,sin(t*PI)),.57)+.009*cos(i*2.4)
		var tilt:=Vector3.FORWARD*(.006+.008*sin(19.*t+side))
		_cord(PackedVector3Array([start+Vector3.UP*l*.81-tilt,start+air*.002,start-Vector3.UP*l*.88+tilt]),
			.006+.0019*cos(i*2.7),.0025,GILT.lerp(DARK,.46+.22*cos(t*41.4)),BONE,5)
	for j in 3:
		var line:=PackedVector3Array()
		for i in 53:line.append(_whisker(side,j,i/52.))
		_cord(line,.018 if j==0 else .009,.00066,OPAL if j==0 else PEARL,WHISKER,7,true)

func _whisker(side:float,j:int,t:float)->Vector3:
	var s:=_station(14.64-.37*j)
	var a:=side*(2.069+.097*j)
	var anchor:=_ring(s,a)
	var p:=anchor.bezier_interpolate(Vector3(side*(1.243+.103*j),.371-.017*j,2.237),
		Vector3(side*(1.942+.181*j),.58+.29*j,1.345-.19*j),
		Vector3(side*(2.399+.174*j),.901+.297*j,-1.733-.476*j),t)
	p.y+=.161*sin(7.*t+.72*j)*t
	return p

func _gaze(side:float)->void:
	var s:=_station(12.688)
	var a:=side*1.326
	var center:=_ring(s,a)+_out(s,a)*.028
	var n:=Vector3(side*.923,.18,.333).normalized()
	var along:=Vector3(-side*.333,0.,.923).normalized()
	var up:=along.cross(n)*side
	var aperture:=.037+.002*side
	# A convex cornea lies behind a heavy orbital fold. Its inner
	# corner turns down into the splash scars beside the lip.
	for i in 37:
		var u:=clampf(i/18.-1.,-.998,.998)
		var fade:=pow(maxf(.0,1.-u*u),.85)
		var axis:=center+along*(u*.114)+up*(.009*fade-.004*u+.003*side*u*u)
		for j in 19:
			var v:=j/9.-1.
			var p:=axis+n*(.011+.042*fade-.011*v*v*fade)+up*aperture*fade*v
			var normal:=n+along*u*.58+up*v*.48
			_put(p,normal,OPAL,Vector2(u,v),IRIS,v*aperture*fade)
			if i and j:_tile(19,side>0.)
	for edge:float in [-1.,1.]:
		# Lids, the wet seal, outer eyelid and three creases, all on the
		# same moving skin as the eye. Draw them as a continuous strip.
		var profile:=[Vector2(0.,-.026),Vector2(.0,.003),Vector2(.004,.01),
			Vector2(.011,.013),Vector2(.019,.01),Vector2(.024,.005),Vector2(.033,.014),
			Vector2(.051,.024),Vector2(.061,.019),Vector2(.069,.007),Vector2(.078,.002),
			Vector2(.09,.008),Vector2(.095,.005),Vector2(.103,-.007),Vector2(.115,-.009),
			Vector2(.134,-.019),Vector2(.171,-.046),Vector2(.219,-.153)]
		for i in 41:
			var u:=i/20.-1.
			var fade:=pow(maxf(.0,1.-u*u),.85)
			var axis:=center+along*(u*.114)+up*(.009*fade-.004*u+.003*side*u*u)
			for j in profile.size():
				var q:Vector2=profile[j]
				var wave:=sin(u*6.79+q.x*51.+side*2.37)
				var blend:=smoothstep(.008,.139,q.x)
				var bend:=q.x*.86*u+.026*wave*blend*absf(u)
				var d:=.011+.032*fade+q.y-(1.-fade)*blend*.045
				var y:=edge*(aperture*fade+q.x*(.46+.47*fade))+.014*blend*wave
				var p:=axis+along*bend+n*d+up*y
				# Carry the crease out onto the original surface instead of
				# ending the folds at a rectangular edge beside the eye.
				var station:=_station(12.688+(p.z-s.x)*3.63)
				var lat:=a-side*(p.y-center.y)*1.39
				var plane:=_ring(station,lat)
				var out:=_out(station,lat)
				var height:=q.y*.51+.0023*cos(u*21.3+q.x*84.)+.004
				p=p.lerp(plane+out*height,blend)
				var normal:=(n+along*u*.48+up*(.38*edge if j>3 else -.59*edge)).lerp(out,blend)
				var tint:=INK if j<2 else (OPAL if j==2 else (DARK if j<6 else BLUE.lerp(DARK,.47+.28*sin(j*2.4))))
				_put(p,normal,tint,Vector2(u*.5+.5,j*.063),LID,edge*aperture*fade*maxf(0.,1.-q.x*13.4))
				if i and j:_tile(profile.size(),edge*side>0.)

# Rings of scar tissue have grown over the old blowholes. The dorsal
# callosities come in uneven groups with the same impasto as the fins.
func _rostrum(side:float)->void:
	var s:=_station(11.9)
	var center:=_ring(s,side*.116)
	var n:=_out(s,side*.116)
	var long:=Vector3(.289*side,0.,.936).slide(n).normalized()
	var short:=n.cross(long)
	for i in 7:
		var r:float=[.01,.57,.79,.87,1.,1.31,1.56][i]
		var h:float=[.012,.013,.033,.052,.061,.043,-.043][i]
		for j in 35:
			var a:=j*TAU/34.
			var out:=short*.044*cos(a)+long*.128*sin(a)
			var p:=center+n*h+out*r*(1.+.059*sin(6.*a))
			_put(p,n+out.normalized()*(r-.87),INK if i<3 else BLUE,Vector2(j/34.,i/6.),VENT)
			if i and j:_tile(35,true)
	for k in 3:
		for i:int in [8,6,9][k]:
			var seed:=i*1.713+k*3.121+side*2.087
			var station:float=[13.32,14.18,13.512][k]+i*.477+.21*cos(seed)
			var q:=_station(station)
			var angle:=side*(.376*k+.313+.096*cos(seed*1.03)+.079*sin(.97*i))
			var p:=_ring(q,angle)
			var scale:=.74+.28*sin(seed*4.32)
			var out:=_out(q,angle)
			_nodule(p,out,.074*scale,.044*scale,seed)
			if i%2==0:
				var pos:=_ring(q,angle+.136*side)
				_nodule(pos,out,.034*scale,.026*scale,seed*1.7)
	# Tiny points of light collect under the older shell, in two
	# unequal archipelagos. The bare patch borders the eye.
	for i in 33:
		var t:=i/32.
		var seed:=i*2.031+side*.487
		var q:=_station(2.07+t*8.98+.23*sin(seed))
		var angle:=side*(1.07+.28*sin(7.*t)+.137*cos(seed))
		var p:=_ring(q,angle)
		var r:=.004+.013*pow(.5+.5*cos(i*2.17+side*.38),2.)
		_bead(p,Vector3.ONE*r,PEARL,LIGHT,4)

func _nodule(p:Vector3,n:Vector3,width:float,h:float,seed:float)->void:
	var x:=Vector3.BACK.slide(n).normalized()
	var y:=n.cross(x)
	for i in 6:
		var r:float=[.014,.23,.49,.79,1.,1.19][i]
		var z:float=[.32,.48,.94,.76,.31,-.54][i]
		for j in 12:
			var a:=j*TAU/11.
			var radial:=x*cos(a)+y*sin(a)
			var tube:=x*cos(a)*1.12+y*sin(a)*.78
			var rim:=1.+.19*sin(4.*a+seed)+.117*cos(3.*a-seed*.72)
			var point:=p+r*width*rim*tube+n*h*z*(1.+.18*cos(5.*a+seed))
			var normal:=n+radial*(r-.34)*1.5
			var tint:=BLUE.lerp(PEARL,.174+.114*sin(seed)+.31*z+.11*sin(a*5.+seed))
			_put(point,normal,tint,Vector2(j/11.,i*.2),CALLUS)
			if i and j:_tile(12)

# Smooth broad pectorals, with a callused leading edge like a humpback.
# The separate caudal surfaces start on the same axis as the last vertebra.
func _wing(side:float,u:float,v:float,tail:bool)->Vector3:
	var a:Vector3
	var b:Vector3
	if tail:
		a=Vector3(0,1.047,-2.163).bezier_interpolate(Vector3(.532,1.263,-2.658),Vector3(1.347,1.312,-1.998),Vector3(1.761,1.714,-3.237),u)
		b=Vector3(0,1.163,-2.813).bezier_interpolate(Vector3(.568,1.314,-3.425),Vector3(1.129,1.419,-3.094),Vector3(1.761,1.714,-3.237),u)
	else:
		a=Vector3(0,-.139,.622).bezier_interpolate(Vector3(.972,-.204,.754),Vector3(2.039,.436,-.079),Vector3(2.241,.541,-1.737),u)
		b=Vector3(0,-.281,-.416).bezier_interpolate(Vector3(.61,-.273,-.61),Vector3(1.666,.272,-.438),Vector3(2.241,.541,-1.737),u)
	var p:=a.lerp(b,v)
	p.x*=side
	var edge:=sin(PI*u)
	var ridge:=sin(12.1*u+.27*v)*cos(34.1*u-.38*v)
	var nick:=pow(maxf(.0,cos(35.*u+side*.27+3.*v)),8.)*.047
	p.y+=(.066*sin(v*PI)+.028*sin(14.*u+v*1.6)+.019*ridge)*(1.-u)
	p.z+=edge*((.047*ridge+nick)*v*v+.061*pow(1.-v,4.)*cos(41.*u+.61*sin(8.*u)))
	return p

func _fin_skin(side:float,u:float,v:float,tail:bool,layer:float)->Vector3:
	var p:=_wing(side,u,v,tail)
	var depth:=pow(maxf(.0,sin(v*PI)),.41)
	var taper:=pow(maxf(.0,1.-u),.71)
	var h:=.093 if tail else .133
	p.y+=h*layer*taper*depth*(1.061-v*.7+.047*cos(38.*u-4.1*v))
	return p

func _sail(side:float,tail:bool)->void:
	for layer:float in [-1.,1.]:
		var grid:=PackedVector3Array()
		grid.resize(67*18)
		for i in 67:
			for j in 18:grid[i*18+j]=_fin_skin(side,minf(.9998,i/66.),j/17.,tail,layer)
		for i in 67:
			var u:=minf(.9998,i/66.)
			for j in 18:
				var v:=j/17.
				var k:=i*18+j
				var p:=grid[k]
				var dx:=grid[k+18*int(i<66)]-grid[k-18*int(i>0)]
				var dz:=grid[k+int(j<17)]-grid[k-int(j>0)]
				var pale:=smoothstep(.62,1.,v)*.641+(.19 if layer<0. else .0)
				var tint:=DARK.lerp(BLUE,u*.87+v*.11).lerp(PEARL,pale)
				_put(p,dx.cross(dz)*side*layer,tint,Vector2(u,v),FIN)
				if i and j:_tile(18,side*layer<0.)
	# Bone-white ridges along the leading edge, rooted in the shoulder.
	for i in range(1,10):
		var u:=.068+.077*i
		var p:=_wing(side,u,.0,tail)
		var out:=Vector3(u*side,.62,.667-u*.33).normalized()
		var size:=.061*(1.-u*.73)*(.91+.24*cos(i*3.63+side))
		_nodule(p,out,size,size*.71,i*3.13+side)
	for i in range(1,12):
		var vein:=PackedVector3Array()
		for j in 15:
			var v:=j/14.
			vein.append(_fin_skin(side,i*.068+v*(.14+.057*sin(i*2.42)),v,tail,1.))
		_cord(vein,.008,.001,BLUE.lerp(PEARL,.27+.17*cos(i*.741)),PLEAT,5)
		if i%3!=0:_bead(vein[11],Vector3.ONE*(.011 if i%2==0 else .006),OPAL,LIGHT,4)
	# Paired gold and blue threads continue across the moving fin, with
	# offset shell tips catching light from behind as the flukes lift.
	for edge:float in [-1.,1.]:
		for j in 2:
			var path:=PackedVector3Array()
			for i in 62:
				var t:=i/61.
				var u:=.112+.764*t
				var v:=.81-.19*sin(PI*t)+.028*sin(6.*PI*t)+j*.064
				var p:=_fin_skin(side,u,v,tail,edge)
				path.append(p+Vector3.UP*edge*.004)
			_cord(path,.008 if j==0 else .004,.002,Color("ceab74") if j==0 else OPAL,METAL,5)
			if j==0:
				for i in range(7,58,8):
					var r:=.012+.006*cos(i*2.76)
					_bead(path[i],Vector3(r,r*.85,r*1.66),PEARL,LIGHT,4)

func _tack()->void:
	_bead(Vector3(0,1.178,0),Vector3(.442,.075,.384),DARK,INSET,16)
	_cantle()
	for side:float in [-1.,1.]:
		for j in 2:
			var wire:=PackedVector3Array()
			for i in 31:
				var a:=PI*i/30.
				wire.append(Vector3(side*(.438-.058*j)*sin(a),1.19+.037*j,cos(a)*(.379-.052*j)))
			_cord(wire,.01,.012,GILT,METAL)
		for j in 2:
			var chain:=PackedVector3Array()
			for i in 29:
				var t:=i/28.
				var a:=side*t*1.69
				var s:=_station(6.48+j*.31-.62*sin(t*PI))
				chain.append(_ring(s,a)+_out(s,a)*.011)
			_cord(chain,.013,.008,GILT,METAL)
			for k in [7,11,15,20,22,25]:
				_bead(chain[k],Vector3(.012,.017,.024),PEARL,METAL,5)
			if j==1:
				_bead(chain[-1],Vector3(.024,.043,.039),GILT,METAL)
				_bead(chain[-1]+Vector3(side*.016,0,0),Vector3(.011,.026,.023),OPAL,LIGHT)

# The folded knees sit forward of a recessed bearing point. The padded
# crescent supports the back and the sides of the robe and dips under
# the rider's shins at the front. Both seams follow this same section.
func _cantle()->void:
	var lower:=PackedVector3Array()
	var upper:=PackedVector3Array()
	for i in 67:
		var u:=i/33.-1.
		var t:=absf(u)
		var a:=u*1.967
		var out:=Vector3(sin(a),0.,-cos(a))
		var center:=Vector3(.347*out.x,1.258-.037*t*t,.314*out.z)
		var hem:=1.-smoothstep(.793,1.003,t)
		var width:=(.194-.061*t)*(.29+.71*hem)
		var top:=(.196-.014*t)*(.19+.81*hem)
		for j in 21:
			var b:=TAU*j/20.
			var n:=out*sin(b)+Vector3.UP*cos(b)
			var r:=sin(b)*width
			var edge:=.009*cos(11.*a+sin(2.4*a))*pow(absf(sin(b)),5.)
			var h:=cos(b)*(top if cos(b)>0. else .163)
			var p:=center+out*(r+edge)+Vector3.UP*h
			p=p.lerp(center,smoothstep(.967,1.,t))
			if j==3:upper.append(p+n*.002)
			if j==6:lower.append(p+n*.002)
			var c:=DARK.lerp(BLUE,.21+.16*cos(b)+.083*sin(a*22.+b*.63))
			_put(p,n,c,Vector2(u,b),INSET)
			if i and j:_tile(21)
	_cord(upper,.006,.006,GILT,METAL,6)
	_cord(lower,.012,.012,GILT,METAL,6)
	for i in range(4,64,3):
		var p:=lower[i].lerp(upper[i],.53)
		var n:=Vector3(p.x,0.,p.z).normalized()
		p+=n*.019
		_bead(p,Vector3(.012,.018,.012),BLUE.lerp(GILT,.69),METAL,4)

# A long brume streams from the flukes. Several unequal ribbons shear
# at different speeds, keeping the centre of the trail nearly clear.
func _lights()->void:
	for side:float in [-1.,1.]:
		for j in 6:
			for i in 43:
				var t:=i/42.
				for k in 6:
					var v:=k/5.
					var p:=_wing(side,.24+.132*j,.921,true)
					p.x+=side*t*(.139+.103*j+.245*sin(6.3*t+j*.72))
					p.z-=t*(2.27-.137*j+.304*cos(3.2*j))
					p.y+=.286*sin(6.4*t+j*.71)*t+(.15-v)*(.071+.376*sin(t*PI))
					_put(p,Vector3.UP,OPAL,Vector2(t,v),0,t)
					if i and k:_tile(6)
		for i in 53:
			var t:=i/52.
			for j in 2:
				var p:=_whisker(side,1,t)
				p.y-=j*(.022+.075*t)
				_put(p,Vector3.UP,PEARL,Vector2(t,j),1,t)
				if i and j:_tile(2)
