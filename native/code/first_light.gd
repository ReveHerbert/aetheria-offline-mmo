extends RefCounted

# A glimpse into the Wanderer's sea, seen through the shallows beyond
# Lysmer's two open bays. Coordinates are in the submerged plane, in meters.
const EAST := Vector4(9.12,-12.32,5.67,-12.91)
const WEST := Vector4(-6.93,-12.99,-11.07,-12.08)

var surface: ShaderMaterial
var elapsed := 0.
var approach := -1.
var lights := Vector4.ZERO
var active := false

func bind_surface(material: ShaderMaterial) -> void:
	surface=material
	surface.set_shader_parameter("east_lights",EAST)
	surface.set_shader_parameter("west_lights",WEST)

func reset(in_hub: bool) -> void:
	active=in_hub
	elapsed=0.
	approach=-1.
	lights=Vector4.ZERO
	surface.set_shader_parameter("beyond_ice",in_hub)
	surface.set_shader_parameter("window_light",lights)

func advance(dt: float, wizard: Vector3) -> void:
	if not active:return
	if elapsed>=3.45 and approach<0. and wizard.z>=-.48:return
	elapsed+=dt
	if wizard.z < -.48 and approach<0.:approach=maxf(elapsed,3.8)
	# Two lights greet the arrival. The more distant pair only answers
	# someone who comes close to the open water. There is no input lock.
	var reply := elapsed-approach if approach>=0. else -1.
	var next := Vector4(smoothstep(.55,1.52,elapsed),.65*smoothstep(.0,.94,reply),
			.91*smoothstep(2.23,3.44,elapsed),.52*smoothstep(1.05,2.1,reply))
	if lights!=next:
		lights=next
		surface.set_shader_parameter("window_light",lights)
	if reply>=2.1:active=false
