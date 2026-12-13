shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D garden : source_color,filter_linear_mipmap,repeat_disable;
uniform vec2 sites[5];
uniform int site_count;
uniform float reach;
uniform float impact;
instance uniform float elapsed = 0.;
instance uniform float closure = 0.;
instance uniform float exposure = 0.;
varying vec2 world_point;

float stroke(float dist, float width, float feather) {
	return 1. - smoothstep(width, width + feather, abs(dist));
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	// Evaluate one signed distance to the whole chord. No brighter wash
	// at intersections, no interior seams pretending to be exits.
	float nearest_sq = 100000.;
	vec2 local = vec2(0.);
	for (int i = 0; i < site_count; i++) {
		vec2 delta = world_point - sites[i];
		float d = dot(delta, delta);
		if (d < nearest_sq) {
			nearest_sq = d;
			local = delta;
		}
	}
	float dist = sqrt(nearest_sq);
	float edge = reach - dist;
	float aa = clamp(fwidth(edge), .008, .046);
	float depth = textureLod(scene_depth, SCREEN_UV, 0.).r;
	vec4 under = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., depth, 1.);
	float support = 1. - smoothstep(.40, 1., VERTEX.z - under.z / max(.00001, under.w));
	float after = clamp((elapsed - impact) / (1. - impact), .0, 1.);
	float fading = 1. - smoothstep(.0, 1., after);
	float inside = smoothstep(.0, aa, edge);
	float tide = smoothstep(.40, 1., closure);
	// World-space flowers run through the seams of the entire choir.
	vec2 p=world_point;
	float rivulet=sin(p.x*7.+sin(p.y*8.)+closure*1.35)*.5+.5;
	float foam=sin(p.y*11.+cos(p.x*7.)*1.72+3.*rivulet)*.5+.5;
	vec2 uv=.5+.48*sin(p*.62+.65*vec2(sin(p.y),cos(p.x)))+vec2(.024,-.017)*rivulet;
	vec3 leaf=texture(garden,vec2(.5)+.5*clamp(uv,.012,.988)).rgb;
	float pearl=stroke(edge-.09-.14*foam,.017+.034*rivulet,aa);
	float growth=1.-smoothstep(.0,.32,dist/reach-.32-.72*closure-.19*foam);
	float channel=1.-smoothstep(.025,.18+foam*.29,edge);
	vec3 mist=mix(vec3(.79,.52,1.),vec3(1.,.72,.19),exposure*tide*.65);
	vec3 color=leaf*(.8+growth*.85)+vec3(.039,.032,.08)+mist*(.18+.59*pearl+.53*rivulet)*channel;
	float alpha=inside*(.55+.24*growth+.14*foam+.36*pearl);
	if (elapsed >= impact) {
		color=mix(color,vec3(.65,1.,.96),.44);
		alpha*=fading*(1.-smoothstep(.0,.23,after-dist/reach));
	}
	ALBEDO=color;
	EMISSION=color*(.24+.51*tide*pearl+.1*growth);
	ALPHA=clamp(alpha*support,.0,.98);
}
