shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, blend_mix, depth_draw_never;

// Each patch is stretched across two real, separately tapered rays.
// A taper to zero flutter at both struts leaves a closed seam.
uniform sampler2D silk : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool brine = false;
uniform float charge = .0;
uniform vec3 tides = vec3(.0);
varying vec3 location;

void vertex() {
	location=VERTEX;
	float edge=sin(PI*UV.x)*UV.y*UV.y;
	float wave=sin(2.27*tides.z-3.2*UV.y+UV2.x+VERTEX.z);
	VERTEX+=NORMAL*(edge*wave*(brine?.062:.033));
	float beat=1.95*tides.z+VERTEX.z*2.19;
	float flex=smoothstep(.86,2.77,-VERTEX.z);
	VERTEX.x+=(brine?.134:.058)*flex*sin(beat);
	VERTEX.y+=(brine?.058:.025)*flex*cos(beat+.65);
}

void fragment() {
	vec2 uv=UV;
	vec2 seed=vec2(.237,.133)*UV2.x;
	float wear=texture(pores,vec2(.68,1.31)*uv+seed).r;
	float rib=sin(PI*uv.x);
	float distance_to_ray=min(uv.x,1.-uv.x);
	float tendon=1.-smoothstep(.0,.137,distance_to_ray);
	float web=texture(silk,vec2(.45,.966)*uv+seed+.032*wear).g;
	float phase=UV2.x*.78;
	float scarp=abs(uv.x-.44-.069*sin(4.63*uv.y+phase)-.033*cos(16.26*uv.y+phase)-.21*(wear-.34));
	float tributary=abs(uv.x-.44+.38*sin(2.71*uv.y+phase)-.47*(uv.y-.51)-.15*(wear-.33));
	float channel=min(scarp,max(tributary,abs(uv.y-.54)-.27));
	float haze=1.-smoothstep(.0,.057,channel);
	float bolt=1.-smoothstep(.0,.0055+.55*fwidth(uv.x),channel);
	float wrinkle=pow(.5+.5*cos(68.*uv.x+3.89*uv.y+wear*1.93),3.);
	float finger=1.-smoothstep(.0,.028,distance_to_ray);
	float hem=smoothstep(.83,.993,uv.y);
	// Wind has eroded only the trailing edge. Let irregular slivers of
	// sky show through the thinner parts of older wing panels.
	vec2 holes=uv*vec2(3.21,6.52)+seed;
	vec2 chip=fract(holes)-.5;
	float old=.5+.5*cos(dot(floor(holes),vec2(13.49,48.26)));
	float thin=smoothstep(.684,.99,uv.y)*smoothstep(.043,.31,distance_to_ray);
	float perforation=smoothstep(.13,.21,length(chip)+.267*wear-.58*old*thin);
	float margin=1.-smoothstep(.03,.25,uv.y);
	float surface=clamp(.24+.27*web+.56*wear+.17*wrinkle+.22*rib,.0,1.);
	vec3 deep=brine?vec3(.014,.064,.089):vec3(.007,.017,.041);
	vec3 lit=brine?vec3(.076,.263,.269):vec3(.04,.081,.132);
	vec3 stone=mix(deep,lit,surface)*(.44+.51*web+.36*wear);
	stone*=1.-.33*tendon-.19*finger-.17*margin;
	float spread=smoothstep(.17,.49,uv.y)*(1.-smoothstep(.66,.993,uv.y));
	float light=spread*(.19*haze+.87*bolt)*(.038+.91*charge);
	vec3 luminous=brine?vec3(.056,.373,.336):vec3(.048,.277,.535);
	if(brine)light+=.037*wrinkle+.031*hem+.114*finger;
	ALBEDO=OUTPUT_IS_SRGB?pow(stone,vec3(.4545)):stone;
	EMISSION=stone*.124+luminous*light;
	ALPHA=clamp((brine?.381:.626)+.195*web+.145*wear+.22*margin+.16*tendon+.09*hem-.17*uv.y+.063*wrinkle,.22,.93);
	if(!brine)ALPHA*=mix(1.,perforation,smoothstep(.22,.75,thin));
	ROUGHNESS=.69;
	SPECULAR=.174;
}
