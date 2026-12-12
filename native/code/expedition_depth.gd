extends Node3D

# These are banks of stone beyond the inherited terrace, not arena walls.
# No colliders, lamps, shadow casters or changes to the shared stage meshes.
const STONE := preload("res://code/expedition_depth.gdshader")
const SPRAY := preload("res://code/expedition_depth_mist.gdshader")
const SLATE := preload("res://art/slate.webp")
const RELIEF := preload("res://art/ossuary_limestone_normal.png")
const TONES := [Color("#445668"),Color("#3a5369"),Color("#3c495e"),
		Color("#354e59"),Color("#2e4a50"),Color("#374359")]
const CUT := [Vector2(-.76,-1.),Vector2(.71,-1.),Vector2(1.,-.7),Vector2(1.,.75),
		Vector2(.68,1.),Vector2(-.75,1.),Vector2(-1.,.74),Vector2(-1.,-.62)]
static var formations := {}
static var vapour: ArrayMesh
var _wind: ShaderMaterial
var _realm: Node
var _rng := RandomNumberGenerator.new()
var _tool: SurfaceTool

func install(game) -> void:
	name = "DrownedPassage"
	_realm = game
	game.world.stage.add_child(self)
	var map := int(game.room().map)
	var district := posmod(game.site*7+game.chamber*5+map,4)
	var stone := ShaderMaterial.new()
	stone.shader = STONE
	stone.set_shader_parameter("slate",SLATE)
	stone.set_shader_parameter("grain",RELIEF)
	stone.set_shader_parameter("undertone",TONES[map])
	stone.set_shader_parameter("salt",1.14 if map in [1,5] else .63)
	# Four distinct, deterministic stretches of coast share the expensive
	# geometry across visits. Per-scene materials never retain actors.
	var coast_id:=district+(4 if game.voyage.active else 0)
	if not formations.has(coast_id):
		formations[coast_id] = _coast(district,game.voyage.active)
	var coast := _place("LostCauseway",formations[coast_id],stone)
	coast.position.z = -.1*float(game.chamber)
	if not vapour:vapour = _streams()
	_wind = ShaderMaterial.new()
	_wind.shader = SPRAY
	_wind.set_shader_parameter("stream",SLATE)
	_wind.set_shader_parameter("tide",.8 if map in [4,5] else .46)
	_wind.set_shader_parameter("phase",float(game.site)*1.21+game.chamber*.76)
	_place("Swell",vapour,_wind)
	_process(0.)

func _process(_delta: float) -> void:
	if _wind and is_instance_valid(_realm):
		_wind.set_shader_parameter("breeze",_realm.clock)

func _place(title: String, mesh: ArrayMesh, finish: ShaderMaterial) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = title
	item.mesh = mesh
	item.material_override = finish
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.extra_cull_margin = .5
	add_child(item)
	return item

func _rand(low: float, high: float) -> float:
	return _rng.randf_range(low,high)

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint: Color) -> void:
	var normal := (d-a).cross(b-a).normalized()
	if normal.is_zero_approx():return
	_tool.set_normal(normal)
	_tool.set_color(paint)
	_tool.add_vertex(a)
	_tool.add_vertex(b)
	_tool.add_vertex(c)
	if c != d:
		_tool.add_vertex(a)
		_tool.add_vertex(c)
		_tool.add_vertex(d)

func _join(first: PackedVector3Array, second: PackedVector3Array, paint: Color) -> void:
	for index in first.size():
		var nxt := (index+1)%first.size()
		_face(first[index],first[nxt],second[nxt],second[index],paint)

func _cap(ring: PackedVector3Array, paint: Color, reverse := false) -> void:
	for i in range(1,ring.size()-1):
		var b := ring[i+int(reverse)]
		var c := ring[i+int(not reverse)]
		_face(ring[0],b,c,c,paint)

# Bedding planes fork apart on one side and meet at the other. The thin
# bands of pale quartz are inset into the actual rock, not painted billboards.
func _crag(base: Vector3, tip: Vector3, width: float, depth: float, yaw: float, ore: bool) -> void:
	var last := PackedVector3Array()
	var x_axis := Vector3(cos(yaw),0.,sin(yaw))*width
	var z_axis := Vector3(-sin(yaw),0.,cos(yaw))*depth
	var roll := _rand(-.18,.18)
	var tilt := _rand(-.095,.095)
	var color := _rand(.24,.89)
	var salt := _rand(.1,.48)
	var cut := PackedVector2Array()
	for p: Vector2 in CUT:
		cut.append(p*_rand(.89,1.08))
	var sections := [Vector2(0.,.61),Vector2(.35,.98),Vector2(.78,.89),
			Vector2(.95,.77),Vector2(1.,.6)]
	if ore:
		sections.insert(2,Vector2(.57,.915))
		sections.insert(3,Vector2(.58,.896))
		sections.insert(4,Vector2(.593,.927))
	for course: Vector2 in sections:
		var ring := PackedVector3Array()
		var at := base.lerp(tip,course.x)+x_axis*.14*sin(course.x*PI)
		for p in cut:
			var wall := (x_axis*p.x+z_axis*p.y)*course.y
			var slip := (roll*p.x+tilt*p.y)*minf(1.7,absf(tip.y-base.y))*.74
			ring.append(at+wall+Vector3.UP*slip)
		if last.is_empty():
			_cap(ring,Color(.16,.0,.0),true)
		else:
			var seam := course.x > .574 and course.x < .59
			_join(last,ring,Color(color,.82 if course.x==1. else salt,.51 if seam else .0))
		last=ring
	_cap(last,Color(color,.69,.0))

func _ashlar(center: Vector3, half: Vector3, lean: float, tone: float) -> void:
	var last := PackedVector3Array()
	var basis := Basis(Vector3.BACK,lean)
	for s: Vector2 in [Vector2(-1.,.953),Vector2(-.84,1.),Vector2(.84,1.),Vector2(1.,.938)]:
		var ring := PackedVector3Array()
		for p: Vector2 in CUT:
			ring.append(center+basis*(Vector3(p.x*s.y,s.x,p.y*s.y)*half))
		if last.is_empty():_cap(ring,Color(.2,.2,0.),true)
		else:_join(last,ring,Color(tone,.92 if s.x==1. else .22,0.))
		last=ring
	_cap(last,Color(tone,.79,0.))

# The aqueduct is interrupted between piers. Each span has separate
# voussoirs, a carved band beneath the cornice and a narrower inner rib.
func _vault(center: Vector3, radius: float, rise: float, first: int,last: int) -> void:
	const COUNT := 21.
	for block in range(first,last):
		var thickness := _rand(.45,.58)
		var tone := _rand(.35,.85)
		var depth := _rand(.61,.72)
		var fracture := .06 if block==last-1 or block==first else .012
		for section: Vector3 in [Vector3(.0,thickness,depth), Vector3(-.2,.069,depth+.093),
				Vector3(.26,.044,depth+.058)]:
			var previous := PackedVector3Array()
			for j in 3:
				var a := PI*(block+lerpf(fracture,1.-fracture,float(j)*.5))/COUNT
				var along := Vector3(cos(a)*rise,-sin(a)*radius,0.).normalized()
				var at := center + Vector3(-cos(a)*radius,sin(a)*rise,.37*cos(a)) + along*section.x
				var ring := PackedVector3Array()
				for p: Vector2 in CUT:
					if section.x==.0:
						ring.append(at+along*section.y*p.x+Vector3.BACK*section.z*p.y)
					else:
						ring.append(at+along*section.y*p.x+Vector3.BACK*(section.z+.09*p.y))
				if j==0:_cap(ring,Color(.32,.08,0.),true)
				else:_join(previous,ring,Color(tone,.13 if section.x==.0 else .92,0.))
				previous=ring
			_cap(previous,Color(.42,.12,0.))

func _pier(foot: Vector3, lean: float) -> void:
	var basis := Basis(Vector3.BACK,lean)
	for i in 7:
		var ledge := i==0 or i==4 or i==6
		var width := 1.12 if ledge else .91
		var at := foot+basis*Vector3(0.,.52*i,.0)
		_ashlar(at,Vector3(width,.258,width*1.14),lean,_rand(.34,.79))
	for side: float in [-1.,1.]:
		for rib in 3:
			var at := foot+basis*Vector3(side*(.76-.12*rib),1.06,1.17+.069*rib)
			_ashlar(at,Vector3(.102,1.99,.138),lean,.71)

func _coast(district: int, passage:bool=false) -> ArrayMesh:
	_rng.seed = 81385+district*113
	_tool=SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Long-distance broken spans. Leave a broad gap on the centerline
	# behind the lunar seat. Distant forms can be glimpsed between them.
	var offset := [-1.4,.74,-.45,1.08][district] as float
	for i in 5:
		var stone := Vector3(-23.+11.5*i+offset,-2.14,-15.65+sin(i*1.37+district)*1.31)
		for n in 5:
			var bottom := stone+Vector3(_rand(-2.2,2.2),.0,_rand(-1.,1.))
			var head := bottom+Vector3(offset+_rand(-2.8,2.8),_rand(3.2,12.3),_rand(-.92,1.1))
			_crag(bottom,head,_rand(.71,1.65),_rand(.7,1.71),_rand(-.5,.5),false)
	var west := Vector3(-11.1+offset,-1.7,-10.07)
	var east := Vector3(10.+offset,-1.7,-10.05)
	for side: float in [-1.,1.]:
		var start := west if side<0. else east
		for i in 2:
			var pos := start+Vector3(10.3*i*side,0.,-.75*i)
			_pier(pos,side*_rand(.021,.095))
			var reach := 4 if i==0 else 6
			for j in reach:
				var foot := pos+Vector3(_rand(-1.21,1.21),-.5,_rand(-.58,.81))
				var extent := _rand(3.2,7.3)
				_crag(foot,foot+Vector3(side*_rand(.4,2.4),extent,-.96),_rand(.27,.69),_rand(.28,.61),_rand(-.54,.22),j==1)
		var center := start+Vector3(5.15*side,2.89,-.375)
		_vault(center,5.15,5.71,0,21 if (district==1 or side>0.) else 8)
		if district!=1 and side<0.:_vault(center,5.15,5.71,15,21)
		_vault(start+Vector3(-5.3*side,2.89,0.),5.3,5.5,0 if side<0. else 14,6 if side<0. else 21)
		# A broken rib of coast turns toward the camera. Keep the high
		# silhouettes seaward of both the walking line and the viewing ray.
		for i in 15:
			var f := i/14.
			var height := lerpf(8.9,1.45,f)+_rand(-.43,.88)
			var foot := Vector3(side*(17.82+.64*sin(7.*f+district)),-2.1,-8.6+f*16.)
			var head := foot+Vector3(side*_rand(.15,2.57),height,.77)
			# The second landing occupies the old western bank.
			if passage and side<0.:
				foot.z-=16.
				head.z-=16.
			_crag(foot,head,_rand(.46,.93),_rand(.53,1.14),_rand(-.41,.63),i%4==0)
		# Suspended shale peeling from the broken arch. Lower shards
		# stay in the sea mist, away from the readable combat silhouettes.
		for j in 3:
			var root := Vector3(side*(6.36+j*2.7),.12+j*1.5,-9.6-j*.68)
			for piece in 5:
				var edge := root+Vector3(side*_rand(-1.,1.),_rand(-.7,.67),_rand(-.39,.38))
				_crag(edge,edge+Vector3(side*_rand(.16,.59),_rand(.33,1.43),-.16),
						_rand(.08,.27),_rand(.08,.41),_rand(-.9,.7),piece==2)
	# The near edge catches the last layer of fallen stone. No part of it
	# reaches above the toes of a character on the southern walk limit.
	for i in 18:
		var x := _rand(-15.9,15.9)
		var foot := Vector3(x,-1.74,9.-absf(x)*.04)
		var crest := _rand(-1.11,.07)
		for n in 4:
			var toe := foot+Vector3(_rand(-.49,.49),0.,_rand(-.19,.47))
			_crag(toe,Vector3(toe.x+_rand(-.39,.39),crest-.11*n,toe.z-.1),
					_rand(.17,.48),_rand(.17,.39),_rand(-1.,1.),false)
	var result := _tool.commit()
	_tool=null
	return result

func _streams() -> ArrayMesh:
	var mist := SurfaceTool.new()
	mist.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for ribbon in [
		[Vector3(-26.,.51,-12.1),Vector3(44.,.12,1.3),3.64],
		[Vector3(-21.,1.08,-9.43),Vector3(22.,.68,.67),2.48],
		[Vector3(3.,.07,-8.1),Vector3(27.,1.1,-.28),2.73],
		[Vector3(-26.,.64,-8.5),Vector3(17.,.12,.51),1.58],
		[Vector3(-18.2,-.26,-10.1),Vector3(1.,.27,19.),1.81],
		[Vector3(17.3,.16,-11.),Vector3(.47,-.28,19.),2.2],
		[Vector3(-18.,-.66,9.5),Vector3(27.,0.,.03),1.08],
		[Vector3(-1.,-.78,9.4),Vector3(21.,0.,-.43),.91]]:
		var seed := index*.113
		var height: float = ribbon[2]
		for i in 49:
			var u := float(i)/48.
			var p:Vector3 = ribbon[0]+ribbon[1]*u
			p.z+=sin(seed+u*6.28)*.43
			for y: float in [0.,1.]:
				mist.set_uv(Vector2(u,y))
				mist.set_uv2(Vector2(seed,height))
				mist.add_vertex(p+Vector3(0.,.89,-.61)*(y-.5)*height)
			if i>0:
				for vertex in [index-2,index-1,index,index,index-1,index+1]:mist.add_index(vertex)
			index+=2
	return mist.commit()
