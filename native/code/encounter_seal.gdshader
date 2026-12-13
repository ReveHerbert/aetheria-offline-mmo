shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 silver : source_color = vec3(.70, .83, .87);
uniform vec3 bronze : source_color = vec3(.80, .68, .39);
uniform vec3 gold : source_color = vec3(1., .91, .64);
instance uniform vec4 pattern = vec4(0., 2., 2., 0.);
instance uniform float closure = 0.;
instance uniform float exposure = 0.;
instance uniform vec4 joined_ab = vec4(0.);
instance uniform vec4 joined_cd = vec4(0.);
instance uniform float joined_radius = 0.;
instance uniform float island = 0.;
varying vec3 stone_position;

uniform sampler2D profile_map : filter_linear, repeat_enable;
instance uniform vec2 source_position = vec2(0.);
instance uniform float fall = 0.;

float reach_at(vec2 point,vec2 origin){
	if(pattern.w>3.5)return 1.;
	vec2 ray=point-origin;
	float coord=atan(ray.y,ray.x+.000001)/TAU-fract(dot(origin,vec2(.21,.125)));
	return textureLod(profile_map,vec2(coord+.5/256.,.5),0.).r;
}
float distance_to_shore(vec2 point,vec2 origin){
	return length(point-origin)-joined_radius*reach_at(point,origin);
}
float other_shore(vec2 point,vec4 pair){
	return min(distance_to_shore(point,pair.xy),distance_to_shore(point,pair.zw));
}
float stroke(float distance_to_line, float width, float feather) {
	return 1. - smoothstep(width, width + feather, abs(distance_to_line));
}

void vertex() {
	stone_position = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

uniform sampler2D wild : source_color,filter_linear_mipmap,repeat_disable;

float silt(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p); f=f*f*(3.-2.*f);
	vec4 u=i.x+157.*i.y+vec4(0.,1.,157.,158.);
	vec4 a=fract(sin(mod(u,3151.))*5341.219);
	return mix(mix(a.x,a.y,f.x),mix(a.z,a.w,f.x),f.y);
}
vec3 pigment(vec2 local,vec2 cell){
	return texture(wild,.5*(cell+clamp(.5+.413*local,.012,.988))).rgb;
}
void fragment() {
	float depth=textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 under=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float support=1.-smoothstep(.40,1.,VERTEX.z-under.z/max(.00001,under.w));
	vec2 p=UV*2.-1.;
	vec2 rock=stone_position.xz;
	float age=smoothstep(.04,1.,closure);
	float rapids=silt(rock*2.7+vec2(-1.,1.)*closure*.7);
	float pore=silt(rock*11.4+rapids);
	float lace=.55*rapids+.45*pore;
	float rim=0.;
	float cover=0.;
	float shelter=0.;
	float wet=0.;
	vec3 dye=vec3(0.);
	vec3 foam=vec3(.88,.77,.29);
	if(pattern.x<.5){
		vec2 local=p*1.03;
		float r=length(local);
		float edge=reach_at(rock,source_position)-r;
		float aa=clamp(fwidth(r),.001,.03);
		float inner=pattern.w>4.5?.48:0.;
		// Feather a wash just INSIDE the actual damage boundary.
		// The dark water beneath it always covers the entire strike.
		float floor_mask=smoothstep(-aa,aa,edge);
		if(inner>0.){
			shelter=stroke(r-inner,.012+.014*pore,aa)*(.6+.4*lace);
			floor_mask*=smoothstep(-aa,aa,r-inner);
			edge=min(edge,r-inner);
		}
		float open=1.;
		if(joined_radius>0.){
			float other=min(other_shore(rock,joined_ab),other_shore(rock,joined_cd));
			open=smoothstep(-.095,.015,other);
		}
		float swirl=atan(local.y,local.x+.00001);
		float curl=.65*lace+.18*sin(5.*swirl+2.7*rapids+closure*1.6)+.17*pore;
		float spill=.015+.098*curl+.047*pore;
		float lip=1.-smoothstep(.0,.034+aa,edge);
		float wake=stroke(edge-spill,.009+.019*lace,aa);
		float band=1.-smoothstep(.01,.19+.1*pore,edge);
		rim=open*floor_mask*(lip*(.09+.25*pore)+band*lace*.35+wake*(.39+.32*age));
		float living=1.-smoothstep(.04,.31,r-(.21+age*.89+.21*curl));
		vec2 warp=vec2(rapids-.5,pore-.5)*.064;
		float rot=sin(dot(rock-local*pattern.y/1.03,vec2(.31,.44)))*2.+.11*closure;
		vec2 sprig=mat2(vec2(cos(rot),sin(rot)),vec2(-sin(rot),cos(rot)))*local;
		if(pattern.w<.5 || inner>0.){
			vec2 ripple=vec2(cos(3.*swirl+4.*r-closure*2.2),sin(7.*r-closure*4.9));
			vec3 surf=pigment(local+warp+.092*ripple,vec2(1.,0.));
			dye=vec3(.009,.065,.09)+surf*1.23;
			wet=pow(max(0.,1.-abs(rapids-.47)*5.),3.)*.25;
			foam=inner>0.?vec3(.97,.64,.26):vec3(.43,.88,.96);
		}else if(pattern.w<1.5){
			vec3 sap=pigment(sprig+warp,vec2(0.,1.));
			dye=sap*1.47+vec3(.051,.023,.009);
			foam=vec3(1.,.51,.107);
		}else if(pattern.w<2.5 || pattern.w>3.5){
			vec2 cell=pattern.w>3.5?vec2(1.):vec2(0.);
			vec3 fern=pigment(sprig*(1.12-.12*age)+warp*.51,cell);
			vec3 roots=pigment(local+warp,vec2(0.,1.));
			dye=vec3(.009,.041,.013)+fern*1.69+roots*.39;
			foam=pattern.w>3.5?vec3(.94,.59,.98):vec3(.73,.99,.24);
		}else{
			vec3 salt=pigment(sprig+warp,vec2(0.,1.));
			dye=salt.bgr*1.68+vec3(.018,.056,.12);
			foam=vec3(.60,.82,1.);
		}
		dye*=.55+.53*living;
		dye+=foam*living*.038;
		cover=floor_mask*(.48+.31*living+.18*lace)*(.39+.61*smoothstep(-.012,spill*.87+.01,edge));
	}else{
		vec2 meters=abs(p)*pattern.yz;
		if(pattern.x>1.5){
			vec2 local=abs(rock-vec2(island,0.));
			if(island<0.){
				if(local.x>16.||local.y>9.7||local.x*1.13+local.y>21.)discard;
			}else if(local.x>18.4||local.y>11.45||local.x+local.y>26.)discard;
		}
		if(pattern.x<1.5){
			float side=(1.-abs(p.x))*pattern.y;
			float cap=(1.-abs(p.y))*pattern.z;
			float edge=min(side,cap);
			float flow=.17*sin(7.*p.y+closure*5.+rapids*2.)+.5*(rapids-.5);
			float scatter=silt(vec2((p.x+flow)*5.,p.y*2.+closure*4.));
			dye=mix(vec3(.012,.055,.14),vec3(.49,.81,1.),scatter*lace);
			foam=vec3(.59,.82,1.);
			rim=(1.-smoothstep(.005,.055,edge))*.54+stroke(edge-.19*lace,.018,.062)*.64;
			wet=pow(scatter,3.)*.71;
			cover=.35+.26*age+.35*scatter;
		}else if(pattern.x<2.5){
			float opening=meters.x-pattern.w;
			float bank=smoothstep(-.01,.025,opening);
			float lip=1.-abs(p.y);
			float water=silt(vec2(rock.x*1.27,p.y*3.+closure*1.37)+rapids);
			rim=bank*(.57*stroke(lip-.22*pore,.032,.16)+.53*stroke(opening-.09*lace,.05,.068));
			foam=vec3(.53,.97,1.);
			dye=mix(vec3(.005,.083,.15),foam,pow(water*lace,1.42));
			wet=bank*stroke(water-.69,.071,.15)*lace;
			cover=bank*(.54+.4*water)*(.38+.62*smoothstep(.0,.001+.3*pore,lip));
		}else{
			float edge=abs(meters.x-pattern.w);
			shelter=stroke(edge,.012+.11*pore,.043)*(.22+.68*rapids);
		}
	}
	float peril=exposure*smoothstep(.05,.89,closure);
	vec3 tint=mix(foam,vec3(1.,.66,.19),peril*.72);
	ALBEDO=dye*(1.+.62*sin(PI*fall))+tint*(rim+.86*wet)+vec3(.13,1.,.76)*shelter;
	EMISSION=ALBEDO*(.28+rim*(.25+age+.33*peril)+wet*.58);
	ALPHA=clamp(max(cover+.61*rim,shelter)*support*(1.-fall),0.,.97);
}
