extends RefCounted

# Local +Z faces out of the chest. The tailoring and staff sockets are in
# the bind coordinates of the original rig in tools/models/figures3d.js.
const BODY := ^"Joint0/Joint1/Joint2"
const FOCUS := Vector3(.205,.79,.295)
const VELVET := [Color("#27353f"),Color("#213447"),Color("#303744"),
		Color("#857e73"),Color("#263b34"),Color("#21242a")]
const THREAD := [Color("#a3977e"),Color("#a5afb3"),Color("#ad986d"),
		Color("#a79774"),Color("#908568"),Color("#807765")]
const STONE := [Color("#398791"),Color("#639dc6"),Color("#53a9a9"),
		Color("#b3c2bd"),Color("#74996c"),Color("#598493")]
const OXIDE := Color("#414444")
const GILT := Color("#bcb5a1")
static var fittings := {}
static var fabrics := {}
const BUILD := [.92,.773,1.016,.826,.872,.831]
# Preserve the original variety of shoulder builds. Facial width is a
# separate measurement from the taper of the robe, even in a mounted pose.
const BARE_HEAD_X := [.855,.858,.884,.861,.863,.852]
const BARE_HEAD_Y := [.823,.799,.817,.823,.835,.814]
const STATURE := .90

var surface: SurfaceTool
var finish: ShaderMaterial
var look: int
var cloth: Color
var gold: Color
var stone: Color

static func fit(figure: Node3D, id: int) -> void:
	var body := figure.get_node_or_null(BODY) as Node3D
	if body == null or body.has_node("StarMantle"):
		return
	# The shoulders, staff and boot contacts stay on the original joints.
	# Scale their common ancestor once. RiderPose reads the new scale before
	# solving its stirrup offsets in the mount's unscaled saddle coordinates.
	var width:float=BUILD[id]
	var base:=figure.get_node("Joint0") as Node3D
	base.scale=Vector3(width,1.1,1.1)*STATURE
	var head:=body.get_node("Joint10") as Node3D
	var fit_scale:=Vector3(BARE_HEAD_X[id]/(width*STATURE),BARE_HEAD_Y[id],.834)
	head.scale=fit_scale
	# The baked clips write unit scale to Joint10 on the first frame and
	# at every blend. Restore the proportions before the rider compensates.
	var animator:=figure.get_node_or_null("Animator") as AnimationPlayer
	if animator:animator.mixer_applied.connect(_head_fit.bind(head,fit_scale))
	_cut_cloth(body,id)
	# The number of head meshes changes the later joint numbers. Find
	# the rotating gem by its bind position, then dress its fixed parent.
	var staff: Node3D
	for part: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		if part.position.is_equal_approx(FOCUS):
			staff = part.get_parent()
			break
	if not fittings.has(id):
		var tailor := new()
		fittings[id] = tailor._make(id)
	var pieces: Array = fittings[id]
	_attach(body, "StarMantle", pieces[0])
	_attach(body.get_node("Joint10"), "Headpiece", pieces[1])
	if staff != null:
		_attach(staff, "Orrery", pieces[2])

static func _head_fit(head:Node3D,ratio:Vector3) -> void:
	if is_instance_valid(head) and not head.scale.is_equal_approx(ratio):head.scale=ratio

static func _cut_cloth(body:Node3D,id:int) -> void:
	for part:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		if not part.mesh:continue
		for slot in part.mesh.get_surface_count():
			var source:=part.get_active_material(slot) as ShaderMaterial
			if not source or source.shader!=preload("res://code/wizard_regalia.gdshader") or source.get_shader_parameter("surface_kind")!=3:continue
			var key:=str(id)+"/"+source.resource_path
			if not fabrics.has(key):
				var color:=source.duplicate() as ShaderMaterial
				color.set_shader_parameter("wearer",id)
				fabrics[key]=color
			part.set_surface_override_material(slot,fabrics[key])

static func _attach(joint: Node3D, title: String, mesh: ArrayMesh) -> void:
	var ornament := MeshInstance3D.new()
	ornament.name = title
	ornament.mesh = mesh
	joint.add_child(ornament)

func _make(id: int) -> Array:
	look = id
	cloth = VELVET[look]
	gold = THREAD[look]
	stone = STONE[look]
	finish = ShaderMaterial.new()
	finish.shader = preload("res://code/astral_regalia.gdshader")
	finish.set_shader_parameter("velvet",load("res://art/vestment_%d.webp"%look))
	finish.set_shader_parameter("etching",preload("res://art/etching.webp"))
	var meshes := []
	for construct in [_everyday, _headpiece, _orrery]:
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		construct.call()
		surface.index()
		surface.generate_normals()
		surface.set_material(finish)
		meshes.append(surface.commit())
	return meshes

func _tint(tint: Color, metal := 1., jewel := 0.) -> void:
	surface.set_color(tint)
	surface.set_uv(Vector2(metal,jewel))

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(d)

# Parallel transport keeps a wire's cross section from flipping at the
# crest of a loop, including the oblique equator of the staff.
func _wire(path: PackedVector3Array, radius: float, tint: Color, closed := false) -> void:
	_tint(tint)
	var count := path.size()
	var across := Vector3.RIGHT
	var last := PackedVector3Array()
	for i in count + int(closed):
		var prev := (i+count-1)%count if closed else maxi(0,i-1)
		var after := (i+1)%count if closed else mini(i+1,count-1)
		var tangent := path[prev].direction_to(path[after])
		if absf(across.dot(tangent))>.97:
			across = Vector3.UP if absf(tangent.y)<.8 else Vector3.BACK
		across = across.slide(tangent).normalized()
		var deep := tangent.cross(across)
		var row := PackedVector3Array()
		for j in 6:
			var angle := TAU*j/6.
			row.append(path[i%count]+(across*cos(angle)+deep*sin(angle))*radius)
		if i>0:
			for j in 6:
				_quad(last[j],row[j],row[(j+1)%6],last[(j+1)%6])
		last = row

func _hoop(center: Vector3, x: Vector3, y: Vector3, gauge: float, tint: Color, steps := 32) -> void:
	var path := PackedVector3Array()
	for i in steps:
		var a := TAU*i/steps
		path.append(center+x*cos(a)+y*sin(a))
	_wire(path,gauge,tint,true)

# A raised ridge with four bevels along its length. Used at several
# scales for chased rays, the facets of a cabochon and the crown leaves.
func _leaf(foot: Vector3, tip: Vector3, wide: Vector3, relief: Vector3, tint: Color, jewel := false) -> void:
	var waist := foot.lerp(tip,.40)
	var left := waist-wide
	var right := waist+wide
	_tint(tint,.08 if jewel else 1.,.85 if jewel else 0.)
	_quad(waist+relief,foot,left,tip)
	_tint(tint.darkened(.21),.08 if jewel else 1.,.77 if jewel else 0.)
	_quad(waist+relief,tip,right,foot)

func _brooch(center: Vector3, normal: Vector3, radius: float) -> void:
	var x := Vector3.UP.cross(normal).normalized()*radius
	var y := normal.cross(x)
	var rise := normal*radius
	_hoop(center,x*.72,y*.72,radius*.11,OXIDE,24)
	_hoop(center+rise*.08,x*.67,y*.67,radius*.054,gold,24)
	_hoop(center+rise*.14,x*.37,y*.37,radius*.065,GILT,18)
	for i in 12:
		var a := i*TAU/12.
		var arm := x*cos(a)+y*sin(a)
		var side := normal.cross(arm)
		var length := 1.22 if i%3==0 else .84
		_leaf(center+arm*.31+rise*.12,center+arm*length,side*.098,rise*.14,gold)
		_leaf(center+rise*.33,center+arm*.36+rise*.13,side*.074,rise*.025,stone,true)

func _shoulder(a: float, t: float, lift: float) -> Vector3:
	var side := sin(a)
	var aft := .5-.5*cos(a)
	var heavy := maxf(-side,0.)
	var pleat := .009*sin(18.*a+2.*t) + .006*sin(11.*a-3.*t)
	var spread := sin(1.42*t)
	var width := .156+.292*spread+.044*heavy*t+pleat*t
	var depth := .154+(.104+.059*aft)*spread+pleat*t
	var wear := .013*sin(23.*a+.4) + .008*cos(41.*a)
	var drop := .092+.083*absf(side)+.10*heavy+.092*aft+.014*cos(12.*a)+wear
	var y := 1.643-.030*t-drop*pow(t,2.38)+lift
	var sweep:float=[-.071,.067,.041,-.052,.085,-.067][look]
	var trailing:=maxf(0.,-cos(a))*(.118 if look in [1,5] else .031)
	y+=t*t*(sweep*side-trailing+.008*sin(a*7.+t*4.))
	return Vector3(side*width,y,cos(a)*depth-.021*aft)

func _everyday() -> void:
	# Each shoulder cut follows the same seams as its portrait collar. A
	# single long fold replaces the three formal tiers on the original look.
	var wool:Color=[Color("#43454c"),Color("#1c3052"),Color("#1d2941"),
			Color("#ac9c88"),Color("#223935"),Color("#171828")][look]
	var hem:=PackedVector3Array()
	var previous:=PackedVector3Array()
	for step in 13:
		var line:=PackedVector3Array()
		var t:=step/12.
		for j in 93:
			var a:=lerpf(.18,TAU-.18,j/92.)
			var p:=_shoulder(a,.035+.965*t,.006)
			line.append(p)
			if step and j:
				var shade:=.038*cos(7.*a+4.*t)-.025*cos(a*3.-3.*t)
				var trim:=step==12 and look in [1,2,3,5]
				_tint(gold.darkened(.13) if trim else wool.lightened(shade),.52 if trim else .0)
				_quad(previous[j-1],previous[j],p,line[j-1])
		if step==11:hem=line
		previous=line
	if look in [1,3,5]:_wire(hem,.0037,gold)
	if look in [0,4]:_harness()

func _mantle() -> void:
	# Three successively shorter cuts lie on one shoulder form. Each has
	# a turned dark edge, a gilt facing and a narrow second row of braid.
	for layer in 3:
		var end := 1.-layer*.18
		var lift := .014*layer
		var start := .29+.11*layer
		var courses := [.025,.22,.46,.66,.82,.872,.894,.947,.976,1.]
		var previous := PackedVector3Array()
		var right_edge := PackedVector3Array()
		var left_edge := PackedVector3Array()
		for row in courses.size():
			var line := PackedVector3Array()
			for j in 81:
				var a := lerpf(start,TAU-start,j/80.)
				line.append(_shoulder(a,end*courses[row],lift))
			right_edge.append(line[0])
			left_edge.append(line[-1])
			if row>0:
				if row==6:
					_tint(gold)
				elif row==8:
					_tint(gold.darkened(.24))
				elif row==9:
					_tint(OXIDE)
				else:
					_tint(cloth.lightened(.021*layer) if row<6 else cloth.darkened(.35),0.)
				for j in 80:
					_quad(previous[j],previous[j+1],line[j+1],line[j])
			previous = line
		_wire(previous,.0034,gold)
		# The open front folds back onto the base cloth at each tier.
		for edge: PackedVector3Array in [right_edge,left_edge]:
			_tint(cloth.darkened(.37),0.)
			var under := Vector3(0.,-.032,-.025)
			for j in edge.size()-1:
				_quad(edge[j],edge[j+1],edge[j+1]+under,edge[j]+under)
			_wire(edge,.005,gold)
	_collar()
	# Tapered sprigs are laid into the outer sweep of the raised shoulders.
	for side: float in [-1.,1.]:
		for j in 12:
			var a: float = side*(.64+.175*j)
			var top := _shoulder(a,.31,.033)
			var foot := _shoulder(a+.08*side,.54,.034)
			var wide := Vector3(cos(a),0.,-sin(a))*.016
			_leaf(top,foot,wide,Vector3.UP*.010,gold)
	# The leading clasp clears the pipe on the opposite side of the chest.
	var pin := Vector3(.193,1.527,.264)
	_brooch(pin,Vector3(.22,.42,.88).normalized(),.078)
	_brooch(Vector3(0.,1.527,-.344),Vector3(0.,.51,-.86).normalized(),.084)
	for strand in 2:
		var path := PackedVector3Array()
		for j in 21:
			var t := j/20.
			path.append(Vector3(lerpf(-.196,pin.x,t),1.508-(.082+.043*strand)*sin(PI*t),.258+.022*sin(PI*t)))
		_wire(path,.0048 if strand==0 else .0033,gold)
	_brooch(Vector3(-.193,1.505,.258),Vector3(-.39,.45,.80).normalized(),.043)
	_harness()

func _harness() -> void:
	# A broad leather baldric passes behind the suspended chains and
	# returns beneath the belt. The lower skirt is free to swing.
	var leather := Color("#403934")
	var inner := PackedVector3Array()
	var outer := PackedVector3Array()
	for i in 17:
		var t := i/16.
		var center := Vector3(lerpf(.191,-.119,t),lerpf(1.51,1.067,t),.17+.051*sin(PI*t)+.07*pow(1.-t,6.))
		var across := Vector3(.030,-.019,-.017*center.x/.186)
		inner.append(center-across)
		outer.append(center+across)
		if i>0:
			_tint(leather,.29)
			_quad(inner[i-1],outer[i-1],outer[i],inner[i])
		if i in [6,11,12]:
			_wire(PackedVector3Array([center-across,center+Vector3.BACK*.006,center+across]),.0056,gold)
	_wire(inner,.003,OXIDE)
	_wire(outer,.003,OXIDE)
	for height: float in [1.029,1.09]:
		_hoop(Vector3(0.,height,0.),Vector3.RIGHT*.218,Vector3.BACK*.192,.0045,gold)
	var buckle := Vector3(0.,1.058,.197)
	_hoop(buckle,Vector3.RIGHT*.067,Vector3.UP*.036,.008,OXIDE,24)
	_hoop(buckle+Vector3.BACK*.006,Vector3.RIGHT*.066,Vector3.UP*.035,.004,gold,24)
	_leaf(buckle-Vector3.RIGHT*.061,buckle+Vector3.RIGHT*.061,Vector3.UP*.018,Vector3.BACK*.016,gold)
	_leaf(buckle+Vector3(.0,-.028,.018),buckle+Vector3(.0,.028,.018),Vector3.RIGHT*.015,Vector3.BACK*.012,stone,true)

func _collar() -> void:
	var rim := PackedVector3Array()
	var lip := PackedVector3Array()
	var base := PackedVector3Array()
	var height: float = [.095,.161,.129,.117,.086,.173][look]
	for j in 61:
		var a := lerpf(.93,TAU-.93,j/60.)
		var rise := pow(maxf(0.,sin(PI*j/60.)),.63)
		var radial := Vector3(sin(a),0.,cos(a))
		var crown := Vector3(0,1.674+rise*(height+.016*cos(8.*a)),-.03)+radial*(.16+.062*rise)
		var floor_point := _shoulder(a,.15,.029)
		base.append(floor_point)
		rim.append(crown)
		lip.append(floor_point.lerp(crown,.79))
		if j>0:
			_tint(cloth,0.)
			_quad(base[j-1],base[j],lip[j],lip[j-1])
			_tint(cloth.darkened(.37),0.)
			_quad(lip[j-1],lip[j],rim[j],rim[j-1])
	_wire(rim,.006,gold)
	_wire(lip,.0035,gold)

func _headpiece() -> void:
	if look in [0,4]:
		var side := 1. if look==0 else -1.
		var pin := Vector3(.093*side,.276,.071)
		_hoop(Vector3(0,.274,-.016),Vector3.RIGHT*.122,Vector3.BACK*.13,.0054,OXIDE)
		_hoop(Vector3(0,.278,-.016),Vector3.RIGHT*.12,Vector3.BACK*.129,.003,gold)
		_plume(pin,Vector3(.34*side,.48,-.17),.047,cloth)
		_plume(pin,Vector3(.26*side,.509,-.096),.033,Color("#918363") if look==0 else Color("#677766"))
		_brooch(pin,Vector3(side*.63,.16,.76).normalized(),.045)
		return
	if look==2:
		# A broken measuring arc rests against the Stargazer's ear.
		var ear := Vector3(.111,.162,-.003)
		_hoop(ear,Vector3.UP*.065,Vector3.BACK*.05,.0045,gold)
		_brooch(ear+Vector3(.006,.009,.031),Vector3(.97,.04,.22).normalized(),.035)
		_leaf(ear+Vector3(0.,-.052,0.),ear+Vector3(.015,-.115,.015),Vector3.BACK*.012,Vector3.RIGHT*.009,stone,true)
		return
	# The Oracle's narrow circlet sits above the folded blindfold. The
	# Queen's silver sprays and the Exile's blackened spires rise higher.
	var forehead := .248 if look!=5 else .27
	var circlet := Vector3(0.,forehead,-.011)
	_hoop(circlet,Vector3.RIGHT*.116,Vector3.BACK*.132,.0067,OXIDE)
	_hoop(circlet+Vector3.UP*.005,Vector3.RIGHT*.117,Vector3.BACK*.133,.0038,gold)
	for j in 13:
		var a := lerpf(-1.85,1.85,j/12.)
		var radial := Vector3(sin(a),0,cos(a))
		var root := circlet+Vector3(.116*radial.x,0.,.132*radial.z)
		var height := .058 if j%2==1 else .089
		if look==3:
			height *= .52
		elif look==5:
			height *= 1.31
		var tip := root + height*(radial*.35+Vector3.UP)
		_leaf(root,tip,Vector3(cos(a),0.,-sin(a))*.014,radial*.012,gold)
	_brooch(circlet+Vector3(0.,.009,.136),Vector3.BACK,.028)

func _plume(start: Vector3, end: Vector3, width: float, tint: Color) -> void:
	# The split vane curves back over the brim. Breaks and chipped tips
	# are part of the silhouette, avoiding alpha sorting over the hair.
	var spine := PackedVector3Array()
	var bend := start.lerp(end,.53)+Vector3(-.017,.107,.041)
	for i in 33:
		var t := i/32.
		spine.append(start.lerp(bend,t).lerp(bend.lerp(end,t),t))
	_wire(spine,.0025,gold)
	for side: float in [-1.,1.]:
		var last := start
		for i in range(1,33):
			var t := i/32.
			var tangent := spine[i-1].direction_to(spine[i])
			var wide := tangent.cross(Vector3.BACK).normalized()
			var split := .39 if (i+int(side)*3) in [5,14,17,26,29] else 1.
			var span := width*pow(maxf(0.,sin(PI*t)),.67)*split
			var edge := spine[i]+(wide*side+tangent*.50-Vector3.BACK*.36)*span
			var wash := tint.lerp(Color("#a7aa9c"),.46 if i in [9,10,19,20,27,28] else .06)
			_tint(wash.lightened(.025*sin(i*1.7)),.08)
			_quad(spine[i-1],last,edge,spine[i])
			last = edge

func _orrery() -> void:
	# Give the crystal a different silhouette in each native staff.
	if look!=2:
		for s:float in [-1.,1.]:
			var path:=PackedVector3Array()
			for j in 25:
				var t:=j/24.
				var reach:float=[.092,.106,.14,.12,.08,.105][look]
				var flare:=sin(PI*t)*reach+.014*sin(3.*PI*t)
				if look==0:flare+=.067*t*t
				if look==1:flare+=.116*t*t
				if look==4:flare+=.048*sin(PI*t*4.)
				if look==5:flare*=1.28
				var p:=FOCUS+Vector3(s*flare,-.177+t*.426,.074*cos(t*PI)*s)
				path.append(p)
				if j in [8,14,18] and look in [1,4]:
					_leaf(p,p+Vector3(s*.056,.086,.011),Vector3(s*.014,-.011,.005),Vector3.BACK*.008,stone,true)
			_wire(path,.009 if look in [1,3] else .015,gold if look in [1,3] else OXIDE)
		if look==3:_hoop(FOCUS,Vector3.RIGHT*.15,Vector3.BACK*.11,.007,GILT)
		return
	# The stone keeps its existing casting animation. Three independent
	# meridians cradle it without inheriting the elongated casting pose.
	var vertical := Vector3.UP
	var side := Vector3.RIGHT
	var tilt := Vector3(0.,.49,.872).normalized()
	_hoop(FOCUS,side*.174,vertical*.185,.013,OXIDE,48)
	_hoop(FOCUS+Vector3.BACK*.01,side*.174,vertical*.185,.0059,gold,48)
	_hoop(FOCUS,side*.158,tilt*.158,.0091,gold,36)
	_hoop(FOCUS,Vector3(.44,0.,-.898).normalized()*.122,vertical*.153,.0065,GILT,36)
	for j in 16:
		var a := TAU*j/16.
		var radial := Vector3(cos(a),sin(a),0.)
		var across := Vector3(-sin(a),cos(a),0.)
		var extent := .247 if j%4==0 else (.211 if j%2==0 else .19)
		var foot := FOCUS+radial*.151
		_leaf(foot,FOCUS+radial*extent,across*.018,Vector3.BACK*.018,gold)
		if j%4==0:
			_leaf(foot+Vector3.BACK*.015,FOCUS+radial*.216+Vector3.BACK*.016,across*.009,Vector3.BACK*.009,stone,true)
	# Bind the battered shaft with paired ferrules, following its lean.
	var butt := Vector3(.102,-1.052,.23)
	var socket := Vector3(.201,.637,.295)
	var direction := butt.direction_to(socket)
	var wide := Vector3.BACK.cross(direction).normalized()
	var deep := wide.cross(direction)
	for t: float in [.016,.032,.315,.448,.70,.738,.872,.893]:
		var center := butt.lerp(socket,t)
		_hoop(center,wide*.024,deep*.024,.0067,OXIDE,12)
		_hoop(center+direction*.011,wide*.025,deep*.025,.0045,gold,12)
