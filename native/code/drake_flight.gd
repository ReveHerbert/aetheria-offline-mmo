extends RefCounted

# A turn travels from the pelvis to the tip. Keep the three samples on
# the rider, never on a material shared with the stables or another NPC.
const LIMBS=preload("res://code/spectral_legs.gd")
var base_turn:=.0
var middle_turn:=.0
var tip_turn:=.0
var bend:=Vector4.ZERO

func reset()->void:
	base_turn=.0
	middle_turn=.0
	tip_turn=.0
	bend=Vector4.ZERO

func advance(beast:Node3D,id:int,air:float,phase:float,turn:float,pace:float,glide:float,dt:float)->void:
	var chest:=beast.get_node(^"Joint0/Joint1")
	var weight:=smoothstep(.0,1.,air)
	if weight>0.:
		var pull:float=-turn*lerpf(.53,1.,clampf(pace,.0,1.))
		# In a steep dive the slipstream damps the oscillation.
		var swell:=lerpf(1.,.32,glide)
		base_turn=lerpf(base_turn,pull,1.-exp(-10.*dt))
		middle_turn=lerpf(middle_turn,base_turn,1.-exp(-5.4*dt))
		tip_turn=lerpf(tip_turn,middle_turn,1.-exp(-3.9*dt))
		bend=Vector4(
			.159*base_turn+.058*swell*sin(phase-.85),
			.237*middle_turn+.139*swell*sin(phase-1.6),
			.337*tip_turn+.225*swell*sin(phase-2.55),1.)*weight
	else:
		reset()
	var tail:=chest.get_node(^"Joint16" if id<5 else ^"Legend/tail") as MeshInstance3D
	tail.extra_cull_margin=maxf(tail.extra_cull_margin,2.4)
	tail.set_instance_shader_parameter(&"rudder",bend)
	if id>=5:return
	for path in LIMBS.LEGS:
		var paw:=chest.get_node(path).get_node(^"Carpus") as LIMBS.Carpus
		var side:=signf(paw.humerus.position.x)
		paw.fold=weight
		paw.curl=.117*glide+.062*side*base_turn+.044*sin(phase+side)
		paw.flex()
