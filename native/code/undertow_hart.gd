extends "res://code/undertow_face.gd"

# A drowned forest walking on four cloven hooves. Antlers rise from the
# skull in two currents. Under each tine, pinpricks of water hang in air.
const CREST := Color("#a7c7ce")
const COAT := Color("#354c68")
const VELET := Color("#1a293d")
const FROST := Color("#d6e0d9")
const EYE := Color("#a2f5e0")
const REED := Color("#767c77")
const LACQUER := Color("#7d9d9b")
const LANTERN := preload("res://code/undertow_hart.gdshader")
const PIVOTS := [^"Joint3",^"Joint5",^"Joint10",^"Joint12"]
static var castings:={}
static var patinas:={}

static func dress(figure: Node3D, style: int) -> void:
	var chest:=figure.get_node("Joint0/Joint1") as Node3D
	for piece:MeshInstance3D in chest.find_children("*","MeshInstance3D",true,false):piece.hide()
	if not patinas.has(style):
		var skin:=ShaderMaterial.new()
		skin.shader=LANTERN
		skin.set_shader_parameter("pattern",preload("res://art/etching.webp"))
		skin.set_shader_parameter("wool",preload("res://art/wool.webp"))
		skin.set_shader_parameter("fossil",preload("res://art/ossuary_limestone.webp"))
		skin.set_shader_parameter("fibers",preload("res://art/membrane.webp"))
		skin.set_shader_parameter("tack",style)
		patinas[style]=skin
	for i in 5:
		var parent:=chest if i==0 else chest.get_node(PIVOTS[i-1]) as Node3D
		if not castings.has(i):
			var craft:=new()
			craft.solid.begin(Mesh.PRIMITIVE_TRIANGLES)
			if i==0:craft._stag()
			else:craft._limb(parent.position)
			castings[i]=craft.solid.commit()
		var shell:=MeshInstance3D.new()
		shell.name="UndertowHart" if i==0 else "ClovenHoof"
		shell.mesh=castings[i]
		shell.material_override=patinas[style]
		parent.add_child(shell)

func _stag() -> void:
	# Slope from the sacrum, through the low saddle, up the breast and
	# taper into a long throat. The bridge of the nose has a second axis.
	_coat([[0,1.08,-1.02,.04,.05],[0,1.08,-.93,.222,.21],
		[0,1.067,-.76,.362,.322],[0,1.035,-.55,.375,.327],
		[0,1.001,-.285,.326,.3],[0,.996,-.08,.334,.322],
		[0,.994,.22,.376,.39],[0,1.014,.44,.397,.434],
		[0,1.085,.637,.369,.426],[0,1.222,.774,.318,.355],
		[0,1.426,.855,.26,.282],[0,1.62,.948,.207,.232],
		[0,1.785,1.017,.175,.219],[0,1.96,1.076,.164,.174],
		[0,2.035,1.11,.125,.129],[0,2.088,1.12,.036,.013]],false)
	_coat([[0,2.017,.935,.028,.054],[0,2.026,1.04,.159,.174],
		[0,2.025,1.15,.202,.216],[0,2.013,1.249,.188,.207],
		[0,1.979,1.35,.143,.178],[0,1.917,1.455,.113,.139],
		[0,1.853,1.613,.102,.111],[0,1.846,1.674,.097,.084],
		[0,1.835,1.729,.052,.04],[0,1.836,1.739,.004,.004]],true)
	_muzzle()
	_bead(Vector3(0,2.105,1.425),Vector3(.018,.042,.016),EYE,Finish.LIGHT)
	_bead(Vector3(0,1.334,-.113),Vector3(.369,.091,.349),Color("#25394b"),Finish.BRASS)
	for sign_side:float in [-1.,1.]:
		_face_and_rack(sign_side)
		_tack(sign_side)
		_gorget(sign_side)
	_tail()

func _face_and_rack(s:float) -> void:
	var root:=Vector3(s*.119,2.14,1.106)
	_watch(s)
	_ear(s)
	_ruff(s)
	# Asymmetric inner and outer beams. Each tine grows from a precise
	# position on the cubic beam so no root floats free.
	var tip:=Vector3(1.327*s,3.456+.073*s,.085)
	var b:=Vector3(.374*s,2.84,.814)
	var c:=Vector3(1.55*s,2.315,1.047)
	_quill([root,b,c,tip],.083,.003,CREST,FOREST,39,12)
	_velvet(root,b,c,tip,s)
	for i in 7:
		var t:=.045+i*.132
		var point:=root.bezier_interpolate(b,c,tip,t)
		var rise:=.36+.44*sin(PI*t)+.06*s
		var reach:=(.36 if i%2 else -.116)*s
		var top:=point+Vector3(reach,rise,.22*sin(i*1.95)-.13)
		var mid:=point+Vector3(reach*.2,.21,.07)
		_quill([point,mid,top+Vector3(.08*s,-.22,.16),top],.046-.003*i,.0017,CREST,FOREST)
		if i in [1,3,5]:
			var fork:=point.bezier_interpolate(mid,top+Vector3(.08*s,-.22,.16),top,.54)
			_quill([fork,fork+Vector3(.128*s,.081,.013),top+Vector3(.207*s,-.04,.103),top+Vector3(.203*s,.153,.143)],.022,.001,FROST,FOREST)
			var pearl:=point-Vector3.UP*(.146+.052*i)
			_quill([point,point-Vector3.UP*.1,pearl+Vector3.UP*.077,pearl],.006,.002,GOLD,Finish.BRASS,5,5)
			_bead(pearl,Vector3(.017,.041,.017),EYE,Finish.LIGHT)
			for bead_sign:float in [-1.,1.]:
				var foot:=pearl-UP*.043
				var crown:=pearl+UP*.044
				_quill([crown,crown+SIDE*.033*bead_sign,foot+SIDE*.033*bead_sign,foot],.004,.003,GOLD,Finish.BRASS,9,5)
		_bead(top,Vector3(.006,.013,.006),EYE,Finish.LIGHT)
	_quill([root,Vector3(.083*s,2.47,1.43),Vector3(.666*s,2.437,1.757),Vector3(.587*s,2.816,1.739)],.047,.001,CREST,FOREST,22)

func _velvet(root:Vector3,b:Vector3,c:Vector3,tip:Vector3,s:float)->void:
	# Raised antler fluting follows the living curve. Two strands of
	# hammered gold weave through darker channels of weathered velvet.
	for j in 9:
		var alloy:=j in [1,6]
		var wide:=SIDE
		for i in 44:
			var t:=.018+.863*i/43.
			var p:=root.bezier_interpolate(b,c,tip,t)
			var axis:=root.bezier_derivative(b,c,tip,t).normalized()
			wide=wide.slide(axis).normalized()
			var angle:=j*TAU/9.+s*(4.4*t+.21*sin(11.*t+j))
			var out:=wide.rotated(axis,angle)
			var rad:=.003+.08*pow(1.-t,.81)
			var ridge:=(.009 if alloy else .013)*(.42+.64*sin(PI*i/43.))*(1.-t*.62)
			for k in 6:
				var n:=out.rotated(axis,-TAU*k/5.)
				_vertex(p+out*rad+n*ridge,n,GOLD if alloy else REED.lerp(CREST,t),Vector2(k*.2,t),Finish.BRASS if alloy else FOREST)
				if i and k:_quad(solid,solid_count-1,6)
	for j in 32:
		var t:=.06+.71*j/32.
		var p:=root.bezier_interpolate(b,c,tip,t)
		var out:=Vector3(s*cos(j*2.39),-.84,sin(j*2.39)).normalized()
		p+=out*(.08*pow(1.-t,.81))
		var branch:=Vector3(s*(.055+.064*_noise(j)),.036+.071*sin(j*2.7),-.039+.093*cos(j))
		_lock(p,p+out*.047,p+branch*.74+UP*.072,p+branch,out,.019+.009*_noise(j+.6),LICHEN,CREAM,6,.06)

func _gorget(s:float)->void:
	# A fan of hammered leaves over the lower mane with pale guard hair
	# issuing from the openwork. A single opal joins the two halves.
	for j in 7:
		var t:=j/6.
		var a:=Vector3(.27*s,1.55-.28*t,.97-.13*t)
		var b:=a+Vector3(.111*s,.07,.17)
		var d:=Vector3(s*(.028+.17*t),1.25-.38*t,1.154-.067*t)
		var c:=d+Vector3(.14*s,.11,.087)
		var face:=Vector3(s*.61,.21,1.).normalized()
		_lock(a,b,c,d,face,.053,VELET,LACQUER,13,0.,Finish.PEARL)
		_quill([a,b+face*.018,c+face*.018,d],.007,.002,GOLD,Finish.BRASS,13,5)
		for k in 4:
			var p:=a.bezier_interpolate(b,c,d,.17+k*.139)
			var end:=p+Vector3(s*(.052+.08*_noise(k+j)),.08-.31*t-.06*k,-.083-.16*_noise(j*4.+k))
			_lock(p,p+face*.083,end+UP*.065,end,face,.013,PLUME,ASH,7,.25)
	if s<0.:return
	var seat:=Vector3(0,1.085,1.164)
	_bead(seat,Vector3(.093,.131,.045),VELET,Finish.PEARL)
	_bead(seat+FORE*.034,Vector3(.042,.077,.022),EYE,Finish.LIGHT)
	for sign_side:float in [-1.,1.]:
		var lateral:=SIDE*sign_side
		_quill([seat+UP*.166,seat+lateral*.146+UP*.044+FORE*.076,seat+lateral*.091-UP*.08+FORE*.071,seat-UP*.174],.012,.006,GOLD,Finish.BRASS,16,6)

func _tack(s:float) -> void:
	# Rows of suspended scallops and an unfurling strand of silver kelp.
	for row in 3:
		var p:=Vector3(s*.142,1.431,.631)
		var c:=Vector3(.593*s,1.233-.1*row,.615)
		var d:=Vector3(.358*s,1.055-.111*row,1.114)
		var end:=Vector3(0,1.098-.114*row,1.132-.031*row)
		_quill([p,c,d,end],.014,.011,GOLD,Finish.BRASS,25)
		for j in 9:
			var bead:=p.bezier_interpolate(c,d,end,(j+.5)/9.)
			_bead(bead,Vector3(.014,.028,.014),EYE if j%3==0 else GOLD,Finish.LIGHT if j%3==0 else Finish.BRASS)
	for j in 4:
		var start:=Vector3(.121*s,1.374,-.42)
		var end:=Vector3(s*(.55+.24*cos(j)),.91+.2*sin(j),-1.706-.14*j)
		_quill([start,Vector3(.553*s,1.5,-.625),Vector3(.615*s,.606,-1.166),end],.025,.001,LACQUER,Finish.BRASS,21,6,true)
	for j in 16:
		var t:=j*.363
		var point:=Vector3(s*(.351+.017*sin(t)),1.203-.069*absf(sin(t)),-.716+j*.047)
		_bead(point,Vector3(.016,.017,.022),CREST,Finish.LIGHT if j%4==0 else Finish.PEARL)

func _limb(pivot:Vector3) -> void:
	var s:=signf(pivot.x)
	var fore:=pivot.z>0.
	var elbow:=Vector3(-s*.056,-.411,.024 if fore else -.139)
	var ankle:=Vector3(-s*.077,-.751,-.061 if fore else -.013)
	var base:=Vector3(-s*.073,.11,.015)
	_bead(base,Vector3(.171,.258,.177 if fore else .221),COAT,Finish.SCALE)
	_quill([base,Vector3(-s*.047,-.034,.113),elbow+Vector3(0,.141,.04),elbow],.157,.066,COAT,Finish.SCALE,18,14)
	_bead(elbow,Vector3(.066,.082,.073),VELET,Finish.SCALE)
	_quill([elbow,elbow+Vector3(.033*s,-.155,-.018),ankle+Vector3(0,.078,0),ankle],.06,.044,CREST,Finish.SCALE,16,12)
	_bead(ankle,Vector3(.065,.083,.061),VELET,Finish.HORN)
	var middle:=elbow+Vector3(.033*s,-.155,-.018)
	var pastern:=ankle+UP*.078
	for i in 3:
		var t:=.54+i*.131
		var point:=elbow.bezier_interpolate(middle,pastern,ankle,t)
		var axis:=elbow.bezier_derivative(middle,pastern,ankle,t).normalized()
		var lateral:=SIDE.slide(axis).normalized()
		var tangent:=axis.cross(lateral)
		for j in 17:
			var u:=j/16.
			var arc:=lateral*cos(TAU*u)+tangent*sin(TAU*u)
			for k in 6:
				var a:=TAU*k/5.
				var n:=arc*cos(a)+axis*sin(a)
				_vertex(point+arc*(.06-.009*t)+n*.007,n,GOLD,Vector2(u,k/5.),Finish.BRASS)
				if j and k:_quad(solid,solid_count-1,6)
	# Feather the hock, breaking up the joint where the winter coat ends.
	for j in 71:
		var t:=j/71.
		var a:=j*2.39
		var n:=Vector3(cos(a),0,sin(a))
		var p:=base.bezier_interpolate(Vector3(-s*.047,-.034,.113),elbow+Vector3(0,.141,.04),elbow,t)
		p+=n*(.134-.075*t)
		var h:=_noise(t+.74*s)
		var tip:=p+n*(.044-.023*t+.021*h)-UP*(.046+.108*h)-FORE*(.027+.024*t)
		_lock(p,p+n*.045-UP*.027,tip+UP*.033,tip,n,.013,PLUME,ASH.lerp(PLUME,.43),5,.18)
	var hoof:=ankle+Vector3(0,-.077,.042)
	_quill([ankle,ankle-UP*.064,hoof-FORE*.024,hoof],.051,.045,DARK,Finish.HORN,6)
	for edge:float in [-1.,1.]:
		var steps:=11
		for i in steps+1:
			var t:=float(i)/steps
			var center:=hoof+Vector3(.038*edge,-.087+.096*t,.054-.062*t)
			var radius:=.041-.011*t+.004*sin(PI*t)
			for j in 19:
				var u:=TAU*j/18.
				var out:=Vector3(cos(u),.0,sin(u))
				var p:=center+Vector3(radius,.0,.096-.037*t)*out
				var n:=(Vector3(1.,.04,.47)*out+UP*(.32+.51*sin(u))).normalized()
				_vertex(p,n,VELET,Vector2(u,t),Finish.HORN)
				if i and j:_quad(solid,solid_count-1,19)
		_bead(hoof+Vector3(.038*edge,-.084,.054),Vector3(.043,.003,.097),VELET,Finish.HORN)
		_quill([ankle-FORE*.033,ankle+SIDE*edge*.04-FORE*.066,hoof-FORE*.143,hoof-FORE*.127],.024,.002,DARK,Finish.HORN,8)
