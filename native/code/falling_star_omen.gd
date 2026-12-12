extends Node3D

const FLOOR := .071
const ENTRY := Vector3(-1.42, 7.12, -.64)
static var dial_model: ArrayMesh
static var meteor_model: ArrayMesh
static var wake_model: ArrayMesh
static var shade_model: PlaneMesh

var progress := 0.
var impact_radius := 0.
var dial: MeshInstance3D
var shadow: MeshInstance3D
var meteor: MeshInstance3D
var wake: MeshInstance3D

func setup(impact_world: Vector3, radius: float) -> void:
	name = "FallingStarOmen"
	top_level = true
	global_transform = Transform3D(Basis.IDENTITY, impact_world)
	impact_radius = radius
	if dial == null:
		if dial_model == null:
			dial_model = make_dial()
			meteor_model = make_meteor()
			wake_model = make_wake()
			shade_model = make_shadow()
		dial = part("ImpactDial", dial_model)
		shadow = part("GnomonShadow", shade_model)
		meteor = part("MeteorIron", meteor_model)
		wake = part("AblationWake", wake_model)
	dial.scale = Vector3(radius, 1., radius)
	dial.position.y = FLOOR
	shadow.position.y = FLOOR - .009
	set_progress(0.)

func part(label: String, model: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = model
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(piece)
	return piece

# The combat clock supplies the fraction. No particle, shader or animation
# timer can advance the iron or its shadow while the encounter is paused.
func set_progress(fraction: float) -> void:
	progress = clampf(fraction, 0., 1.)
	dial.set_instance_shader_parameter("descent",progress)
	wake.set_instance_shader_parameter("descent",progress)
	var altitude := (1.-progress)*(1.+.26*progress)
	meteor.position = ENTRY*altitude + Vector3.UP*.32
	meteor.rotation = Vector3(.22-.70*progress, -.48+1.18*progress, .28-.79*progress)
	wake.position = meteor.position
	wake.quaternion = Quaternion(Vector3.UP, ENTRY.normalized())
	wake.scale = Vector3(.85+.24*progress, .76+.42*progress, .85+.24*progress)
	var length := impact_radius*(.13+.76*altitude)
	shadow.scale = Vector3(length, 1., length)
	shadow.rotation.y = -.24

func finish() -> void:
	hide()
	queue_free()

func plate_clearance(camera: Camera3D) -> Rect2:
	# Reserve the whole descent so the nameplate can settle beside it for the cast.
	var landing := global_position + Vector3.UP*.32
	var entry := landing + ENTRY
	if camera.is_position_behind(landing) or camera.is_position_behind(entry): return Rect2()
	var top := camera.unproject_position(entry)
	var bottom := camera.unproject_position(landing)
	var shoulder := camera.global_basis.x*.78
	var radius := maxf(top.distance_to(camera.unproject_position(entry+shoulder)),
			bottom.distance_to(camera.unproject_position(landing+shoulder)))
	return Rect2(top,Vector2.ZERO).expand(bottom).grow(radius+3.)

static func make_dial() -> ArrayMesh:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float descent = 0.;
varying vec2 engraving;
void vertex(){ engraving = VERTEX.xz; }
void fragment(){
	float mottling = smoothstep(.10,.33,texture(patina,engraving*2.7).g);
	vec3 pewter = mix(vec3(.088,.103,.112),vec3(.180,.203,.212),mottling);
	vec3 silver = mix(vec3(.24,.27,.27),vec3(.48,.52,.52),mottling);
	vec3 metal = mix(pewter,silver,COLOR.r);
	metal = mix(metal,vec3(.21,.32,.41),COLOR.g);
	ALBEDO = OUTPUT_IS_SRGB ? metal : pow(metal,vec3(1.62));
	METALLIC = .40; ROUGHNESS = .59+.14*(1.0-mottling); SPECULAR = .27;
	// Each quadrant fills towards its sight as the meteor descends.
	float phase = mod(atan(engraving.y,engraving.x)+.31,1.570796);
	float traced = smoothstep(phase-.06,phase+.06,descent*1.52);
	float crest = exp(-abs(phase-descent*1.52)*13.);
	EMISSION = vec3(.13,.41,.76)*COLOR.r*(.25+.48*traced)
			+ vec3(.38,.93,.87)*crest*COLOR.r
			+ vec3(.45,.75,.98)*COLOR.g*smoothstep(.70,1.,descent);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("patina",preload("res://art/bell_chitin.png"))
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(material)
	for quadrant in 4:
		var start := -.31 + quadrant*PI*.5
		# Four broken limbs, each with a recessed channel, a raised outer
		# bevel, engraved divisions and a separate brass sight at its end.
		for section in [Vector2(.115,.99),Vector2(1.07,1.29)]:
			arc(batch,start+section.x,start+section.y,.945,.973,.004,.020,.20)
			arc(batch,start+section.x,start+section.y,.973,.985,.020,.012,.82)
			arc(batch,start+section.x,start+section.y,.985,1.,.012,0.,.36)
		for tick in 5:
			var bearing := start+.24+tick*.145
			var inner := .858 if tick%2==0 else .902
			dial_quad(batch,polar(bearing-.005,inner,.012),polar(bearing+.005,inner,.012),
				polar(bearing+.008,.958,.016),polar(bearing-.008,.958,.016),Color(.65,.10,0.))
		var at := start+1.42
		dial_quad(batch,polar(at,.778,.008),polar(at-.034,.91,.017),
			polar(at,.969,.026),polar(at+.034,.91,.017),Color(.58,.68,0.))
	return batch.commit()

static func polar(angle: float, radius: float, lift: float) -> Vector3:
	return Vector3(cos(angle)*radius, lift, sin(angle)*radius)

static func arc(batch: SurfaceTool, start: float, end: float, inner: float, outer: float,
		low: float, high: float, silver: float) -> void:
	var cuts := maxi(2, ceili((end-start)*19.))
	for i in cuts:
		var a := lerpf(start,end,float(i)/cuts)
		var b := lerpf(start,end,float(i+1)/cuts)
		dial_quad(batch,polar(a,inner,low),polar(b,inner,low),polar(b,outer,high),polar(a,outer,high),
			Color(silver,.035,0.))

static func dial_quad(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var points := [a,b,c,a,c,d]
	if normal.y < 0.:
		normal = -normal
		points = [a,c,b,a,d,c]
	for p: Vector3 in points:
		batch.set_normal(normal)
		batch.set_color(tint)
		batch.add_vertex(p)

static func make_shadow() -> PlaneMesh:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
	vec2 p = (UV-.5)*2.0;
	vec2 ray = normalize(vec2(.82,-.57));
	float along = dot(p,ray);
	float across = dot(p,vec2(-ray.y,ray.x));
	float width = mix(.17,.010,clamp(along/.93,0.0,1.0));
	float vane = (1.0-smoothstep(width*.70,width+.025,abs(across)))
		*smoothstep(-.09,.05,along)*(1.0-smoothstep(.87,.98,along));
	float foot = 1.0-smoothstep(.09,.24,length(p*vec2(1.0,1.23)));
	ALBEDO = vec3(.014,.019,.024);
	ALPHA = .63*max(foot,vane);
}
"""
	var shade := ShaderMaterial.new()
	shade.shader = shader
	shade.render_priority = -3
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.,2.)
	plane.material = shade
	return plane

static func make_meteor() -> ArrayMesh:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 iron_pos;
void vertex(){ iron_pos = VERTEX; }
void fragment(){
	float ore = texture(grain_map,vec2(iron_pos.x+.38*iron_pos.y,iron_pos.z-.46*iron_pos.y)*1.6).g;
	float grain = smoothstep(.08,.34,ore);
	vec3 nickel = mix(vec3(.046,.064,.109),vec3(.19,.242,.319),.22+.43*grain+.23*COLOR.r);
	float theta = UV.x*6.283185;
	float fault = abs(sin(theta*2.0+UV.y*5.8+.85*sin(5.1*UV.y)+.27*grain));
	float split = 1.0-smoothstep(.030,.113+min(.15,fwidth(fault)),fault);
	float nose = 1.0-smoothstep(.13,.41,UV.y+.065*grain);
	float hot = max(split*(.58+.42*grain),nose*(.50+.32*grain));
	vec3 seam = mix(vec3(.071,.29,.61),vec3(.79,.92,1.),hot);
	vec3 shell = mix(nickel,seam,hot*.7);
	ALBEDO = OUTPUT_IS_SRGB ? shell : pow(shell,vec3(1.62));
	EMISSION = vec3(.28,.65,1.28)*hot*hot + vec3(.48,.91,.85)*split*nose;
	ROUGHNESS = mix(.68,.53,grain); METALLIC = .30; SPECULAR = .28;
}
"""
	var iron := ShaderMaterial.new()
	iron.shader = shader
	iron.set_shader_parameter("grain_map",preload("res://art/bell_chitin.png"))
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(iron)
	# Section heights, radii, and offsets give one fractured side more mass.
	var strata := [Vector4(-.54,.23,-.07,.05),Vector4(-.38,.47,-.09,.035),
		Vector4(-.055,.56,.035,-.035),Vector4(.24,.45,.10,-.09),Vector4(.41,.21,.115,-.04)]
	var rows: Array[PackedVector3Array] = []
	var sides := 10
	for j in strata.size():
		var profile: Vector4 = strata[j]
		var row := PackedVector3Array()
		for i in sides:
			var a := TAU*i/sides+.095*sin(j*1.6+i*.44)
			var r := profile.y*(1.+.14*sin(i*2.37+.4)+.06*cos(i*.93+j))
			row.append(Vector3(profile.z+r*cos(a),profile.x+.062*sin(i*1.81+j*.54),profile.w+r*sin(a)*.87))
		rows.append(row)
	for j in rows.size()-1:
		for i in sides:
			var n := (i+1)%sides
			var u := float(i)/sides
			var u_next := float(i+1)/sides
			var v := float(j+1)/(rows.size()+1)
			var v_next := float(j+2)/(rows.size()+1)
			iron_face(batch,rows[j][i],rows[j+1][i],rows[j+1][n],
				Vector2(u,v),Vector2(u,v_next),Vector2(u_next,v_next),.33+.21*sin(i*.91+j))
			iron_face(batch,rows[j][i],rows[j+1][n],rows[j][n],
				Vector2(u,v),Vector2(u_next,v_next),Vector2(u_next,v),.36+.19*cos(i+j*1.7))
	for i in sides:
		var n := (i+1)%sides
		var u := float(i)/sides
		var u_next := float(i+1)/sides
		iron_face(batch,rows[0][i],rows[0][n],Vector3(-.055,-.59,.04),
			Vector2(u,.1667),Vector2(u_next,.1667),Vector2((u+u_next)*.5,0.),.43)
		iron_face(batch,rows[4][n],rows[4][i],Vector3(.09,.48,-.015),
			Vector2(u_next,.8333),Vector2(u,.8333),Vector2((u+u_next)*.5,1.),.3)
	return batch.commit()

static func iron_face(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		ta: Vector2, tb: Vector2, tc: Vector2, tone: float) -> void:
	var normal := (b-a).cross(c-a).normalized()
	var center := (a+b+c)/3.
	if normal.dot(center) < 0.: normal = -normal
	var points := [a,b,c]
	var uvs := [ta,tb,tc]
	# Godot's front face is clockwise when viewed from outside the solid.
	if (c-a).cross(b-a).dot(normal)<0.:
		points = [a,c,b]
		uvs = [ta,tc,tb]
	for i in 3:
		batch.set_normal(normal)
		batch.set_uv(uvs[i])
		batch.set_color(Color(tone,.34,.2))
		batch.add_vertex(points[i])

static func make_wake() -> ArrayMesh:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float descent = 0.;
void fragment(){
	float edge = 1.0-smoothstep(.40,1.0,abs(UV.x*2.0-1.0));
	float strand = edge*(1.0-smoothstep(.38,1.0,UV.y));
	float curl = UV.x-.5-.21*sin(UV.y*9.-descent*14.);
	float thread = exp(-curl*curl*72.)*strand;
	vec3 ash = mix(vec3(.085,.25,.48),vec3(.64,.87,1.),1.0-UV.y);
	ALBEDO = ash;
	EMISSION = ash*strand*.37 + vec3(.07,.53,.42)*thread;
	ALPHA = strand*(.88-.28*UV.y);
}
"""
	var plume := ShaderMaterial.new()
	plume.shader = shader
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(plume)
	for k in 3:
		var a := .37+k*TAU/3.
		var axis := Vector3(cos(a),0.,sin(a))
		var across := Vector3(-sin(a),0.,cos(a))
		var height: float = [1.71,1.27,1.48][k]
		for i in 5:
			var s := float(i)/5.
			var t := float(i+1)/5.
			var p := wake_axis(axis,across,s,height,k)
			var q := wake_axis(axis,across,t,height,k)
			var w := .13*sqrt(1.-s)+.012
			var z := .13*sqrt(1.-t)+.012
			var points := [p-w*across,p+w*across,q+z*across,p-w*across,q+z*across,q-z*across]
			var uvs := [Vector2(0.,s),Vector2(1.,s),Vector2(1.,t),Vector2(0.,s),Vector2(1.,t),Vector2(0.,t)]
			for j in points.size():
				batch.set_normal(axis)
				batch.set_uv(uvs[j])
				batch.add_vertex(points[j])
	return batch.commit()

static func wake_axis(axis: Vector3, across: Vector3, t: float, height: float, k: int) -> Vector3:
	return Vector3.UP*(.20+height*t)+axis*(.33-.19*t)+across*(.16*t*sin(t*4.8+k))
