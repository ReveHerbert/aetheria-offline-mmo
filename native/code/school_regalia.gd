extends RefCounted

# Suspended over the off-hand shoulder. Attach to the animated chest, not
# to the mount, so leaning, spellcasting, and a fall all carry the piece.
const Chasing = preload("res://code/astral_regalia.gd")
const SOCKET := ^"Joint0/Joint1/Joint2"
const ITEM := &"ShoulderRelic"
const ANCHOR := Vector3(-.503,1.739,-.334)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SILVER := Color("#b5c7ce")
const OXIDE := Color("#4c6069")
const GOLD := Color("#b29e75")
const PEARL := Color("#e0e5d9")
const LAPIS := Color("#46699e")
const KELP := Color("#478777")

static var pieces := {}
static var nacre: StandardMaterial3D
var _tool:=Chasing.new()

static func dress(pivot:Node3D,school:int) -> void:
	var chest:Node3D
	for child in pivot.get_children():
		var body:=child.get_node_or_null(SOCKET) as Node3D
		if body!=null and body.has_node("StarMantle"):
			chest=body
			break
	if chest==null:return
	var item:=chest.get_node_or_null(NodePath(ITEM)) as MeshInstance3D
	if school<0 or school>6:
		if item!=null:item.free()
		return
	if not pieces.has(school):
		var maker:=new()
		pieces[school]=maker._sculpt(school)
	if item==null:
		item=MeshInstance3D.new()
		item.name=ITEM
		item.position=ANCHOR
		# Tilt towards the high camera without flattening the side profile.
		item.rotation=Vector3(-.39,-.27,.14)
		chest.add_child(item)
	# Reusing the socket removes the preceding mesh even on a same-frame swap.
	item.mesh=pieces[school]

func _sculpt(school:int) -> ArrayMesh:
	if nacre==null:
		nacre=StandardMaterial3D.new()
		nacre.vertex_color_use_as_albedo=true
		nacre.vertex_color_is_srgb=true
		nacre.cull_mode=BaseMaterial3D.CULL_DISABLED
		nacre.metallic=.32
		nacre.metallic_specular=.36
		nacre.roughness=.38
		nacre.clearcoat_enabled=true
		nacre.clearcoat=.32
		nacre.clearcoat_roughness=.23
	_tool.surface=SurfaceTool.new()
	_tool.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.surface.set_material(nacre)
	_tool.surface.set_smooth_group(-1)
	match school:
		0:_frond()
		1:_quartz()
		2:_fulgurite()
		3:_meridian()
		4:_shell()
		5:_plumes()
		6:_bloom()
	_tool.surface.generate_normals()
	_tool.surface.index()
	return _tool.surface.commit()

# A double bevel runs through the long axis of each leaf or splinter.
func _cut(a:Vector3,b:Vector3,rib:Vector3,depth:Vector3,tint:Color) -> void:
	var p:=a.lerp(b,.39)
	var edge:=PackedVector3Array([p+rib,p+depth,p-rib,p-depth])
	for i in 4:
		_tool._tint(tint.darkened(.098*i))
		_tool._quad(a,edge[i],b,edge[(i+1)%4])

func _gem(p:Vector3,radius:float,tone:Color) -> void:
	_cut(p-Y*radius,p+Y*radius*1.35,X*radius,Z*radius,tone)

# A faceted sweep with a keel along each face. The section controls
# both the highlights at the thin edge and the breadth of the silhouette.
func _sweep(spine:PackedVector3Array,widths:Array,depth:float,tone:Color,lip:Color) -> void:
	var previous:=PackedVector3Array()
	var normal:=Z
	for i in spine.size():
		var tangent:=spine[maxi(i-1,0)].direction_to(spine[mini(i+1,spine.size()-1)])
		if absf(normal.dot(tangent))>.97:normal=Y if absf(tangent.y)<.8 else X
		normal=normal.slide(tangent).normalized()
		var lateral:=normal.cross(tangent)
		var ring:=PackedVector3Array()
		for j in 8:
			var a:=TAU*j/8.
			ring.append(spine[i]+(lateral*cos(a)+normal*(sin(a)*depth))*widths[i])
		if i>0:
			for j in 8:
				var k:=(j+1)%8
				_tool._tint(lip if j in [0,4] else tone.darkened(.059*(j%4)))
				_tool._quad(previous[j],ring[j],ring[k],previous[k])
		previous=ring

func _frond() -> void:
	var stem:=PackedVector3Array()
	for i in 12:
		var t:=i/11.
		stem.append(Vector3(.068-.252*t+.049*sin(t*PI),-.13+.46*t,.048*sin(PI*t)))
	_tool._wire(stem,.013,GOLD)
	for i in range(2,11):
		var s:=1. if i%2==0 else -1.
		var length:=.155-.011*absf(i-6)
		var p:=stem[i]
		var tip:=p+Vector3(s*length,.093,.057*cos(i*2.7))
		var bevel:=Vector3(-s*.024,.042,.004)
		var tone:=Color("#89bd89") if s<0. else Color("#609e82")
		_cut(p,tip,bevel,Z*.029,tone)
		_tool._wire(PackedVector3Array([p,p.lerp(tip,.4)+Z*.029,tip]),.005,GOLD)
	_gem(stem[1],.036,KELP)

func _quartz() -> void:
	var foot:=Vector3(.017,-.119,0.)
	for i in 7:
		var a:=i*2.39
		var axis:=X*cos(a)+Z*sin(a)
		var tip:=foot+Y*(.266+.072*sin(3.21*i))+axis*(.138+.052*cos(i))
		var face:=Vector3(-sin(a),0,cos(a))
		_cut(foot,tip,face*.051,axis*.048,Color("#8fc9df"))
	_cut(foot,Vector3(-.045,.356,-.026),X*.088,Z*.079,Color("#c1e4f2"))
	_tool._hoop(foot+Y*.069,X*.091,Z*.092,.015,SILVER,14)
	_tool._hoop(foot+Y*.038,X*.055,Z*.062,.008,OXIDE,12)

func _fulgurite() -> void:
	# Two strikes of fused dark mineral. Secondary leaders divide again
	# around a small clot of sunken silver.
	var base:=Vector3(.038,-.135,0.)
	var joint:=Vector3(-.039,.02,.018)
	for s:float in [-1.,1.]:
		var elbow:=Vector3(s*.142,.082,.026*s)
		var neck:=Vector3(s*.094,.167,-.04*s)
		var tip:=Vector3(s*.191,.265+.052*s,.026*s)
		_sweep(PackedVector3Array([base,joint,elbow,neck,tip]),
			[.010,.061,.041,.046,.001],.83,Color("#57658a"),Color("#c3c5ed"))
		_cut(elbow,elbow+Vector3(s*.124,.107,-.067),Z*.032,Y*.037,SILVER)
		_cut(neck,neck+Vector3(-s*.062,.134,.075),X*.034,Z*.029,LAPIS)
	_gem(joint+Z*.05,.056,Color("#b9caf3"))

func _meridian() -> void:
	var p:=Vector3(-.037,.078,0.)
	_tool._hoop(p,X*.193,(Y*.209-Z*.069),.016,GOLD,27)
	_tool._hoop(p,X*.179,(Y*.072+Z*.141),.012,SILVER,24)
	_tool._hoop(p,(X*.058+Z*.117),Y*.16,.011,OXIDE,20)
	_gem(p,.077,Color("#97a3d8"))
	_cut(p-Y*.239,p+Y*.283,X*.025,Z*.02,GOLD)
	_gem(p+X*.167+Y*.097,.036,PEARL)
	_gem(p-X*.119-Z*.082,.026,SILVER)

func _shell() -> void:
	var path:=PackedVector3Array()
	var widths:=[]
	for i in 41:
		var t:=i/40.
		var a:=t*TAU*1.62-.37
		var radius:=.019+.178*t*t
		var axis:=X*cos(a)+Y*sin(a)
		var p:=Vector3(.017,.117,.037-.067*t)+axis*radius
		path.append(p)
		widths.append(.009+.062*t*t)
		if i>20 and i%2==0:
			var across:=Vector3(-sin(a),cos(a),0)
			_cut(p-axis*widths[i],p+axis*widths[i]*1.09,across*.012,Z*widths[i]*1.21,PEARL)
	_sweep(path,widths,1.02,Color("#4c9eac"),Color("#b7ded4"))
	var lip:=path[-1]
	_tool._hoop(lip,X*.068,Z*.073,.012,SILVER,13)
	_gem(lip,.059,KELP)
	_gem(path[0]+Z*.04,.043,Color("#92ddca"))

func _plumes() -> void:
	for i in 3:
		var base:=Vector3(.042,-.13,-.044*i)
		var spine:=PackedVector3Array()
		var widths:=[]
		for j in 11:
			var t:=j*.1
			var x:=sin(6.7*t+.82*i)*(-.066)+(.116*i-.148)*t
			spine.append(base+Vector3(x,t*(.49-.094*absf(i-1)),.057*t*sin(4.5*t+i)))
			widths.append(.004+.073*pow(maxf(0.,sin(t*PI)),1.6)*(1.-.41*t))
		_sweep(spine,widths,.69,Color("#4873b1") if i!=1 else Color("#90c5e0"),SILVER)
	_tool._hoop(Vector3(.015,-.081,-.047),X*.073,Z*.098,.014,OXIDE,13)

func _bloom() -> void:
	var bowl:=Vector3(0.,-.032,.0)
	var axis:=Vector3(0.,.66,.75).normalized()
	var cross_axis:=Vector3(0.,.75,-.66).normalized()
	for i in 9:
		var a:=i*TAU/9.
		var out:=X*cos(a)+cross_axis*sin(a)
		var side:=axis.cross(out)
		var foot:=bowl-axis*.031
		var tip:=bowl+out*(.196+.043*cos(i*2.15))+axis*.117
		_cut(foot,tip,side*.084,axis*.058,PEARL if i%3!=0 else Color("#a5c9b8"))
		_cut(bowl-axis*.08,bowl+out*.237,side*.044,axis*.028,KELP)
	_gem(bowl+axis*.128,.082,PEARL)
	_gem(bowl+axis*.2,.041,GOLD)
