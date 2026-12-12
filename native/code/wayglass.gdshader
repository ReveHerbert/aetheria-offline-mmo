shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D mineral : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float current = 0.;
varying vec3 stone;

void vertex() {
	stone=VERTEX;
}

void fragment() {
	vec2 p=stone.xz;
	float radius=length(p);
	float grain=texture(mineral,p*2.7).g;
	float band=sin(radius*136.+grain*3.+4.*p.x);
	float shore=smoothstep(.455,.58,radius);
	float a=texture(mineral,p*vec2(.58,2.)+vec2(.04,-.11)*current).r;
	float b=texture(mineral,p.yx*vec2(4.,.96)+vec2(.15,.06)*current).g;
	float tide=.61*a+.39*b;
	float foam=smoothstep(.55,.72,tide+.038*band);
	float glint=pow(1.-max(0.,dot(VIEW,NORMAL)),3.);
	vec3 shell=COLOR.rgb*(.25+.35*grain+.073*band)+vec3(.11,.18,.21)*glint;
	vec3 sea=mix(vec3(.006,.026,.067),vec3(.028,.127,.148),tide);
	ALBEDO=mix(sea,shell,shore);
	EMISSION=vec3(.12,.59,.56)*(1.-shore)*(.16+.96*foam);
	EMISSION+=vec3(.084,.20,.25)*shore*max(0.,band)*grain;
	ROUGHNESS=mix(.19,.41,shore)+grain*.12;
	METALLIC=.3+.17*shore;
}
