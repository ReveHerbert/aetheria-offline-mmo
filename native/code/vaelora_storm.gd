extends RefCounted
# Vaelora carries the ribs of a broken vault. Keep every plate on the
# baked joint it grows from. In particular leave both Rimeheart gills,
# the vapor socket and the hinge of the lower jaw completely independent.
const U:=Vector3.UP
const R:=Vector3.RIGHT
const F:=Vector3.BACK
const INK:=Color("#1a293e")
const BLUE:=Color("#365172")
const BONE:=Color("#989d99")
const ICE:=Color("#647c94")
const JOINTS:=[3,4,2,1,16,22,12,14,18,20]
const SCULPTS:=["StormVault","ThroatThorns","CervicalRuff","KeelOfNight","WestBarbs","EastBarbs",
	"LeftForeclaws","LeftHindclaws","RightForeclaws","RightHindclaws"]
static var pieces:={}
static var skins:={}
var tool:SurfaceTool
var count:=0

static func _skin(mode:int)->ShaderMaterial:
	if not skins.has(mode):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://code/vaelora_storm.gdshader")
		mat.set_shader_parameter("layer",mode)
		mat.set_shader_parameter("flake",preload("res://art/slate_scales.png"))
		mat.set_shader_parameter("scale_hide",preload("res://art/scales.webp"))
		mat.set_shader_parameter("sail",preload("res://art/membrane.webp"))
		mat.set_shader_parameter("etch",preload("res://art/ossuary_limestone.webp"))
		skins[mode]=mat
	return skins[mode]

func fit(figure:Node3D)->void:
	if figure.find_child("StormVault",true,false):return
	var head:=preload("res://code/vaelora_face.gd").sculpt()
	for skin:MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		if head.has(String(skin.name)):
			skin.transform=Transform3D.IDENTITY
			skin.mesh=head[String(skin.name)]
			skin.extra_cull_margin=.075
		elif skin.name=="Joint5":
			skin.material_override=_skin(4)
		else:
			for i in skin.mesh.get_surface_count():
				var wing:bool=skin.name in ["Joint17","Joint23"] and i==0
				skin.set_surface_override_material(i,_skin(1 if wing else 0))
	for j in JOINTS.size():
		var socket:=figure.find_child("Joint"+str(JOINTS[j]),true,false)
		if j<2:pieces[j]=head[SCULPTS[j]]
		if not pieces.has(j):
			count=0
			tool=SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			match j:
				2:_ruff()
				3:_keel()
				4:_talons(-1.)
				5:_talons(1.)
				6,7,8,9:_claws(-1. if j<8 else 1.,j%2==1)
			tool.set_material(_skin(2))
			pieces[j]=tool.commit()
			tool=null
		var part:=MeshInstance3D.new()
		part.name=SCULPTS[j]
		part.mesh=pieces[j]
		socket.add_child(part)
	var pulse:=preload("res://code/vaelora_pulse.gd").new()
	pulse.name="StormPulse"
	figure.add_child(pulse)
	pulse.bind(figure)

# A flattened lozenge section with raised fluting, eroded growth knots,
# alternating bevels and one splintered edge. Long axes follow each horn.
func _horn(a:Vector3,b:Vector3,c:Vector3,d:Vector3,w:float,thin:float,tip:Color,steps:=9,lit:=.0,guide:=R):
	var old:=a
	var side:=guide
	var seed:=a.dot(Vector3(2.731,7.17,4.38))
	var sides:=10 if w>.076 else 6
	for i in steps+1:
		var t:=float(i)/steps
		var p:=a.bezier_interpolate(b,c,d,t)
		var heading:=old.direction_to(a.bezier_interpolate(b,c,d,minf(t+1./steps,1.)))
		if absf(heading.dot(side))>.94:side=F if absf(heading.z)<.83 else U
		side=side.slide(heading).normalized()
		var up:=side.cross(heading)
		var lip:float=pow(1.-t,.72)*(.78+.36*sin(t*PI)+.086*sin(t*19.+seed))
		var radius:=w*(.012+lip)
		for k in sides:
			var angle:=TAU*k/sides+.21*sin(seed+2.7*t)
			var n:Vector3=(side*cos(angle)+up*sin(angle)/thin).normalized()
			var offset:=side*cos(angle)+up*thin*sin(angle)
			var tooth:=1. if k%2==0 else .756
			var dye:=INK.lerp(tip,.12+.84*smoothstep(.15,.96,t))
			if k%2==0:dye=dye.lerp(ICE,.27)
			tool.set_normal((n+heading*.14).normalized())
			tool.set_color(dye.srgb_to_linear())
			tool.set_uv(Vector2(t,k*.5))
			tool.set_uv2(Vector2(lit,seed))
			tool.add_vertex(p+offset*tooth*radius)
			count+=1
		if i:
			var start:=count-2*sides
			for k in sides:
				var x:=start+k
				var y:=start+(k+1)%sides
				for z in [x,x+sides,y,y,x+sides,y+sides]:tool.add_index(z)
		old=p

func _ruff():
	for i in 7:
		var t:=i/6.
		var root:=Vector3(0.,.117+.542*t,-.09+.556*t)
		var end:=root+Vector3(0.,.296+.114*t+.073*cos(i*2.64),-.362-.202*t)
		_horn(root,root+U*.28,end-U*.166,end,.089,.73,BLUE,11,.48)
		for s:float in [-1.,1.]:
			var foot:=root+Vector3(s*(.228-.075*t),-.127,.023)
			var tip:=foot+Vector3(s*(.22+.114*cos(i*2.4)),.118+.183*t,-.4+.081*sin(i))
			_horn(foot,foot+R*.174*s,tip-U*.171,tip,.11,.44,ICE,9,.25,U)

func _keel():
	for i in 14:
		var t:=i/13.
		var z:=.43-1.97*t
		var y:float=1.399-.664*pow(t,1.9)
		var root:=Vector3(0.,y,z)
		var tip:=root+Vector3(.031*sin(i*1.41),.263+.322*(1.-t)+.137*sin(i*2.41),-.265-.15*(1.-t))
		_horn(root,root+U*.24,tip-U*.132,tip,.086-.031*t,.77,ICE if i%3 else BONE,9,.39)
		for s:float in [-1.,1.]:
			var foot:=root+Vector3(s*(.238-.141*t),-.115,.034)
			var end:=foot+Vector3(s*(.217-.128*t),.113+.062*cos(i*2.1),-.383+.17*t)
			_horn(foot,foot+U*.166,end+U*.02,end,.146-.073*t,.43,BLUE if i%2 else ICE,8,.161)
	for i in 5:
		var foot:=Vector3(.07+i*.157,.584-i*.067,-1.712-i*.19)
		_horn(foot,foot+U*.138,foot-U*.012-F*.221,foot+Vector3(.263,.126,-.32),.072,.36,ICE)

func _talons(s:float):
	# A bent wrist with broken thumb-spurs. These local coordinates follow
	# the two original wing pivots throughout cast, stride and exhalation.
	var fingertips:=[Vector3(2.97*s,1.05,-.75),Vector3(1.8*s,.27,-2.04),Vector3(.69*s,.0,-1.89)]
	var tips:=[Vector3(3.19*s,.945,-.998),Vector3(1.92*s,.057,-2.38),Vector3(.608*s,-.199,-2.27)]
	for j in fingertips.size():
		var finger:Vector3=fingertips[j]
		var hook:Vector3=tips[j]
		var along:=finger.direction_to(hook)
		_horn(finger-along*.074,finger+along*.063+U*.038,hook+F*.127,hook,.074,.83,ICE,14,.123,U)
		_horn(finger-along*.034,finger+U*.05,hook+F*.14+U*.121,hook+F*.037+U*.093,.042,.61,BLUE,11)
	for i in 10:
		var f:=i/9.
		var p:=Vector3(s*(1.06+1.49*f),.686+.395*f,.635+.089*cos(f*3.1))
		var q:=p+Vector3(s*(.19+.023*sin(i)),.16+.135*(1.-f),.216+.147*cos(i*2.731))
		_horn(p,p+U*.154,q-R*.116*s,q,.087-.041*f,.61,ICE,9,.23)
	for i in 5:
		var f:=i/4.
		var p:=Vector3(s*(.11+.77*f),.071+.554*f,.084+.457*f)
		_horn(p,p+F*.171,p+U*.222,p+Vector3(-s*.044,.284,.221),.11,.48,BLUE,8)

func _claws(s:float,rear:bool):
	# Individual nail sheaths emerging from broad knuckle plates. The
	# lowest point stays at the original toe's y=-.897 floor contact.
	for j in [-1,0,1]:
		var root:=Vector3(s*(.446+.113*j),-.805,.196-.034*absf(j))
		var end:=Vector3(s*(.446+.197*j),-.895,.493-.062*absf(j))
		if rear:end.z-=.037
		var bend:=root.lerp(end,.48)+U*.069
		_horn(root,root+F*.089+U*.082,end+U*.104-F*.041,end,.079,.86,BONE,13)
		for i in 3:
			var a:=root-F*(.131-.068*i)+U*(.036+.008*i)
			var d:=bend-F*(.111-.064*i)-U*(.007*i)
			_horn(a,a+U*.097,d+U*.021,d,.075-.004*i,.47,ICE,9)
	var wrist:=Vector3(.448*s,-.768,.039)
	_horn(wrist,wrist+U*.147,wrist+U*.099-F*.137,wrist+U*.218-F*.181,.084,.61,BLUE,10)
	# The folds of the hock overlap the elbow and the top of the shin.
	for i in 7:
		var t:=i/6.
		var x:=.252+.16*t+.042*sin(PI*t)
		var y:=.142-.72*t
		var z:=.035+.16*sin(PI*t)-.072*t
		if rear:z=-z
		var root:=Vector3(x*s,y,z)
		var end:=root+Vector3(s*(.161-.095*t),-.067-.082*t,-.297+.136*t)
		_horn(root,root+R*.12*s+U*.053,end+F*.071,end,.135-.063*t,.48,BLUE if i%2 else ICE,9,.063,U)
