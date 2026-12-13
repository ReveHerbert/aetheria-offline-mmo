extends RefCounted

# Local +Z faces out of the Wizard's face. Mouth heights follow the same
# head scales as the six figures in tools/models/wizardheads3d.js.
const HEAD := ^"Joint0/Joint1/Joint2/Joint10"
const BELT := ^"Joint0/Joint1/Joint2/Joint3/Joint4"
const LIP_HEIGHT := [.085, .0867, .0867, .083725, .08415, .084]
const BOWL := Vector3(-.273,-.101,.218)
const PIPE_SMOKERS := [0,4]
const BRIAR := Color("#693d27")
const EBONY := Color("#251c1a")
const SILVER := Color("#b9af94")
const TARNISH := Color("#625955")
const CHAR := Color("#211b1a")
static var smoking_pipe: ArrayMesh
static var traveling_pipe: ArrayMesh

static func fit(figure: Node3D, look: int, studio := false) -> void:
	var stowed := not studio or look not in PIPE_SMOKERS
	var joint := figure.get_node_or_null(BELT if stowed else HEAD) as Node3D
	if joint == null or joint.has_node("Churchwarden"):
		return
	preload("res://code/astral_regalia.gd").fit(figure,look)
	preload("res://code/portrait_finish.gd").fit(figure,look)
	preload("res://code/portrait_details.gd").fit(figure,look)
	var pipe := MeshInstance3D.new()
	pipe.name = "Churchwarden"
	if stowed:
		if traveling_pipe == null:
			traveling_pipe = _build(true)
		pipe.mesh = traveling_pipe
	else:
		if smoking_pipe == null:
			smoking_pipe = _build(false)
		pipe.mesh = smoking_pipe
		pipe.position = Vector3(-.013,LIP_HEIGHT[look],.098)
	joint.add_child(pipe)
	if studio and not stowed:
		_add_wisp(pipe,figure.get_node("Animator") as AnimationPlayer)

# The ring order follows the direction of travel. Reversing the lathe at
# the lip turns the surface inward and leaves a hollow, blackened chamber.
static func _join(tool: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array, tint: Color, metal := false, coal := false) -> void:
	tool.set_color(tint)
	tool.set_uv(Vector2(1. if metal else 0.,1. if coal else 0.))
	for i in a.size():
		var j := (i+1) % a.size()
		tool.add_vertex(a[i])
		tool.add_vertex(b[i])
		tool.add_vertex(a[j])
		tool.add_vertex(a[j])
		tool.add_vertex(b[i])
		tool.add_vertex(b[j])

static func _turn(tool: SurfaceTool, center: Vector3, profile: Array, tint: Color, metal := false, coal := false) -> void:
	var last := PackedVector3Array()
	for row: Vector3 in profile:
		var ring := PackedVector3Array()
		for i in 40:
			var angle := TAU*float(i)/40.
			# Ten gently twisted scallops are cut into the waist of the bowl.
			var gouge := pow(.5+.5*cos(angle*10.+row.y*42.),2.)
			var radius := row.x - gouge*row.z
			ring.append(center+Vector3(sin(angle)*radius,row.y,cos(angle)*radius))
		if not last.is_empty():
			_join(tool,last,ring,tint,metal,coal)
		last = ring

static func _stem(tool: SurfaceTool) -> void:
	var first := Vector3.ZERO
	var neck := Vector3(-.042,-.003,.091)
	var curve := Vector3(-.156,-.116,.156)
	var last := PackedVector3Array()
	# Arc position, width and thickness. The flat horn bit grows round
	# behind the teeth. Two beaded ferrules enclose the tenon joints.
	var stations := [
		Vector3(0.,.007,.0032),Vector3(.04,.0075,.0036),Vector3(.129,.0054,.0047),
		Vector3(.14,.0063,.0063),Vector3(.154,.0063,.0063),Vector3(.157,.0051,.0051),
		Vector3(.22,.0047,.0047),Vector3(.29,.0046,.0046),Vector3(.36,.0047,.0047),
		Vector3(.43,.0048,.0048),Vector3(.5,.005,.005),Vector3(.57,.0053,.0053),
		Vector3(.64,.0057,.0057),Vector3(.71,.0061,.0061),Vector3(.78,.0067,.0067),
		Vector3(.806,.0074,.0074),Vector3(.816,.0091,.0091),Vector3(.825,.0091,.0091),
		Vector3(.83,.0082,.0082),Vector3(.856,.0086,.0086),Vector3(.862,.010,.010),
		Vector3(.872,.010,.010),Vector3(.88,.009,.009),Vector3(.962,.014,.014)]
	for row: Vector3 in stations:
		var center := first.bezier_interpolate(neck,curve,BOWL,row.x)
		var along := first.bezier_derivative(neck,curve,BOWL,row.x).normalized()
		var wide := Vector3.UP.cross(along).normalized()
		var thick := along.cross(wide)
		var ring := PackedVector3Array()
		for i in 12:
			var angle := TAU*float(i)/12.
			ring.append(center+wide*cos(angle)*row.y+thick*sin(angle)*row.z)
		if not last.is_empty():
			var band := (row.x >= .14 and row.x <= .157) or (row.x >= .816 and row.x <= .88)
			var shade := SILVER if band else EBONY if row.x < .16 else BRIAR
			if row.x == .856:
				shade = TARNISH
			_join(tool,last,ring,shade,band)
		last = ring

static func _build(stowed: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stem(tool)
	_turn(tool,BOWL,[
		Vector3(.0001,-.021,0),Vector3(.014,-.020,0),Vector3(.022,-.015,0),
		Vector3(.028,-.008,.0008),Vector3(.031,.005,.002),Vector3(.032,.016,.003),
		Vector3(.030,.028,.0026),Vector3(.027,.036,.0005),Vector3(.027,.042,0),
		Vector3(.029,.047,0),Vector3(.029,.051,0),Vector3(.019,.051,0)],BRIAR)
	_turn(tool,BOWL,[
		Vector3(.019,.051,0),Vector3(.017,.048,0),Vector3(.016,.037,0),
		Vector3(.0001,.036,0)],CHAR)
	_turn(tool,BOWL,[
		Vector3(.026,.036,0),Vector3(.0285,.037,0),Vector3(.0285,.039,0),
		Vector3(.0276,.040,0),Vector3(.0276,.042,0),Vector3(.029,.043,0),
		Vector3(.029,.045,0),Vector3(.027,.046,0)],SILVER,true)
	_turn(tool,BOWL,[Vector3(.020,-.017,0),Vector3(.023,-.016,0),
		Vector3(.0235,-.014,0),Vector3(.022,-.012,0)],TARNISH,true)
	if not stowed:
		_turn(tool,BOWL,[Vector3(.016,.045,0),Vector3(.012,.046,.0015),
			Vector3(.0001,.045,0)],CHAR,false,true)
	tool.index()
	tool.generate_normals()
	tool.set_material(_finish())
	var mesh := tool.commit()
	if stowed:
		# A leather keeper suspends the bowl from the masked Wizard's belt.
		# The dark stem lies across the front of the skirt, clear of both hands.
		var anchor := Vector3(.146,-.014,.240)
		var rotation := Basis(Vector3.BACK,.765)*Basis(Vector3.UP,2.60)
		var packed := SurfaceTool.new()
		packed.begin(Mesh.PRIMITIVE_TRIANGLES)
		packed.append_from(mesh,0,Transform3D(rotation,anchor-rotation*BOWL))
		packed.set_material(mesh.surface_get_material(0))
		mesh = packed.commit()
		var keeper := SurfaceTool.new()
		keeper.begin(Mesh.PRIMITIVE_TRIANGLES)
		var outline := PackedVector3Array([Vector3(.113,.032,.122),Vector3(.113,.018,.217),
			Vector3(.113,.007,.275),Vector3(.113,-.032,.275),Vector3(.113,-.045,.201),
			Vector3(.113,-.019,.124)])
		var other := PackedVector3Array()
		for v in outline:
			other.append(v+Vector3(.028,0.,0.))
		_join(keeper,outline,other,Color("#553a29"))
		keeper.generate_normals()
		keeper.set_material(mesh.surface_get_material(0))
		keeper.commit(mesh)
	return mesh

static func _finish() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 wood;
void vertex() {
	wood = VERTEX;
}
void fragment() {
	float vein = wood.y * 910. + wood.x * 193. + 2.7*sin(wood.z*125.+wood.x*61.);
	float grain = sin(vein) * (1.-smoothstep(.35,3.,fwidth(vein)));
	float metal = UV.x;
	vec3 pigment = COLOR.rgb * (1.+grain*mix(.16,.036,metal));
	ALBEDO = OUTPUT_IS_SRGB ? pigment*.76 : pow(pigment,vec3(2.2));
	ROUGHNESS = mix(.55,.37,metal) + grain*.045;
	METALLIC = .77*metal;
	SPECULAR = .27;
	if (UV.y>.5) {
		float ash = sin(wood.x*714.+wood.z*147.) * sin(wood.z*613.);
		EMISSION = vec3(.95,.159,.035) * smoothstep(-.14,.67,ash) * (.72+.13*sin(TIME*2.2));
	}
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

# A single transparent ribbon is only needed for a close idle portrait.
static func _add_wisp(pipe: MeshInstance3D, animator: AnimationPlayer) -> void:
	var wisp := MeshInstance3D.new()
	wisp.name = "Smoke"
	var ribbon := QuadMesh.new()
	ribbon.size = Vector2(.078,.17)
	wisp.mesh = ribbon
	wisp.position = BOWL + Vector3(0,.134,0)
	wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	float rise = 1.-UV.y;
	float path = .50 + rise*(.20*sin(8.*rise-TIME*1.6)+.11*sin(14.*rise-TIME*2.4));
	float width = .031+.076*rise;
	float strand = exp(-pow(abs(UV.x-path)/width,2.));
	ALBEDO = vec3(.61,.68,.72);
	ALPHA = strand * .19 * smoothstep(.0,.09,rise) * (1.-smoothstep(.26,1.,rise));
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	wisp.material_override = material
	pipe.add_child(wisp)
	animator.animation_started.connect(func(clip: StringName):wisp.visible = clip == &"idle")
