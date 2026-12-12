shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 site_position;

void vertex() {
	site_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = site_position.xz;
	vec2 mineral_uv = UV * 1.52;
	vec3 sample_rgb = texture(stone, mineral_uv).rgb;
	// Grade the authored limestone in the same color space in both renderers.
	vec3 rock = OUTPUT_IS_SRGB ? sample_rgb : pow(max(sample_rgb,vec3(0.)),vec3(1./2.2));
	float density = dot(rock,vec3(.24,.63,.13));
	float bedding = texture(grain, p*vec2(.046,.065)+vec2(.15,-.21)).r;
	float bevel = smoothstep(.18,.30,UV2.y)*(1.-smoothstep(.38,.60,UV2.y));
	float seam = smoothstep(.46,.64,UV2.y);

	// Keep the painted shell fragments visible above the darker stone matrix.
	vec3 pigment = vec3(.024,.031,.034) + mix(vec3(density),rock,.82)*vec3(.59,.59,.56);
	pigment *= mix(.78,1.07,UV2.x);
	pigment *= 1.+(bedding-.58)*.17;
	pigment *= mix(1.,.61,seam);
	pigment *= 1.+bevel*.065;
	float pits = 1.-smoothstep(.13,.33,density);
	float depression = 1.-smoothstep(-.032,-.014,site_position.y);
	// Surface water catches first in pores of the lowest flags and cut joints.
	float film = smoothstep(.58,.73,bedding)*pits*mix(depression,seam,.26);
	film *= smoothstep(-.28,-.075,site_position.y);
	// Salt spray reaches the edge joints and dries on the higher stones.
	float run = abs(p.x+.072);
	float margin = min(p.y+7.047-.12*run,8.331-.045*run-p.y);
	float tide_mark = margin + (bedding-.58)*1.65 + (density-.215)*.81;
	float brine = 1.-smoothstep(.08,1.83,tide_mark);
	float crust = 1.-smoothstep(.03,.35,abs(tide_mark-.89));
	film = max(film,brine*(.26 + .49*pits + .16*bevel));
	pigment = mix(pigment, vec3(.21,.235,.217), crust*.30*(.36+.64*bevel));
	pigment *= mix(vec3(1.),vec3(.53,.67,.68),brine);
	pigment *= mix(vec3(1.),vec3(.74,.80,.84),film);
	ALBEDO = OUTPUT_IS_SRGB ? pigment : pow(pigment,vec3(2.2));
	NORMAL_MAP = texture(relief,mineral_uv).rgb;
	NORMAL_MAP_DEPTH = mix(.62,.31,film);
	float dry = mix(.87,.75,smoothstep(.28,.65,density)) - .055*bevel;
	ROUGHNESS = mix(dry,.37,film);
	METALLIC = 0.;
	SPECULAR = mix(.23,.44,film);
}
