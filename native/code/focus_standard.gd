extends Node3D

# Three short etched blades point toward the quarry. The space between them
# stays open for existing spell shapes, feet and the High Tide current.
var body := MeshInstance3D.new()
var tracked: Dictionary = {}

func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.vertex_color_is_srgb = true
	metal.metallic = .49
	metal.metallic_specular = .31
	metal.roughness = .57
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(metal)
	for i in 3:
		var angle := TAU*i/3. + PI*.16
		var out := Vector3(cos(angle),0,sin(angle))
		var across := Vector3(-out.z,0,out.x)
		var point := out*.82 + Vector3.UP*.077
		var left := out*1.26-across*.092+Vector3.UP*.073
		var right := out*1.26+across*.092+Vector3.UP*.073
		var ridge := out*1.22+Vector3.UP*.128
		var heel := out*1.42+Vector3.UP*.080
		facet(tool,point,left,ridge,Color("#afc3c4"))
		facet(tool,point,ridge,right,Color("#526a7a"))
		facet(tool,left,heel,ridge,Color("#81939a"))
		facet(tool,ridge,heel,right,Color("#455560"))
		# Engraved arc fragments sit behind the points, leaving most of the
		# perimeter open for feet, hazard boundaries and the Frostbind mark.
		for j in 10:
			var a := angle + lerpf(-.30,.30,j/10.)
			var b := angle + lerpf(-.30,.30,(j+1)/10.)
			var p := Vector3(cos(a),0,sin(a))
			var q := Vector3(cos(b),0,sin(b))
			var stock := Color("#829196") if j in [0,4,5,9] else Color("#66675b")
			for spec:Vector3 in [Vector3(1.40,1.435,.095),Vector3(1.435,1.48,.071)]:
				var inner := p*spec.x+Vector3.UP*.098
				var next := q*spec.x+Vector3.UP*.098
				var rim := q*spec.y+Vector3.UP*spec.z
				facet(tool,inner,next,rim,stock)
				facet(tool,inner,rim,p*spec.y+Vector3.UP*spec.z,stock)
	body.mesh = tool.commit()
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(body)
	hide()

func facet(tool:SurfaceTool, a:Vector3, b:Vector3, c:Vector3, tint:Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var verts := [a,b,c]
	if normal.y < 0.:
		normal = -normal
		verts = [c,b,a]
	for v:Vector3 in verts:
		tool.set_color(tint)
		tool.set_normal(normal)
		tool.add_vertex(v)

func track(foe:Dictionary, remaining:float, duration:float) -> void:
	tracked = foe
	if foe.is_empty() or remaining <= 0. or foe.hp <= 0. or not is_instance_valid(foe.node):
		hide()
		return
	var span := 1.53 if foe.get("boss",false) else 1.0
	var settle := 1.-smoothstep(0.,.26,duration-remaining)
	body.scale = Vector3.ONE*span*(1.+.22*settle)
	global_position = foe.node.global_position + Vector3.UP*.016
	show()
