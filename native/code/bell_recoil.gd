extends Node3D

const LIFETIME := .66
static var rim: TorusMesh
var origin: Vector3
var shell: Vector3
var age := 0.
var crests: Array[MeshInstance3D] = []


func setup(anchor: Vector3, target: Vector3) -> void:
	origin = anchor + Vector3.UP * .24
	shell = target + Vector3.UP * 1.16
	if rim == null:
		var bronze := ShaderMaterial.new()
		bronze.shader = preload("res://code/bell_recoil.gdshader")
		rim = TorusMesh.new()
		rim.inner_radius = .945
		rim.outer_radius = 1.
		rim.rings = 64
		rim.ring_segments = 6
		rim.material = bronze
	var axis := origin.direction_to(shell)
	var rotation_to_shell := Quaternion(Vector3.UP, axis)
	for i in 3:
		var crest := MeshInstance3D.new()
		crest.mesh = rim
		crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crest.quaternion = rotation_to_shell
		add_child(crest)
		crests.append(crest)
	advance(0.)


func advance(dt: float) -> bool:
	age += dt
	for i in crests.size():
		var flight := clampf((age - i * .072) / .50, 0., 1.)
		var wave := crests[i]
		wave.visible = flight > 0. and flight < 1.
		if not wave.visible: continue
		var travel := smoothstep(0., 1., flight)
		wave.position = origin.lerp(shell, travel) + Vector3.UP * sin(PI * flight) * .26
		var radius := lerpf(1.05 - i * .13, .20, travel)
		wave.scale = Vector3.ONE * radius
		wave.set_instance_shader_parameter("phase", Vector2(flight, i * .23))
	return age >= LIFETIME
