extends Node3D

const METAL = preload("res://code/watchfire_finish.gdshader")
const FLAME = preload("res://code/watchfire_flame.gdshader")
const SEAL = preload("res://code/watchfire_seal.gdshader")

var flame := MeshInstance3D.new()
var seal := MeshInstance3D.new()
var light := OmniLight3D.new()
var mode := "cold"
var fraction := 0.0
var stone: SurfaceTool
var iron: SurfaceTool
var brass: SurfaceTool
var coal: SurfaceTool

func _ready() -> void:
	stone = surface(Color("#444e58"), 0.13, 0.81)
	iron = surface(Color("#474f54"), 0.76, 0.52)
	brass = surface(Color("#968168"), 0.72, 0.45)
	coal = surface(Color("#292d31"), 0.16, 0.84)
	# A stepped octagonal foot supports an open iron fire pan. The inner return
	# of the lip and the separate bank of coals remain visible from above.
	turn(stone, [[0.61,0.015],[0.69,0.09],[0.68,0.16],[0.57,0.21],[0.52,0.38],[0.45,0.42]], 8)
	turn(iron, [[0.54,0.21],[0.56,0.23],[0.56,0.26],[0.5,0.27]], 8)
	turn(iron, [[0.43,0.39],[0.41,0.46],[0.25,0.53],[0.22,0.72],[0.32,0.77],[0.57,0.92],[0.67,1.05],[0.69,1.10],[0.61,1.10],[0.54,0.99],[0.30,0.87],[0.00,0.86]], 24)
	turn(brass, [[0.63,1.025],[0.685,1.047],[0.69,1.068],[0.66,1.074]], 32)
	turn(brass, [[0.27,0.515],[0.28,0.545],[0.245,0.57]], 16)
	for claw in 4:
		var angle := claw * TAU / 4.0 + PI / 4.0
		# Each prow has a recurved dorsal spine and an inset bronze edge.
		spine(iron, angle, [[0.41,0.17,0.10],[0.51,0.34,0.12],[0.39,0.54,0.09],[0.43,0.71,0.085],[0.62,0.85,0.09],[0.70,1.0,0.075],[0.67,1.19,0.053],[0.57,1.32,0.012]])
		spine(brass, angle, [[0.56,0.79,0.016],[0.68,0.88,0.028],[0.756,1.005,0.032],[0.713,1.19,0.025],[0.57,1.325,0.003]])
	for i in 8:
		var angle := PI / 8.0 + i * TAU / 8.0
		spine(brass, angle, [[0.563,0.215,0.006],[0.53,0.287,0.045],[0.515,0.348,0.011]])
	for i in 23:
		var angle := i * 2.399963
		var dist := sqrt((i + 0.3) / 23.0) * 0.49
		var center := Vector3(cos(angle)*dist, 0.995 - dist * 0.056, sin(angle)*dist)
		var size := 0.09 + 0.036 * sin(i * 5.19)
		for side in 5:
			var a := angle + side * TAU / 5.
			var b := a + TAU / 5.
			var p := center + Vector3(cos(a)*size,0,sin(a)*size)
			var q := center + Vector3(cos(b)*size,0,sin(b)*size)
			face(coal, p, q, center + Vector3(size*.21, size*(.46+.21*cos(i)), 0.0))
	var fixture := ArrayMesh.new()
	for batch in [stone,iron,brass,coal]:
		batch.commit(fixture)
	var body := MeshInstance3D.new()
	body.mesh = fixture
	add_child(body)
	build_flame()
	var ground := PlaneMesh.new()
	ground.size = Vector2(5.58,5.58)
	var engraving := ShaderMaterial.new()
	engraving.shader = SEAL
	ground.material = engraving
	seal.mesh = ground
	seal.position.y = .079
	seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seal)
	light.position.y = 1.49
	light.light_color = Color("#c2d3ea")
	light.omni_range = 4.3
	light.omni_attenuation = 1.45
	light.light_volumetric_fog_energy = 0.12
	add_child(light)
	set_state(mode, fraction)

func surface(tint:Color, metal:float, finish:float) -> SurfaceTool:
	var material := ShaderMaterial.new()
	material.shader = METAL
	material.set_shader_parameter("tint",tint)
	material.set_shader_parameter("metal",metal)
	material.set_shader_parameter("finish",finish)
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(material)
	return batch

func face(batch:SurfaceTool, a:Vector3, b:Vector3, c:Vector3) -> void:
	var normal := (c-a).cross(b-a)
	if normal.length_squared() < 0.00000000001:
		return
	normal = normal.normalized()
	for p in [a,b,c]:
		batch.set_normal(normal)
		batch.add_vertex(p)

func turn(batch:SurfaceTool, profile:Array, sides:int) -> void:
	for level in range(profile.size()-1):
		var lower: Array = profile[level]
		var upper: Array = profile[level+1]
		for i in sides:
			var a := Vector3(cos(TAU*i/sides),0,sin(TAU*i/sides))
			var b := Vector3(cos(TAU*(i+1)/sides),0,sin(TAU*(i+1)/sides))
			var p:Vector3 = a*lower[0]+Vector3.UP*lower[1]
			var q:Vector3 = b*lower[0]+Vector3.UP*lower[1]
			var r:Vector3 = b*upper[0]+Vector3.UP*upper[1]
			var s:Vector3 = a*upper[0]+Vector3.UP*upper[1]
			face(batch,p,q,r)
			face(batch,p,r,s)

func spine(batch:SurfaceTool, angle:float, path:Array) -> void:
	var ray := Vector3(cos(angle),0,sin(angle))
	var tangent := Vector3(-ray.z,0,ray.x)
	var last: Array = []
	for section in path:
		var center:Vector3 = ray*section[0]+Vector3.UP*section[1]
		var w:float = section[2]
		var ring := [center+ray*w, center+tangent*w, center-ray*w*.62, center-tangent*w]
		if not last.is_empty():
			for j in 4:
				var k := (j+1)%4
				face(batch,last[j],last[k],ring[k])
				face(batch,last[j],ring[k],ring[j])
		last = ring

func build_flame() -> void:
	var tongues := SurfaceTool.new()
	tongues.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := ShaderMaterial.new()
	material.shader = FLAME
	tongues.set_material(material)
	for i in 7:
		var angle := i*2.399963
		var radial := Vector3(cos(angle),0,sin(angle))
		var spread := .31 * sqrt(i/7.)
		var height := 1.06 - spread*1.7 + .13*cos(i*4.05)
		for side in 7:
			for j in 7:
				for corner:Vector2i in [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(0,0), Vector2i(1,1), Vector2i(0,1)]:
					var h := (j+corner.y)/7.
					var a := TAU*(side+corner.x)/7.
					var width := (.142-.093*spread) * pow(1.-h, .93) * (.74+.37*sin(PI*h))
					var drift := radial*(spread + .15*sin(h*5.+angle)*h)
					var tip := Vector3(.19*h*h,height*h,.06*h*h)
					tongues.set_normal(Vector3(cos(a),.18,sin(a)).normalized())
					tongues.set_uv(Vector2((i+.5)/7.,h))
					tongues.add_vertex(drift+tip+Vector3(cos(a)*width,.978,sin(a)*width*.83))
	# Cinders rise on different currents around the pan. Two crossed faces
	# keep each fleck visible as the follow camera moves across the landing.
	for i in 17:
		var angle := i*2.399963
		var p := Vector3(cos(angle)*(.24+.08*sin(i)),1.0,sin(angle)*(.24+.08*cos(i)))
		for side_axis in [Vector3.RIGHT,Vector3.BACK]:
			for offset in [Vector2(-1,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,-1),Vector2(-1,0)]:
				tongues.set_normal(Vector3.UP)
				tongues.set_uv(Vector2(-float(i+1)/18.,.2))
				tongues.add_vertex(p + side_axis*.016*offset.x + Vector3.UP*.046*offset.y)
	flame.mesh = tongues.commit()
	flame.custom_aabb = AABB(Vector3(-.8,.95,-.8), Vector3(1.6,1.66,1.6))
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flame)

func set_state(next_mode:String, progress:float) -> void:
	mode = next_mode
	fraction = clampf(progress, 0., 1.)
	if not is_inside_tree() or not flame.mesh or not seal.mesh:
		return
	var burning := mode == "kindling" or mode == "shelter"
	flame.visible = burning
	light.visible = burning
	seal.visible = burning
	if burning:
		var after := mode == "shelter"
		var warmth := (1.-.84*smoothstep(.35,1.,fraction)) if after else .68+.32*fraction
		var state := Vector3(fraction, warmth, 1. if after else 0.)
		seal.set_instance_shader_parameter("watch", state)
		flame.set_instance_shader_parameter("watch", state)
		light.light_energy = (1.48+.23*sin(fraction*54.))*warmth
