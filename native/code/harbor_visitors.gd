extends Node3D

# The ordinary inspectable cast keep their original nodes and keepsakes.
# Each circuit starts and ends at a familiar spot. Pauses happen on arrival,
# never at an arbitrary point in a stride.
const TABLE := Vector3(9.35,0.,5.24)
const SEATS := [7,5,1,9]
const SPOTS := [Vector3(8.20,0.,5.06),Vector3(10.50,0.,5.42),
		Vector3(-10.31,0.,-.66),Vector3(-11.74,0.,.66)]
const WAYPOINTS:=[
	[[-8.2,-1.28],[-5.65,-2.16],[-1.95,-1.38],[.32,.19],[-2.65,1.05]], # Aveline, shoreline
	[[-8.28,-.43],[-6.74,2.52],[-9.14,3.54],[-11.47,2.29]], # Corven, doorways
	[[8.55,-1.87],[5.3,-1.56],[4.4,.64],[7.38,1.52]], # Miriel, east lookout
	[[12.93,6.37],[11.96,6.65],[11.83,2.68],[13.31,1.56]], # Theon, tide gauge
	[[-.15,1.74],[1.84,2.74],[4.75,2.58],[4.53,.39],[1.92,.17]], # Isolde, library
	[[9.92,6.65],[6.02,6.74],[4.87,5.17],[6.1,3.75],[9.95,3.58]], # Silas, market
	[[-8.32,6.44],[-5.26,4.35],[-5.79,1.96],[-8.97,1.53],[-12.56,3.79]], # Lirien, echoes
	[[7.28,3.03],[5.43,1.59],[2.67,1.58],[2.22,4.31],[5.51,5.28]], # Edran, maps
	[[3.64,-2.02],[1.25,-.61],[2.46,2.38],[5.81,2.24],[8.65,.33]], # Yvaine, orchards
	[[-13.55,1.8],[-12.71,4.48],[-10.3,5.96],[-8.19,3.04],[-9.48,1.77]], # Rowan, carpentry
	[[-12.93,5.37],[-8.62,5.04],[-5.53,5.72],[-4.32,3.11],[-8.75,2.22]], # Veyra, clocks
	[[.07,1.81],[-1.93,2.82],[-4.79,2.63],[-4.46,.32],[-1.84,.12]] # Berenice, library
]
const PACES:=[.81,.95,.77,.84,.97,1.14,1.02,1.29,1.06,.88,1.31,1.08]
var _host:WeakRef
var _days:Array[Dictionary]=[]
var _rng:=RandomNumberGenerator.new()
static var shell: ArrayMesh
static var offering: ArrayMesh
var guests: Array[Dictionary] = []
var clock := 0.
var lens: MeshInstance3D
var fragment: MeshInstance3D

func seat(roster: Array) -> void:
	name="Crossroads"
	for i in SEATS.size():
		var guest: Dictionary=roster[SEATS[i]]
		var actor: Node3D=guest.node
		var forward: Vector3=SPOTS[i^1]-SPOTS[i]
		actor.position=SPOTS[i]
		actor.rotation.y=atan2(forward.x,forward.z)
		guest.social=true
		guests.append(guest)
	if not shell:shell=_make_shell()
	if not offering:offering=_make_fragment()
	position=TABLE
	lens=_piece("FloatingTable",shell)
	fragment=_piece("Wayglass",offering)
	var bounce:=OmniLight3D.new()
	bounce.light_color=Color("#83e7d8")
	bounce.light_energy=.78
	bounce.omni_range=1.84
	bounce.light_volumetric_fog_energy=.22
	bounce.shadow_enabled=false
	fragment.add_child(bounce)
	advance(0.)

# Called after the two students have taken their places at the College.
func bind_town(game)->void:
	if not _days.is_empty() or game.travelers.size()<WAYPOINTS.size():return
	_host=weakref(game)
	_rng.randomize()
	for id in WAYPOINTS.size():
		var a:Dictionary=game.travelers[id]
		a.social=true
		a.available=true
		var start:Vector3=a.node.position
		var course:=PackedVector3Array([start])
		for p in WAYPOINTS[id]:
			course.append(Vector3(p[0],0.,p[1])+(start if id in [4,11] else Vector3.ZERO))
		a.home=start
		a.goal=start
		var delay:=_rng.randf_range(.62,3.8)
		if id in SEATS:delay=1.65 if id in [5,7] else 5.4
		_days.append({"who":a,"path":course,"index":0,"dir":1,"id":id,"wait":delay,
			"pace":PACES[id],"stuck":0.,"last":INF,"yaw":a.node.rotation.y,"avoid":Vector3.ZERO})

func _plan(day:Dictionary)->void:
	var a:Dictionary=day.who
	var course:PackedVector3Array=day.path
	if day.index==0:
		if _rng.randf()<.49:day.dir=-day.dir
		day.pace=PACES[day.id]*_rng.randf_range(.91,1.08)
	day.index=posmod(day.index+day.dir,course.size())
	a.goal=course[day.index]
	day.stuck=.0
	day.last=INF
	day.avoid=Vector3.ZERO

func _follow(game,day:Dictionary,dt:float)->void:
	var a:Dictionary=day.who
	if not is_instance_valid(a.node) or a.get("speaking",false):return
	var body:Node3D=a.node
	var pos:=body.position
	if day.wait>0.:
		day.wait-=dt
		body.rotation.y=rotate_toward(body.rotation.y,day.yaw,dt*(1.15 if a.mount>=0 else 2.85))
		game.move_actor(a,pos,0.,dt)
		if day.wait<=0.:_plan(day)
		return
	var dest:Vector3=a.goal
	var gap:=pos.distance_to(dest)
	var forward:=pos.direction_to(dest)
	var side:=Vector3(-forward.z,0.,forward.x)
	var avoid:=Vector3.ZERO
	var pressure:=Vector3.ZERO
	var blocked:=false
	for neighbor in game.travelers:
		if is_same(a,neighbor) or not is_instance_valid(neighbor.node) or not neighbor.node.visible:continue
		var offset:Vector3=neighbor.node.position-pos
		if offset.length_squared()>7.84:continue
		var width:=1.52 if a.mount>=0 or neighbor.mount>=0 else .92
		var distance:=offset.length()
		if distance<width:
			pressure-=offset.normalized()*smoothstep(width,width*.71,distance)
		if neighbor.node.position.distance_squared_to(dest)<width*width:blocked=true
		var ahead:=forward.dot(offset)
		var cross:=side.dot(offset)
		if ahead<.0 or ahead>minf(2.7,gap+.08) or absf(cross)>width:continue
		var hand:=1. if absf(cross)<.06 else -signf(cross)
		avoid+=side*hand*(width-absf(cross))*1.56*(1.-smoothstep(.75,2.71,ahead))
	day.avoid=day.avoid.lerp(avoid.limit_length(1.46),1.-exp(-7.3*dt))
	var aim:Vector3=(forward+day.avoid).normalized()
	if gap<.105 or blocked and gap<1.38 or day.stuck>2.25:
		var home:bool=day.index==0
		if home or _rng.randf()<.46:
			day.wait=_rng.randf_range(4.5,9.3) if home else _rng.randf_range(1.25,4.23)
			day.yaw=body.rotation.y+_rng.randf_range(-1.3,1.3)
			if home and day.id in [4,11]:day.yaw=PI
			elif home and day.id in [5,7]:day.yaw=atan2(TABLE.x-pos.x,TABLE.z-pos.z)
			a.pace=.0
			game.move_actor(a,pos,0.,dt)
		else:_plan(day)
		return
	if gap<day.last-.017:
		day.stuck=0.
		day.last=gap
	else:day.stuck+=dt
	var facing:=body.basis.z.dot(aim)
	var pace:float=day.pace*lerpf(.18,1.,smoothstep(-.4,.87,facing))
	if facing<-.1:
		body.rotation.y=rotate_toward(body.rotation.y,atan2(aim.x,aim.z),dt*2.7)
	# The table itself is solid scenery. Steer around its rim, even when
	# another walker or a passing rider nudges the course inward.
	var to_table:=TABLE-pos
	if to_table.length_squared()<3.35 and aim.dot(to_table)>.0:
		var right:=Vector3(-aim.z,0.,aim.x)
		aim=(aim+right*(1. if right.dot(to_table)<0. else -1.)*.95).normalized()
	if pressure.dot(aim)<0.:
		aim=(aim+pressure*1.35).normalized()
	game.move_actor(a,pos+aim*gap,pace,dt)

func _piece(title: String, mesh: Mesh) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=title
	part.mesh=mesh
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func advance(dt: float) -> void:
	clock+=dt
	# Let the piece linger in front of one trader, then drift to the other.
	var phase:=clock*TAU/9.6
	var crossing:=smoothstep(-.78,.78,-cos(phase))
	lens.position.y=.90+.033*sin(phase*2.)
	lens.rotation.y=phase*.33
	lens.set_instance_shader_parameter("current",clock)
	fragment.position=Vector3(.58,0.,.092)*(2.*crossing-1.)+Vector3.UP*(1.22+.28*sin(PI*crossing)+.04*sin(phase*3.))
	fragment.rotation=Vector3(.29*sin(phase),phase*1.36,.41*cos(phase))
	if dt<=0. or _host==null:return
	var game=_host.get_ref()
	if not is_instance_valid(game) or not game.town or game.hud.page!="":return
	for day in _days:_follow(game,day,dt)

# Turn a banded rim around a hollow center, with an offset groove
# that catches the light from the shard passing overhead.
static func _make_shell() -> ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path:=[Vector2(.16,-.041),Vector2(.40,-.121),Vector2(.63,-.044),
		Vector2(.68,.023),Vector2(.645,.046),Vector2(.60,.016),Vector2(.55,.024),
		Vector2(.46,-.002),Vector2(.196,.004),Vector2(.16,-.041)]
	var dyes:=[Color("#344457"),Color("#253a53"),Color("#557388"),Color("#b2ccca"),
		Color("#506b83"),Color("#96c2c3"),Color("#344d65"),Color("#1b3049"),Color("#7fa8aa")]
	const STEPS:=72
	for course in path.size()-1:
		tool.set_color(dyes[course])
		for i in STEPS:
			for corner in [0,2,1,1,2,3]:
				var angle:float=TAU*(i+corner%2)/STEPS
				var cut:Vector2=path[course+(corner>>1)]
				var r:=cut.x*(1.+.044*cos(angle*3.)+.017*sin(angle*11.)+.011*sin(angle*25.))
				var rise:=.062*sin(angle*3.+.54)*pow(cut.x/.68,3.)
				tool.add_vertex(Vector3(r*sin(angle),cut.y+rise,r*cos(angle)))
	var material:=ShaderMaterial.new()
	material.shader=preload("res://code/wayglass.gdshader")
	material.set_shader_parameter("mineral",preload("res://art/slate.webp"))
	tool.set_material(material)
	tool.index()
	tool.generate_normals()
	return tool.commit()

static func _make_fragment() -> ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var belt:=[Vector3(-.09,.025,-.03),Vector3(-.04,-.032,.087),
		Vector3(.098,.014,.025),Vector3(.052,-.015,-.076)]
	for i in 4:
		for tip in [Vector3(-.023,.21,.03),Vector3(.04,-.167,-.024)]:
			tool.add_vertex(tip)
			tool.add_vertex(belt[i])
			tool.add_vertex(belt[(i+1)%4])
	var glass:=StandardMaterial3D.new()
	glass.albedo_color=Color("#99cddc")
	glass.emission_enabled=true
	glass.emission=Color("#59cfb6")
	glass.emission_energy_multiplier=.86
	glass.metallic=.28
	glass.roughness=.17
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	tool.set_material(glass)
	tool.generate_normals()
	return tool.commit()
