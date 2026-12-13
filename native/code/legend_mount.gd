extends Node3D
const Hart=preload("res://code/rimewood_hart.gd")
const FINISH=preload("res://code/legend_finish.gdshader")
const SADDLE=preload("res://code/legend_saddle.gd")
const FAMILIES=[preload("res://code/legend_cats.gd"),preload("res://code/legend_wings.gd"),preload("res://code/legend_turtles.gd"),preload("res://code/legend_tides.gd"),preload("res://code/legend_relics.gd"),preload("res://code/legend_leviathan.gd"),
	preload("res://code/legend_cathedral.gd"),preload("res://code/legend_fenwarden.gd"),
	preload("res://code/solstice_ray.gd"),Hart]
static var _cache:={}
static var _paints:={}
static var _sails:={}
var _joints:={}
var _id:int
var _speed:=0.
var _air:=0.
var _bank:=0.
var _clock:=0.
var _beat:=0.
var _flight:=0.
var _wing_phase:=0.
var _controlled:=false

static func dress(figure:Node3D,id:int,style:int) -> void:
	var chest:=figure.get_node("Joint0/Joint1")
	var legend:=chest.get_node_or_null("Legend")
	if legend==null:
		for piece:MeshInstance3D in chest.find_children("*","MeshInstance3D",true,false):piece.hide()
		legend=new()
		legend.name="Legend"
		chest.add_child(legend)
		legend.call("_build",id)
	legend.call("_livery",style)

func _build(id:int) -> void:
	_id=id
	if not _cache.has(id):
		var family:=0 if id<12 else 1 if id<19 else 2 if id<22 else 3 if id<26 else 4 if id<30 else 5 if id<33 else 6+(id-33)
		var maker=FAMILIES[family].new()
		maker.sculpt(id)
		SADDLE.fit(maker,id)
		# Keep one row across the five legendary pages for return trips.
		if _cache.size()>=5:_cache.erase(_cache.keys()[0])
		_cache[id]=maker.finish()
	for key in _cache[id]:
		var pair:Array=_cache[id][key]
		var mesh:=MeshInstance3D.new()
		mesh.name=key
		mesh.mesh=pair[0]
		mesh.position=pair[1]
		if key.begins_with("leg_") and id in [12,13,14,15,16]:
			# Raise the socket by exactly the increase in segment length.
			# Broad load-bearing knuckles retain their full spread in a dive.
			mesh.scale=Vector3(1.55,1.14,1.48)
			mesh.position.y*=mesh.scale.y
		mesh.set_meta("rest",mesh.position)
		mesh.extra_cull_margin=.2
		if key.begins_with("sail_"):
			# The flexible skin and the rigid spars have the same bind origin.
			_joints[key.replace("sail_", "wing_")].add_child(mesh)
			mesh.position=Vector3.ZERO
		else:
			add_child(mesh)
			mesh.set_instance_shader_parameter("species",float(id))
		_joints[key]=mesh

func _livery(style:int) -> void:
	if not _paints.has(style):
		var paint:=ShaderMaterial.new()
		paint.shader=FINISH
		paint.set_shader_parameter("amber",preload("res://art/tidegarden.png"))
		paint.set_shader_parameter("livery",style)
		paint.set_shader_parameter("silk",preload("res://art/membrane.webp"))
		paint.set_shader_parameter("vellum",preload("res://art/etching.webp"))
		paint.set_shader_parameter("hide",preload("res://art/scales.webp"))
		paint.set_shader_parameter("fleece",preload("res://art/wool.webp"))
		paint.set_shader_parameter("patina",preload("res://art/ossuary_limestone.webp"))
		paint.set_shader_parameter("slate",preload("res://art/slate_scales.png"))
		_paints[style]=paint
	for key:String in _joints:
		var node:MeshInstance3D=_joints[key]
		if not key.begins_with("sail_"):
			node.material_override=_paints[style]
			continue
		var index:=_id*4+style
		if not _sails.has(index):
			var film:=ShaderMaterial.new()
			match _id:
				33:film.shader=preload("res://code/cathedral_glass.gdshader")
				35:film.shader=preload("res://code/solstice_glass.gdshader")
				_:film.shader=preload("res://code/ivory_sail.gdshader")
			film.set_shader_parameter("tissue",preload("res://art/membrane.webp"))
			film.set_shader_parameter("livery",style)
			if _id not in [33,35]:
				film.set_shader_parameter("moon_silk",true)
				film.set_shader_parameter("legend",_id)
			_sails[index]=film
		node.material_override=_sails[index]

# Preserve an airborne purchase pose on the first frame after rebuilding.
var glide:=0.

func settle_aloft(fraction:float) -> void:
	_air=fraction
	_flight=fraction
	for joint:MeshInstance3D in _joints.values():
		if joint.name.begins_with("sail_"):continue
		joint.set_instance_shader_parameter("aloft",fraction)
	_process(.0)

func motion(pace:float,flight:float,bank:float,phase:float=-1.) -> void:
	_speed=pace
	_air=flight
	_bank=bank
	_controlled=phase>=0.
	if _controlled:_wing_phase=phase

func _process(dt:float) -> void:
	_clock=fmod(_clock+dt,TAU*100.)
	var swim:=_id in [22,23,24,25,29,30,33,35]
	var heavy:=_id in [9,10,11,19,20,21,26,34]
	var great:=_id>=12 and _id<=16 and is_inside_tree() and global_basis.x.length()>4.
	var cadence:=(.42 if great else 1.)*(1.9+_speed*(7.2 if heavy else 10.1))
	if _id==36:cadence=2.4+14.*_speed
	_beat=fmod(_beat+dt*cadence,TAU)
	var old:=_flight
	_flight=lerpf(_flight,_air,1.-exp(-8.*dt))
	if absf(_flight-_air)<.0001:_flight=_air
	var wing:=_clock*(4.4 if swim else 7.1 if _id in [17,18,28,31] else 5.3)
	if _controlled and _id in [12,13,14,15,16,17,18,28]:wing=_wing_phase
	var level:=Transform3D.IDENTITY
	if _id==36 and _controlled and _air<1.:
		# Undo only the animated mount's bank, pitch and heave. The player's
		# navigation pivot, including its altitude, stays outside this chain.
		var chest:=get_parent_node_3d()
		var base:=chest.get_parent_node_3d()
		var rig:Transform3D=base.get_parent_node_3d().transform*base.transform*chest.transform*transform
		level=rig.affine_inverse().scaled_local(Vector3.ONE*rig.basis.y.length())
	for key:String in _joints:
		if key.begins_with("sail_"):continue
		var node:MeshInstance3D=_joints[key]
		if absf(_flight-old)>.0001 or (old!=_air and absf(_flight-_air)<.0001):
			node.set_instance_shader_parameter("aloft",_flight)
		var side:float=-1. if key.contains("_l") else 1.
		if _id==35 and key.begins_with("wing_"):
			var swell:=_clock*2.15
			var lift:=.05+(.09+.17*_flight)*(1.-.7*glide)*sin(swell)-.025*cos(2.*swell)
			node.rotation=Vector3(.035*cos(swell),side*.035*cos(swell),side*lift-.08*_bank)
		elif _id==35 and key=="tail":
			node.rotation=Vector3(.054*cos(_clock*1.9)+.039*_flight,.118*sin(_clock*1.73)-.25*_bank,.025*sin(_clock))
		elif key.begins_with("leg_"):
			var fore:=key.ends_with("f")
			var wave:=_beat+(PI if (side<0.)==fore else 0.)
			if key.ends_with("m"):wave+=PI
			var stride:=(.36 if heavy else .52)*_speed
			var tuck:=(.71 if fore else .89)+.068*sin(wing+side)
			if _controlled and _id>=12 and _id<=16:tuck+=.29+.17*glide+.04*side*_bank
			if _id==36:
				var limb:=key.right(2)
				Hart.stride(node,_joints["shin_"+limb],_joints["hoof_"+limb],
					level,fore,wave,_speed,_air,tuck)
				continue
			if _id==29:
				node.rotation=Vector3(.17*sin(_clock*1.61+node.position.z*5.),0,.15*cos(_clock*2.4+side))
			else:
				var swing:=sin(wave)*stride
				var splayed:=_id in [19,20,21,28]
				var pitch:=.0 if splayed else swing
				node.rotation=Vector3(lerpf(pitch,tuck,_flight),side*swing*(1.-_flight) if splayed else .0,.0)
				var lift:=.091*maxf(0.,cos(wave))*_speed
				# The longest toes on the front paws rotate below the foot before mid-swing.
				if not splayed:
					var reach:=.547 if _id in [9,10,11] else .507 if _id==8 else .392
					if not fore:reach-=.143
					var clearance:=.021
					if _id>=12 and _id<=18:
						reach=.492 if _id in [15,17,18] else .388
						clearance=.001
					lift=maxf(lift,reach*sin(pitch)-_cache_pivot(key).y*(1.-cos(pitch))-clearance)
				if _id==34:
					# Keep the rear edge of each hoof level with the ground on the return stroke.
					var extent:=maxf(.146*sin(pitch),-.042*sin(pitch)) if fore else maxf(.119*sin(pitch),-.069*sin(pitch))
					lift=maxf(.091*maxf(0.,cos(wave))*_speed,extent-_cache_pivot(key).y*(1.-cos(pitch)))
				node.position.y=_cache_pivot(key).y+lift*(1.-_flight)
				if _id in [12,13,14,15,16]:
					# The fold eases out a few frames later than the landing.
					var claw:=(.492 if _id==15 else .388)*node.scale.z
					node.position.y=maxf(node.position.y,_cache_pivot(key).y*cos(node.rotation.x)+claw*sin(node.rotation.x)-.001)
		elif key.begins_with("wing_"):
			var flap:=sin(wing)+.21*sin(2.*wing+.4)
			var spread:=.084 if _id==25 else .15 if swim else .54 if _id!=28 else .76
			node.rotation=Vector3(.072*cos(wing)*_flight,side*(.091*_flight*cos(wing)+.21*glide),side*(.04*sin(1.7*_clock)+spread*flap*(1.-.82*glide)*maxf(.42 if swim else .0,_flight))-.34*_bank)
		elif key=="neck" and _id==34:
			node.rotation=Vector3(.013*sin(_clock*1.52)+.019*sin(_beat)*_speed,.024*sin(_clock*.73)-.09*_bank,0.)
		elif key=="tail":
			node.rotation=Vector3(.057*cos(_clock*2.65)+.086*_flight,.11*sin(_clock*1.82)+.168*_speed*sin(_beat*.5)-_bank,.033*sin(_clock*1.7))
			if _controlled and _id>=12 and _id<=16:node.rotation*=1.-.78*_flight
		elif key=="halo":
			node.rotation.y=.42*_clock
		elif key=="body":
			node.scale.y=1.+.006*sin(_clock*1.87+_id)

func _cache_pivot(key:String) -> Vector3:
	return _joints[key].get_meta("rest")



