extends Node3D

# The Time Cathedral, local to the threshold at Stillwater. One material
# and two immutable surfaces. Everything hangs in place, down to the last
# bead of water. The sanctuary can be moved without changing the engraving.
const FINISH := preload("res://code/timeless_sanctum.gdshader")
const STUDY := Vector3(-8.58,0.,-4.29)
const LESSON := Vector3(0.,0.,-9.60)
const EYE := Vector3(-1.25,1.9,-14.5)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const INK := Color("#121a28")
const ASH := Color("#344656")
const BLUE := Color("#51687b")
const IVORY := Color("#b5c3cb")
const CHALK := Color("#d3c9a9")
const BRONZE := Color("#89693e")
const GOLD := Color("#dbb773")
const LAMP := Color("#ffe4aa")
const FROST := Color("#92e5e9")
const GLACIER := Color("#6396b5")
const JADE := Color("#418985")
const BOOKS := [Color("#19333a"),Color("#486061"),Color("#685240"),Color("#28293b"),
	Color("#302435"),Color("#39615b"),Color("#755c37"),Color("#294261")]
enum {STONE, METAL, LIGHT, ICE, PLANET, DIAL, HEAVENS}
static var _nave:ArrayMesh
static var _deep:ArrayMesh
var _p:=PackedVector3Array()
var _n:=PackedVector3Array()
var _c:=PackedColorArray()
var _u:=PackedVector2Array()
var _i:=PackedInt32Array()
var _rng:=RandomNumberGenerator.new()

func _ready() -> void:
	name="TimeCathedral"
	if not _nave:
		var mat:=ShaderMaterial.new()
		mat.shader=FINISH
		mat.set_shader_parameter("slate",preload("res://art/slate.webp"))
		mat.set_shader_parameter("silk",preload("res://art/membrane.webp"))
		_rng.seed=311008
		_dial()
		_architecture()
		_orrery()
		_reading_room()
		_nave=_finish(mat)
		_globe(O,Vector3.ONE*101.,INK,HEAVENS,60,32)
		_deep=_finish(mat)
	for surface:ArrayMesh in [_nave,_deep]:
		var wing:=MeshInstance3D.new()
		wing.name="FrozenMeridian" if surface==_nave else "SeaOfSuns"
		wing.mesh=surface
		wing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wing.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		add_child(wing)
	for p:Vector3 in [STUDY,LESSON,EYE,X*8.46-Z*4.3]:
		var lamp:=OmniLight3D.new()
		var cold:=p==LESSON or p==EYE
		lamp.position=p+Y*1.93-p.normalized()*.58
		lamp.light_color=FROST if cold else LAMP
		lamp.omni_range=7.6 if p==EYE else 4.8
		lamp.light_energy=2.8 if p==EYE else 1.53
		add_child(lamp)

func _finish(mat:Material)->ArrayMesh:
	var mesh:=ArrayMesh.new()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_p
	data[Mesh.ARRAY_NORMAL]=_n
	data[Mesh.ARRAY_COLOR]=_c
	data[Mesh.ARRAY_TEX_UV]=_u
	data[Mesh.ARRAY_INDEX]=_i
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,mat)
	_p=PackedVector3Array()
	_n=PackedVector3Array()
	_c=PackedColorArray()
	_u=PackedVector2Array()
	_i=PackedInt32Array()
	return mesh

func _v(p:Vector3,n:Vector3,c:Color,k:int)->void:
	_p.append(p)
	_n.append(n)
	_c.append(c)
	_u.append(Vector2(float(k),0.))

func _tri(a:int,b:int,c:int)->void:
	_i.append(a)
	_i.append(b)
	_i.append(c)

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,k:int)->void:
	var n:=(b-a).cross(d-a).normalized()
	var j:=_p.size()
	for p:Vector3 in [a,b,c,d]:_v(p,n,tint,k)
	_tri(j,j+2,j+1)
	_tri(j,j+3,j+2)

func _box(p:Vector3,u:Vector3,v:Vector3,w:Vector3,c:Color,k:int=STONE)->void:
	for side:float in [-1.,1.]:
		var a:=p+w*side
		_face(a-u-v,a+u-v,a+u+v,a-u+v,c,k)
		a=p+u*side
		_face(a-v-w,a+v-w,a+v+w,a-v+w,c.darkened(.076),k)
		a=p+v*side
		_face(a-u-w,a+u-w,a+u+w,a-u+w,c,k)

func _join(first:int,sides:int)->void:
	for j in sides:
		var a:=first+j
		var b:=first+(j+1)%sides
		_tri(a,b,a-sides)
		_tri(a-sides,b,b-sides)

func _shaft(a:Vector3,b:Vector3,r:float,s:float,c:Color,k:int=STONE,sides:int=8)->void:
	var up:=a.direction_to(b)
	var u:=up.cross(X if absf(up.x)<.8 else Z).normalized()
	var v:=up.cross(u)
	var start:=_p.size()
	for end in 2:
		var p:=a if end==0 else b
		for j in sides:
			var t:=TAU*j/sides
			var d:=cos(t)*u+sin(t)*v
			_v(p+d*(r if end==0 else s),(d+up*(r-s)/a.distance_to(b)).normalized(),c,k)
		for j in range(1,sides-1):
			var a0:=start+end*sides
			_tri(a0,a0+j,a0+j+1)
	_join(start+sides,sides)

func _globe(p:Vector3,r:Vector3,c:Color,k:int,sides:int=9,rings:int=5)->void:
	var start:=_p.size()
	_v(p-Y*r.y,-Y,c,k)
	for line in range(1,rings):
		var t:=PI*(line/float(rings)-.5)
		var first:=_p.size()
		for j in sides:
			var a:=TAU*j/sides
			var d:=Y*sin(t)+(X*cos(a)+Z*sin(a))*cos(t)
			_v(p+d*r,(d/r).normalized(),c,k)
		if line>1:_join(first,sides)
	var top:=_p.size()
	_v(p+Y*r.y,Y,c,k)
	for j in sides:
		var b:=(j+1)%sides
		_tri(start,start+1+j,start+1+b)
		_tri(top,top-sides+b,top-sides+j)

func _arc(p:Vector3,u:Vector3,v:Vector3,r:float,gauge:float,c:Color,k:int=METAL,a:=0.,b:=TAU,steps:=48,sides:=6)->void:
	var n:=u.cross(v).normalized()
	for j in steps+1:
		var t:=lerpf(a,b,float(j)/steps)
		var d:=u*cos(t)+v*sin(t)
		var first:=_p.size()
		for m in sides:
			var h:=TAU*m/sides
			var normal:=d*cos(h)+n*sin(h)
			_v(p+d*r+normal*gauge,normal,c,k)
		if j:_join(first,sides)

# Individual bell-metal plates with exposed faces where the clock broke.
func _plate(p:Vector3,u:Vector3,v:Vector3,r:float,width:float,depth:float,a:float,b:float,c:Color,steps:int)->void:
	var z:=u.cross(v).normalized()*depth
	var last:=u*cos(a)+v*sin(a)
	for j in steps:
		var t:=lerpf(a,b,(j+1.)/steps)
		var d:=u*cos(t)+v*sin(t)
		var x:=p+last*r
		var y:=p+d*r
		var l:=x+last*width
		var h:=y+d*width
		_face(x+z,l+z,h+z,y+z,c,METAL)
		_face(x-z,l-z,h-z,y-z,c,METAL)
		_face(l+z,h+z,h-z,l-z,GOLD,METAL)
		_face(x+z,y+z,y-z,x-z,BRONZE,METAL)
		if j==0:_face(x-z,x+z,l+z,l-z,IVORY,METAL)
		if j==steps-1:_face(y-z,y+z,h+z,h-z,IVORY,METAL)
		last=d

func _dial()->void:
	_v(O,Y,BLUE,DIAL)
	for i in 192:
		var t:=TAU*i/192.
		_v(9.46*(cos(t)*X+sin(t)*Z),Y,BLUE,DIAL)
		_tri(0,i+1,1+(i+1)%192)
	_arc(-Y*.04,X,Z,9.42,.066,GOLD,METAL,0.,TAU,160)
	_arc(-Y*.37,X,Z,9.55,.09,JADE,ICE,0.,TAU,160)
	_arc(-Y*.74,X,Z,9.31,.04,FROST,LIGHT,0.,TAU,160)
	for j in 36:
		var a:=TAU*j/36.
		var b:=TAU*(j+1)/36.
		var long:=j%3==0
		_plate(-Y*.254,X,Z,8.94,.623 if long else .498,.24,a+.001,b-.001,ASH,4)
		_plate(-Y*.822,X,Z,8.94,.361,.32,a+.001,b-.001,INK,4)
		if long:
			var p:=9.39*(X*cos(a)+Z*sin(a))
			_shaft(p-Y*.63,p-Y*2.7,.224,.022,BRONZE,METAL)
			_globe(p-Y*2.13,Vector3.ONE*.142,FROST,LIGHT)
			_arc(p-Y*2.41,X,Z,.36,.025,GOLD,METAL,0.,TAU,16)

func _architecture()->void:
	for side:float in [-1.,1.]:
		for bay in 5:
			var z:float=[-3.8,-12.6,-22.3,-34.2,-48.3][bay]
			var x:float=[12.27,8.53,8.53,8.53,8.53][bay]
			var p:=Vector3(x*side,0.,z)
			var wide:=1. if bay<2 else .76
			_pier(p,wide,bay<3)
			if bay>0 and side<0.:
				_vault(Z*z,X,8.53,1.54,10.6,bay<3)
				_vault(Z*z,X,8.53,-3.15,-7.82,bay<3)
			if bay>0 and bay<4:
				var span:float=[.0,9.7,11.9,14.1][bay]
				_vault(p-Z*span*.5,Z,span*.5,1.81,7.36,false)
		for j in 4:
			var p:=Vector3(side*(18.+j*4.5),-.7*j,-10.-6.7*j)
			_shaft(p-Y*36.,p+Y*23.,1.34,.72,ASH,STONE,10)
			_arc(p,X,Y,3.54,.076,GOLD,METAL,0.,TAU,32)
			_spill(p-X*side*1.5+Y*2.23,side,2)
		_spill(Vector3(side*6.92,1.87,-12.83),side,6)

func _pier(p:Vector3,width:float,detail:bool)->void:
	_shaft(p-Y*33.,p+Y*30.,.87*width,.54*width,ASH,STONE,12)
	for j in (8 if detail else 4):
		var a:=TAU*j/(8 if detail else 4)
		var q:=p+(cos(a)*X+sin(a)*Z)*.68*width
		_shaft(q-Y*16.,q+Y*18.,.167*width,.135*width,BLUE if j%2 else IVORY,STONE,6)
	for h:float in [-3.34,.0,1.42,8.3]:
		var base:=p+Y*h
		_shaft(base-Y*.36,base+Y*.1,.89*width,1.14*width,INK,STONE,12)
		_shaft(base+Y*.11,base+Y*.26,1.17*width,1.13*width,BRONZE,METAL,12)
		if detail:
			_arc(base+Y*.06,X,Z,1.144*width,.027,GOLD,METAL,0.,TAU,24)
			_arc(base-Y*.17,X,Z,.996*width,.024,JADE,LIGHT,0.,TAU,24)
	if detail:
		var q:=p+Z*width
		_shaft(q-Y*3.,q+Y*1.3,.018,.018,GOLD,METAL)
		_globe(q-Y*.89,Vector3(.158,.42,.158),LAMP,LIGHT)
		_arc(q-Y*.89,X,Y,.402,.036,GOLD,METAL,0.,TAU,24)

func _vault(p:Vector3,u:Vector3,span:float,spring:float,rise:float,detail:bool)->void:
	var v:=Y.cross(u)
	var a0:=p+Y*spring
	var sign_y:=signf(rise)
	for side:float in [-1.,1.]:
		var a:=a0+u*span*side
		var b:=a+Y*rise*.63
		var d:=a0+Y*rise
		var c:=d-Y*rise*.24+u*span*.34*side
		# A pointed ogive with recessed gilt ribs on the inner archivolt.
		for j in (3 if detail else 1):
			var start:=_p.size()
			for line in 17:
				var t:=line/16.
				var q:=a.bezier_interpolate(b,c,d,t)
				var tangent:=a.bezier_derivative(b,c,d,t).normalized()
				var inward:=tangent.cross(v)*side*sign_y
				var offset:float=[0.,.39,-.29][j]
				var r:float=[.316,.064,.046][j]
				var color:Color=[BLUE,GOLD,IVORY][j]
				for k in 8:
					var normal:=inward*cos(k*TAU/8.)+v*sin(k*TAU/8.)
					_v(q+inward*offset+r*normal,normal,color,METAL if j else STONE)
				if line:_join(start+line*8,8)
	if detail:
		var key:=a0+Y*(rise-2.27*sign_y)
		_arc(key,u,Y,1.27,.064,GOLD,METAL,0.,TAU,36)
		for j in 5:
			var t:=TAU*j/5.
			_arc(key+(u*sin(t)+Y*cos(t))*.729,u,Y,.414,.034,IVORY,STONE,0.,TAU,18)
		_globe(key,Vector3.ONE*.174,FROST,LIGHT)

# The streams are modelled as long, scored ribbons. The missing section
# between their crests and tails resolves into separate, arrested drops.
func _spill(p:Vector3,side:float,count:int)->void:
	_shaft(p-Y*.61,p,.29,.82,BLUE,STONE,12)
	_arc(p,X,Z,.78,.062,GOLD,METAL,0.,TAU,24)
	for j in count:
		var phase:=_rng.randf_range(0.,TAU)
		var spread:=(j-(count-1)*.5)*.216
		var q:=p+X*spread
		var flow:=(Z-X*(side*.474+spread*.21)).normalized()
		var axis:=flow.cross(Y)
		var reach:=_rng.randf_range(1.43,2.4)
		var cut:=_rng.randf_range(.33,.51)
		var width:=_rng.randf_range(.087,.173)
		for i in 42:
			var t:=i/41.
			var along:=reach*(1.-exp(-5.*t))
			var h:=t*(4.1-20.*t)
			var at:=q+flow*along+Y*h
			if t>cut and t<cut+.214:
				var r:=_rng.randf_range(.023,.077)
				_globe(at+axis*.15*sin(phase+i*1.41),Vector3(r,r*2.08,r),FROST if i%6==0 else IVORY,ICE,6,3)
				continue
			var n:=flow.cross(axis).lerp(flow,smoothstep(.057,.25,t)).normalized()
			var rw:=width*(.83+.172*cos(23.*t+phase))*clampf(absf(t-cut-.107)*7.-.63,.19,1.)
			var first:=_p.size()
			for k in 6:
				var a:=k*TAU/6.
				var d:=axis*cos(a)+n*sin(a)
				_v(at+rw*(axis*cos(a)+n*sin(a)*.59),d,IVORY if k==1 else GLACIER,ICE)
			if i>0 and (t<cut or t-1./41.>cut+.214):_join(first,6)

func _orrery()->void:
	var u:=X
	var v:=Vector3(0.,.918,-.396).normalized()
	var normal:=u.cross(v)
	# A dark lunar body eats the sun. Its thin crescent remains in the
	# foreground even when the viewer walks around the projection.
	_globe(EYE,Vector3.ONE*1.154,INK,PLANET,48,24)
	_arc(EYE-X*.036,u,v,1.197,.047,LAMP,LIGHT,0.,TAU,96)
	_arc(EYE,u,v,1.33,.012,GOLD,METAL,0.,TAU,96)
	for i in 72:
		var t:=TAU*i/72.
		var d:=cos(t)*u+sin(t)*v
		var h:=_rng.randf_range(1.213,1.46) if i%6 else 1.65
		_shaft(EYE+d*1.193,EYE+d*h,.018,.002,GOLD,LIGHT if i%6==0 else METAL,4)
	# Index plates have drifted apart by different distances. Movement
	# around the room reveals their depth, including the broken ends.
	for j in 12:
		var a:=TAU*j/12.
		var d:=cos(a)*u+sin(a)*v
		var tangent:=-sin(a)*u+cos(a)*v
		var offset:float=[.04,.43,.21,.08,.0,.07,.29,.02,.0,.62,.27,.11][j]
		var p:=EYE+(d+normal*sin(4.62*j))*offset
		var start:=a-.243+offset*.061
		var end:=a+.241-offset*.046
		_plate(p,u,v,3.83,.41,.122,start,end,BRONZE if j%3 else JADE,8)
		for r:float in [3.76,4.27]:
			_arc(p,u,v,r,.038,GOLD,METAL,start,end,12)
		_arc(p+normal*.132,u,v,3.919,.014,FROST,LIGHT,start,end,12,4)
		for index in range(-4,5):
			var t:=a+index*.047
			var ray:=cos(t)*u+sin(t)*v
			var edge:=ray.cross(normal)
			var size:=.145 if not index else (.093 if index%2==0 else .058)
			_box(p+ray*(4.22-size)+normal*.13,ray*size,normal*.027,edge*(.031 if not index else .015),GOLD,METAL)
		if j%3==0:
			var spike:=p+d*3.59
			_shaft(spike+d*.215,spike-d*.63,.172,.008,GOLD,METAL)
			_globe(spike,Vector3.ONE*.126,LAMP,LIGHT,12,6)
			_arc(spike,tangent,d,.23,.033,GOLD,METAL,0.,TAU,24)
	# Rings tilt independently, as in a brass armillary rather than a
	# painted clock face. The small planets remain on their own tracks.
	for j in 4:
		var phi:float=[.371,-.629,1.412,.11][j]
		var tilt:float=[.981,-.77,1.253,.183][j]
		var orbit:=cos(phi)*u+sin(phi)*v
		var axis:=normal.cross(orbit).rotated(orbit,tilt)
		var radius:float=[3.03,3.69,2.73,3.364][j]
		var t:float=[2.92,-.425,.39,1.53][j]
		_arc(EYE,orbit,axis,radius,.045 if j<2 else .026,GOLD,METAL,0.,TAU,96,7)
		if j<2:_arc(EYE,orbit,axis,radius-.16,.015,JADE,LIGHT,0.,TAU,96,5)
		var q:=EYE+radius*(cos(t)*orbit+sin(t)*axis)
		var size:float=[.382,.476,.243,.182][j]
		_globe(q,Vector3.ONE*size,JADE if j%2 else IVORY,PLANET,22,12)
		_arc(q,orbit,axis,size*1.44,.021,GOLD,METAL,0.,TAU,36)
		_globe(q+axis*size*1.45,Vector3.ONE*.052,LAMP,LIGHT)
	# Shards of the broken escapement trail away toward the far apse.
	for j in 116:
		var t:=_rng.randf_range(-.34,TAU)
		var r:=_rng.randf_range(4.47,7.67)
		var q:=EYE+(u*cos(t)+v*sin(t))*r-normal*_rng.randf_range(.17,4.77)
		var length:=_rng.randf_range(.053,.44)
		var axis:=Vector3(cos(t),sin(t),.27*sin(t*9.)).normalized()
		var color:=GOLD if j%4 else FROST
		if j%5:_shaft(q-axis*length*.19,q+axis*length,length*.28,.004,color,METAL if j%4 else ICE,5)
		else:_globe(q,Vector3.ONE*.033,color,LIGHT,6,3)

func _reading_room()->void:
	# Six curving library bays. Each book gets its own
	# binding, raised bands, a foil cartouche and a worn vellum edge.
	for side:float in [-1.,1.]:
		for bay in 3:
			var a:=.241+bay*.29
			var radial:=Vector3(side*cos(a),0.,-sin(a))
			var front:=-radial
			var across:=Y.cross(front)
			var p:=radial*11.87
			_shelves(p,across,front,bay)
	_stand(STUDY,true)
	_stand(LESSON,false)

func _shelves(p:Vector3,u:Vector3,w:Vector3,bay:int)->void:
	var half:=1.505
	_box(p+Y*1.63-w*.214,u*half,Y*2.428,w*.109,INK)
	for i in 8:
		var sill:=p+Y*(-.473+.561*i)
		_box(sill,u*half,Y*.053,w*.429,ASH)
		_box(sill+w*.437,u*half,Y*.017,w*.014,GOLD,METAL)
		if i==7:continue
		var cursor:=-half+.11
		var book:=0
		while cursor<half-.28:
			var width:=_rng.randf_range(.085,.197)
			var height:=_rng.randf_range(.292,.442)
			var dye:Color=BOOKS[_rng.randi_range(0,BOOKS.size()-1)]
			var cover:=sill+Y*.055+u*(cursor+width*.5)+w*_rng.randf_range(.26,.39)
			var spine:=u*(width*.454)
			# Only the exposed edges need geometry in a close-packed case.
			var a:=cover-spine
			var b:=cover+spine
			_face(a,b,b+Y*height,a+Y*height,dye,STONE)
			_face(b,b-w*.433,b-w*.433+Y*height,b+Y*height,dye.darkened(.21),STONE)
			_face(a,a-w*.433,a-w*.433+Y*height,a+Y*height,dye.darkened(.21),STONE)
			_face(a+Y*height,b+Y*height,b+Y*height-w*.43,a+Y*height-w*.43,CHALK,STONE)
			for y:float in [.054,height-.059]:
				var low:=Y*y+w*.006
				_face(a+low,b+low,b+low+Y*.012,a+low+Y*.012,BRONZE if book%2 else GOLD,METAL)
			if (book+i)%5<2:
				var seal:=cover+Y*(height*.58)+w*.007
				_face(seal+Y*.048,seal+spine*.49,seal-Y*.048,seal-spine*.49,CHALK,METAL)
			else:
				var spine_mark:=cover+Y*(height*.627)+w*.007
				for n in (1+(book+i)%3):
					var ink:=spine_mark-Y*n*.023
					var mark:=spine*(.68-.108*n)
					_face(ink-mark,ink+mark,ink+mark+Y*.007,ink-mark+Y*.007,GOLD,METAL)
			cursor+=width+.004
			book+=1
	for sign_x:float in [-1.,1.]:
		var edge:=p+u*half*sign_x+w*.353
		_shaft(edge-Y*8.,edge+Y*4.04,.139,.097,BRONZE,METAL)
		_shaft(edge+Y*4.04,edge+Y*5.31,.153,.008,GOLD,METAL)
		_shaft(edge+Y*3.5,edge+Y*3.84,.182,.182,IVORY,STONE)
		_globe(edge+Y*4.19,Vector3.ONE*.117,LAMP,LIGHT)
	_arc(p+Y*3.53,u,Y,half,.092,GOLD,METAL,0.,PI,31)
	for i in 3:
		var v:=p+Y*3.63+u*(i-1)*.76
		_arc(v,u,Y,.71 if i==1 else .32,.029,GOLD,METAL,0.,TAU,24)
		if i==1:
			_arc(v,u,Y,.47,.029,JADE,LIGHT,.49*bay,TAU-.61,24)
			_globe(v,Vector3.ONE*.13,LAMP,LIGHT)

func _stand(p:Vector3,book:bool)->void:
	var w:=-p.normalized()
	var u:=Y.cross(w)
	var desk:=p+Y*.986
	_shaft(p-Y*.74,p+Y*.153,.422,.394,INK,STONE,10)
	_shaft(p+Y*.12,p+Y*.83,.252,.132,BLUE,STONE,8)
	_shaft(p+Y*.69,desk,.138,.42,BRONZE,METAL,8)
	for h:float in [.15,.28,.71]:
		_arc(p+Y*h,u,w,.274 if h<.5 else .187,.039,GOLD,METAL,0.,TAU,20)
	_box(desk,u*.84,Y*.059,w*.46,BRONZE,METAL)
	_box(desk+Y*.062,u*.828,Y*.021,w*.45,INK)
	for s:float in [-1.,1.]:
		var candle:=desk+u*(s*.697)-w*.212
		_shaft(candle,candle+Y*.36,.054,.041,GOLD,METAL)
		_globe(candle+Y*.44,Vector3(.048,.107,.048),LAMP,LIGHT)
		_arc(candle+Y*.44,u,Y,.132,.013,GOLD,METAL,0.,TAU,19)
	if book:
		var hinge:=desk+Y*.169
		for side:float in [-1.,1.]:
			var out:=side*u
			var turn:=w-Y*.267
			_box(hinge+out*.273-Y*.038,out*.272,Y*.047,turn*.335,INK)
			_box(hinge+out*.262+Y*.013,out*.26,Y*.046,turn*.316,CHALK)
			for j in 10:
				var t:=j*.1
				var a:=hinge+out*.52*t+Y*(.063+.041*sin(t*PI))
				var b:=hinge+out*.52*(t+.1)+Y*(.063+.041*sin((t+.1)*PI))
				_face(a-turn*.32,b-turn*.32,b+turn*.32,a+turn*.32,CHALK,STONE)
				if side>0.:continue
				for line in 9:
					if j==0 or j>=8+(line%2) or (line%3==2 and j<3):continue
					var offset:=turn*(line*.054-.221)+Y*.003
					var end:=b.lerp(a,.29 if (j*7+line)%3==0 else .03)
					_face(a+offset,end+offset,end+offset+turn*.009,a+offset+turn*.009,INK if line else BRONZE,STONE)
		# A brass planisphere mounted on the facing page.
		var sky:=hinge+u*.273+Y*.113
		var tilt:=(w-Y*.267).normalized()
		_arc(sky,u,tilt,.203,.007,BRONZE,METAL,0.,TAU,36)
		_arc(sky,u,tilt,.182,.005,INK,STONE,0.,TAU,36)
		_arc(sky+tilt*.039,u,tilt,.112,.005,JADE,STONE,0.,TAU,36)
		for i in 12:
			var t:=TAU*i/12.
			var d:=cos(t)*u+sin(t)*tilt
			_shaft(sky+d*.13,sky+d*.179,.004,.008,BRONZE,METAL,4)
		_globe(sky,Vector3.ONE*.038,JADE,PLANET)
		_box(hinge+u*.026+Y*.078+w*.129,u*.018,Y*.005,(w-Y*.267)*.257,JADE)
	else:
		var pivot:=desk+Y*.35
		_globe(pivot,Vector3.ONE*.133,FROST,LIGHT,18,10)
		_arc(pivot,u,Y,.324,.024,GOLD,METAL,0.,TAU,38)
		_arc(pivot,w,(Y+u*.47).normalized(),.231,.013,IVORY,METAL,0.,TAU,28)
		for j in 12:
			var t:=j*TAU/12.
			var d:=u*cos(t)+Y*sin(t)
			_shaft(pivot+d*.24,pivot+d*.33,.012,.016,LAMP,LIGHT,5)
