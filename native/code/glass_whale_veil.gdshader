shader_type spatial;
render_mode cull_disabled, blend_add, depth_draw_never, unshaded, shadows_disabled;
#include "res://code/glass_whale_current.gdshaderinc"
uniform sampler2D silk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int style = 0;
void vertex() {
	VERTEX=sound_wave(VERTEX,TIME,UV2.x,UV2.y);
}
void fragment() {
	float t=UV.x;
	float v=UV.y;
	float strand=.5+.5*sin(v*21.+t*7.+TIME+sin(t*12.7));
	float veil=texture(silk,vec2(t-.281*TIME,v*.83)).g;
	float taper=sin(PI*t)*(1.-smoothstep(.72,1.,v))*smoothstep(.0,.13,v);
	vec3 ice=style==2 ? vec3(.08,.73,.52) : (style==1 ? vec3(.51,.76,.97) : vec3(.13,.43,.84));
	ALBEDO=mix(ice,vec3(.143,.693,.621),.46*strand+.24);
	ALPHA=clamp(taper*(.036+.126*veil+.058*strand)*(.71+.34*strand),0.,.28);
}
