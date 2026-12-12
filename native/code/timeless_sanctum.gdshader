shader_type spatial;
render_mode cull_disabled, fog_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D slate : repeat_enable, filter_linear_mipmap;
uniform sampler2D silk : repeat_enable, filter_linear_mipmap;
varying vec3 rest;

void vertex(){
	rest = VERTEX;
}

float noise_page(vec2 p){
	return texture(slate,p).r;
}

float hairline(float d,float w){
	float aa=max(.00025,fwidth(d)*.58);
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}

float spill(float x,float width){
	return 1./(1.+x*x/(width*width));
}

float stars(vec2 p){
	vec2 id=floor(p);
	vec3 a=fract(id.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	vec3 h=fract((a.xxy+a.yzz)*a.zyx);
	vec2 q=fract(p)-.5-(h.xy-.5)*.64;
	float aa=clamp(length(fwidth(p)),.01,.5);
	float d=length(q);
	float star=smoothstep(.87,.999,h.z);
	return star*star*(spill(d,.022)*2.+.72*(1.-smoothstep(.0,.034+aa*.65,d))*.08/aa);
}

// The sky also wraps under the broken arcades. All frequencies sample
// the same direction so the nebula stays fixed as the observer travels.
vec3 deep_field(vec3 ray){
	vec2 p=ray.xy/(1.27-ray.z)+vec2(.31,.77);
	p=mat2(vec2(.89,-.455),vec2(.455,.89))*p;
	float a=noise_page(p*1.52);
	float b=noise_page(p.yx*4.21+vec2(.41,-.24)*a);
	float c=noise_page(p*13.11+.18*b);
	float dust=noise_page(p.yx*47.+c*.29);
	float veil=texture(silk,p*vec2(2.4,6.3)+.29*b).r;
	float fog=clamp(.34*a+.35*b+.21*c+.1*dust,.0,1.);
	float belt=spill(ray.y-.42*ray.x+.14+.47*(fog-.5),.16);
	float flare=spill(ray.y-.46*ray.x+.17+.39*(fog-.5),.024);
	vec3 sky=mix(vec3(.002,.003,.012),vec3(.025,.037,.089),fog*(.85+.93*veil));
	sky+=vec3(.042,.09,.13)*belt*(.47+2.7*fog*fog);
	sky+=vec3(.049,.15,.156)*flare*fog*veil;
	sky+=vec3(.069,.034,.105)*spill(ray.y+.57*ray.x+.29,.25)*c*c;
	sky+=vec3(.68,.85,1.)*(stars(p*209.)+.42*stars(331.*p.yx));
	return sky;
}

// Twelve moon phases are cut into a separate register around the dial.
// The two looping lines of each petal share a tangent at the hour pip.
vec3 dial(vec2 p,float grain,out float brass,out float light){
	float r=length(p);
	float a=atan(p.x,-p.y+.00001);
	float sector=round(a*12./TAU);
	float f=a-sector*TAU/12.;
	vec2 q=vec2(sin(f),cos(f))*r;
	float arc=sin(a*6.)*r;
	float joints=max(hairline(arc,.009)*smoothstep(2.6,2.7,r),hairline(r-6.46,.014));
	float bloom=length(q-vec2(.0,7.58));
	float bevel=hairline(r-8.51,.045)+hairline(r-8.30,.014)+hairline(r-8.96,.025);
	bevel+=hairline(r-1.42,.022)+hairline(r-1.57,.013)+hairline(r-6.47,.038);
	bevel+=hairline(r-6.62,.015)+hairline(r-3.63,.011)+hairline(r-3.77,.018);
	float minutes=hairline(sin(a*30.)*r/30.,.019)*smoothstep(8.17,8.19,r)*(1.-smoothstep(8.48,8.49,r));
	float seconds=hairline(sin(a*60.)*r/60.,.009)*smoothstep(8.73,8.75,r)*(1.-smoothstep(8.89,8.91,r));
	float thorn=abs(q.x)+.16*abs(q.y-5.31);
	float hour=hairline(thorn-.22,.017)*step(4.,r)*step(r,6.46);
	float leaf=length(vec2(abs(q.x)+1.93,q.y-3.99));
	float loops=(hairline(leaf-3.09,.016)+hairline(leaf-2.99,.008))*step(1.48,r)*step(r,6.43);
	float iris=length(p-vec2(.0,.0))+.39*cos(12.*a);
	float heart=hairline(iris-2.08,.009)+hairline(iris-2.16,.007);
	float disc=1.-smoothstep(.292,.316,bloom);
	float phase=cos(sector*TAU/12.);
	float boundary=sqrt(max(.0,.09-(q.y-7.58)*(q.y-7.58)))*phase;
	float crescent=disc*smoothstep(boundary-.012,boundary+.012,q.x*sign(sin(sector*TAU/12.)+.00001));
	float dots=hairline(bloom-.408,.022)+hairline(bloom-.461,.008);
	brass=clamp(bevel+minutes+seconds+hour+loops+heart+dots,.0,1.);
	light=clamp(crescent+hairline(arc,.035)*smoothstep(8.56,8.61,r)+hairline(r-6.53,.014)*.5,.0,1.);
	float recess=1.-.53*joints*(1.-smoothstep(.01,.1,brass))*(1.-disc);
	float panel=.4+.6*smoothstep(.22,.74,grain);
	vec3 stone=mix(vec3(.025,.045,.066),vec3(.091,.143,.163),panel);
	stone*=mix(.72,1.08,smoothstep(.11,.47,abs(sin(a*6.)))*smoothstep(1.5,2.8,r));
	stone=mix(stone,vec3(.014,.028,.044),.81*disc+.45*step(6.6,r));
	return mix(stone*recess,vec3(.52,.347,.128)*(.53+.82*grain),brass);
}

void fragment(){
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<.0)n=-n;
	float side=1.-max(.0,dot(n,VIEW));
	vec3 base=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	vec3 shine=vec3(.0);
	float rough=.61;
	float metal=.08;
	float k=UV.x;
	vec2 st=rest.xz+rest.y*vec2(.382,-.879);
	float g=noise_page(st*.238);
	float chip=noise_page(st*.832+.035*g);
	float grain=.59*g+.41*chip;
	float vein=1.-smoothstep(.007,.044,abs(.64*g+.36*noise_page(st*1.91)-.49));
	if(k<.5){
		base*=.59+.69*grain+.23*vein;
		rough=.44+.26*chip;
		shine=.053*base+vec3(.014,.023,.032)*side;
	}else if(k<1.5){
		float salt=smoothstep(.25,.68,grain);
		base=mix(base,vec3(.035,.117,.103),.59*salt*salt);
		base*=.61+.82*grain;
		metal=.74;
		rough=.24+.29*chip;
		shine=base*(.125+.37*pow(side,3.));
	}else if(k<2.5){
		shine=base*(1.79+.41*grain+.33*side);
		rough=.26;
	}else if(k<3.5){
		vec2 trail=vec2(st.x*2.35,rest.y*.053+rest.z*.32);
		float thread=texture(silk,trail).r;
		float glass=pow(side,2.);
		base*=.37+.39*thread+.27*chip;
		shine=vec3(.071,.23,.323)*(.12+.26*thread+glass+.28*vein);
		metal=.47;
		rough=.115+.1*chip;
	}else if(k<4.5){
		float storm=texture(silk,st*.28+.065*g).r;
		base*=.43+.75*storm+.19*grain;
		shine=base*.114+vec3(.24,.57,.65)*pow(side,3.8);
		rough=.28+.3*chip;
		metal=.22;
	}else if(k<5.5){
		float inlay;
		float pearl;
		base=dial(rest.xz,grain,inlay,pearl);
		base*=.82+.31*chip+.17*vein;
		shine=base*.148+pearl*vec3(.31,.72,.69);
		rough=.31+.23*grain-inlay*.16;
		metal=.16+.64*inlay;
	}else{
		shine=deep_field(normalize(rest));
		base=vec3(.0);
		metal=0.;
		rough=1.;
	}
	if(k<5.5){
		float haze=smoothstep(12.,69.,length(VERTEX));
		base*=1.-.63*haze;
		shine=mix(shine,vec3(.025,.057,.089),haze*.79);
	}
	NORMAL=n;
	ALBEDO=base;
	EMISSION=shine;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=k>5.5?.0:.43;
}
