extends MeshInstance3D

const FLOOR := .068
# Azimuth, distance to outcrop, relative height and fan angle.
const OUTCROPS := [
	Vector4(.19, 2.47, 1.03, .38), Vector4(1.37, 2.73, .75, -.61),
	Vector4(2.28, 1.84, .83, .91), Vector4(3.43, 2.46, 1.14, -.28),
	Vector4(4.64, 2.10, .78, -.74), Vector4(5.58, 2.75, .91, .63),
]
const SECTION := [Vector2(-1.,-.12), Vector2(-.52,-.65), Vector2(.42,-.57),
		Vector2(1.,-.06), Vector2(.63,.48), Vector2(-.58,.65)]
static var ice_mesh: ArrayMesh

func _init() -> void:
	name = "FrostbindIce"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if ice_mesh == null:
		ice_mesh = build_ice()
	mesh = ice_mesh

static func build_ice() -> ArrayMesh:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back, depth_draw_never, diffuse_burley, specular_schlick_ggx;
instance uniform float elapsed = 0.0;
varying vec3 mineral_position;
varying float growth;
void vertex() {
	mineral_position = VERTEX;
	growth = 1.;
	if (UV2.x > .5) {
		growth = smoothstep(UV.x, UV.x+.17, elapsed) * (1.-.94*smoothstep(.71,1.,elapsed));
		VERTEX.y = .068+(VERTEX.y-.068)*growth;
	}
}
void fragment() {
	float retreat = 1.-smoothstep(.56,1.,elapsed);
	if (UV2.x < .5) {
		float front = min(1.12,elapsed*4.5+.03);
		float reached = 1.-smoothstep(front-.045,front+.015,UV.x);
		float lip = 1.-smoothstep(.04,.18+fwidth(UV.y)*.35,abs(UV.y-.64));
		float cut = 1.-smoothstep(.26,.5,abs(UV.y-.46));
		float freezing = exp(-abs(front-UV.x)*12.);
		vec3 rock = mix(vec3(.013,.031,.062),vec3(.47,.73,.85),lip);
		ALBEDO = rock;
		ROUGHNESS = .62-.29*lip;
		EMISSION = vec3(.24,.73,1.)*lip*(.28+1.12*freezing);
		ALPHA = reached*retreat*max(cut,.57*lip)*.87;
	} else {
		float edge = 1.-smoothstep(.016,.038+.4*fwidth(UV2.y),min(UV2.y,1.-UV2.y));
		float root = smoothstep(.015,.80,UV.y);
		float view_rim = pow(1.-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.),2.);
		float grain = sin(dot(mineral_position,vec3(19.,94.,33.))+.6*sin(27.*mineral_position.y));
		float lamina = smoothstep(.77,1.,grain)*(1.-smoothstep(.12,1.4,fwidth(grain)));
		// Follow each growing crown with a silver line travelling below
		// the facets. The dark blue base keeps it visible over snow.
		float vein = exp(-abs(UV.y-(elapsed-UV.x)*3.3)*8.);
		vec3 glacier = mix(vec3(.012,.035,.092),vec3(.18,.43,.58),root);
		ALBEDO = mix(glacier,vec3(.64,.74,.75),clamp(.44*edge+.23*view_rim+.13*lamina*root,0.,.78));
		ROUGHNESS = .29+.18*(1.-root)+.13*lamina;
		METALLIC = .095;
		SPECULAR = .71;
		EMISSION = vec3(.24,.61,.92)*(edge*.65+.31*view_rim+.20*lamina)*root
				+ vec3(.33,.93,.84)*vein*(.27+.45*edge);
		ALPHA = (.71+.17*edge+.07*view_rim)*smoothstep(.02,.3,growth)*retreat;
	}
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(material)
	for i in OUTCROPS.size():
		var bed: Vector4 = OUTCROPS[i]
		var ray := Vector3(cos(bed.x),0.,sin(bed.x))
		var side := Vector3(-ray.z,0.,ray.x)
		var bedrock := ray*bed.y
		# Kinks follow planes of weakness. Secondary fractures leave the main
		# seam at a sharp angle and taper before reaching the spell's perimeter.
		var root := ray*(.35+.09*sin(i)) + side*.10*cos(i)
		var knuckle := ray*(bed.y*.45) + side*.27*sin(i*1.83)
		var fork := ray*(bed.y*.76) - side*.16
		ribbon(batch,[root,knuckle,knuckle+ray*.13+side*.19,fork,bedrock,ray*(3.03+.21*sin(i))+side*.11],.064)
		ribbon(batch,[knuckle,knuckle+ray*.20+side*.35,knuckle+ray*.67+side*.47,knuckle+ray*.78+side*.74],.036)
		ribbon(batch,[fork,fork+ray*.23-side*.26,fork+ray*.64-side*.34],.032)
		var bearing := bed.x + bed.w
		crystal(batch,bedrock,bed.z*.84,.23*bed.z,bearing,.34, i)
		crystal(batch,bedrock+side*.16-ray*.07,.51*bed.z,.16,bearing+1.93,.62, i+2)
		if i % 2 == 0:
			crystal(batch,bedrock-side*.19,.39*bed.z,.13,bearing-1.42,.78, i+4)
	return batch.commit()

static func ribbon(batch:SurfaceTool, path:Array, width:float) -> void:
	var rims := PackedVector3Array()
	for i in path.size():
		var tangent: Vector3 = (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var lateral := Vector3(-tangent.z,0.,tangent.x)
		rims.append(lateral*width*lerpf(1.,.12,i/float(path.size()-1)))
	for i in range(path.size()-1):
		for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
			var j := i+corner.x
			var point: Vector3 = path[j] + rims[j]*(corner.y*2.-1.)
			batch.set_normal(Vector3.UP)
			batch.set_uv(Vector2(point.length()/3.4,corner.y))
			batch.set_uv2(Vector2.ZERO)
			batch.add_vertex(point+Vector3.UP*FLOOR)

static func crystal(batch:SurfaceTool, foot:Vector3, height:float, width:float, angle:float, rake:float, seed:int) -> void:
	var broad := Vector3(cos(angle),0.,sin(angle))
	var bevel := Vector3(-broad.z,0.,broad.x)
	var base := foot + Vector3.UP*FLOOR
	var stem := (Vector3.UP + broad*rake + bevel*.11)*height
	var top := base+stem+broad*width*.64
	var lower := PackedVector3Array()
	var shoulder := PackedVector3Array()
	var crest := PackedVector3Array()
	for j in SECTION.size():
		var edge: Vector2 = SECTION[j]
		var crosscut := (broad*edge.x+bevel*edge.y)*width
		var upper := .63 + edge.x*.18 + .045*sin(j*2.17+seed)
		lower.append(base+crosscut*.67)
		shoulder.append(base+stem*upper+crosscut)
		crest.append(top+crosscut*.28-Vector3.UP*height*(.13-.08*edge.x+.037*sin(seed+j)))
	var delay := .028+.080*foot.length()/3.4
	for j in SECTION.size():
		var k := (j+1)%SECTION.size()
		var outward := lower[j].lerp(lower[k],.5)-base
		facet(batch,lower[j],lower[k],shoulder[k],Vector3(0,1,1),outward,base.y,height,delay)
		facet(batch,lower[j],shoulder[k],shoulder[j],Vector3(0,1,0),outward,base.y,height,delay)
		facet(batch,shoulder[j],shoulder[k],crest[k],Vector3(0,1,1),outward,base.y,height,delay)
		facet(batch,shoulder[j],crest[k],crest[j],Vector3(0,1,0),outward,base.y,height,delay)
		facet(batch,crest[j],crest[k],top,Vector3(0,1,.48),Vector3.UP,base.y,height,delay)

static func facet(batch:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,across:Vector3,outside:Vector3,base_y:float,height:float,delay:float) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var vertices := [a,b,c]
	var order := [0,1,2]
	if normal.dot(outside) < 0.:
		normal = -normal
		order = [0,2,1]
	for i: int in order:
		var p: Vector3 = vertices[i]
		batch.set_normal(normal)
		batch.set_uv(Vector2(delay,clampf((p.y-base_y)/height,0.,1.)))
		batch.set_uv2(Vector2(1.,across[i]))
		batch.add_vertex(p)
