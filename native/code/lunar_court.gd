extends Node3D
# The Hollow Crown and Throne of the Moon share a coastline. All fittings
# are scoped to one stage, including the local copy of each culled batch.
const Metal = preload("res://code/lunar_metalwork.gd")
const Crown = preload("res://code/hollow_regalia.gd")
const SEAT_X := 2.19
const SPAN := 5.376
var game
var raid: bool
var plank: ShaderMaterial
var lens: ShaderMaterial
var sea: ShaderMaterial
var crown: Node3D
var dial: MeshInstance3D
var beacons: Array[MeshInstance3D] = []
var lanterns: Array[OmniLight3D] = []
var rim_light: OmniLight3D
var ribs: Array[Node3D] = []
var elapsed:=0.
var previous:=0.
var surge:=0.
var fallen:=0.
var procession:ShaderMaterial

func install(realm) -> void:
	game=realm
	raid=game.site==14
	name="LunarCourt"
	var stage: Node3D=game.world.stage
	stage.add_child(self)
	previous=game.clock
	# Keep the entire walkable region and all combat axes intact.
	_clear_bay(stage)
	_inlay(stage)
	_light(stage)
	_gallery()
	procession=preload("res://code/lunar_procession.gd").new().install(self,raid)

func _clear_bay(stage:Node3D) -> void:
	# The stars court's five hanging cloths are separate meshes. Their
	# crossbars and ferrules share geometry with its columns.
	var stars:bool=game.world.stage_asset=="stars"
	if stars:
		for mesh:MeshInstance3D in stage.find_children("*","MeshInstance3D",true,false):
			var bounds:=mesh.global_transform*mesh.get_aabb()
			if bounds.position.z< -5. and bounds.position.y>1. and bounds.size.y<2.25:
				mesh.hide()
	for batch:MultiMeshInstance3D in stage.find_children("*","MultiMeshInstance3D",true,false):
		if not batch.has_meta("instance_buffer"):continue
		var src:=batch.multimesh
		var data: PackedFloat32Array=batch.get_meta("instance_buffer")
		var stride:=16 if src.use_colors else 12
		var kept:=PackedFloat32Array()
		var start:=0
		for i in range(0,data.size(),stride):
			var x:=data[i+3]
			var y:=data[i+7]
			var z:=data[i+11]
			var brass:=(absf(y-.009)<.0002 or absf(y-.014)<.0002) and x*x+z*z<13.33
			var seat:=y>.06 and z< -5.33 and z> -9.7 and absf(x-SEAT_X)<3.66
			var hanging:=stars and z< -5. and absf(y-3.227)<.002
			var ice:bool=raid and game.world.stage_asset=="eclipse" and z< -5. and batch.name==&"Joint10" and y<3.27
			if not brass and not seat and not hanging and not ice:continue
			if start<i:kept.append_array(data.slice(start,i))
			start=i+stride
		if start==0:continue
		kept.append_array(data.slice(start))
		if kept.is_empty():
			batch.hide()
			continue
		var local:=MultiMesh.new()
		local.transform_format=src.transform_format
		local.use_colors=src.use_colors
		local.mesh=src.mesh
		local.instance_count=floori(float(kept.size())/stride)
		local.buffer=kept
		local.custom_aabb=src.custom_aabb
		batch.multimesh=local

func _inlay(stage:Node3D) -> void:
	var floor_panel:=stage.get_node("Joint0/Joint1/Joint2") as MeshInstance3D
	plank=ShaderMaterial.new()
	plank.shader=preload("res://code/lunar_mosaic.gdshader")
	plank.set_shader_parameter("slate",preload("res://art/slate.webp"))
	plank.set_shader_parameter("detail",preload("res://art/etching.webp"))
	plank.set_shader_parameter("normal_rock",preload("res://art/ossuary_limestone_normal.png"))
	plank.set_shader_parameter("raid",raid)
	plank.set_shader_parameter("phase",1.)
	floor_panel.material_override=plank
	sea=ShaderMaterial.new()
	sea.shader=preload("res://code/lunar_sea.gdshader")
	sea.set_shader_parameter("slate",preload("res://art/slate.webp"))
	sea.set_shader_parameter("depth",1.)
	game.world.water.material_override=sea

func _lamp(pos:Vector3,color:Color,power:float,radius:float) -> OmniLight3D:
	var light:=OmniLight3D.new()
	light.position=pos
	light.light_color=color
	light.light_energy=power
	light.omni_range=radius
	light.omni_attenuation=1.5
	light.light_volumetric_fog_energy=.19
	light.shadow_enabled=false
	add_child(light)
	return light

func _light(stage:Node3D) -> void:
	var world=game.world
	for light:OmniLight3D in stage.find_children("*","OmniLight3D",true,false):
		light.light_color=Color("#86c2e6")
		light.light_energy*=.61
	world.moon.rotation_degrees=Vector3(-39,-39,0) if raid else Vector3(-48,-34,0)
	world.moon.light_energy=1.23 if raid else 1.82
	world.moon.light_color=Color("#b8c6f3") if raid else Color("#bcdaee")
	world.environment_node.environment.ambient_light_energy=.49 if raid else .57
	world.environment_node.environment.ambient_light_color=Color("#8997c1") if raid else Color("#98bade")
	world.sky_light.light_color=Color("#a1dfda") if not raid else Color("#81dfd2")
	rim_light=_lamp(Vector3(4.,3.2,-2.8),Color("#77d7ce") if raid else Color("#a8ccfa"),2.8,5.7)
	rim_light.omni_attenuation=1.05
	rim_light.light_specular=.73
	lanterns.append(_lamp(Vector3(SEAT_X,1.79,-5.88),Color("#70c9f4") if raid else Color("#80dfdb"),4.6,6.6))
	for side in [-1.,1.]:
		lanterns.append(_lamp(Vector3(side*10.7,.89,-4.62),Color("#66e4bf"),2.1,5.7))
		_lamp(Vector3(side*5.45,.88,7.44),Color("#64c1d9"),1.65,4.2)
	if raid:
		_lamp(Vector3(-3.6,.67,-5.7),Color("#4de9b8"),4.7,6.7)
		_lamp(Vector3(4.,.69,6.88),Color("#51cfb6"),5.5,6.3)

func _gallery() -> void:
	var bay:=Node3D.new()
	bay.name="HighSeat"
	add_child(bay)
	bay.position=Vector3(SEAT_X,.002,-6.69)
	bay.rotation.y=-.095
	bay.scale=Vector3.ONE*.905
	Metal.mount(bay,"Seat")
	if raid:
		var frame:=Node3D.new()
		frame.name="LunarEngine"
		bay.add_child(frame)
		frame.position=Vector3(0,1.91,-.08)
		frame.rotation.x=-.76
		Metal.mount(frame,"Meridian")
		dial=Metal.mount(frame,"Calendar")
		dial.position.z=.087
		var disk:=MeshInstance3D.new()
		disk.name="Eclipse"
		var screen:=QuadMesh.new()
		screen.size=Vector2.ONE*3.
		disk.mesh=screen
		lens=ShaderMaterial.new()
		lens.shader=preload("res://code/lunar_occlusion.gdshader")
		lens.set_shader_parameter("lunar_stone",preload("res://art/slate.webp"))
		lens.set_shader_parameter("phase",1.)
		disk.material_override=lens
		disk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frame.add_child(disk)
	else:
		crown=Crown.new()
		crown.name="HollowCrown"
		bay.add_child(crown)
		crown.position.y=.274
		crown.forge(2)
	for side:float in [-1.,1.]:
		for i in [1,2]:
			var light:=Metal.mount(self,"Beacon")
			var x:float=side*SPAN*i
			light.position=Vector3(x,.025,-6.49+.12*absf(x))
			light.scale=Vector3.ONE*(.57 if i==1 else .77)
			beacons.append(light)
			var toe:=Metal.mount(self,"Beacon")
			toe.position=Vector3(x,.039,8.04-.045*absf(x))
			toe.scale=Vector3.ONE*(.26 if i==1 else .38)
			beacons.append(toe)
		for j in [0,1]:
			var arc:=Metal.mount(self,"Undertide")
			var x:float=side*SPAN*(1.5+j)
			arc.position=Vector3(x,.26,-7.2+.12*absf(x))
			arc.rotation.y=-.12*side
			if not raid:arc.scale=Vector3(1.,.72,1.)
			ribs.append(arc)
	# Only the central pearl stays luminous during the eclipse.
	for i in 3:
		var seed:=Metal.mount(bay,"Beacon")
		seed.scale=Vector3.ONE*.15
		seed.position=Vector3((i-1)*.52,.083,1.29)
		if not raid or i==1:
			_lamp(bay.to_global(seed.position)+Vector3(0,.35,.14),Color("#77e5d4"),.59,1.13)
			beacons.append(seed)
		else:seed.visible=false

func _process(_delta:float) -> void:
	# Use the simulation clock so the glass and gears hold still in menus.
	var dt:=clampf(game.clock-previous,0.,.1)
	previous=game.clock
	if dt==0. or game.hp<=0.:return
	elapsed+=dt
	var threat:=0.
	var living:=false
	for enemy in game.enemies:
		if enemy.hp<=0.:continue
		living=true
		if enemy.boss and rim_light:
			if enemy.phase>0:threat=.26
			rim_light.position=enemy.node.position+Vector3(-1.06,3.54,-1.62)
			rim_light.light_energy=2.9+surge*2.7
	if rim_light:rim_light.visible=living
	for mark in game.hazards:
		if mark.e.hp<=0.:continue
		var progress:=clampf(1.-mark.left/maxf(.01,mark.max),0.,1.)
		threat=maxf(threat,progress*(1. if mark.e.boss else .57))
	surge=lerpf(surge,threat,1.-exp(-dt*12.))
	fallen=move_toward(fallen,0. if living else 1.,dt*1.35)
	var state:=Vector3(surge,fallen,elapsed)
	plank.set_shader_parameter("response",state)
	procession.set_shader_parameter("tide",state)
	sea.set_shader_parameter("response",state)
	if raid:
		dial.rotation.z+=dt*(.036+.41*surge)*(1.-fallen)
		dial.set_instance_shader_parameter("tide",state)
		lens.set_shader_parameter("response",state)
	else:
		crown.respond(surge,fallen,elapsed)
	for part in beacons:part.set_instance_shader_parameter("tide",state)
	for i in ribs.size():
		var offset:=elapsed*.57+2.13*i
		ribs[i].position.y=.32+.12*sin(offset)+.28*surge
		ribs[i].rotation.z=.085*sin(offset-.7) + (.34 if raid else 0.)*(-1. if i%2 else 1.)
	for i in lanterns.size():
		lanterns[i].light_energy=(3.9 if i==0 else 2.1)*(1.+surge*.52-.71*fallen)
