extends "res://code/drowned_king.gd"

# A sea wyrm built on the pressure rig used by the aerial pass. The tip
# of the closed jaw stays on the effect socket as the animator banks.
const MOUTH:=Vector3(0.,1.51,1.89)
const SCALE:=.82
const PITCH:=-.425
static var flight_rig:Array[ArrayMesh]=[]
static var pearl:ShaderMaterial
static var silk:ShaderMaterial
var head:=false
var sockets:=Transform3D.IDENTITY
var tilt:=Basis(Vector3.RIGHT,PITCH)

static func airborne(figure:Node3D)->void:
	var chest:=figure.get_node("Joint0/Joint1")
	if flight_rig.is_empty():new()._bake()
	for slot in ["Joint2","Joint9"]:chest.get_node(slot).hide()
	for i in 3:
		var shell:=chest.get_node(SOCKETS[i]) as MeshInstance3D
		shell.mesh=flight_rig[i]
		shell.extra_cull_margin=.32
		shell.set_surface_override_material(0,pearl)
		shell.set_surface_override_material(1,silk)
	for path in preload("res://code/ivory_talons.gd").LEGS:
		chest.get_node(path).material_override=pearl
	preload("res://code/ivory_talons.gd").fit(chest)
	if not chest.has_node("OldWatch"):
		preload("res://code/old_watch.gd").new().bind(chest)
	chest.get_node("Joint16").set_instance_shader_parameter("limb",2.)

func _bake()->void:
	_tints(1)
	var axes:=tilt.scaled(Vector3.ONE*SCALE)
	var socket:=_p(1310.,452.,0.)
	sockets=Transform3D(axes,MOUTH-axes*socket)
	pearl=bones[1].duplicate()
	pearl.set_shader_parameter("skull_shift",sockets*SKULL_SHIFT)
	pearl.set_shader_parameter("unfold",axes.inverse())
	silk=veins[1].duplicate()
	for i in 3:
		solid.clear()
		sails.clear()
		solid_count=0
		sail_count=0
		solid.begin(Mesh.PRIMITIVE_TRIANGLES)
		solid.set_material(pearl)
		sails.begin(Mesh.PRIMITIVE_TRIANGLES)
		sails.set_material(silk)
		_short_reach=(i==0)
		if i==0:_body()
		else:_wing(-1. if i==1 else 1.)
		solid.generate_tangents()
		var shell:=solid.commit()
		sails.commit(shell)
		flight_rig.append(shell)

func _cranium()->void:
	head=true
	_face()
	head=false

func _rest(p:Vector3)->Vector3:
	if head:return sockets*p
	return super._rest(p)

func _vertex(p:Vector3,n:Vector3,color:Color,uv:Vector2,kind:int,flex:=.0)->void:
	super._vertex(p,tilt*n if head else n,color,uv,kind,flex)
