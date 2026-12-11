extends MeshInstance3D

var surface: ShaderMaterial
var aftermath := 0.
var finished := false
var broken := false

func setup(center: Vector3, radius: float) -> void:
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * (radius * 2.045)
	mesh = disc
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	surface = ShaderMaterial.new()
	surface.shader = preload("res://code/pearl_gaze.gdshader")
	surface.render_priority = 2
	material_override = surface
	position = center + Vector3.UP * .073

func set_cast(elapsed: float, total: float, open: bool) -> void:
	if not finished:
		surface.set_shader_parameter("cast",Vector4(clampf(elapsed/total,0.,1.),1. if open else 0.,0.,0.))

func resolve(interrupted: bool) -> void:
	if finished:
		return
	finished = true
	broken = interrupted
	advance(0.)

func advance(dt: float) -> bool:
	if not finished:
		return false
	aftermath += dt
	var fraction := clampf(aftermath / (.48 if broken else .56),0.,1.)
	surface.set_shader_parameter("cast",Vector4(1.,1.,-1. if broken else 1.,fraction))
	return fraction >= 1.
