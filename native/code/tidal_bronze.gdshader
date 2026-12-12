shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec4 bronze : source_color = vec4(.41, .36, .29, 1.);
uniform vec4 oxide : source_color = vec4(.18, .27, .27, 1.);
uniform vec4 salt : source_color = vec4(.57, .61, .57, 1.);
uniform vec4 stone_color : source_color = vec4(.32,.35,.36,1.);
uniform sampler2D slate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int surface_kind = 0;
varying vec3 world_p;
varying vec3 world_n;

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
void vertex() {
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	float worn = noise3(world_p*vec3(2.7,.74,2.7));
	float runs = noise3(world_p*vec3(13.,2.8,13.));
	float pits = noise3(world_p*24.);
	float bloom = smoothstep(.47,.67,worn*.58+runs*.42);
	float deposit = smoothstep(.66,.81,.34*worn+.38*runs+.28*pits);
	ALBEDO = mix(mix(bronze.rgb,oxide.rgb,bloom),salt.rgb,deposit*.72) * (.79+.28*pits);
	ROUGHNESS = .59+.15*bloom+.12*deposit;
	METALLIC = .48-.24*bloom-.13*deposit;
	SPECULAR = .31;
	if (surface_kind==1) {
		vec3 w = pow(abs(normalize(world_n)),vec3(5.));
		w /= max(w.x+w.y+w.z,.001);
		vec3 p = world_p*.72;
		vec3 rock = texture(slate,p.zy).rgb*w.x + texture(slate,p.xz).rgb*w.y + texture(slate,p.xy).rgb*w.z;
		float salt_streak = smoothstep(.65,.82,.59*runs+.41*worn);
		ALBEDO = stone_color.rgb * (.49+rock*2.7+.13*pits) + salt.rgb * .09*salt_streak;
		ROUGHNESS = .78+.11*pits;
		METALLIC = .035;
		SPECULAR = .22;
	} else if (surface_kind==2) {
		ALBEDO *= .59;
		ROUGHNESS = .77+.08*pits;
		METALLIC = .27;
		SPECULAR = .19;
	}
}
