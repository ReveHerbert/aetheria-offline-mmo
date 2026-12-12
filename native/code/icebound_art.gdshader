shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D veins : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D silk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int district = 0;
uniform vec2 passage = vec2(0.);
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	// Offset the entire fruit together. The stem stays inside the fruit.
	float wind = sin(1.05*passage.x+VERTEX.x*.813+VERTEX.y*.12);
	if (UV.x>4.5) {
		VERTEX.y += (.024+.037*passage.y)*wind;
		VERTEX.x += .018*sin(passage.x+VERTEX.z);
	} else if (UV.x>3.5) {
		VERTEX.y += .072*wind;
		VERTEX.x += .042*sin(passage.x*.72+VERTEX.y);
	}
}

void fragment() {
	vec3 local = rest;
	vec2 p = vec2(local.x+.47*local.z,local.y+.23*local.z);
	float mineral = texture(slate,p*.49).g;
	float grain = texture(veins,p*2.7).g;
	float wet = smoothstep(.042,.26,texture(silk,p*.47).b);
	float rim = 1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	vec3 base = COLOR.rgb;
	vec3 ice = district==0 ? vec3(.14,.68,.67) :
		(district==1 ? vec3(.105,.36,.91) :
		(district==2 ? vec3(.48,.72,.92) : vec3(.12,.75,.53)));
	float beat = .5+.5*sin(passage.x*1.65-rest.x*1.14+rest.y*1.3);
	float tide = .38+passage.y*.41+.14*beat;
	vec3 emission = vec3(.0);
	float rough = .59;
	float metallic = .0;
	float band = sin(local.y*23.+local.x*2.1+mineral*11.+grain*.33);
	float foam = smoothstep(.72,.93,band)*smoothstep(.17,.72,wet);
	vec3 albedo = base*(.48+.85*mineral+.18*wet+.08*foam);
	if (UV.x<.5) {
		albedo += ice*(.04*foam+.056*rim*rim);
		rough = .39+.28*grain;
		emission = ice*rim*rim*.046*tide;
	} else if (UV.x<1.5) {
		albedo = base*(.69+.38*grain);
		albedo = mix(albedo,vec3(.039,.192,.189),wet*.25);
		metallic = .72;
		rough = .29+.18*mineral;
	} else if (UV.x<2.5) {
		albedo = base*.42;
		emission = ice*(.25+.41*beat)*tide;
		rough = .22;
	} else if (UV.x<3.5) {
		// Submerged, clockwise sheets, then a sharp thread of reflected sky.
		float r = UV.y;
		vec2 center = local.x< -5.36 ? vec2(-8.04,1.08) :
			(local.x<0. ? vec2(-2.688,.13) : vec2(2.59,1.48));
		vec2 offset = local.xy-center;
		float arc = atan(offset.y,offset.x+.00001)*3.+r*17.+passage.x*.55;
		float swell = texture(silk,vec2(cos(arc),sin(arc))*.21+vec2(r*3.,r)).g;
		float flow = .52+.25*sin(arc+.56*swell)+.17*wet;
		float lip = 1.-smoothstep(.0,.038+fwidth(r),abs(r-.816));
		float edge = smoothstep(.23,.94,r);
		albedo = vec3(.004,.008,.021)+ice*.133*edge*flow;
		emission = ice*edge*(flow*.26+.39*lip)*tide;
		rough = .44;
	} else if (UV.x>4.5) {
		albedo = ice*.16;
		emission = ice*(.33+.25*beat+.56*rim*rim)*tide;
		rough = .22;
	}
	ALBEDO=albedo;
	METALLIC=metallic;
	ROUGHNESS=rough;
	EMISSION=emission;
}
