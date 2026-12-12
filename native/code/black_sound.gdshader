shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D veins : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nicks : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int district = 0;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float chase(float distance_to_cut,float half_width,float softness){
	return (1.-smoothstep(max(.0,half_width-softness),half_width+softness,abs(distance_to_cut)))*min(1.,half_width/softness);
}
void fragment(){
	vec2 p=world_p.xz;
	float aa=clamp(.65*max(length(dFdx(p)),length(dFdy(p))),.003,.07);
	vec2 uv=mat2(vec2(.166,.094),vec2(-.094,.166))*p;
	float silicate=texture(slate,uv).r;
	float crystal=texture(veins,uv*.42+.16*silicate).b;
	float grain=texture(veins,uv*2.76).r;
	float wear=texture(slate,uv*.33).g;
	float salts=smoothstep(.34,.81,wear*.65+.36*crystal+.28*silicate);
	float rim=min(15.8-abs(p.x),min(p.y+6.6-.102*abs(p.x),7.92-p.y-.039*abs(p.x)));
	float band=1.-smoothstep(.76,2.01,rim);
	float seam=chase(abs(rim-.71)-.082,.021,aa);
	float inlay=0.;
	float fracture=0.;
	vec3 stone=vec3(.11,.18,.23);
	vec3 trim=vec3(.49,.57,.53);
	vec2 q=vec2(mod(p.x+1.34,2.68)-1.34,p.y);
	if(district==0){
		// Ribbed ammonite sections, buried in the nave at the water's edge.
		float x=q.x*.8;
		float y=rim-1.3;
		float angle=atan(x,y);
		float shell=length(vec2(x,y));
		float curve=fract(1.37*shell+.15915*angle);
		float ribs=chase(sin(angle*13.+shell*1.78),.054,aa*6.);
		inlay=(chase(curve-.5,.024,aa)+.51*ribs*curve+chase(shell-.99,.015,aa))*(1.-smoothstep(.92,1.05,shell));
		stone=vec3(.142,.217,.253);
		trim=vec3(.53,.58,.505);
	}else if(district==1){
		// A black tide chart, crossed by a current carrying broken mica.
		float deep=p.y+.064*p.x*p.x-4.1;
		float curls=sin(.96*p.x+.47*p.y+sin(.73*p.y))*.38;
		inlay=.62*chase(abs(deep+curls)-.23,.019,aa)+chase(deep+1.06+curls*.7,.018,aa);
		fracture=.68*(1.-smoothstep(.05,.73,abs(deep+curls*.62-.86)))*salts;
		stone=vec3(.092,.132,.209);
		trim=vec3(.286,.485,.551);
	}else if(district==2){
		// Closely spaced folds in the ceremonial pavement.
		float y=abs(q.x)-.24*sin(1.25*p.y);
		float edge=abs(y)-.46;
		inlay=(chase(edge,.025,aa)+chase(edge+.136,.013,aa))*(.19+.78*band);
		stone=vec3(.228,.279,.318);
		trim=vec3(.629,.676,.674);
	}else{
		// Weathered imprints of skeletal fronds in the path.
		float x=q.x+.181*sin(2.1*rim+.77);
		float blade=rim+.73*abs(x);
		float leaf=fract(blade*2.4);
		inlay=(chase(x,.031,aa)+chase(leaf-.42,.067,aa*2.4)*(1.-smoothstep(.21,1.08,abs(x))))*band;
		stone=vec3(.114,.205,.211);
		trim=vec3(.47,.638,.566);
	}
	float filigree=clamp(.62*inlay+seam*.85,0.,.78)*smoothstep(.16,.76,.61*grain+.39*silicate+.16);
	vec3 base=stone*(.54+.39*silicate+.22*crystal+.084*grain);
	base=mix(base,trim,filigree);
	base=mix(base,trim,fracture*.23);
	base*=mix(.32,1.,smoothstep(-.13,-.022,world_p.y));
	base*=1.-.28*band+.31*salts;
	ALBEDO=OUTPUT_IS_SRGB?base:pow(base,vec3(1.88));
	METALLIC=clamp(.18+salts*.21+filigree*.69,.0,.93);
	ROUGHNESS=mix(.59,.245,salts)+.08*(grain-.5);
	NORMAL_MAP=texture(nicks,uv*1.57).rgb;
	NORMAL_MAP_DEPTH=.25+.22*(1.-salts);
}
