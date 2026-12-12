extends RefCounted

# The Ivory Drake has a long, sinuous silhouette, with a continuous dorsal line
# from the tip of the tail to the poll. The flight rig provides each wrist's
# animation. Only the free edges of the sails and feelers move independently.
enum Finish { SCALE, HORN, BRASS, PEARL, LIGHT }
const HIDE := Color("#507186")
const RIDGE := Color("#9eaead")
const VENTRAL := Color("#bfc8bf")
const HORN := Color("#948572")
const GOLD := Color("#c7ab73")
const DARK := Color("#122330")
const PEARL := Color("#a5e5dd")
const IVORY := Color("#e8e3cf")
static var pieces := {}
var solid := SurfaceTool.new()
var sails := SurfaceTool.new()
var solid_count := 0
var sail_count := 0

var _short_reach := false

static func fit(figure: Node3D, mount: bool) -> void:
	var body := figure.get_node("Joint0/Joint1")
	if pieces.is_empty():
		var carver := new()
		carver._build()
	# Same animal on both rigs. The airborne skull sits further back, at
	# the exact muzzle and silverwork sockets used by Dragonsong.
	body.get_node("Joint7/Joint8").mesh=pieces.left
	body.get_node("Joint14/Joint15").mesh=pieces.right
	body.get_node("Joint16").mesh=pieces.body if mount else pieces.flight
	if mount:
		for slot in ["Joint7/Joint8","Joint14/Joint15","Joint16"]:
			body.get_node(slot).set_surface_override_material(1,pieces.moon_silk)
		body.get_node("Joint7/Joint8").rotation=Vector3(0.,-.81,.207)
		body.get_node("Joint14/Joint15").rotation=Vector3(0.,.81,-.207)
	for slot in ["Joint2","Joint9"]:body.get_node(slot).hide()
	for joint in ["Joint3/Joint4","Joint5/Joint6","Joint10/Joint11","Joint12/Joint13"]:
		var leg: MeshInstance3D=body.get_node(joint)
		leg.material_override=pieces.leg
	preload("res://code/ivory_talons.gd").fit(body)

func _build() -> void:
	var hide := ShaderMaterial.new()
	hide.shader = preload("res://code/ivory_drake.gdshader")
	hide.set_shader_parameter("hide", preload("res://art/scales.webp"))
	hide.set_shader_parameter("scales", preload("res://art/scales_normal.png"))
	hide.set_shader_parameter("graving", preload("res://art/etching.webp"))
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://code/ivory_sail.gdshader")
	skin.set_shader_parameter("tissue",preload("res://art/membrane.webp"))
	pieces.moon_silk = skin.duplicate()
	pieces.moon_silk.set_shader_parameter("moon_silk",true)
	pieces.leg = hide
	for key in ["body","flight","left","right"]:
		_short_reach=key=="flight"
		solid.clear()
		sails.clear()
		solid_count = 0
		sail_count = 0
		solid.begin(Mesh.PRIMITIVE_TRIANGLES)
		solid.set_material(hide)
		sails.begin(Mesh.PRIMITIVE_TRIANGLES)
		sails.set_material(skin)
		if key in ["body","flight"]:
			_body()
		else:
			_wing(-1. if key == "left" else 1.)
		solid.generate_tangents()
		var mesh := solid.commit()
		sails.commit(mesh)
		pieces[key] = mesh

# Sections are (x,y,z,half-width,half-height). Transport the horizontal
# axis along the curved spine to prevent the profile twisting at the throat.
func _loft(rows: Array, color: Color, sides := 24) -> void:
	var centers := PackedVector3Array()
	var radii := PackedVector2Array()
	for row in rows:
		centers.append(Vector3(row[0], row[1], row[2]))
		radii.append(Vector2(row[3], row[4]))
	var wide := Vector3.RIGHT
	var length := 0.
	for i in centers.size():
		var previous := centers[maxi(0,i-1)]
		var tangent := previous.direction_to(centers[mini(centers.size()-1,i+1)])
		wide = wide.slide(tangent).normalized()
		var up := tangent.cross(wide)
		length += previous.distance_to(centers[i])
		for j in sides+1:
			var u := float(j)/sides
			var x := sin(TAU*u)
			var y := cos(TAU*u)
			var point := centers[i] + wide*x*radii[i].x + up*y*radii[i].y
			var normal := (wide*x*radii[i].y + up*y*radii[i].x).normalized()
			var tint := color.lerp(VENTRAL, .64*smoothstep(.25,1.,-y))
			_vertex(point,normal,tint,Vector2(u*2.7,length),Finish.SCALE)
			if i and j: _quad(solid, solid_count-1, sides+1)

func _rest(p:Vector3) -> Vector3:
	if not _short_reach:return p
	var k:=maxf(smoothstep(.7,1.68,p.z)*smoothstep(.97,1.59,p.y),smoothstep(1.43,2.03,p.y))
	# Shorten the tail where the boss silhouette is used for picking.
	return p-Vector3(0,.347,.475)*k+Vector3(0,0,.98)*smoothstep(1.2,4.0,-p.z)

func _vertex(pos: Vector3, normal: Vector3, tint: Color, uv: Vector2, kind: int, flex := 0.) -> void:
	solid.set_normal(normal)
	solid.set_uv(uv)
	solid.set_uv2(Vector2(kind,flex))
	solid.set_color(tint)
	solid.add_vertex(_rest(pos))
	solid_count += 1

func _quad(tool: SurfaceTool, corner: int, stride: int) -> void:
	for index in [corner-stride-1,corner-stride,corner,corner-stride-1,corner,corner-1]:
		tool.add_index(index)

# Cubic splines taper to a fine point. A small ridge follows each year's
# growth around the ivory, while the paired barbels have a smooth finish.
func _quill(points: Array, start: float, end: float, color: Color, kind := Finish.HORN, steps := 14, sides := 8, mobile := false) -> void:
	var a: Vector3 = points[0]
	var b: Vector3 = points[1]
	var c: Vector3 = points[2]
	var d: Vector3 = points[3]
	var wide := Vector3.RIGHT if absf(a.direction_to(b).x)<.92 else Vector3.UP
	for i in steps+1:
		var t := float(i)/steps
		var point := a.bezier_interpolate(b,c,d,t)
		var axis := a.bezier_derivative(b,c,d,t).normalized()
		wide = wide.slide(axis).normalized()
		var tall := axis.cross(wide)
		var radius := lerpf(end,start,pow(1.-t,.81))
		if kind == Finish.HORN: radius *= 1.+.055*sin(t*53.)
		for j in sides+1:
			var u := float(j)/sides
			var normal := wide*cos(TAU*u) - tall*sin(TAU*u)
			var tint := color.lerp(IVORY,t*t*(.57 if end<.01 else .0)) if kind == Finish.HORN else color
			_vertex(point + normal*radius,normal,tint,Vector2(u,t),kind,t if mobile else 0.)
			if i and j: _quad(solid,solid_count-1,sides+1)

func _bead(p: Vector3, r: Vector3, tint: Color, kind: int, yaw := 0.) -> void:
	for i in 11:
		var v := i/10.
		for j in 17:
			var u := j/16.
			var normal := Vector3(cos(u*TAU)*sin(v*PI),cos(v*PI),-sin(u*TAU)*sin(v*PI))
			_vertex(p + (r*normal).rotated(Vector3.UP,yaw),(normal/r).normalized().rotated(Vector3.UP,yaw),
					tint,Vector2(u,v),kind)
			if i and j: _quad(solid,solid_count-1,17)

# A sail is stitched between two curved rays. Draw the hem back between
# fingertips and let the middle bow, like a sheet filled by the wind.
func _fan(root: Vector3, tips: Array, bend: Vector3, camber: Vector3, width: float) -> void:
	const ROWS := 21
	const COLS := 13
	for i in tips.size():
		var tip: Vector3 = tips[i]
		var base := root.lerp(tip,.33) + bend
		var last := root.lerp(tip,.73) + bend*.48
		_quill([root,base,last,tip+(tip-last)*.19],width if i else width*1.35,.002,RIDGE)
		if i == 0: continue
		var other: Vector3 = tips[i-1]
		for row in ROWS+1:
			var v := float(row)/ROWS
			for col in COLS+1:
				var u := float(col)/COLS
				var arc := sin(PI*u)
				var end := other.lerp(tip,u)
				var span := (.003+.997*v)*(1.-.21*arc)
				var pos := root.bezier_interpolate(root.lerp(end,.33)+bend,root.lerp(end,.73)+bend*.48,end,span)
				pos += camber * (arc * sin(v*PI*.72) + .025*sin(u*TAU*4.)*v)
				sails.set_uv(Vector2(u,v))
				sails.set_normal((other-root).cross(tip-root).normalized())
				sails.add_vertex(pos)
				sail_count += 1
				if col and row: _quad(sails,sail_count-1,COLS+1)

# A keeled, unpolished plate. The long ridge splits toward the broken
# trailing edge. A flatter section and undercut distinguish bone from skin.
func _keel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,w:float,h:float,col:Color,steps:int=9,hard:=true) -> void:
	var seed:=a.dot(Vector3(89.3,29.4,-59.6))
	var across:=a.direction_to(b).cross(n).normalized()
	for i in range(-1,steps+1):
		var t:=float(maxi(0,i))/steps
		var point:=a.bezier_interpolate(b,c,d,t)
		var axis:=a.bezier_derivative(b,c,d,t).normalized()
		across=across.slide(axis).normalized()
		var up:=across.cross(axis)
		var k:=pow(maxf(.0004,1.-t),.82)*(.76+.47*sin(PI*t))
		k*=.98+.041*sin(t*24.+seed)+.024*cos(t*49.-seed)
		if i<0:
			point-=n.normalized()*h*.63+axis*w*.39
			k=.004
		for j in 13:
			var u:=float(j)/12.
			var x:=sin(TAU*u)
			var y:=cos(TAU*u)
			var ridge:=pow(maxf(0.,y),11.)
			var rib:=.68*y+.34*ridge
			var edge:=.57+.43*absf(y)
			var normal:=(across*(x*h)*(1.+2.6*ridge)+up*y*w).normalized()
			var shape:=across*x*w*(1.+.046*sin(seed+t*28.+j))+up*h*rib
			var salt:=smoothstep(.59,1.,t)
			var tint:=col.lerp(Color("#93bcc9"),(.19*ridge+.21*salt+.09*(1.-edge)))*(.77+.21*t+.105*cos(u*TAU*4.+.39*sin(t*9.)))
			tint.a=1.
			_vertex(point+shape*k,normal,tint,Vector2(u,t),Finish.HORN if hard else Finish.SCALE)
			if i>=0 and j:_quad(solid,solid_count-1,13)

func _wing(s:float) -> void:
	# Two long bones under tension. The four distal fingers and body
	# web share a single cambered skin all the way back to the shoulder.
	var arm:=Vector3(.66*s,.46,-.69)
	var palm:=Vector3(1.04*s,1.42,.09)
	_quill([Vector3.ZERO,Vector3(.32*s,.05,-.28),Vector3(.60*s,.23,-.68),arm],.196,.104,Color("#344661"),Finish.SCALE,19,14)
	_quill([arm,Vector3(.684*s,.91,-.64),Vector3(.809*s,1.23,.074),palm],.126,.087,Color("#44627b"),Finish.SCALE,19,14)
	_keel(palm,palm+Vector3(.082*s,.161,.048),palm+Vector3(.17*s,.20,.18),palm+Vector3(.12*s,.224,.293),Vector3.UP,.085,.089,DARK,12)
	var tips:=[Vector3(3.12*s,1.69,-1.07),Vector3(2.76*s,.83,-2.14),Vector3(2.17*s,.414,-2.61),Vector3(1.54*s,.08,-2.62),Vector3(1.04*s,-.08,-1.94),arm,Vector3.ZERO]
	var bends:=[Vector3(.30*s,.48,.41),Vector3(.37*s,.33,.06),Vector3(.30*s,.31,-.07),Vector3(.17*s,.22,-.13),Vector3(.097*s,.14,-.16),Vector3(.008*s,.03,-.05),Vector3(-.06*s,.035,-.03)]
	var paths:=[]
	for i in tips.size():
		var p:Vector3=tips[i]
		var curve:Vector3=bends[i]
		var l:=palm.lerp(p,.28)+curve
		var r:=palm.lerp(p,.79)+curve*.70
		var extent:=(p-r)*(.18 if i<5 else 0.)
		paths.append([palm,l,r,p])
		_quill([palm,l,r,p+extent],.102 if i==0 else .049,.008 if i==0 else .003,Color("#3a5369"),Finish.HORN,28,10)
		if i<4:
			_keel(p+extent*.58,p+extent,p+extent*1.6,p+extent*2.35+Vector3(-.083*s,-.115,.008),Vector3.RIGHT,.025,.023,DARK,8)
		if i:
			_web(paths[i-1],paths[i],i,s)
	for i in 6:
		var t:=float(i)*.089
		var path:Array=paths[0]
		var a:=palm.bezier_interpolate(path[1],path[2],path[3],t)
		var b:=a+Vector3(.23*s,.10+.089*cos(i*2.),-.17)
		_keel(a,a.lerp(b,.35)+Vector3(0,.05,0),a.lerp(b,.7),b,Vector3.UP,.068,.071,Color("#4a657c"))

func _web(p:Array,q:Array,joint:int,s:float) -> void:
	const ROWS:=32
	const COLS:=26
	for i in ROWS+1:
		var t:=float(i)/ROWS
		for j in COLS+1:
			var u:=float(j)/COLS
			var wave:=maxf(0.,sin(u*PI))
			var seam:=wave*(.014*sin(34.*u+joint)+.016*cos(19.*u-joint)+.007*sin(93.*u))
			var reach:=.003+.997*t*(1.-pow(wave,.79)*(.13+.062*cos(joint*2.1))-seam)
			var a:Vector3=p[0].bezier_interpolate(p[1],p[2],p[3],reach)
			var b:Vector3=q[0].bezier_interpolate(q[1],q[2],q[3],reach)
			var tangent:Vector3=p[0].bezier_derivative(p[1],p[2],p[3],reach).lerp(q[0].bezier_derivative(q[1],q[2],q[3],reach),u)
			var normal:=tangent.cross(b-a).normalized()*s
			var swell:=.14*sin(t*PI*.86)*wave
			var fold:=.014*sin(u*PI*8.+.57*sin(t*4.))*wave*t
			sails.set_uv(Vector2(u,t))
			sails.set_normal((normal-(b-a).normalized()*(.32*cos(u*PI)+.086*cos(8.*u*PI)*wave)).normalized())
			sails.add_vertex(a.lerp(b,u)+normal*(swell+fold))
			sail_count+=1
			if i and j:_quad(sails,sail_count-1,COLS+1)

# Half-submerged torn contour. A narrow web tapers into the current.
func _vapor(a:Vector3,b:Vector3,c:Vector3,d:Vector3,wide:Vector3) -> void:
	for i in 23:
		var t:=float(i)/22.
		var p:=a.bezier_interpolate(b,c,d,t)
		var axis:=a.bezier_derivative(b,c,d,t).normalized()
		for j in 5:
			var u:=float(j)/4.
			sails.set_uv(Vector2(u+2.,t))
			sails.set_normal(axis.cross(wide).normalized())
			sails.add_vertex(_rest(p+wide*(u-.5)*(.25+.74*sin(t*PI))))
			sail_count+=1
			if i and j:_quad(sails,sail_count-1,5)

func _body() -> void:
	# Leave the back short between the shoulder and haunch. A double
	# curve in the neck leads to the hooked rostrum, bowed toward the sea.
	_loft([[1.16,.65,-4.21,.002,.003],[1.10,.595,-4.038,.023,.02],
		[.834,.453,-3.857,.05,.052],[.44,.32,-3.64,.077,.07],
		[-.031,.235,-3.458,.11,.102],[-.493,.253,-3.205,.149,.136],
		[-.684,.27,-2.945,.162,.148],[-.72,.29,-2.604,.179,.17],
		[-.626,.38,-2.32,.196,.222],[-.398,.489,-1.91,.236,.241],
		[-.15,.653,-1.5,.285,.27],[0,.764,-1.13,.387,.302],[0,.85,-.76,.501,.427],
		[0,.92,-.43,.463,.399],[0,.964,-.16,.404,.365],[0,.99,.14,.427,.394],
		[0,1.05,.44,.53,.487],[0,1.12,.65,.532,.532],[0,1.24,.84,.452,.451],
		[0,1.422,.976,.358,.355],[0,1.646,.976,.278,.303],[0,1.904,1.029,.251,.277],
		[0,2.095,1.163,.223,.227],[0,2.206,1.351,.205,.208],[0,2.201,1.586,.185,.15]], Color("#405671"),36)
	_cranium()
	if not _short_reach:
		_bead(Vector3(0,1.304,-.113), Vector3(.418,.121,.379),Color("#202535"),Finish.HORN)
	for s: float in [-1.,1.]:
		_ribs(s)
		_wake(s)
	# A broken spine of scales. Stagger the size and cant, including
	# small, almost vestigial ridges between the long mature spines.
	for i in 12:
		var t:=float(i)/11.
		var a:=Vector3(.013*sin(i*7.),1.414+.95*t,.536+.77*t*t*t+.168*t)
		var rear:=.211+.271*t+.107*cos(i*2.7)
		var b:=a+Vector3(.056*sin(2.*i),.17+.07*t+.027*sin(i*4.),-rear)
		_keel(a,a.lerp(b,.30)+Vector3(0,.098,-.035),b+Vector3(0,.038,.129),b,Vector3.UP,.085,.092,Color("#354b60"))
		if i>3:_vapor(a,b,b+Vector3(0,.017,-.243),b+Vector3(.014,.084,-.56),Vector3.UP*.193)

func _cranium() -> void:
	_loft([[0,2.168,1.20,.092,.166],[0,2.21,1.39,.242,.232],[0,2.194,1.548,.294,.258],
		[0,2.158,1.695,.304,.227],[0,2.105,1.813,.26,.192],[0,2.033,1.94,.203,.146],
		[0,1.97,2.055,.165,.124],[0,1.891,2.21,.141,.111],[0,1.849,2.31,.125,.095],
		[0,1.796,2.395,.078,.073],[0,1.73,2.428,.041,.046],[0,1.683,2.424,.005,.006]], Color("#42536a"),32)
	_loft([[0,2.012,1.391,.099,.085],[0,1.99,1.605,.244,.134],[0,1.923,1.771,.224,.098],
		[0,1.846,1.944,.163,.068],[0,1.737,2.156,.129,.061],[0,1.683,2.284,.084,.047],
		[0,1.648,2.348,.056,.029],[0,1.631,2.367,.004,.004]],Color("#374658"))
	for side:float in [-1.,1.]:_crest(side)

func _ribs(s:float) -> void:
	# The upper neck catches moonlight, the throat shields catch the tide.
	for j in 3:
		for i in 10:
			var t:=float(i)/9.
			var x:float=lerpf(.396,.177,t)+.052*sin(j*1.67)
			var a:=Vector3(s*x,1.084+1.151*t,.634+.189*j+.293*t+.43*t*t*t)
			var b:=a+Vector3(s*(.154-.014*j+.019*cos(i*3.)),.155-.084*j+.064*sin(i*4.),-.35-.116*t-.068*cos(i*2.4+j))
			_keel(a,a.lerp(b,.32)+Vector3(.056*s,.076,-.023),b+Vector3(.018*s,.041,.095),b,Vector3(s,.36,.15),.137-.033*t,.076,Color("#425771") if j<2 else Color("#517189"),7,false)
	for i in 9:
		var t:=i/8.
		var p:=Vector3(0,.737+1.139*t,1.087+.164*sin(t*PI)+.129*t+.076*cos(t*TAU))
		var e:=p+Vector3(s*(.468-.228*t),.153,-.239)
		_keel(p,p+Vector3(s*.183,.023,.074),e+Vector3(-.031*s,.017,.168),e,Vector3(.23*s,-.22,1.),.135-.037*t,.065,Color("#688e9d"),9,false)
	for i in 8:
		var t:=i/7.
		var a:=Vector3(s*(.404+.071*cos(t*TAU)),.928+t*.212,-.81+1.48*t)
		var b:=a+Vector3(s*.145,.047+.062*sin(3.*i),-.38)
		_keel(a,a+Vector3(.112*s,.047,-.093),b+Vector3(0,.071,.11),b,Vector3(s,.38,0),.167,.076,Color("#394f67"),8,false)

func _wake(s:float) -> void:
	for i in 12:
		var t:=float(i)/11.
		var a:=Vector3(-.703*smoothstep(.04,.96,t)+s*(.23-.13*t),1.156-.81*t-.13*sin(PI*t),-.797-2.147*t)
		var b:=a+Vector3(s*(.107-.05*t)+.09*t,.104+.132*cos(i*2.65),-.361+.117*t)
		_keel(a,a+Vector3(s*.079,.095,-.08),b+Vector3(0,.061,.084),b,Vector3(.55*s,1,0),.107-.056*t,.064-.032*t,Color("#415e79"),8)
	for i in 7:
		var k:=i/6.
		var a:=Vector3(-.686+.083*s,.31,-2.41-.42*k)
		var b:=Vector3(-.833+.29*s,.211+.071*s,-3.3-.34*k)
		var c:=Vector3(.401+.218*s,.26+.478*k,-3.61-.129*s)
		var d:=Vector3(1.11+.19*s+.31*k,.591+.247*cos(i*2.+s),-4.25+.143*s-.27*k)
		_vapor(a,b,c,d,Vector3(.064*s,.24+.19*k,.057))
		if i%2==0:_quill([a,b,c,d],.023-.015*k,.001,Color("#599abe"),Finish.PEARL,34,6,true)

func _crest(s:float) -> void:
	var shadow:=Color("#0c1826")
	var frost:=Color("#59748b")
	var dusk:=Color("#233448")
	var jaw:=Color("#36485c")
	# Sweep of a glacial horn. The broken secondary blade grows out of
	# its inner flute. No spherical tips or applied metal on the head.
	var temple:=Vector3(.165*s,2.288,1.669)
	var high:=Vector3(.364*s,2.648,1.278)
	var bend:=Vector3(.567*s,2.96,.79)
	var tip:=Vector3(.661*s,2.883+.067*s,.198-.109*s)
	_keel(temple,high,bend,tip,Vector3(.47*s,1.,.092),.165,.151,dusk,32)
	_keel(temple+Vector3(.058*s,-.064,-.151),high+Vector3(.07*s,-.037,-.034),bend+Vector3(.023*s,-.135,.015),tip+Vector3(.027*s,-.217,.255),Vector3(s,.5,0),.117,.106,jaw,21)
	for i in 5:
		var t:=.095*i
		var p:=temple.bezier_interpolate(high,bend,tip,t)
		var fin:=p+Vector3(s*(.14-.013*i),.093+.026*i,-.309-.04*i)
		_keel(p,p+Vector3(s*.102,.083,-.045),fin+Vector3(.016*s,.045,.089),fin,Vector3(s,.63,0),.079,.078,frost,8)
	# A long, sharply cut upper lid sits over the luminous slit.
	var eye:=Vector3(s*.241,2.147,1.855)
	var normal:=Vector3(.84*s,.102,.492)
	_bead(eye,Vector3(.101,.044,.038),shadow,Finish.SCALE,s*1.051)
	var slit:=eye+normal*.031
	_keel(slit+Vector3(s*.037,.031,-.084),slit+Vector3(.036*s,.016,-.024),slit+Vector3(.014*s,-.016,.031),slit+Vector3(-.048*s,-.033,.079),normal,.025,.021,Color("#7bddff"),18,false)
	_bead(slit+normal*.020,Vector3(.030,.012,.009),Color("#5cdfff"),Finish.LIGHT,s*1.051)
	var brow:=eye+Vector3(-.059*s,.032,.105)
	_keel(brow,eye+Vector3(.091*s,.135,-.026),Vector3(.325*s,2.312,1.551),Vector3(.482*s,2.566,1.112),normal,.081,.069,jaw,19)
	_keel(Vector3(.083*s,2.109,2.04),Vector3(.136*s,2.28,1.841),Vector3(.21*s,2.47,1.635),Vector3(.336*s,2.611,1.263),Vector3(.4*s,.9,.29),.105,.09,frost,15)
	for i in 4:
		var p:=Vector3(.047*s,1.957+.117*i,2.25-.159*i)
		var e:=p+Vector3(s*(.027+.024*i),.119+.051*i,-.20-.019*i)
		_keel(p,p+Vector3(s*.03,.04,-.029),e+Vector3(-.038*s,.009,.052),e,Vector3.UP,.071,.058,jaw,9)
	for i in 7:
		var p:=Vector3(s*(.251+.015*cos(i)),2.241-.056*i,1.753-.034*i)
		var e:=p+Vector3(s*(.214+.065*sin(i*2.)),.218-.054*i,-.565-.178*sin(i*2.1))
		_keel(p,p+Vector3(.154*s,.001,-.123),e+Vector3(-.023*s,.088,.173),e,Vector3(s,.42,0),.076,.069,Color("#415771"),12)
		_vapor(p,p.lerp(e,.53),e,e+Vector3(.057*s,.106,-.48-.101*i),Vector3(.047*s,.133,.012))
	_bead(Vector3(s*.121,1.879,2.307),Vector3(.027,.021,.051),shadow,Finish.SCALE,s*.29)
	_quill([Vector3(s*.239,1.966,1.709),Vector3(s*.192,1.897,1.894),Vector3(s*.146,1.786,2.244),Vector3(s*.071,1.718,2.372)],.017,.007,shadow,Finish.SCALE)
	for i in 8:
		var k:=i/7.
		var p:=Vector3(s*(.196-.094*k),1.933-.201*k,1.878+.457*k)
		var e:=p+Vector3(s*.007,-.052-.042*absf(sin(i*2.)),-.018)
		_keel(p,p+Vector3(.011*s,-.018,.006),e+Vector3(.013*s,.018,.02),e,Vector3(s,0,0),.019,.016,Color("#a8a591"),7)
	for i in 2:
		var a:=Vector3(s*.209,1.95-.053*i,1.704)
		var b:=a+Vector3(s*.374,-.082,-.341)
		var c:=a+Vector3(s*.484,-.317-.202*i,-.878)
		var d:=a+Vector3(s*.698,-.233-.17*i,-1.43)
		_quill([a,b,c,d],.009,.0004,Color("#7fa8bd"),Finish.PEARL,36,6,true)
		_vapor(a,b,c,d,Vector3(.042*s,.061,.018))
