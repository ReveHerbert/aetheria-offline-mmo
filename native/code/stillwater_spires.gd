extends Node3D

# The Archive of Returning Tides. The faces of the lower lanterns read
# at play distance. Wind-cut stone lifts away from them to frame the sky.
const SLATE := Color("#172a44")
const INK := Color("#0e2036")
const REEF := Color("#2f5066")
const RIME := Color("#b5ced3")
const NACRE := Color("#799eb1")
const SILVER := Color("#d0d7ca")
const GLASS := Color("#54b5ab")
const FOAM := Color("#9aeadd")
const ICE := Color("#8ab6e1")
const UP := Vector3.UP
const FACE := Vector3.BACK
const SIDE := Vector3.RIGHT
const AXIS := Vector3(0.,2.26,-11.64)
enum { BASALT, PEARL, PANE, LIGHT }
static var fabric: ArrayMesh
static var dial: ArrayMesh
static var astrolabe: ArrayMesh
var tool: SurfaceTool
var count := 0
var orbit: MeshInstance3D
var satellite: MeshInstance3D
var time := 0.

func _ready() -> void:
	name="ArchiveOfReturningTides"
	if not fabric:
		var glaze:=ShaderMaterial.new()
		glaze.shader=preload("res://code/stillwater_spires.gdshader")
		glaze.set_shader_parameter("slate",preload("res://art/slate.webp"))
		glaze.set_shader_parameter("shell",preload("res://art/membrane.webp"))
		glaze.set_shader_parameter("marl",preload("res://art/paving.webp"))
		glaze.set_shader_parameter("relief",preload("res://art/paving_normal.png"))
		glaze.set_shader_parameter("fossil",preload("res://art/ossuary_limestone.webp"))
		_begin(glaze)
		_build()
		fabric=tool.commit()
		_begin(glaze)
		_dial()
		dial=tool.commit()
		_begin(glaze)
		_sky_clock()
		astrolabe=tool.commit()
		tool=null
	_piece("RibbedLanterns",fabric)
	orbit=_piece("MeridianOfGlass",dial)
	orbit.position=AXIS
	satellite=_piece("MoonAboveTheStacks",astrolabe)
	# Balance the little ocean opposite. At the old gallery roofline this
	# instrument would disappear completely above the play camera.
	satellite.position=Vector3(6.37,4.37,-9.12)
	satellite.scale=Vector3.ONE*.481
	_process(0.)

func _piece(title:String,shape:ArrayMesh) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.name=title
	piece.mesh=shape
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(piece)
	return piece

func _process(dt:float) -> void:
	time=fposmod(time+dt,TAU*100.)
	orbit.rotation=Vector3(.32+.19*sin(time*.27),-.23+.34*cos(time*.13),time*.16)
	satellite.rotation=Vector3(.23+.16*sin(time*.10),.35,-time*.04)

func _begin(material:Material) -> void:
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	count=0

func _v(p:Vector3,n:Vector3,tint:Color,kind:int,uv:=Vector2.ZERO,seed:=0.) -> void:
	tool.set_color(tint.srgb_to_linear())
	tool.set_normal(n)
	tool.set_uv(uv)
	tool.set_uv2(Vector2(kind,seed))
	tool.add_vertex(p)
	count+=1

func _link(n:int,closed:=true) -> void:
	var start:=count-2*n
	for j in (n if closed else n-1):
		var a:=start+j
		var b:=start+((j+1)%n)
		tool.add_index(a)
		tool.add_index(a+n)
		tool.add_index(b)
		tool.add_index(b)
		tool.add_index(a+n)
		tool.add_index(b+n)

# Swept nacre struts. Radii can narrow to a pen stroke at the free end.
func _spline(path:PackedVector3Array,a:float,b:float,tint:Color,kind:=PEARL,flute:=.0,facets:=5) -> void:
	var guide:=FACE
	for i in path.size():
		var t:=float(i)/(path.size()-1)
		var heading:=path[maxi(i-1,0)].direction_to(path[mini(i+1,path.size()-1)])
		if absf(heading.dot(guide))>.96:guide=SIDE if absf(heading.x)<.7 else UP
		var u:=heading.cross(guide).normalized()
		guide=u.cross(heading)
		var radius:=lerpf(a,b,t)+flute*sin(t*PI)
		for j in facets:
			var angle:=j*TAU/facets
			var normal:=u*cos(angle)+guide*sin(angle)
			_v(path[i]+normal*radius,normal,tint,kind,Vector2.ZERO,t)
		if i:_link(facets)

func _arc(a:Vector3,b:Vector3,c:Vector3,d:Vector3,r0:float,r1:float,tint:Color,kind:=PEARL,bulge:=0.,steps:=12) -> void:
	var path:=PackedVector3Array()
	for i in steps+1:path.append(a.bezier_interpolate(b,c,d,float(i)/steps))
	_spline(path,r0,r1,tint,kind,bulge)

func _ring(at:Vector3,u:Vector3,v:Vector3,gauge:float,tint:Color,kind:=PEARL,start:=0.,stop:=TAU) -> void:
	var path:=PackedVector3Array()
	var steps:=maxi(14,ceili(49.*(stop-start)/TAU))
	for i in steps+1:
		var theta:=lerpf(start,stop,float(i)/steps)
		path.append(at+u*cos(theta)+v*sin(theta))
	_spline(path,gauge,gauge,tint,kind)

func _jewel(at:Vector3,radius:float,tint:Color,kind:=LIGHT,seed:=.0,stretch:=1.) -> void:
	var bands:=8 if radius>.26 else 4
	var n:=bands*2
	for i in bands+1:
		var angle:=lerpf(-1.568,1.568,float(i)/bands)
		for j in n:
			var a:=TAU*j/n
			var normal:=Vector3(sin(a)*cos(angle),sin(angle),cos(a)*cos(angle))
			_v(at+normal*Vector3(1.,stretch,1.)*radius,normal,tint,kind,Vector2.ZERO,seed)
		if i:_link(n)

# Each pair of rows follows the true slant of the tower, including the
# underside of every projecting cornice. Thin light seals mark the shelves.
func _loft(at:Vector3,lines:Array,sides:int) -> void:
	for i in lines.size()-1:
		var bottom: Array=lines[i]
		var top: Array=lines[i+1]
		var tint:Color=bottom[2]
		var kind:int=bottom[3]
		for row in [bottom,top]:
			for j in sides:
				var a:float=TAU*(j-.5)/sides
				var out:=Vector3(sin(a),0.,cos(a))
				var normal:Vector3=((top[0]-bottom[0])*out+(bottom[1]-top[1])*UP).normalized()
				_v(at+out*row[1]+UP*row[0],normal,tint,kind,Vector2.ZERO,float(j)/sides)
		_link(sides)

# A narrow pear-shaped opening cut around two points of a single curve.
# The pane uses a real reveal, so even side views retain the curved lip.
func _lancet(foot:Vector3,out:Vector3,w:float,h:float,seed:float,hue:Color) -> void:
	var right:=UP.cross(out)
	var low:=PackedVector3Array()
	var high:=PackedVector3Array()
	for k in 9:
		var t:=k/8.
		var f:=Vector3.UP*(t*h)
		var extent:=w*(.78+.22*sin(t*PI))*(1.-.97*pow(t,4.4))
		var left:=foot+f-right*extent
		var edge:=foot+f+right*extent
		low.append(left+out*.019)
		high.append(edge+out*.019)
		_v(left,out,hue,PANE,Vector2(-1.,t),seed)
		_v(edge,out,hue,PANE,Vector2(1.,t),seed)
		if k:_link(2,false)
	_spline(low,w*.143,.016,NACRE,PEARL,0.,4)
	_spline(high,w*.143,.016,NACRE,PEARL,0.,4)

# Wind-exposed lamp shelves grow from the same fractures as the coast.
# Wear breaks up the waterline and leaves pockets of still air between
# stone piers and the deep sill. All shapes stay outside the open court.
func _foundation(at:Vector3,r:float) -> void:
	for i in 12:
		var step:=i*1.39
		var theta:=TAU*i/12.
		var out:=Vector3(sin(theta),0.,cos(theta))
		var p:=at+out*r*(1.09+.13*cos(step*1.97))-UP*1.52
		var wide:=r*(.189+.087*cos(step*2.31))
		var high:=1.318+.32*sin(step*2.9)
		var lean:=out*(-.21+.28*sin(step))
		for row:Vector2 in [Vector2(0.,1.26),Vector2(.59,1.01),Vector2(.911,.897),Vector2(1.,.51),Vector2(1.05,.006)]:
			for k in 6:
				var a:=k*TAU/6.+theta+.17*row.x
				var offset:=Vector3(cos(a),0.,sin(a))
				var end:=p+offset*wide*row.y*(.88+.18*sin(7.*k+step))
				end+=UP*high*row.x*(.97+.069*cos(k*8.46+step))+row.x*lean
				var n:Vector3=offset.lerp(UP,smoothstep(.71,1.,row.x)*.83).normalized()
				var hue:=SLATE.lerp(REEF,.43+.37*cos(k*4.15+step))
				_v(end,n,hue.lerp(NACRE,smoothstep(.91,1.04,row.x)*.49),BASALT)
			if row.x>0.:_link(6)

# Paired rails curve into each jamb. A raised central stone carries the
# shadow over the crown. This tracing follows the actual window plane.
func _tracing(foot:Vector3,out:Vector3,w:float,h:float) -> void:
	var side:=UP.cross(out)
	var low:=foot+out*.086
	var high:=low+UP*h
	for s:float in [-1.,1.]:
		var sill:=low+side*w*.91*s
		var crown:=high+side*w*.16*s
		_arc(sill,sill+UP*h*.58+side*w*s*.37,crown-UP*h*.07+side*w*s,crown,.054,.024,REEF,BASALT,.034,8)
		var rail:=low+side*w*.49*s
		var fork:=low+UP*h*.87+side*w*.14*s
		_arc(rail,rail+UP*h*.47,rail+UP*h*.74,fork,.024,.016,NACRE,PEARL,.0,7)
		var arm:=high-UP*h*.28
		_arc(arm,arm-UP*h*.16,low+side*w*.77*s+UP*.11,sill,.025,.039,REEF,PEARL,.005,7)
	_spline(PackedVector3Array([low-side*w*.97,low+side*w*.97]),.077,.075,REEF,BASALT)
	_spline(PackedVector3Array([low-UP*.064-side*w*1.08,low-UP*.064+side*w*1.08]),.045,.044,SILVER,PEARL)
	_spline(PackedVector3Array([low,high]),.025,.016,REEF,BASALT)

func _tower(at:Vector3,r:float,h:float,twist:float) -> void:
	_foundation(at,r)
	var shoulder:=h*.55
	var lip:=h*.76
	var n:=9
	_loft(at,[[-2.,r*.78,SLATE,BASALT],[-.48,r*1.14,REEF,PEARL],[-.20,r*1.18,REEF,PEARL],
		[-.01,r*1.03,SILVER,PEARL],[.10,r*1.04,INK,BASALT],[.22,r,SLATE,BASALT],
		[shoulder-.37,r,REEF,PEARL],[shoulder-.24,r*1.10,NACRE,PEARL],[shoulder-.13,r*1.13,INK,BASALT],
		[shoulder,r*.79,INK,BASALT],[lip-.16,r*.79,REEF,BASALT],[lip+.02,r*.88,RIME,PEARL],
		[lip+.096,r*.84,SLATE,PEARL],[lip+.39,r*.67,SLATE,BASALT],[h*.93,r*.24,NACRE,PEARL],
		[h,r*.009,NACRE,PEARL]],n)
	for j in range(-3,4):
		var a:=TAU*j/n
		var out:=Vector3(sin(a),0.,cos(a))
		var seed:=fposmod(at.x*.19+j*.271,1.)
		var tone:Color=GLASS if seed<.31 else (ICE if seed<.63 else REEF)
		_lancet(at+out*(r*.963+.025)+UP*.34,out,r*.254,minf(shoulder-.82,3.98),seed,tone)
		if j in [-2,-1,0,1,2]:_tracing(at+out*(r*.963+.025)+UP*.34,out,r*.254,minf(shoulder-.82,3.98))
		if j%2==0 or j==-1:
			_lancet(at+out*(r*.77+.015)+UP*(shoulder+.11),out,r*.216,lip-shoulder-.43,1.-seed,FOAM if j==0 else ICE)
		if j%2==0:
			var pole:=at+r*out
			_arc(pole+UP*.11,pole+out*.49+UP*(shoulder*.63),pole+out*.61+UP*shoulder,
				at+out*r*.24+UP*h*.927,.185,.021,NACRE,PEARL,.026)
	# Opposing curved vanes finish above the solid shell, leaving a small
	# aperture for the tide bead hung in the lee of each spire.
	var jewel:=at+UP*h*1.102+SIDE*twist*r*.38
	for s:float in [-1.,1.]:
		var start:=at+SIDE*s*r*.88+UP*lip
		var end:=jewel+Vector3((twist*.31+.17*s)*r,r*(.83+.41*s),.16)
		_arc(start,start+Vector3(-s*r*.25,r*1.34,.73),jewel+Vector3(s*r*1.09,-.02,-.16),end,.12,.012,RIME,PEARL,.15)
	_jewel(jewel,r*.133,FOAM,LIGHT,twist,1.84)

func _podium(s:float) -> void:
	# The colonnade is visible from a very low bridge angle. Its luminous
	# arches sit behind the older, open masonry and just above the water.
	for i in 4:
		var foot:=Vector3(s*(4.99+1.63*i),.08,-9.41-.52*i)
		_lancet(foot,FACE,.532,2.24,.21*i+s*.32,GLASS if (i%2)==0 else ICE)
		for edge:float in [-1.,1.]:
			var p:=foot+SIDE*(edge*.714)+FACE*.22
			_arc(p,p+UP*1.2,p+UP*2.013,foot+UP*2.39+FACE*.21,.074,.032,REEF)
		_jewel(foot+Vector3(.0,2.15,.42),.074,FOAM,LIGHT,s+.19*i,1.67)
	for i in 3:
		var a:=Vector3(s*(10.3+i*3.93),2.52,-8.56)
		var b:=a+Vector3(s*3.92,.31,-.64)
		_arc(a,a+UP*2.41,b+UP*1.68,b,.098,.073,RIME)
		_arc(a- UP*.3,a+UP*1.54,b+UP*1.49,b-UP*.18,.057,.028,GLASS,PEARL)
	# Thinner interlaced archivolts in the gaps between the high windows.
	for ring in 3:
		var a:=Vector3(s*(8.44+ring*.17),2.60,-8.69-ring*.12)
		var b:=Vector3(s*12.98,7.77+ring*1.43,-10.51)
		_arc(a,a+Vector3(s*1.38,2.,-.44),b+Vector3(-s*4.,-1.6,-.65),b,.126-ring*.023,.026,SILVER if ring==0 else NACRE)

func _meridian() -> void:
	# The threshold is open. The measuring instrument hangs two archways
	# deeper into the galleries with one pale stone floating at its heart.
	_ring(AXIS,SIDE*1.79,UP*1.79,.084,REEF)
	_ring(AXIS+FACE*.033,SIDE*1.69,UP*1.69,.019,GLASS,LIGHT,.13,TAU-.13)
	_ring(AXIS+FACE*.05,SIDE*1.62,UP*1.62,.034,RIME)
	for i in 12:
		var a:=TAU*i/12.
		var u:=SIDE*cos(a)+UP*sin(a)
		var p:=AXIS+u*1.72+FACE*.11
		_jewel(p,.075 if i%3==0 else .046,FOAM,LIGHT,float(i)/12.)
		var half:=.09 if i%3==0 else .04
		_spline(PackedVector3Array([p-u*half,p+u*half]),.028,.018,SILVER)
	for s:float in [-1.,1.]:
		var foot:=AXIS+SIDE*(s*2.34)-UP*2.25
		var top:=AXIS+UP*3.05
		_arc(foot,foot+Vector3(-s,1.12,-.62),AXIS+Vector3(s*3.,1.92,-.42),top,.23,.033,NACRE)
		_arc(foot+FACE*.13,foot+UP*1.28+FACE*.29,AXIS+Vector3(s*2.26,1.66,.47),top,.088,.024,SILVER)
		# The veil of windows is recessed far beyond the hanging dial.
		for i in 4:
			var sill:=Vector3(s*(.29+i*.575),.13,-13.93+.18*i)
			_lancet(sill,FACE,.26,4.17-.43*i,.11*i+s*.32,REEF if i%2==0 else SLATE)
		# Openwork crest around the lecture hall. The sails project into
		# the skyline without crossing the court or obscuring the pearl.
		var start:=Vector3(s*3.55,.09,-9.47)
		var tip:=Vector3(1.38+s*4.29,12.41+s*1.16,-12.46)
		_arc(start,start+Vector3(-s*.48,6.11,.41),tip+Vector3(s*5.61,-4.88,-1.23),tip,.26,.039,NACRE,PEARL,.21,21)
		_arc(start+SIDE*s*.34,start+Vector3(s*1.89,6.83,.1),tip+Vector3(s*5.29,-3.04,-.54),tip,.095,.03,RIME,PEARL,.08,18)
		_arc(start+UP*2.,start+UP*4.,Vector3(s*1.4,6.11,-9.42),Vector3(.0,7.26,-9.66),.12,.044,REEF)
		var post:=Vector3(6.37+s*1.45,2.59,-9.7)
		_arc(post,post+UP*1.33,post+Vector3(s*1.92,2.43,.44),
			Vector3(6.37+s*.55,6.67+s*.36,-9.71),.188,.02,NACRE,PEARL,.06)
	# The moon is split by a slow meridian. A hint of nacre shows in shadow.
	_jewel(AXIS,.56,SLATE,PEARL)
	_ring(AXIS+FACE*.06,SIDE*.599,UP*.599,.061,FOAM,LIGHT,-1.63,1.28)
	_ring(AXIS,SIDE*.739,UP*.739,.019,SILVER)

func _dial() -> void:
	var tilt:=Vector3(.0,.51,.86)
	_ring(Vector3.ZERO,SIDE*1.38,tilt*1.38,.034,SILVER)
	_ring(Vector3.ZERO,SIDE*1.28,tilt*1.28,.018,ICE,LIGHT,.33,PI+.44)
	var cross:=Vector3(.53,.0,-.85)
	_ring(Vector3.ZERO,cross*1.18,UP*1.18,.026,NACRE)
	for k in 5:
		var a:=k*TAU/5.
		var r:=.049 if k else .118
		_jewel((SIDE*cos(a)+tilt*sin(a))*1.38,r,FOAM if k else SILVER,LIGHT,float(k)*.23)

func _sky_clock() -> void:
	_ring(Vector3.ZERO,SIDE*3.29,UP*3.29,.132,REEF)
	_ring(Vector3.ZERO,SIDE*3.14,UP*3.14,.033,SILVER)
	_ring(Vector3.ZERO,SIDE*2.73,UP*2.73,.076,NACRE,PEARL,.33,TAU-.91)
	_ring(Vector3.ZERO,Vector3(1.6,.0,1.98),UP*2.62,.075,SILVER)
	_ring(Vector3.ZERO,SIDE*3.84,Vector3(.0,1.17,2.25),.037,FOAM,LIGHT,-.68,PI+.22)
	for j in 17:
		var a:=j*TAU/17.
		var radial:=SIDE*cos(a)+UP*sin(a)
		var r:=.145 if j%4==0 else .074
		_jewel(radial*3.21,r,FOAM,LIGHT,float(j)/17.)
	_jewel(Vector3.ZERO,1.06,INK,PEARL)
	_ring(Vector3.ZERO,SIDE*1.16,UP*1.16,.083,GLASS,LIGHT,.0,PI*1.41)
	_jewel(Vector3(-.69,.17,.97),.17,FOAM)

func _build() -> void:
	# Shorter, offset western stacks carry the silhouette down to the
	# approach. Clear radius around the circular public court is 9.16 m.
	_tower(Vector3(-18.82,.0,-10.1),1.82,7.89,-1.)
	_tower(Vector3(-14.67,.0,-8.94),1.89,12.08,-1.)
	_tower(Vector3(-10.69,.0,-8.76),1.45,8.36,.71)
	_tower(Vector3(10.47,.0,-8.76),1.63,10.43,-.74)
	_tower(Vector3(14.47,.0,-9.48),1.71,14.74,1.)
	_tower(Vector3(18.64,.0,-11.07),1.45,9.96,.6)
	_podium(-1.)
	_podium(1.)
	_meridian()
