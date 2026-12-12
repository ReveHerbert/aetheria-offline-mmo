extends Node

# Mirror the baked hinge phase onto the flexible trailing edge. Only the
# branchial covers and free lobes move relative to the chest. Neither the
# saddle datum nor the locomotion pivot is ever written by this node.
var anim:AnimationPlayer
var beast:Node3D
var chest:Node3D
var parts:Array[MeshInstance3D]=[]
var flow:=Vector4.ZERO
var style:=0
var enabled:=false

func bind(body:Node3D) -> void:
	chest=body
	beast=body.get_parent().get_parent()
	anim=beast.get_node("Animator")
	for path in ["Joint2/Joint3","Joint5/Joint6","Joint8","PortraitAnatomy"]:
		parts.append(chest.get_node(path))
	anim.mixer_applied.connect(_flow)
	_flow()

func _flow() -> void:
	# The Starwhale borrows these animation tracks but no ray surfaces.
	if not parts[2].visible:
		enabled=false
		return
	if style==0 and chest.has_node("BrowAndMantle"):
		var ornament:=chest.get_node("BrowAndMantle") as MeshInstance3D
		var dye:=ornament.get_active_material(0) as ShaderMaterial
		style=2 if dye and dye.get_shader_parameter("deep") else 1
	var clip:=anim.current_animation
	var angle:=0.
	if not clip.is_empty():angle=TAU*anim.current_animation_position/maxf(.001,anim.current_animation_length)
	var drive:=clampf((anim.speed_scale-.68)/.44,.0,1.) if clip=="walk" else .0
	var bank:=clampf(beast.rotation.z/.34,-1.,1.)
	var next:=Vector4(angle,drive,bank,float(style))
	if enabled and next.is_equal_approx(flow):return
	flow=next
	enabled=true
	for part in parts:part.set_instance_shader_parameter("flow",flow)
