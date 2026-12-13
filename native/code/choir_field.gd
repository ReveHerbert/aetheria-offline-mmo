extends RefCounted

# A raid Choir paints one sheet of water. Its gameplay footprint is the
# union of one group's circles, even when all twenty Wizards stack.
const Surface = preload("res://code/choir_field.gdshader")
const LIMIT := 5
const AFTERGLOW := .26
var points := PackedVector2Array()
var radius: float
var lifespan: float
var remaining := INF
var marker: MeshInstance3D
var resolved := false
var occupied := false

func _init(magic, centers: Array, reach: float, duration: float) -> void:
	radius = reach
	lifespan = duration
	var bounds := Rect2(Vector2(centers[0].x, centers[0].z), Vector2.ZERO)
	for source: Vector3 in centers:
		var at := Vector2(source.x, source.z)
		if points.has(at): continue
		points.append(at)
		bounds = bounds.expand(at)
	assert(points.size() > 0 and points.size() <= LIMIT)
	var upload := points.duplicate()
	upload.resize(LIMIT)
	var water := ShaderMaterial.new()
	water.shader = Surface
	water.set_shader_parameter("garden",preload("res://art/tidegarden.png"))
	water.set_shader_parameter("sites", upload)
	water.set_shader_parameter("site_count", points.size())
	water.set_shader_parameter("reach", reach)
	water.set_shader_parameter("impact", duration / (duration + AFTERGLOW))
	var sheet := PlaneMesh.new()
	sheet.size = bounds.grow(reach + .29).size
	marker = MeshInstance3D.new()
	marker.name = "FallingChoir"
	marker.mesh = sheet
	marker.material_override = water
	marker.position = Vector3(bounds.get_center().x, .062, bounds.get_center().y)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	magic.add_child(marker)
	var life := duration + AFTERGLOW
	magic.flashes.append({"node":marker, "left":life, "max":life, "floor_flash":true})

func covers(at: Vector3) -> bool:
	var sample := Vector2(at.x, at.z)
	for center in points:
		if sample.distance_squared_to(center) < radius * radius: return true
	return false

# The encounter keeps individual centers for AI movement and forecasts.
# They share an impact, but two independent casts keep separate verdicts.
func step(game, left: float) -> void:
	if resolved or remaining == left: return
	remaining = left
	if left <= 0.:
		resolved = true
		game.hurt(Vector3.ZERO, 28., covers)
		return
	if not is_instance_valid(marker):return
	var inside:bool=game.hp>0. and covers(game.player.position)
	if inside != occupied:
		occupied = inside
		marker.set_instance_shader_parameter("exposure", 1. if occupied else 0.)
	marker.set_instance_shader_parameter("closure", clampf(1. - left / lifespan, 0., 1.))
