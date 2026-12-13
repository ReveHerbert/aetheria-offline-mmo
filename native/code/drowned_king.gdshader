shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://code/spectral_motion.gdshaderinc"
#include "res://code/tidal_eye.gdshaderinc"
uniform sampler2D fleck : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D miniature : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int tack = 0;
uniform vec3 skull_shift=vec3(0.);
uniform mat3 unfold=mat3(1.);
varying vec3 rest;
varying vec3 facing;

// The old split across the left orbit shares coordinates with
// the ridges above and below it, even where plates intersect.
vec3 wound(vec3 p) {
	vec3 d=p-vec3(-.246,2.748,1.98);
	float y=dot(d,vec3(.264,.941,.212));
	float x=dot(d,vec3(.49,-.324,.83))+.027+.36*y;
	x+=.003*sin(67.*y+3.)+.00143*cos(173.*y)+.00112*sin(329.*y);
	float span=smoothstep(-.123,-.029,y)*(1.-smoothstep(.041,.183,y));
	float worn=smoothstep(.001,.036,abs(y+.004));
	return vec3(x,y,span*worn*(1.-smoothstep(.09,.178,abs(d.x))));
}

void vertex() {
	rest=VERTEX;
	facing=NORMAL;
	if (UV2.x>8.5 && UV2.x<12.5) {
		float eye=sign(rest.x);
		vec3 outwards=normalize(vec3(.857*eye,.128,.5));
		vec3 up=normalize(cross(vec3(-.49*eye,-.324,.83),outwards))*eye;
		float travel=UV2.y*vigil.x;
		VERTEX+=inverse(unfold)*(up*travel+outwards*abs(travel)*.202);
	}
	if(UV2.x>15.5 && UV2.x<16.5){
		float swell=temper.x*UV2.y;
		VERTEX+=vec3(.007*sign(rest.x),.002,.005)*swell;
	}
	if(UV2.x>16.5 && UV2.x<18.5){
		// The bead draws out, detaches and falls under gravity. The
		// filament pinches upstream while the drop is still attached.
		float bud=smoothstep(.04,.60,temper.w);
		float since=max(0.,temper.w-.602);
		float stem=1.-smoothstep(.565,.62,temper.w);
		float dt=since/(.171+.127*surge.x);
		vec3 chin=skull_shift+inverse(unfold)*vec3(0.,2.0376,2.31335);
		vec3 v=VERTEX-chin;
		float shrink=1.-smoothstep(.48,.60,dt);
		if(UV2.x<17.5){
			v.xz*=stem*bud;
			v.y*=min(1.,4.*stem)*bud;
			VERTEX=chin+v;
		}else{
			vec3 end=inverse(unfold)*vec3(0.,-.081,-.004);
			VERTEX=chin+bud*(end+(v-end)*shrink);
			VERTEX.y-=4.905*dt*dt;
			VERTEX.z-=dt*(.24+.93*surge.x);
		}
	}
	if(rest.x<-.13 && (UV2.x<7.5 || UV2.x==13.)){
		vec3 nick=wound(unfold*(rest-skull_shift));
		float cut=1.-smoothstep(.002,.013,abs(nick.x));
		VERTEX.x+=.0043*cut*nick.z;
	}
	VERTEX=current(VERTEX,TIME);
	if(limb>.5 && limb<1.5) caudal(VERTEX,NORMAL,2.32,4.12,.86);
	float whisker=UV2.x>5.5?0.:UV2.y*UV2.y;
	VERTEX.y+=whisker*.076*sin(1.7*TIME-4.1*UV2.y+VERTEX.z);
	VERTEX.x+=whisker*.059*cos(1.2*TIME-4.7*UV2.y+VERTEX.x);
}

// Interpret the height field in view-space metres. A seam should have
// the same depth when seen from the saddle and from the opposite bank.
vec3 tide_relief(vec3 p,vec3 n,float h) {
	vec3 a=dFdx(p),b=dFdy(p);
	vec3 u=cross(b,n),v=cross(n,a);
	float det=dot(a,u);
	vec3 slope=u*dFdx(h)+v*dFdy(h);
	return normalize(n-sign(det)*slope/max(1e-10,max(abs(det),length(slope)*2.65)));
}

void fragment() {
	vec3 tint=pow(max(COLOR.rgb,vec3(0.)),vec3(2.2));
	vec2 plate=UV*vec2(.74,-.84);
	vec2 fragment_uv=vec2(rest.z+.41*rest.x,rest.y+.52*rest.x);
	vec2 nicks=fragment_uv*vec2(1.01,1.56);
	vec3 chip=texture(grain,nicks).rgb;
	vec3 stone=texture(fleck,fragment_uv*vec2(.49,-.72)+chip.r*.028).rgb;
	// Each scute has its own UV island. Recover the grain across islands in
	// bind space so that two neighbouring plates never repeat a chip.
	vec2 sediment=vec2(dot(rest,vec3(.62,-.09,.78)),dot(rest,vec3(-.39,.86,.27)));
	vec3 erosion=texture(fleck,sediment*vec2(1.63,-1.27)+.013*chip.gr).rgb;
	vec3 scale=texture(fleck,plate+sediment*.31+chip.xy*.016).rgb;
	// The paint follows the skull in object space. Its normals and shadows
	// are those of the actual cheeks, orbital bones and articulated body.
	vec3 bind=unfold*(rest-skull_shift);
	vec2 side=vec2(1222.+(bind.z-1.98)*234.,307.-(bind.y-2.76)*245.);
	vec3 ink=texture(miniature,side/vec2(1672.,941.)).rgb;
	if (OUTPUT_IS_SRGB) {
		stone=pow(stone,vec3(2.2));
		erosion=pow(erosion,vec3(2.2));
		scale=pow(scale,vec3(2.2));
		ink=pow(ink,vec3(2.2));
	}
	float height=smoothstep(.04,.21,COLOR.g);
	vec3 patina=vec3(1.);
	vec3 spirit=vec3(.143,.592,.74);
	if(tack==1){patina=vec3(1.94,1.85,1.62);spirit=vec3(.49,.67,.91);}
	if(tack==2){patina=vec3(.37,1.12,.84);spirit=vec3(.092,.87,.61);}
	float relief=0.;
	float ghost=.0;
	float rubbed=0.;
	float cleft=0.;
	vec3 dye;
	if(UV2.x<.5) {
		vec3 layered=mix(scale,erosion,.46);
		vec3 natural=mix(tint*.36,vec3(.011,.017,.024)+layered*vec3(.96,.86,.75),.78);
		dye=mix(tint*.35,natural,height);
		relief=layered.g;
		ghost=height;
	} else if(UV2.x<1.5) {
		float cut=.64+.29*abs(sin(UV.x*TAU*6.+1.9*UV.y+chip.x*2.7+erosion.g*6.));
		vec3 horn=mix(tint*cut*.68,(stone+erosion)*vec3(.42,.37,.31),.48);
		dye=horn*(.65+.70*UV.y);
		dye+=vec3(.032,.039,.043)*smoothstep(.59,.87,chip.g);
		relief=.45*stone.r+.32*erosion.g+.023*cut;
		// Along the raised keel only, show small exposures of chalky
		// keratin where the last translucent layer has worn away.
		float keel=cos(TAU*UV.x+.19*(chip.g-.5));
		float footprint=1.-smoothstep(.027,.32,fwidth(UV.x));
		float salt=smoothstep(.018,.19,erosion.g+.22*stone.g);
		rubbed=smoothstep(.69,.989,keel)*smoothstep(.16,.88,UV.y)*salt*footprint;
		cleft=(1.-smoothstep(-.86,-.27,keel))*(1.-.7*salt)*footprint;
		dye=dye*(1.-.41*cleft)+vec3(.049,.071,.077)*rubbed;
		relief+=.074*rubbed-.063*cleft;
		ghost=.51;
	} else if(UV2.x>18.5){
		float rings=UV.y*176.+sin(UV.y*42.)+2.42*chip.r+3.1*UV.x;
		float resolved=1.-smoothstep(.45,2.4,fwidth(rings));
		float horn=mix(.5,smoothstep(-.67,.82,cos(rings)),resolved);
		dye=tint*(.27+.38*horn+.24*chip.g)+erosion*.43;
		relief=.14*horn+.8*erosion.g;
		ghost=.81;
	} else if(UV2.x>16.5){
		dye=tint*.15;
	} else if(UV2.x>13.5) {
		vec3 hide=texture(fleck,sediment*vec2(4.93,6.45)+.042*chip.gb).rgb;
		if(OUTPUT_IS_SRGB)hide=pow(hide,vec3(2.2));
		if(UV2.x>14.5 && UV2.x<15.5){
			float line=sin(UV.x*TAU*13.+chip.g);
			dye=(.82+.08*line)*tint+vec3(.047,.036,.03)*smoothstep(.42,.93,UV.y);
			relief=.021*line;
		}else{
			dye=(.37*tint+.48*hide+.34*erosion)*smoothstep(.03,.44,UV.y);
			relief=hide.g;
		}
		ghost=.16;
	} else if(UV2.x>7.5) {
		vec2 chart=vec2(dot(rest,vec3(-.25,.84,.27)),dot(rest,vec3(.11,.38,-.96)));
		vec3 crimp=texture(fleck,chart*vec2(8.,7.2)+.021*chip.gb).rgb;
		vec3 leather=texture(fleck,chart*vec2(22.,19.)+.017*chip.rg).rgb;
		if(OUTPUT_IS_SRGB){crimp=pow(crimp,vec3(2.2));leather=pow(leather,vec3(2.2));}
		float damp=1.-smoothstep(.056,.287,UV.y);
		dye=(tint*.26+crimp*.27+leather*.184)*(.68+.32*smoothstep(.03,.086,crimp.g));
		if(UV2.x<10.5)dye*=1.-.78*damp;
		relief=crimp.g+leather.g*.6;
		ghost=UV2.x>8.5?.24:0.;
	} else if(UV2.x>5.5) {
		float plane=smoothstep(.06,.68,abs(facing.x));
		// Avoid sampling beyond the silhouette on the thin edge of a jaw.
		float shade=1.-smoothstep(.19,.27,ink.g);
		vec2 chart=vec2(dot(rest,vec3(.43,.88,.47)),dot(rest,vec3(.22,.51,-.89)));
		vec3 hide=texture(fleck,chart*vec2(2.59,2.01)+.036*chip.gb).rgb;
		vec3 fine=texture(fleck,chart*vec2(7.21,6.17)+.029*chip.rg).rgb;
		if(OUTPUT_IS_SRGB){hide=pow(hide,vec3(2.2));fine=pow(fine,vec3(2.2));}
		vec3 wash=mix(vec3(.015,.022,.038)+stone*.28,ink*vec3(.56,.71,.76),plane*shade);
		dye=wash*(.42+.49*smoothstep(.014,.064,hide.g))+hide*.27+fine*.089;
		relief=hide.g+fine.g*.29;
		ghost=.39;
	} else if(UV2.x>1.5 && UV2.x<2.5) {
		dye=tint*.107+vec3(.037,.045,.043)*erosion.g+.23*stone;
		relief=stone.g;
		ghost=.43;
	} else {
		dye=tint;
	}
	if(rest.x<-.13 && (UV2.x<7.5 || (UV2.x>8.5 && UV2.x<13.5))){
		vec3 nick=wound(bind);
		float healed=nick.x+.002*(chip.g-.5);
		float groove=(1.-smoothstep(.0007,.0038,abs(healed)))*nick.z;
		float edge=(1.-smoothstep(.0005,.0039,abs(abs(healed)-.0047)))*nick.z;
		float scar=clamp(edge*(.19+.57*chip.r)*(.23+.77*smoothstep(.03,.13,stone.r)),0.,1.);
		dye=dye*(1.-.47*groove)+vec3(.065,.091,.092)*scar;
		relief+=.11*scar-.18*groove;
	}
	vec3 bump_dir=TANGENT*(chip.r-.5)+BINORMAL*(chip.g-.5);
	vec3 nr=normalize(tide_relief(VERTEX,NORMAL,relief*.009)+.218*bump_dir);
	NORMAL=normalize(mix(NORMAL,nr,ghost));
	float tail=smoothstep(1.5,4.14,-rest.z);
	float ready=smoothstep(.52,1.09,rest.y);
	float breast=ready*(1.-smoothstep(1.61,2.52,rest.y))*smoothstep(1.07,1.48,rest.z);
	// Green survives below the scale edges. Exposed keratin reflects the
	// harbour light. No luminous rim following the camera.
	float pore=smoothstep(.008,.089,erosion.g+.19*stone.g);
	float soaked=.19+.81*smoothstep(.002,.094,stone.g+.28*erosion.g);
	float seam=1.-smoothstep(.13,.74,abs(dot(normalize(facing),vec3(0.,0.,1.))));
	float light=(.048*breast*(.27+.73*seam)+.083*tail)*ghost*(.14+.86*pore);
	vec3 glow=light*spirit;
	if(UV2.x>3.5 && UV2.x<4.5)glow=tint*.28;
	if(UV2.x>2.5 && UV2.x<3.5)glow=tint*.065;
	float cheek=smoothstep(1.97,2.48,rest.y)*smoothstep(.92,1.5,rest.z);
	dye=mix(dye,vec3(dot(dye,vec3(.213,.715,.072))),.17*ghost)*patina;
	ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(.0),dye),vec3(.4545)):dye;
	EMISSION=glow+dye*(.061+.108*cheek);
	// Diffuse sky caught on the upper edges of soaked keratin. Suppress
	// the reflection on the shaded surfaces, especially inside the eye.
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	vec3 world_n=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz;
	float high=smoothstep(.02,.85,world_n.y+.12*world_n.z);
	float fres=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float lit=high*(.21+.79*fres*fres)*(.14+.86*soaked);
	EMISSION+=(vec3(.057,.071,.089)*lit+vec3(.011,.013,.017)*high)*ghost*(.14+.86*pore);
	ROUGHNESS=clamp(.65-.24*soaked-.09*smoothstep(.031,.14,relief)+.137*cleft-.078*rubbed,.29,.78);
	SPECULAR=.32+.12*soaked;
	METALLIC=0.;
	if (UV2.x>7.5 && UV2.x<8.5) {
		vec3 world_normal=world_n;
		vec3 world_view=(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
		vec3 iris=ancient_iris(UV,rest,world_normal,world_view,vigil,TIME);
		float hood=1.-.53*smoothstep(.33,.56,UV.y);
		EMISSION=mix(iris,vec3(dot(iris,vec3(.21,.72,.07))),.27)*vec3(.52,.46,.54)*hood;
		ALBEDO=vec3(.002,.006,.009);
		SPECULAR=.132;
		ROUGHNESS=.233;
		METALLIC=0.;
	} else if(UV2.x>16.5 && UV2.x<18.5) {
		ROUGHNESS=.184;
		SPECULAR=.56;
		EMISSION=vec3(.05,.12,.19)+vec3(.16,.18,.21)*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	} else if (UV2.x>10.5 && UV2.x<12.5) {
		ROUGHNESS=.248;
		SPECULAR=.298;
		EMISSION+=vec3(.026,.043,.047)*pow(clamp(dot(NORMAL,VIEW),0.,1.),6.);
	}
}
