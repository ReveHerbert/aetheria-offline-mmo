extends Node3D

# Local +Z follows the ground segment. One cached, transparent mesh holds the
# four folds of water and the drops. Magic supplies elapsed simulation time.
const LIFE := .54
const STEPS := 22
const DROPS := 12
static var _surface: ArrayMesh
const FOAM := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
instance uniform float elapsed = 0.;
// Metres travelled, rise, travel time, strength.
instance uniform vec4 course = vec4(3.6,.0,.18,1.);
varying float strength;
varying float drift;
varying float ripple;

void vertex() {
	float along = VERTEX.z;
	// HubStep travels s = u*(1.55-.55*u) for every bounded distance.
	// Invert that curve so even a short wake follows the wizard's heels.
	float arrival = 2.*along/(1.55+sqrt(max(.0,2.4025-2.2*along)));
	float t = elapsed*.54-arrival*course.z;
	float lane = UV2.x;
	float k = UV2.y;
	float side = sign(lane);
	float size = course.w;
	vec3 p = vec3(.0,along*course.y+.071,along*course.x);
	vec2 lens = vec2(.0);
	if (lane != .0) {
		// The two lower folds spread after the foot has already gone by.
		float lace = step(1.5,abs(lane));
		float a = clamp((t-lace*.022)/(.34-lace*.063),.0,1.);
		float wave = sin(11.4*along-4.1*a+side*1.72+lace*2.7);
		float swell = sin(3.14159*a);
		float bell = sqrt(max(.0,sin(along*3.14159)));
		float reach = (.076+.26*a+.069*wave*swell+.08*lace)*size;
		float span = (.113-.079*lace)*(.19+.81*bell)*(.49+.51*swell)*size;
		p.x = side*reach+UV.y*span;
		p.y += size*(.042+.067*wave*wave)*swell+.026*UV.y*side*swell;
		strength = smoothstep(.0,.11,a)*(1.-smoothstep(.19,1.,a));
		strength *= size*(.28+.72*bell)*(.59+.15*lace);
		drift = a;
		ripple = wave;
	} else {
		// A handful of pearl drops shed from the high side of the wake.
		float a = clamp(t/(.218+.099*k),.0,1.);
		float flight = a*(.218+.099*k);
		p.x += VERTEX.x*(.09+flight*(.6+.73*k))*size;
		p.z -= (.21+.32*k)*flight*size;
		p.y += size*max(.0,(1.39+.65*k)*flight-5.31*flight*flight);
		lens = UV*(.036+.041*k)*size*(1.-.52*a);
		strength = smoothstep(.0,.08,a)*(1.-smoothstep(.28,1.,a))*.82*size;
		drift = a;
		ripple = k;
	}
	vec4 eye = MODELVIEW_MATRIX*vec4(p,1.);
	eye.xy += lens;
	POSITION = PROJECTION_MATRIX*eye;
}

void fragment() {
	vec3 tide = vec3(.073,.61,.49);
	vec3 mint = vec3(.68,1.19,.96);
	float energy;
	float pearl;
	if (UV2.x != .0) {
		float r = abs(UV.y);
		float aa = clamp(fwidth(r)*.38,.01,.23);
		float foam = 1.-smoothstep(.018,.165+aa,abs(UV.y-.38*ripple));
		float veil = (1.-smoothstep(.05,1.,r))*(.51+.16*ripple);
		float broken = .72+.28*sin(UV.x*38.+5.*ripple-4.*drift);
		energy = (veil+.76*foam)*broken;
		pearl = foam*(.75-.43*drift);
	} else {
		float r = length(UV);
		pearl = exp(-12.*r*r);
		energy = (.89*pearl+.41*exp(-3.7*r))*(1.-smoothstep(.66,1.,r));
	}
	ALBEDO = mix(tide,mint,pearl);
	ALPHA = clamp(energy*strength,.0,.83);
}
"""

static func cast(g,start:Vector3,end:Vector3) -> void:
	if not start.is_finite() or not end.is_finite() or not is_instance_valid(g.magic):return
	var delta := end-start
	var distance := Vector2(delta.x,delta.z).length()
	if distance<.035:return
	if not _surface:_surface = _build()
	var wake := MeshInstance3D.new()
	wake.name = "ShoreWake"
	wake.mesh = _surface
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	wake.position = start
	wake.rotation.y = atan2(delta.x,delta.z)
	wake.custom_aabb = AABB(Vector3(-.72,minf(0.,delta.y)-.07,-.24),Vector3(1.44,.55+absf(delta.y),distance+.4))
	var flow := Vector4(distance,delta.y,.18,smoothstep(.025,.97,distance))
	wake.set_instance_shader_parameter("course",flow)
	g.magic.add_child(wake)
	# Uses Magic.advance's normalised elapsed channel and Magic.clear's
	# synchronous travel cleanup. No independent timer, process or tween.
	g.magic.flashes.append({"node":wake,"left":LIFE,"max":LIFE,"floor_flash":true})

static func _build() -> ArrayMesh:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = FOAM
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(mat)
	var idx := 0
	for lane:float in [-1.,1.,-2.,2.]:
		mesh.set_uv2(Vector2(lane,0.))
		for i in STEPS+1:
			var u := float(i)/STEPS
			for edge:float in [-1.,1.]:
				mesh.set_uv(Vector2(u,edge))
				mesh.add_vertex(Vector3(0.,0.,u))
			if i:
				for n:int in [-2,-1,0,0,-1,1]:mesh.add_index(idx+n)
			idx += 2
	for i in DROPS:
		var phase := fposmod(.19+i*.618034,1.)
		var u := .05+.88*float(i)/(DROPS-1)
		mesh.set_uv2(Vector2(.0,phase))
		for corner:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			mesh.set_uv(corner)
			mesh.add_vertex(Vector3(-1. if i%2 else 1.,.0,u))
		for n:int in [0,1,2,0,2,3]:mesh.add_index(idx+n)
		idx += 4
	return mesh.commit()
