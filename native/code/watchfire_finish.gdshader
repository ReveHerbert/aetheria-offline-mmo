shader_type spatial;
render_mode cull_disabled;

uniform vec4 tint : source_color;
uniform float metal;
uniform float finish;
varying vec3 surface_point;

float grain(vec3 p) {
	p = fract(p*.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(mix(grain(i),grain(i+vec3(1,0,0)),f.x),
		mix(grain(i+vec3(0,1,0)),grain(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(grain(i+vec3(0,0,1)),grain(i+vec3(1,0,1)),f.x),
		mix(grain(i+vec3(0,1,1)),grain(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() { surface_point = VERTEX; }
void fragment() {
	float bed = noise3(surface_point*9.);
	float pits = noise3(surface_point*45.);
	float salt = smoothstep(.56,.82,bed*.62+pits*.38);
	ALBEDO = tint.rgb * (.62+.54*bed+.23*pits) + vec3(.035,.058,.063)*salt;
	METALLIC = metal*(1.-.46*salt);
	ROUGHNESS = clamp(finish + .22*(pits-.5)+.19*salt,.23,.95);
}
