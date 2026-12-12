extends Node3D

const CUTS := 30
# The back rises gently into an overhanging lip. The returning face of the
# breaker curls underneath it, leaving the forward toe at local Z = 0.
const PROFILE := [
	Vector3(-.91,.028,0.), Vector3(-.69,.062,.015), Vector3(-.47,.16,.03),
	Vector3(-.30,.33,.06), Vector3(-.16,.47,.29), Vector3(-.095,.49,.82),
	Vector3(-.064,.43,.58), Vector3(-.088,.36,.15), Vector3(-.15,.29,.035),
	Vector3(-.14,.20,.01), Vector3(-.073,.092,.03), Vector3(0.,.032,.04)
]

static var surge_model: ArrayMesh
static var surge_shader: Shader

var front: MeshInstance3D
var progress := 0.
var origin := Vector3.ZERO
var impact := Vector3.ZERO
var run_length := 0.
var water: ShaderMaterial

func setup(start_world: Vector3, impact_world: Vector3) -> void:
	name = "MournerSurge"
	origin = start_world
	impact = impact_world
	top_level = true
	transform = Transform3D(Basis.IDENTITY, origin)
	var run := Vector2(impact.x - origin.x, impact.z - origin.z)
	run_length = run.length()
	if front == null:
		if surge_model == null:
			surge_model = build_crest()
			surge_shader = water_shader()
		water = ShaderMaterial.new()
		water.shader = surge_shader
		front = MeshInstance3D.new()
		front.name = "PressureFront"
		front.mesh = surge_model
		front.material_override = water
		front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		front.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(front)
	front.rotation.y = atan2(run.x,run.y) if run_length > .0001 else 0.
	show()
	set_progress(0.)

func set_progress(normalized: float) -> void:
	if front == null: return
	progress = clampf(normalized,0.,1.)
	var crossed := progress*(.84+.16*progress)
	var offset := (impact-origin)*crossed
	# Water spilling out of the jaw reaches the paving early in its travel.
	offset.y = (impact.y-origin.y)*smoothstep(0.,.40,progress)
	front.position = offset
	var unfurled := smoothstep(0.,.56,progress)
	front.scale = Vector3(lerpf(.27,1.08,unfurled),
			lerpf(.36,1.,unfurled)-.11*smoothstep(.85,1.,progress),
			clampf(run_length*crossed,.035,1.))
	water.set_shader_parameter("flight",progress)

func finish() -> void:
	hide()
	queue_free()

static func water_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float flight = 0.0;
void fragment() {
	float along = UV.x * 2.0 - 1.0;
	float flow = 15.0 * along + UV.y * 1.7 - flight * 2.6;
	float streak = 0.5 + 0.5 * sin(flow + 0.7 * sin(2.7 * flow + UV.y * 4.0));
	float crest = COLOR.r;
	float lace = smoothstep(0.10, 0.66, streak);
	float foam = smoothstep(0.18, 0.84, crest) * (0.32 + 0.68 * lace);
	float fresnel = pow(1.0 - clamp(abs(dot(normalize(NORMAL),normalize(VIEW))), 0.0, 1.0), 2.4);
	vec3 deep = vec3(0.046,0.105,0.130);
	vec3 thin = vec3(0.182,0.305,0.334);
	vec3 water = mix(deep,thin,0.14 + 0.42*COLOR.g + 0.35*fresnel + 0.085*streak);
	vec3 wet = mix(water, vec3(0.66,0.75,0.74), foam);
	ALBEDO = OUTPUT_IS_SRGB ? wet : pow(wet, vec3(1.59));
	EMISSION = vec3(0.060,0.093,0.102)*foam + vec3(0.009,0.022,0.028)*fresnel;
	ROUGHNESS = mix(0.195,0.53,foam);
	METALLIC = 0.04;
	SPECULAR = 0.61;
	ALPHA = COLOR.a * mix(0.64 + 0.15*fresnel,0.97,foam);
}
"""
	return shader

static func on_front(u: float, row: int, wash: float) -> Vector3:
	var section: Vector3 = PROFILE[row]
	var wing := pow(absf(u),1.68)
	var swell := (.86+.10*sin(u*8.4+.49)+.055*cos(u*21.6))*(1.-.88*wing)
	var x := u*(.96 if wash == 0. else .71)
	var z := section.x*(1.-.72*wing) - .40*wing
	var y := .054 + section.y*swell
	if wash > 0.:
		x -= .071
		z = z*.64 - .79
		y = .052 + section.y*swell*.265
	return Vector3(x,y,z)

static func append_sheet(vertices: PackedVector3Array, normals: PackedVector3Array,
		uvs: PackedVector2Array, pigments: PackedColorArray, indices: PackedInt32Array, wash: float) -> void:
	var base := vertices.size()
	var count := PROFILE.size()
	for column in CUTS+1:
		var portion := float(column)/CUTS
		var u := portion*2.-1.
		var edge := smoothstep(0.,.17,1.-absf(u))
		for row in count:
			var t := float(row)/(count-1)
			var lateral := on_front(u+.001,row,wash) - on_front(u-.001,row,wash)
			var longitudinal := on_front(u,mini(row+1,count-1),wash) - on_front(u,maxi(0,row-1),wash)
			var normal := longitudinal.cross(lateral).normalized()
			var waterline := smoothstep(0.,.15,t)*(1.-smoothstep(.87,1.,t))
			var ridge: float = PROFILE[row].z*(1.-.24*wash)
			vertices.append(on_front(u,row,wash))
			normals.append(normal)
			uvs.append(Vector2(portion,t))
			pigments.append(Color(ridge,clampf(PROFILE[row].y*2.,0.,1.),0.,edge*waterline*(1.-.29*wash)))
			if row == count-1 or column == CUTS: continue
			# Godot's front face is clockwise when viewed from above.
			var a := base + column*count + row
			var b := a + count
			indices.append_array(PackedInt32Array([a,b,b+1, a,b+1,a+1]))

static func build_crest() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var pigments := PackedColorArray()
	var indices := PackedInt32Array()
	append_sheet(vertices,normals,uvs,pigments,indices,0.)
	append_sheet(vertices,normals,uvs,pigments,indices,1.)
	var channels := []
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX] = vertices
	channels[Mesh.ARRAY_NORMAL] = normals
	channels[Mesh.ARRAY_TEX_UV] = uvs
	channels[Mesh.ARRAY_COLOR] = pigments
	channels[Mesh.ARRAY_INDEX] = indices
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
	return model
