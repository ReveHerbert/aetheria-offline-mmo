extends RefCounted

# All four shields live on the baked thorax. A young animal has high paired keels,
# a broad one has lateral teeth, and older ones carry chipped spurs and epibionts.
const SHELL := NodePath("Joint0/Joint1/Joint2/Joint47")
const MORPHS := [
	Vector4(.139,.231,.264,.13), Vector4(.219,.277,.287,.32),
	Vector4(.122,.181,.227,.65), Vector4(.194,.242,.229,.93)]
static var surfaces: Array[ShaderMaterial] = []
static var forms: Dictionary = {}

static func fit(figure: Node3D, index: int) -> void:
	var shield := figure.get_node(SHELL) as MeshInstance3D
	var form := index % MORPHS.size()
	if surfaces.is_empty():
		create_surfaces()
	# Override only the shield and its middle plate. Leave joints, stalks,
	# exposed teeth, and the narrow original lip on their baked materials.
	for i in shield.mesh.get_surface_count():
		var finish := shield.mesh.surface_get_material(i) as ShaderMaterial
		if finish == null: continue
		var tissue: int = finish.get_shader_parameter("warden_tissue")
		if tissue in [5,9]:
			shield.set_surface_override_material(i,surfaces[0 if tissue==5 else 1])
	shield.set_instance_shader_parameter("nacre",MORPHS[form])
	if not forms.has(form): forms[form] = sculpt(form)
	var outgrowth := MeshInstance3D.new()
	outgrowth.name = "BranchialShield"
	outgrowth.mesh = forms[form]
	shield.add_child(outgrowth)
	outgrowth.set_instance_shader_parameter("nacre",MORPHS[form])

static func create_surfaces() -> void:
	var program := Shader.new()
	program.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D cuticle : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int layer = 0;
instance uniform vec4 nacre = vec4(.14,.20,.22,.5);
varying vec3 local_point;
void vertex() { local_point = VERTEX; }
void fragment() {
	// The two scans are density fields in both rendering paths. The shell's
	// irregular, nested growth marks wrap back from the frontal rostrum.
	vec2 p = local_point.xz + local_point.y*vec2(.17,-.33);
	vec2 offset = vec2(nacre.w,-nacre.w*.67);
	float grain = texture(cuticle,p*.81+offset).g;
	float fleck = smoothstep(.19,.284,texture(mineral,p*1.28-offset).g);
	float pore = smoothstep(.105,.37,grain);
	float curve = length(vec2(local_point.x*.87,local_point.z-.38));
	float fold = curve*3.15 + .19*pore + local_point.x*nacre.w*.72 + nacre.w;
	float aa = clamp(fwidth(fold),.015,.22);
	float depth = abs(fract(fold)-.43);
	float groove = 1.-smoothstep(.037,.105+aa,depth);
	float chalk = 1.-smoothstep(.019,.049+aa,abs(fract(fold)-.575));
	float top = smoothstep(.01,.37,local_point.y);
	float wear = clamp(.21*pore + .24*fleck + .19*chalk,0.,1.);
	vec3 pigment = nacre.rgb*(.64+.53*top)*(.83+.29*pore+.15*fleck);
	pigment *= 1.-groove*.31;
	if (layer == 1) {
		pigment = mix(pigment,vec3(.288,.343,.335),.42+.22*pore);
		wear *= 1.17;
	} else if (layer == 2) {
		// Vertex channels grade the calcified tips, rib faces and deep sockets.
		pigment *= .75+.39*COLOR.g;
		wear = COLOR.r*(.72+.28*fleck);
	}
	vec3 enamel = mix(vec3(.264,.294,.281),vec3(.503,.478,.401),fleck);
	pigment = mix(pigment,enamel,wear*(layer==2 ? 1. : .29));
	if (layer == 2) pigment *= 1.-.89*COLOR.b;
	ALBEDO = OUTPUT_IS_SRGB ? pigment*.76 : pow(pigment,vec3(1.88));
	ROUGHNESS = clamp(.54+.11*groove+.17*wear+.06*fleck,.51,.89);
	SPECULAR = .165+.064*pore;
}
"""
	for layer in 3:
		var finish := ShaderMaterial.new()
		finish.shader = program
		finish.set_shader_parameter("cuticle",preload("res://art/bell_chitin.png"))
		finish.set_shader_parameter("mineral",preload("res://art/ossuary_limestone.webp"))
		finish.set_shader_parameter("layer",layer)
		surfaces.append(finish)

static func sculpt(form: int) -> ArrayMesh:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(surfaces[2])
	for side: float in [-1.,1.]:
		var mirror := Vector3(side,1.,1.)
		match form:
			0:
				spur(batch,mirror*Vector3(.31,.353,.16),mirror*Vector3(.47,.636,-.62),.168)
				spur(batch,mirror*Vector3(.62,.288,.23),mirror*Vector3(.99,.42,-.12),.112)
			1:
				# Splayed gill teeth point progressively farther aft.
				for i in 3:
					var base := Vector3(.65,.245,.31-.24*i)
					var end := Vector3(1.12+.17*sin(i*1.84),.36-.047*i,.20-.35*i)
					spur(batch,mirror*base,mirror*end,.153-.018*i)
			2:
				spur(batch,mirror*Vector3(.58,.286,-.01),mirror*Vector3(1.03,.56,-.71),.19,side<0.)
				spur(batch,mirror*Vector3(.69,.234,.24),mirror*Vector3(1.09,.32,.099),.102)
			3:
				spur(batch,mirror*Vector3(.28,.306,-.17),mirror*Vector3(.53,.375,-.967),.182)
				spur(batch,mirror*Vector3(.62,.224,-.12),mirror*Vector3(.934,.346,-.687),.126,side>0.)
	if form == 1:
		barnacle(batch,Vector3(-.36,.366,-.25),.085)
	elif form == 2:
		barnacle(batch,Vector3(-.59,.321,.21),.151)
		barnacle(batch,Vector3(-.419,.362,.126),.105)
		barnacle(batch,Vector3(-.738,.244,.28),.08)
		barnacle(batch,Vector3(-.45,.302,.335),.075)
	elif form == 3:
		barnacle(batch,Vector3(.58,.345,.08),.122)
		barnacle(batch,Vector3(.703,.278,-.036),.105)
		barnacle(batch,Vector3(.50,.344,.222),.074)
	batch.index()
	return batch.commit()

static func spur(batch: SurfaceTool, base: Vector3, tip: Vector3, width: float, broken := false) -> void:
	var axis := base.direction_to(tip)
	var transverse := Vector3.UP.cross(axis).normalized()
	var dorsal := axis.cross(transverse)
	var previous := PackedVector3Array()
	# Position, half-width, fraction of abraded enamel. A break leaves a
	# jagged, exposed cross section instead of a uniformly clipped cone.
	var profile := [Vector3(0.,.61,.02),Vector3(.22,1.,.13),Vector3(.49,.79,.11),
		Vector3(.69,.51,.24),Vector3(.78,.43,.55),Vector3(.95,.107,.91)]
	if broken: profile.resize(4)
	for ring in profile.size():
		var row: Vector3 = profile[ring]
		var section := PackedVector3Array()
		for j in 10:
			var angle := TAU*j/10.
			var t := row.x
			if broken and ring==3: t += .064*sin(angle*3.)-.041*cos(angle)
			var center := base.lerp(tip,t) + dorsal*(.086*sin(PI*t))
			var ridge := .46*sin(angle) + .27*pow(maxf(0.,sin(angle)),8.)
			section.append(center + width*row.y*(transverse*cos(angle)+dorsal*ridge))
		if ring>0: bridge(batch,previous,section,Color(row.z,.74,0.))
		previous = section
	var apex := base.lerp(tip,.686)+dorsal*.07 if broken else tip
	cap(batch,previous,apex,Color(.93,.66,0.))

static func barnacle(batch: SurfaceTool, root: Vector3, size: float) -> void:
	var previous := PackedVector3Array()
	# The scuta fold into a dark recessed orifice. Raised radial sutures
	# interrupt both shell lips and continue down to the attachment.
	for row in [Vector3(0.,1.,.12),Vector3(.73,.82,.47),Vector3(1.21,.591,.78),
			Vector3(1.26,.39,.93),Vector3(.86,.28,.13)]:
		var section := PackedVector3Array()
		for j in 12:
			var angle := TAU*j/12.+root.x*2.
			var radius: float = size*row.y*(1.+.079*cos(6.*angle)+.053*sin(angle*3.))
			var height: float = row.x*size*(1.+.069*sin(4.*angle))
			section.append(root + Vector3(radius*cos(angle)+.21*height,height,-radius*sin(angle)))
		if not previous.is_empty():
			bridge(batch,previous,section,Color(row.z,.63,.83 if row.y<.35 else 0.))
		previous = section
	cap(batch,previous,root+Vector3(.15,.79,0.)*size,Color(.01,.1,1.))

static func bridge(batch: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array, tint: Color) -> void:
	for i in a.size():
		var j := (i+1)%a.size()
		face(batch,a[i],b[i],a[j],tint)
		face(batch,a[j],b[i],b[j],tint)

static func cap(batch: SurfaceTool, edge: PackedVector3Array, center: Vector3, tint: Color) -> void:
	for i in edge.size():
		face(batch,edge[i],center,edge[(i+1)%edge.size()],tint)

static func face(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	batch.set_normal((c-a).cross(b-a).normalized())
	batch.set_color(tint)
	batch.add_vertex(a)
	batch.add_vertex(b)
	batch.add_vertex(c)
