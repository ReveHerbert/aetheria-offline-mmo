shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec3 span = vec3(1.,0.,0.);
instance uniform float progress = 0.;
instance uniform float landing = 0.;
instance uniform float self_cast = 0.;
uniform vec3 deep_water : source_color = vec3(.23,.48,.56);
uniform vec3 pearl : source_color = vec3(.86,.95,.89);
varying float branch;

// Each strip follows the edge of a small current. On arrival the water turns
// upward around the robe and separates into three tapering silver crests.
vec3 course(float t, float strand) {
	float arch = sin(PI*t);
	float phase = strand*2.094 + progress*2.7;
	if (landing > .5) {
		float angle = phase + 2.85*t + .42*progress;
		float radius = (.39 + .27*arch + .18*progress)*(1.-.38*t);
		return vec3(cos(angle)*radius, -.68+.98*t+.17*progress, sin(angle)*radius);
	}
	if (self_cast > .5) {
		float angle = 4.65*t + phase;
		return span*t + arch*vec3(.46*cos(angle), .35+.15*sin(2.*angle), .46*sin(angle));
	}
	vec3 side = normalize(vec3(span.z+.0003,0.,-span.x));
	float swell = min(.29,length(span)*.07);
	return span*t + arch*(side*swell*sin(6.8*t+phase) +
		vec3(0., .34 + min(.68,length(span)*.065) + .13*cos(7.5*t+phase), 0.));
}

void vertex() {
	float t = UV.x;
	branch = VERTEX.z;
	vec3 point = course(t,branch);
	vec3 tangent = course(min(1.,t+.009),branch)-course(max(0.,t-.009),branch);
	vec3 view = CAMERA_POSITION_WORLD - (MODEL_MATRIX*vec4(point,1.)).xyz;
	vec3 across = normalize(cross(tangent,view) + vec3(.00001));
	float taper = .28+.72*sin(PI*t);
	float width = mix(.053,.081,landing)*taper*(branch > 1.5 ? .68 : 1.);
	VERTEX = point + across*(UV.y*2.-1.)*width;
}

void fragment() {
	float t = UV.x;
	float rim = abs(2.*UV.y-1.);
	float silk = 1.-smoothstep(.59,1.,rim);
	float crest = pow(1.-rim,3.);
	float wave = .5+.5*cos(17.*t - 17.*progress + branch*1.7);
	float bright = .20+.34*crest+.46*pow(wave,4.);
	float fade = smoothstep(0.,.065,progress);
	if (landing < .5) {
		float head = min(1.13, .08+2.35*progress-.045*branch);
		fade *= (1.-smoothstep(head-.10,head,t))*(1.-.27*smoothstep(.88,1.,progress));
	} else {
		fade *= (1.-smoothstep(.36,1.,progress))*smoothstep(0.,.13,t)*(1.-smoothstep(.69,1.,t));
	}
	ALBEDO = mix(deep_water,pearl,bright);
	EMISSION = ALBEDO*(.36+.84*bright);
	ALPHA = fade*silk*(.42+.5*bright);
}
