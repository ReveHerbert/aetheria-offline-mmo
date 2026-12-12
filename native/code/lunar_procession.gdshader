shader_type spatial;
render_mode cull_disabled;
uniform bool eclipse;
uniform sampler2D tarnish:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 tide;
varying vec3 local;
varying float kind;
void vertex(){
	local=VERTEX;
	kind=UV2.x;
	float rise=(.054*sin(tide.z*1.09+local.x*2.2)+tide.x*.121)*UV2.y;
	VERTEX.y+=rise;
}
void fragment(){
	vec3 metal=texture(tarnish,UV*vec2(1.38,4.7)).rgb;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	vec3 mist=eclipse?vec3(.13,.49,.55):vec3(.41,.69,.89);
	vec3 silver=mix(COLOR.rgb*vec3(.61,.79,.96),mist,rim*.44);
	ALBEDO=silver*(.31+metal.r*.64);
	ROUGHNESS=.23+metal.g*.46;
	METALLIC=kind>1.5?.71:.36;
	float gleam=.5+.5*cos(tide.z*.94-local.y*3.+abs(local.x-2.19)*1.6);
	EMISSION=mist*(.036+.126*rim+.061*tide.x)*(.13+.64*gleam);
	if(kind>3.5)EMISSION+=mist*(.39+.68*gleam+tide.x*.49);
}
