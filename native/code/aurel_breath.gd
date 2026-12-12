extends Node3D

# Local +Z follows the locked ground line or the moving jet. The ground and air
# each use a shared mesh and material. Simulation time also stops their motion.
const AFTERGLOW := .90
const FLOOR_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
instance uniform vec4 passage = vec4(0.0,0.0,1.0,0.0);
instance uniform float reach = 22.0;
varying vec2 tile;
varying float floor_y;
void vertex() {
	tile = VERTEX.xz;
	floor_y = (MODEL_MATRIX * vec4(VERTEX,1.)).y;
}
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),
		mix(hash(cell+vec2(0.,1.)),hash(cell+vec2(1.)),f.x),f.y);
}
float crystal_edges(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float near1 = 8.;
	float near2 = 8.;
	for (int j=-1; j<=1; j++) {
		for (int i=-1; i<=1; i++) {
			vec2 off = vec2(float(i),float(j));
			vec2 key = cell+off;
			vec2 seed = .18+.64*vec2(hash(key),hash(key+vec2(36.2,17.1)));
			vec2 diff = off+seed-f;
			float d = dot(diff,diff);
			near2 = min(near2,max(near1,d));
			near1 = min(near1,d);
		}
	}
	return 1.-smoothstep(.012,.085,near2-near1);
}
void fragment() {
	float depth = texture(opaque_depth,SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV*2.-1.,depth);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = depth*2.-1.;
	#endif
	vec4 eye = INV_PROJECTION_MATRIX*vec4(ndc,1.);
	float solid_y = (INV_VIEW_MATRIX*vec4(eye.xyz/max(.00001,eye.w),1.)).y;
	if (solid_y < floor_y-.38) { discard; }
	float x = tile.x;
	float u = tile.y*.5+.5;
	float z = u*reach;
	float across = abs(x);
	float aa = max(fwidth(x),.008);
	float banks = 1.-smoothstep(.007,.012+aa,abs(across-.952));
	float thread = 1.-smoothstep(.002,.006+aa,across);
	float tips = smoothstep(0.,.20,z)*smoothstep(0.,.20,reach-z);
	float cut = .72*grain(vec2(sign(x)*7.,z*.76))+.28*grain(vec2(sign(x)*5.,z*3.1));
	float score = .12+.88*smoothstep(.27,.75,cut);
	float wind = .55+.45*cos(z*2.7-passage.y*7.7);
	float survey = (.32*banks*score + .074*thread*wind)*tips;
	float drift = grain(vec2(x*4.1+z*.16,z*.79));
	float needle = grain(vec2(x*25.+drift*3.8,z*2.7));
	float behind = passage.x*reach-z;
	float shore = .63+.27*drift+.12*needle;
	float frost = (1.-smoothstep(shore-.16,shore+.045,across))*
		smoothstep(-.35,.17,behind+.73*(drift-.5))*smoothstep(0.,.018,passage.x);
	float cracks = 0.;
	if (frost>.007) {
		vec2 stones = vec2(x*7.7+z*.78,z*2.65-x*.8)+drift*.48;
		cracks = crystal_edges(stones)*smoothstep(.23,.66,needle+.19*drift);
	}
	float rim = exp(-abs(behind+.47*(needle-.5))*3.2)*frost*passage.w;
	float dust = frost*(.045+.25*drift+.24*needle+.22*cracks);
	vec3 silver = mix(vec3(.12,.22,.29),vec3(.59,.73,.77),clamp(cracks*.69+needle*.60,0.,1.));
	ALBEDO = mix(vec3(.32,.49,.56),silver,frost)+rim*vec3(.20,.30,.33);
	ALPHA = clamp((survey*(1.-.78*frost)+dust+rim*.36)*tips*passage.z,0.,.89);
}
"""

const AIR_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
instance uniform vec2 gust = vec2(0.,1.);
varying float mode;
varying float ribbon;
varying float along;
float hash(float n) { return fract(sin(n*37.31+8.7)*4371.52); }
void vertex() {
	ribbon = UV2.x;
	mode = UV2.y;
	float t = UV.x;
	float v = UV.y*2.-1.;
	float time = gust.x;
	float cone = .036+.89*pow(t,.80);
	vec2 curve = t*t*vec2(.11*sin(t*8.-time*9.),.09*cos(t*9.-time*7.));
	if (mode<.5) {
		float angle = ribbon*1.047+.15*sin(t*5.-time*5.+ribbon);
		float billow = .86+.12*sin(t*17.-time*12.+ribbon);
		VERTEX.xy = curve + vec2(cos(angle),sin(angle))*cone*v*billow;
	} else if (mode<1.5) {
		float angle = ribbon*2.40+t*3.2+.22*sin(t*11.-time*8.+ribbon);
		vec2 radial = vec2(cos(angle),sin(angle));
		float veil = .46+.34*hash(ribbon)+.10*sin(t*16.-time*11.+ribbon);
		VERTEX.xy = curve + radial*cone*veil + vec2(-radial.y,radial.x)*cone*v*.068;
	} else {
		float flight = fract(hash(ribbon+4.)+time*(1.3+hash(ribbon)*.7));
		t = clamp(flight+(UV.x-.5)*(.012+.026*hash(ribbon+2.)),0.,1.);
		float angle = ribbon*2.4+flight*1.8;
		vec2 radial = vec2(cos(angle),sin(angle));
		VERTEX.xy = radial*(.05+t*(.24+.9*hash(ribbon+3.)))
			+ vec2(-radial.y,radial.x)*v*(.008+.017*t);
	}
	along = t;
	VERTEX.z = t;
}
void fragment() {
	float x = UV.y*2.-1.;
	float u = along;
	float time = gust.x;
	float fade = smoothstep(0.,.055,u)*(1.-smoothstep(.88,1.,u));
	float alpha;
	vec3 color;
	if (mode<.5) {
		float waves = sin(17.*u+4.3*x-time*12.+ribbon*1.3)
			+.50*sin(43.*u-8.3*x-time*20.-ribbon)+.24*sin(88.*u+16.*x-time*29.);
		float eddy = .5+.5*sin(6.6*x+waves*1.8-11.*u+ribbon);
		float mantle = 1.-smoothstep(.16,.96,abs(x)+.11*waves);
		float core = exp(-16.*x*x)*(1.-smoothstep(.32,.89,u));
		color = mix(vec3(.28,.44,.53),vec3(.76,.88,.90),eddy*.69+core*.28);
		alpha = (.13+.33*eddy+.17*core)*mantle;
	} else if (mode<1.5) {
		float threads = smoothstep(-.43,.57,sin(24.*u-time*18.+ribbon)+.43*sin(67.*u-time*37.));
		alpha = (1.-smoothstep(.06,1.,abs(x)))*threads*.66;
		color = mix(vec3(.50,.73,.81),vec3(.88,.96,.96),threads);
	} else {
		alpha = (1.-abs(x))*sin(3.14159*UV.x)*.85;
		color = vec3(.82,.93,.97);
	}
	ALBEDO = color;
	ALPHA = clamp(alpha*fade*gust.y,0.,.87);
}
"""

static var _floor_mesh: PlaneMesh
static var _air_mesh: ArrayMesh
var lane := MeshInstance3D.new()
var plume := MeshInstance3D.new()
var coverage := 0.
var released := false
var _age := 0.
var _fade_age := 0.
var _power := 0.

static func _material(source: String, priority: int) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = source
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	return material

static func _ribbons(surface: SurfaceTool, count: int, segments: int, kind: int, first: int) -> int:
	for strand in count:
		for j in range(segments+1):
			var t := float(j)/segments
			for side in 2:
				surface.set_uv(Vector2(t,side))
				surface.set_uv2(Vector2(strand,kind))
				surface.add_vertex(Vector3(side*2.-1.,0.,t))
		for j in segments:
			var corner := first+2*j
			for index in [0,1,2,2,1,3]:
				surface.add_index(corner+index)
		first += 2*(segments+1)
	return first

static func _prepare_meshes() -> void:
	if _floor_mesh: return
	_floor_mesh = PlaneMesh.new()
	_floor_mesh.size = Vector2(2.,2.)
	_floor_mesh.material = _material(FLOOR_SHADER,1)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_material(AIR_SHADER,2))
	var first := _ribbons(surface,3,28,0,0)
	first = _ribbons(surface,8,24,1,first)
	_ribbons(surface,30,1,2,first)
	_air_mesh = surface.commit()

func setup(origin: Vector3, finish: Vector3, radius: float) -> void:
	_prepare_meshes()
	name = "AurelBreath"
	lane.name = "LockedGround"
	plume.name = "FrostJet"
	lane.mesh = _floor_mesh
	plume.mesh = _air_mesh
	plume.custom_aabb = AABB(Vector3(-1.6,-1.6,-.05),Vector3(3.2,3.2,1.1))
	for piece: MeshInstance3D in [lane,plume]:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(piece)
	var delta := Vector3(finish.x-origin.x,0.,finish.z-origin.z)
	var distance := maxf(delta.length(),.001)
	var axis := delta.normalized() if delta.length_squared()>.000001 else Vector3.FORWARD
	var side := Vector3(axis.z,0.,-axis.x)
	lane.transform = Transform3D(Basis(side*radius,Vector3.UP,axis*distance*.5),origin+delta*.5+Vector3.UP*.081)
	lane.set_instance_shader_parameter("reach",distance)
	plume.hide()
	_update_ground()

func draw_sweep(mouth: Vector3, strike: Vector3, fraction: float, intensity: float) -> void:
	if released: return
	coverage = maxf(coverage,clampf(fraction,0.,1.))
	_power = clampf(intensity,0.,1.)
	var span := strike+Vector3.UP*.065-mouth
	plume.visible = _power>.005 and span.length_squared()>.00001
	if plume.visible:
		var axis := span.normalized()
		var camera := get_viewport().get_camera_3d()
		var sight := camera.global_basis.z if camera else Vector3(.1,.8,.6)
		var side := axis.cross(sight).normalized()
		if side.length_squared()<.001:
			side = axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT).normalized()
		plume.transform = Transform3D(Basis(side,axis.cross(side).normalized(),span),mouth)
		plume.set_instance_shader_parameter("gust",Vector2(_age,_power))
	_update_ground()

func release() -> void:
	if released: return
	released = true
	_power = 0.
	plume.hide()
	_update_ground()

func _update_ground() -> void:
	var opacity := 1.-smoothstep(0.,AFTERGLOW,_fade_age) if released else 1.
	lane.set_instance_shader_parameter("passage",Vector4(coverage,_age,opacity,_power))

func advance(dt: float) -> bool:
	_age += dt
	if released:
		_fade_age += dt
		if _fade_age>=AFTERGLOW: return true
	_update_ground()
	return false
