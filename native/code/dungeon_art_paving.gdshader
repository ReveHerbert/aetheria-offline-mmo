shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The frieze is cut straight through the existing flags. All widths are in
// metres so that a groove meets its other half across a chipped edge.
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D striae : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int site = 0;
uniform float clock = 0.;
varying vec3 stone;

void vertex() {
	stone=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float repeat_cut(float x,float length_m) {
	return mod(x+.5*length_m,length_m)-.5*length_m;
}

float incision(float d,float w,float aa) {
	return (1.-smoothstep(max(.0,w-aa),w+aa,abs(d)))*min(1.,w/aa);
}

float segment(vec2 q,vec2 a,vec2 b) {
	vec2 v=b-a;
	return length(q-a-v*clamp(dot(q-a,v)/dot(v,v),.0,1.));
}

// A lanceolate shell, defined by the meeting of two curved ribs.
float shell(vec2 q,float breadth,float extent) {
	float y=q.y/extent;
	return max(abs(q.x)-breadth*(1.-y*y),abs(q.y)-extent);
}

float relief_cut(vec2 p) {
	float x=p.x;
	float y=p.y;
	if (site==0) {
		// Bronze tuning forks, the clappers suspended on single filaments.
		vec2 q=vec2(abs(repeat_cut(x,1.96)),y);
		float crown=abs(length(vec2(q.x,min(.0,q.y-.07)))-.395);
		crown=max(crown,q.y-.66);
		float handle=segment(q,vec2(.0,-.65),vec2(.0,-.325));
		float drop=segment(q,vec2(.0,-.26),vec2(.0,.24));
		float bell=abs(shell(q-vec2(.0,.355),.123,.17));
		float ripples=max(abs(crown-.144),.09-y);
		return min(min(min(drop,bell),handle),min(crown,ripples));
	}
	if (site==1) {
		// The vault's two halves reflect each other across an almond of glass.
		vec2 q=vec2(repeat_cut(x,2.88),abs(y));
		float lens=abs(shell(q.yx,.385,1.23));
		float pearl=abs(length(q)-.244);
		float ray=max(abs(abs(q.x)-.24-q.y*1.35),abs(q.y-.49)-.21);
		float rays=min(ray,max(abs(abs(q.x)-.44-q.y*1.44),abs(q.y-.44)-.19));
		return min(min(lens,pearl),rays);
	}
	if (site==2) {
		// A spine follows both shores. Ribs hook back into overlapping scales.
		float sway=.132*sin(1.71*x);
		vec2 q=vec2(repeat_cut(x+.72*abs(y-sway),.91),abs(y-sway));
		float flank=abs(q.x+.08-.94*(q.y-.42)*(q.y-.42));
		float bone=max(flank,abs(q.y-.358)-.281);
		float scale=max(abs(flank-.122),abs(q.y-.255)-.168);
		return min(abs(q.y-.048),min(bone,scale));
	}
	if (site==3) {
		// Cut-away pipe mouths alternate between the two registers.
		float pipe_no=floor(x/.43+.5);
		float height=.38+.265*cos(pipe_no*.897598);
		vec2 q=vec2(abs(repeat_cut(x,.43)),y);
		float mouth=q.y-height+.81*q.x;
		float pipe=max(abs(q.x-.126),max(.0,mouth));
		float lips=max(abs(abs(mouth+.098)-.098),q.x-.126);
		float vent=abs(shell(q+vec2(.0,.38),.052,.136));
		return min(pipe,min(vent,lips));
	}
	if (site==5) {
		// Last year's buds have petrified along the branches.
		float a=.168*sin(x*1.22);
		vec2 q=vec2(repeat_cut(x-.59*abs(y-a)+(y>a?.0:.54),1.08),abs(y-a));
		float twig=max(abs(q.x),abs(q.y-.31)-.31);
		float bud=abs(shell(q-vec2(.0,.387),.148,.254));
		return min(abs(y-a),min(twig,bud));
	}
	if (site==7) {
		// Slivers of eclipsed moons above a broken horizon.
		vec2 q=vec2(repeat_cut(x,2.31),y);
		float disk=length(q)-.542;
		float bite=length(q-vec2(.215,-.206))-.514;
		float crescent=abs(max(disk,-bite));
		float arc=max(abs(disk-.126),-q.y+.082);
		float night=max(abs(q.y+.12),.69-abs(q.x));
		return min(crescent,min(arc,night));
	}
	if (site==8) {
		// Nine lead soundings between long cuts in the keel.
		float plumb=mod(floor(x/.67+.5)+4.,9.)-4.;
		float depth=.454-.044*plumb*plumb;
		vec2 q=vec2(abs(repeat_cut(x,.67)),y);
		float line=segment(q,vec2(.0,-.59),vec2(.0,depth-.154));
		float lead=abs(q.x+.76*abs(y-depth)-.123);
		return min(min(line,lead),abs(y+.59));
	}
	// Silver reliquary. A tear nestles among three curling lily petals.
	vec2 q=vec2(abs(repeat_cut(x,2.21)),y);
	float tear=abs(shell(q+vec2(.0,.265),.149,.292));
	float lip=abs(shell(vec2(q.x-.44+.77*q.y,q.y),.154,.493));
	float cup=max(abs(q.y-.484+1.23*q.x*q.x),q.x-.90);
	float root=segment(q,vec2(.0,.028),vec2(.0,.67));
	return min(min(tear,lip),min(cup,root));
}

void fragment() {
	vec2 p=stone.xz;
	float aa=clamp(.65*max(length(dFdx(p)),length(dFdy(p))),.003,.075);
	float top=smoothstep(-.072,-.015,stone.y);
	float face=smoothstep(-.032,-.004,stone.y);
	float edge=min(16.127-abs(p.x),min(7.045+p.y-.12*abs(p.x),8.33-p.y-.045*abs(p.x)));
	if (site==1) edge=min(16.03-abs(p.x),8.07-abs(p.y-.55));

	// Layer strata at unrelated scales and angles, independent of the tile UV.
	vec2 r=vec2(.86*p.x-.51*p.y,.51*p.x+.86*p.y);
	vec2 basin_uv=.061*r+vec2(.37,.073)*float(site);
	float stratum=texture(slate,basin_uv).g;
	float vein=texture(striae,vec2(.067*p.x,.25*p.y-.043*p.x)+.131*stratum).r;
	vec2 rock_uv=.217*r+vec2(.092,-.041)*vein;
	float mica=texture(slate,rock_uv).g;
	float cut_grain=texture(striae,.89*p.yx).g;
	float grain=clamp(.65*mica+.48*vein+.34*cut_grain,.0,1.);
	float field=clamp(.77*stratum+.62*vein+.32*mica-.366,.0,1.);
	float shore=1.-smoothstep(.5,2.62,edge);
	float frost=site==8?.98:((site==2||site==3||site==9)?.77:.54);
	float rime=smoothstep(.70,1.01,.67*field+.47*grain+.34*shore)*frost;
	float film=(1.-smoothstep(.32,.68,field))*top;
	vec3 indigo=vec3(.087,.149,.222);
	vec3 mineral=vec3(.239,.343,.412);
	if (site==0 || site==7) {
		indigo=vec3(.079,.111,.193);
		mineral=vec3(.209,.267,.377);
	} else if (site==1 || site==5) {
		indigo=vec3(.055,.151,.208);
		mineral=vec3(.186,.328,.364);
	} else if (site==3 || site==9) {
		mineral=vec3(.305,.362,.423);
	}
	vec3 pigment=mix(indigo,mineral,field)*(.6+.65*grain);
	pigment=mix(pigment,vec3(.47,.602,.658),.70*rime);
	pigment*=mix(.78,1.,face)*mix(.52,1.,top);

	// Reserve the centre for the actors and spell telegraphs. The banks darken
	// towards the cut, with one broken silver lip picking up the moving tide.
	float band=1.-smoothstep(.78,.97,abs(edge-1.42));
	float silver=.0;
	float gleam=.0;
	if (edge<2.66 && top>.0) {
		float along=abs(p.x)>14.27?p.y:p.x;
		float depth=edge-1.42;
		float ledge=abs(abs(depth)-.83);
		float worn=clamp(.21+.62*grain+.35*vein,.0,1.);
		float cut=max(relief_cut(vec2(along,depth)),abs(depth)-.695);
		float tool=min(cut,min(ledge,abs(ledge-.113)));
		float hollow=incision(tool,.071,aa);
		float bevel=incision(tool-.056,.018,aa);
		float seam=incision(tool,.025,aa);
		float wave=sin(1.14*along-clock*.68+1.81*stratum+.84*sin(depth*3.+clock*.43));
		float glint=smoothstep(.48,.993,wave)*band;
		silver=clamp((seam*.82+bevel*.37)*worn*face,.0,1.);
		gleam=glint*silver;
		pigment*=1.-.20*band-.39*hollow;
		pigment=mix(pigment,vec3(.455,.604,.649)*(.76+.30*mica),silver);
	}
	ALBEDO=OUTPUT_IS_SRGB?pigment:pow(max(pigment,vec3(.001)),vec3(2.16));
	EMISSION=vec3(.013,.085,.081)*gleam;
	NORMAL_MAP=texture(relief,rock_uv).rgb;
	NORMAL_MAP_DEPTH=.98-.63*film-.24*silver;
	ROUGHNESS=clamp(.71-.405*film+.106*rime-.23*silver,.25,.84);
	METALLIC=.045+.51*silver;
	SPECULAR=.26+.155*film;
}
