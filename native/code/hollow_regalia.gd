extends Node3D

# The first shore holds two halves of the circlet. A single nave of
# tracery survives on the second shore. At the Regent both halves rise.
# Reuse the Wizard's chasing tools, not its materials or cached fittings.
const Chasing = preload("res://code/astral_regalia.gd")
const INK := Color("#264058")
const BLUE := Color("#385975")
const BRIGHT := Color("#b2ccda")
const SILVER := Color("#819baa")
const GILT := Color("#aa9974")
const FROST := Color("#7db7d8")
const WHITE := Color("#bce7ea")
const GLASS := Color("#458ea8")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
# Incline the front of the rose towards the high chamber camera.
const V := Vector3(0,.8,-.6)
const N := Vector3(0,.6,.8)
const SEAT := Vector3(0,1.9,-.08)
static var patterns := {}
static var alloy: ShaderMaterial
var _tool := Chasing.new()
var _crown: MeshInstance3D
var _heart: MeshInstance3D
var _rest := Vector3.ZERO

func forge(chamber: int) -> void:
	var age := clampi(chamber,0,2)
	if alloy == null:
		alloy = ShaderMaterial.new()
		alloy.shader = preload("res://code/hollow_silver.gdshader")
		alloy.set_shader_parameter("etching",preload("res://art/etching.webp"))
		alloy.set_shader_parameter("vein",preload("res://art/slate.webp"))
	if not patterns.has(age):
		_begin()
		for sign_x: float in [-1.,1.]:
			var raised := age==2 or (age==1 and sign_x<0.)
			_band(sign_x,raised)
			_feet(sign_x)
			_spires(sign_x,raised)
			_rose(sign_x,raised)
		if age==2:
			_blade(Vector3(0,2.52,-.65),Vector3(0,3.8,-1.06),X*.182,Z*.147,SILVER)
			_blade(Vector3(0,2.68,-.46),Vector3(0,3.69,-1.00),X*.082,Z*.052,WHITE,.89)
		var frame := _commit()
		_begin()
		_gem(age)
		patterns[age] = [frame,_commit()]
	_crown = _piece("RegentsDiadem",patterns[age][0])
	_heart = _piece("HeartOfTheIce",patterns[age][1])
	_rest = SEAT + N*.15 - V*[.48,.12,0.][age]
	respond(0.,0.,0.)

func _piece(title: String, mesh: ArrayMesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = title
	piece.mesh = mesh
	add_child(piece)
	return piece

func respond(surge: float, fallen: float, clock: float) -> void:
	var wave := Vector3(surge,fallen,clock)
	_crown.set_instance_shader_parameter("tide",wave)
	_heart.set_instance_shader_parameter("tide",wave)
	_heart.position = _rest + V*(.047*sin(clock*1.73)+.11*surge-.32*fallen)
	_heart.rotation.y = .13*sin(clock*.81)
	_heart.scale = Vector3.ONE*(1.+.065*surge-.11*fallen)

func _begin() -> void:
	_tool.surface = SurfaceTool.new()
	_tool.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.surface.set_material(alloy)

func _commit() -> ArrayMesh:
	_tool.surface.index()
	_tool.surface.generate_normals()
	var result := _tool.surface.commit()
	_tool.surface = null
	return result

# A taper with two different facet breaks gives the chased blades, gems
# and fragments a real shoulder when viewed almost directly from above.
func _blade(foot: Vector3, tip: Vector3, half: Vector3, depth: Vector3, tone: Color, frost := 0.) -> void:
	var waist := foot.lerp(tip,.38)
	var blade := PackedVector3Array([waist+half,waist+depth,waist-half,waist-depth])
	for i in 4:
		var j := (i+1)%4
		_tool._tint(tone.darkened(.11*i),1.-frost,frost)
		_tool._quad(foot,blade[i],tip,blade[j])

func _hoop(center: Vector3, axis: Vector3, rise: Vector3, gauge: float, metal: Color, count := 20) -> void:
	_tool._hoop(center,axis,rise,gauge,metal,count)

func _arch(a: Vector3, b: Vector3, c: Vector3, radius: float, tone: Color) -> void:
	var curve := PackedVector3Array()
	for i in 13:
		var f := i/12.
		curve.append(a.lerp(b,f).lerp(b.lerp(c,f),f))
	_tool._wire(curve,radius,tone)

func _rim(angle: float, h: float, relief := 0.) -> Vector3:
	var root := .075+.27*(1.-cos(angle))
	var notch := pow(.5+.5*cos(angle*8.),2.)
	return Vector3(sin(angle)*(2.38+relief+.11*h),root+h*(.48+.18*notch),cos(angle)*(.87+relief+.085*h))

func _feet(s: float) -> void:
	# Canted, stepped sockets keep the curved circlet seated on the plinth.
	for angle in [.55,1.66,2.52]:
		var anchor := _rim(s*angle,.23,-.052)
		var center := Vector3(anchor.x,0,anchor.z)
		var previous := PackedVector3Array()
		for course:Vector2 in [Vector2(0.,.26),Vector2(.058,.265),Vector2(.089,.21),
				Vector2(anchor.y*.79,.135),Vector2(anchor.y,.186)]:
			var ring := PackedVector3Array()
			for i in 8:
				var a := PI*i*.25
				ring.append(center + Y*course.x + (X*cos(a)+Z*sin(a))*course.y)
			if not previous.is_empty():
				_tool._tint(SILVER if is_equal_approx(course.x,.089) else BLUE)
				for i in 8:
					var j := (i+1)%8
					_tool._quad(previous[i],ring[i],ring[j],previous[j])
			previous=ring

func _band(s: float, raised: bool) -> void:
	var start := .137 if raised else .33
	var stop := PI-.095 if raised else 2.71
	# Rolled inner lip, two polished outer edges and a recessed enamel band.
	var heights := [0.,.08,.17,.27,.68,.78,.92,1.,1.,0.,0.]
	var depths := [.01,.072,.062,.007,.007,.06,.076,.023,-.16,-.16,.01]
	var colors := [INK,BRIGHT,GILT,INK,BLUE,SILVER,BRIGHT,BLUE,INK,INK]
	var last := PackedVector3Array()
	for i in 57:
		var angle := s*lerpf(start,stop,i/56.)
		var strip := PackedVector3Array()
		for j in heights.size():
			strip.append(_rim(angle,heights[j],depths[j]))
			if i>0 and j>0:
				_tool._tint(colors[j-1])
				_tool._quad(last[j-1],strip[j-1],strip[j],last[j])
		last=strip
		if i==0 or i==56:
			_tool._wire(strip,.039,GILT)
			_tool._tint(BLUE)
			_tool._quad(strip[0],strip[7],strip[8],strip[9])
	var weave := PackedVector3Array()
	for turn in [0.,PI]:
		weave.clear()
		for i in 97:
			var u := i/96.
			weave.append(_rim(s*lerpf(start,stop,u),.48+.20*sin(u*TAU*7.+turn),.056))
		_tool._wire(weave,.017,SILVER)
	for i in 7:
		var a := s*lerpf(start,stop,(i+.50)/7.)
		var middle := _rim(a,.49,.079)
		var around := Vector3(cos(a),0,-sin(a)*.45).normalized()
		var outward := around.cross(Y)
		_blade(middle-Y*.11,middle+Y*.165,around*.08,outward*.065,GLASS,.68)
		if i>2:continue
		var point := _rim(a,1.)
		var top := point+Vector3(s*.14,.33+.17*i,-.075)
		_blade(point-Y*.23,top,around*.143,outward*.096,SILVER)
		_blade(point+outward*.08,top+outward*.031,around*.054,outward*.041,WHITE,.63)
	# A broken clasp hangs between the two low points of the crown.
	var link := _rim(s*start,1.,.04)
	_arch(link,Vector3(.34*s,.16,1.02),Vector3(0,.26,1.05),.024,GILT)
	if s<0.:
		_hoop(Vector3(0,.25,1.05),X*.116,Y*.161,.022,SILVER)
		_blade(Vector3(0,.04,1.06),Vector3(0,.41,1.06),X*.093,Z*.084,FROST,.9)

func _spires(s: float, raised: bool) -> void:
	var lift := 1. if raised else .39
	var origin := Vector3(2.2*s,.54,-.22)
	var point := Vector3(2.9*s,.58+1.91*lift,-.47)
	var root := Vector3(1.38*s,.75,-.53)
	var crest := Vector3(1.76*s,.93+2.42*lift,-.86)
	# The ribs of the two outer pinnacles meet in an open lancet.
	_blade(origin-X*s*.26,point,X*.235,Z*.16,BLUE)
	_blade(origin+Z*.13,point,X*.088,Z*.092,BRIGHT)
	_blade(root,crest,X*.33,Z*.23,BLUE)
	_blade(root+Z*.22,crest+Z*.024,X*.205,Z*.126,SILVER)
	_blade(root+Z*.33,crest+Z*.081,X*.084,Z*.078,FROST,.68)
	for flip:float in [-1.,1.]:
		var shoulder := crest.lerp(root,.36)+Vector3(s*.46*flip,0,.19)
		_arch(root+Z*.21,shoulder,crest,.046,BRIGHT)
		_arch(root,shoulder+X*.16*flip,crest-Y*.37*lift,.023,GILT)
	var axis := root.lerp(crest,.51)+Z*.35
	_hoop(axis,X*.207,V*.265,.035,GILT)
	_blade(axis-V*.22,axis+V*.26,X*.142,N*.135,GLASS,.94)
	_arch(origin,origin+Vector3(-.25*s,1.11*lift,.24),crest-Y*.18,.092,SILVER)
	_arch(origin+Z*.25,point.lerp(crest,.53)+Y*.29*lift,point,.042,BRIGHT)
	_arch(root,origin+Y*.19,point,.057,GILT)
	var base := Vector3(.73*s,.47,.71)
	var fork := Vector3(1.51*s,1.48*lift+.37,.19)
	_arch(base,Vector3(1.74*s,.37,.31),fork,.072,BRIGHT)
	_arch(base,Vector3(.62*s,1.1*lift,.44),fork,.042,GILT)
	for i in 5:
		var t := i/4.
		var heel := Vector3(s*(1.28+t*.92),.54,.56-t*.51)
		var length := lift*(.67+.26*cos(4.4*i))+ .31
		_blade(heel-Y*.28,heel+Vector3(s*(.19+t*.37),length,-.17),X*.152,Z*.108,FROST,.44)
	# Tear-shaped drop suspended from the last arch.
	if raised:
		var ring := point+Vector3(-.17*s,-.51,.19)
		_arch(point,point+Vector3(-.2*s,-.02,.15),ring,.017,GILT)
		_hoop(ring,X*.074,V*.122,.018,SILVER,12)
		_blade(ring-V*.41,ring+V*.026,X*.086,N*.081,WHITE,.76)

func _rose(s: float, raised: bool) -> void:
	# Leave the top split even at full strength. Each of the two halves
	# is a separate fan of tracery rather than a solid disc.
	var stop := 3.06 if raised else 1.36
	for r in [.81,.965,1.07]:
		var arc := PackedVector3Array()
		for i in 25:
			var a := lerpf(.015,stop,i/24.)
			arc.append(SEAT+(X*(s*sin(a))-V*cos(a))*r)
		_tool._wire(arc,.048 if r==.965 else .022,BRIGHT if r==.965 else GILT)
	for i in (9 if raised else 4):
		var angle := (i+.5)*PI/9.
		var ray := X*(s*sin(angle))-V*cos(angle)
		var arc := X*(s*cos(angle))+V*sin(angle)
		var center := SEAT+ray*.896+N*.054
		var radius := .24 if i%2==0 else .116
		_blade(center-ray*.147,center+ray*(radius+.18),arc*.114,N*.075,SILVER)
		_blade(center+N*.068,center+ray*radius+N*.062,arc*.049,N*.034,WHITE,.89)
		_arch(center-arc*.162,center-ray*.369,center+arc*.162,.021,GILT)
		if i>=5:
			var finial := center+ray*(.49 if i%2==0 else .27)
			_blade(center,finial,arc*.083,N*.056,BRIGHT)

func _gem(age: int) -> void:
	# The lobes are deliberately uneven. A luminous fracture separates
	# the two interlocked clusters along the axis of the ice.
	var size := [.57,.87,1.][age] as float
	var toe := -V*.73*size
	for s: float in [-1.,1.]:
		var top := (X*s*.29+V*(.68 if s<0. else .52))*size
		_blade(toe+X*.05*s,top,X*.303*size,N*.261*size,GLASS,.89)
		_blade(toe.lerp(top,.22)+N*.199*size,top+N*.079*size,X*.206*size,N*.096*size,FROST,.88)
		_blade(toe+X*.115*s*size,(X*.536*s+V*.319)*size,X*.128*size,N*.092*size,WHITE,.81)
	_blade(toe+N*.11,V*.35*size+N*.29*size,X*.095*size,N*.091*size,WHITE,1.)
