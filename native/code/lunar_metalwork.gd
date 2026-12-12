extends "res://code/astral_regalia.gd"

const BRONZE := Color("#968666")
const PEARL := Color("#cfcebd")
const JADE := Color("#6cbaba")
const BLACK := Color("#27394a")
const LAPIS := Color("#314d65")
const SILVER := Color("#91aab6")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
static var castings := {}

# Every installation has at most one draw per flight of stairs or
# per independently rotating dial. The castings are shared across visits.
static func mount(parent:Node3D, kind:String) -> MeshInstance3D:
	if not castings.has(kind):
		var founder:=new()
		castings[kind]=founder._foundry(kind)
	var part:=MeshInstance3D.new()
	part.name=kind
	part.mesh=castings[kind]
	parent.add_child(part)
	return part

func _foundry(kind:String) -> ArrayMesh:
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"Seat":_terrace()
		"Meridian":_meridian()
		"Calendar":_calendar()
		"Beacon":_spire()
		"Undertide":_undertide()
	finish=ShaderMaterial.new()
	finish.shader=preload("res://code/hollow_silver.gdshader")
	finish.set_shader_parameter("etching",preload("res://art/etching.webp"))
	finish.set_shader_parameter("vein",preload("res://art/slate.webp"))
	surface.set_material(finish)
	surface.index()
	surface.generate_normals()
	return surface.commit()

func _lathe(centre:Vector3, base:Vector2, top:Vector2, height:float, tone:Color, facets:=12) -> void:
	for i in facets:
		var a:=TAU*i/facets
		var b:=TAU*(i+1)/facets
		var foot:=centre+X*cos(a)*base.x+Z*sin(a)*base.y
		var next:=centre+X*cos(b)*base.x+Z*sin(b)*base.y
		var u:=centre+Y*height+X*cos(a)*top.x+Z*sin(a)*top.y
		var v:=centre+Y*height+X*cos(b)*top.x+Z*sin(b)*top.y
		_tint(tone.darkened(.037*(i%3)),.57)
		_quad(foot,next,v,u)
		_tint(tone,.53)
		surface.add_vertex(u)
		surface.add_vertex(v)
		surface.add_vertex(centre+Y*height)

func _terrace() -> void:
	# Concentric wave-cut courses project over the drop behind the court.
	_lathe(-Y*2.35,Vector2(2.31,.91),Vector2(3.44,1.22),2.23,BLACK,24)
	_lathe(-Y*.13,Vector2(3.54,1.45),Vector2(3.56,1.46),.16,LAPIS,24)
	_lathe(Y*.03,Vector2(3.42,1.36),Vector2(3.32,1.26),.125,BLACK,24)
	_lathe(Y*.155,Vector2(3.12,1.14),Vector2(3.08,1.10),.12,LAPIS,24)
	for i in 3:
		_hoop(Y*(.015+.125*i),X*(3.52-i*.215),Z*(1.46-.18*i),.024,BRONZE,48)
	for i in 21:
		var a:=PI*(i+.5)/21.
		var at:=Vector3(3.27*cos(a),.16,1.21*sin(a))
		_leaf(at,at+Y*.20,Vector3(.058*sin(a),0.,-.042*cos(a)),Vector3(.06*cos(a),.01,.035*sin(a)),PEARL)

func _meridian() -> void:
	# Wide, pierced crescent yoke. Turned points hold a separate star wheel.
	for handed in [-1.,1.]:
		var inner:=PackedVector3Array()
		var outer:=PackedVector3Array()
		var raised:=PackedVector3Array()
		for i in 39:
			var u:=i/38.
			var angle:=u*2.47
			var axis:Vector3=X*handed*sin(angle)-Y*cos(angle)
			var thickness:=.52*pow(1.-u,.57)+.21*sin(PI*u)
			var joint:=axis*1.74
			inner.append(joint)
			outer.append(joint+axis*thickness)
			raised.append(joint+axis*thickness*.49+Z*(.05+.14*sin(PI*u)))
			if i>0:
				_tint(LAPIS,.8)
				_quad(inner[i-1],inner[i],raised[i],raised[i-1])
				_tint(BLACK,.72)
				_quad(raised[i-1],raised[i],outer[i],outer[i-1])
			if i>1 and i%2==0 and i<37:
				var tangent:Vector3=(X*handed*cos(angle)+Y*sin(angle))*.099
				_leaf(joint+Z*.044,outer[i]+Z*.043,tangent,Z*.224,BRONZE)
				if i%6==0:
					_leaf(raised[i]+Z*.080-axis*.12,raised[i]+Z*.1+axis*.15,tangent*.65,Z*.092,JADE,true)
		_wire(inner,.043,PEARL)
		_wire(outer,.058,BRONZE)
		_wire(raised,.035,BRONZE)
		var pin:Vector3=outer[26]
		_leaf(pin-X*handed*.22,pin+X*handed*.68,Y*.16,Z*.20,SILVER)
		_hoop(pin+Z*.14,X*.136,Y*.136,.03,PEARL)
		for j in 3:
			var foot:Vector3=X*(1.03+.54*j)*handed-Y*1.62-Z*.47
			var tip:Vector3=foot+Y*(1.84+1.39*(j%2))+.19*handed*X
			_leaf(foot,tip,X*.17,Z*.184,BLACK)
			_leaf(foot+Z*.2,tip+Z*.075,X*.043,Z*.071,BRONZE)
	_hoop(Vector3.ZERO,X*1.44,Y*1.44,.037,PEARL,88)
	_hoop(Vector3.ZERO,X*1.69,Y*1.69,.048,BRONZE,88)

func _calendar() -> void:
	_hoop(Vector3.ZERO,X*1.215,Y*1.215,.041,SILVER,80)
	_hoop(Vector3.ZERO,X*1.34,Y*1.34,.014,PEARL,80)
	for i in 48:
		var a:=TAU*i/48.
		var arm:=X*sin(a)+Y*cos(a)
		var tangent:=X*cos(a)-Y*sin(a)
		var radius:=1.68 if i%4==0 else 1.35
		_leaf(arm*1.20,arm*radius,tangent*(.068 if i%4==0 else .024),Z*.055,BRONZE if i%4 else SILVER)
		if i%4==0:
			_leaf(arm*1.37+Z*.05,arm*1.58+Z*.05,tangent*.050,Z*.053,JADE,true)
			_hoop(arm*1.52,arm*.14,tangent*.089,.014,PEARL,14)

func _spire() -> void:
	_lathe(-Y*.54,Vector2.ONE*.56,Vector2.ONE*.40,.94,BLACK,8)
	_lathe(Y*.34,Vector2.ONE*.5,Vector2.ONE*.32,.23,BRONZE,8)
	_lathe(Y*.54,Vector2.ONE*.32,Vector2.ONE*.22,.91,LAPIS,8)
	_lathe(Y*1.35,Vector2.ONE*.28,Vector2.ONE*.55,.26,BRONZE,8)
	for i in 8:
		var a:=TAU*i/8.
		var r:=X*cos(a)+Z*sin(a)
		var t:=Z*cos(a)-X*sin(a)
		_leaf(r*.39+Y*.35,r*.26+Y*1.43,t*.089,r*.09,SILVER)
		_leaf(r*.44+Y*1.54,r*.52+Y*(2.03+.47*(i%2)),t*.133,r*.096,SILVER)
		_leaf(r*.28+Y*1.56,r*.15+Y*(2.18+.36*(i%2)),t*.171,r*.19,JADE,true)
	for j in 2:
		_hoop(Y*(1.59+.12*j),X*.51,Z*.51,.036,PEARL,24)
	_hoop(Y*2.17,X*.42,Y*.64,.034,BRONZE)
	_leaf(Y*1.69,Y*2.92,X*.219,Z*.21,PEARL,true)
	_leaf(Y*1.69,Y*2.92,-X*.219,-Z*.21,PEARL,true)

func _undertide() -> void:
	# Fractured lamellae of stone curl away from their common orbit.
	# Each side retains a different amount of its nacreous face.
	for j in 3:
		var rib:=PackedVector3Array()
		var inside:=PackedVector3Array()
		var reverse:=PackedVector3Array()
		for i in 27:
			var t:=i/26.
			var a:float=lerpf(-1.09+.18*j,1.12-.27*j,t)
			var r:=2.65-.29*j
			var axis:=X*sin(a)-Y*cos(a)
			var p:=axis*r+Y*2.52+Z*(.085*sin(a*4.+j)-.22*j)
			var bevel:=pow(sin(t*PI),.65)*(.30-.07*j)
			inside.append(p-axis*bevel)
			rib.append(p+Z*bevel*.54)
			reverse.append(p+axis*bevel*.64-Z*bevel*.36)
			if i>0:
				_tint(SILVER if j==0 else LAPIS,.62)
				_quad(inside[i-1],rib[i-1],rib[i],inside[i])
				_tint(BLACK,.38)
				_quad(rib[i-1],reverse[i-1],reverse[i],rib[i])
		_wire(rib,.023 if j==0 else .015,PEARL)
		_wire(inside,.013,BRONZE)
	# A hollow point of light remains between the falling strands.
	var centre:=Vector3(.09,.86,.04)
	_hoop(centre,X*.18,Y*.37,.022,SILVER,18)
	_leaf(centre-Y*.27,centre+Y*.24,X*.098,Z*.092,JADE,true)
