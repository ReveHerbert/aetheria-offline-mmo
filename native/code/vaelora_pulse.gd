extends Node

# Read the existing breath cue without owning a timer or changing it.
# The shared materials of another Vaelora (preview or rematch) stay idle.
var muzzle:Node3D
var heart:Node3D
var surfaces:Array[MeshInstance3D]=[]
var charge:=Vector2.ZERO

func bind(figure:Node3D)->void:
	muzzle=figure.find_child("Muzzle",true,false) as Node3D
	if not muzzle:
		set_process(false)
		return
	for part:MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		if part.name in ["Joint8","Joint9","Joint10","Joint17","Joint23","StormVault","CervicalRuff","KeelOfNight","WestBarbs","EastBarbs"]:
			surfaces.append(part)

func _process(dt:float)->void:
	if not is_instance_valid(heart):
		if not is_instance_valid(muzzle):
			set_process(false)
			return
		heart=muzzle.get_node_or_null("Rimeheart")
	var target:=Vector2.ZERO
	if heart:
		var t:float=heart.fraction
		match heart.state:
			"inhale":target.x=.18+.82*smoothstep(.0,.91,t)
			"open":target=Vector2(1.-smoothstep(.17,.95,t),1.-smoothstep(.0,.37,t))
			"grounded":target.y=.24*(1.-smoothstep(.0,.24,t))
	if target==charge:return
	charge=charge.move_toward(target,dt*(14. if target.length_squared()>=charge.length_squared() else 6.))
	for part in surfaces:
		part.set_instance_shader_parameter("rime",charge)
