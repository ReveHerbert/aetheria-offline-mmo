shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://code/tidal_eye.gdshaderinc"
uniform sampler2D amber : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D silk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D vellum : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hide : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fleece : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patina : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float species = 0.;
uniform int livery = 0;
instance uniform float aloft = 0.;
#include "res://code/caudal.gdshaderinc"
varying vec3 bind_pos;
varying vec4 attention;

void vertex(){
	bind_pos=VERTEX;
	caudal(VERTEX,NORMAL,0.,3.55,0.);
	attention=vec4(0.);
	if(species==25. && VERTEX.z<-.62){
		float free_tip=smoothstep(.62,2.38,-VERTEX.z);
		float swing=1.84*TIME+2.67*VERTEX.z+.29*VERTEX.x;
		VERTEX.y+=.074*free_tip*cos(swing);
		VERTEX.x+=.083*free_tip*sin(swing);
	}
	if(species==29. && VERTEX.y<.51){
		float current=smoothstep(.0,.42,.51-VERTEX.y);
		VERTEX.z+=.04*current*cos(2.6*TIME+VERTEX.x*3.1);
		VERTEX.x+=.021*current*sin(2.12*TIME+VERTEX.z*2.3);
	}
	if(UV2.x>19.5 && UV2.x<39.5){
		float breed=floor((UV2.x-19.5)*.25);
		float now=TIME+breed*1.117;
		float cycle=mod(now,7.23+.261*breed);
		float close=smoothstep(5.71,5.84,cycle)*(1.-smoothstep(5.91,6.27,cycle));
		float glance=smoothstep(1.43,1.58,cycle)-smoothstep(2.89,3.38,cycle);
		attention=vec4(mix(.098*aloft,1.,close),.19*sin(now*.72)+.31*glance,.09*cos(now*1.24),.32-.22*aloft+.097*cos(2.71*breed));
		float side=sign(VERTEX.x);
		vec3 outwards=normalize(vec3(.857*side,.128,.5));
		vec3 up=normalize(cross(vec3(-.49*side,-.324,.83),outwards))*side;
		float travel=UV2.y*attention.x;
		VERTEX+=up*travel+outwards*.207*abs(travel);
	}
}

// Bump height expressed in the local tangent plane of the actual surface.
// This also works for the cut stones and tube caps without a tangent stream.
vec3 chase(vec3 view_pos, vec3 n, float h){
	vec3 px=dFdx(view_pos),py=dFdy(view_pos);
	vec3 rx=cross(py,n),ry=cross(n,px);
	float det=dot(px,rx);
	vec3 slope=(dFdx(h)*rx+dFdy(h)*ry)*sign(det)/max(abs(det),.00000006);
	return normalize(n-slope*min(1.,.34/max(.0001,length(slope))));
}

void fragment(){
	float k=UV2.x;
	vec3 tint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<0.)n=-n;
	float rim=1.-clamp(dot(n,VIEW),0.,1.);
	float grazing=rim*rim*rim;
	vec2 chart=vec2(dot(bind_pos,vec3(.83,.19,.63)),dot(bind_pos,vec3(-.26,.91,.39)));
	float etch=texture(vellum,chart*1.6).r;
	float grain=texture(silk,chart*3.4+vec2(.021*etch)).g;
	vec2 reverse_chart=vec2(dot(bind_pos,vec3(-.25,.27,.937)),dot(bind_pos,vec3(.69,.718,-.07)));
	// Two skew projections keep pitting continuous at the UV seams.
	float chalk=texture(patina,reverse_chart*1.17+.028*grain).g;
	float cuts=texture(patina,chart*6.37+.091*reverse_chart).r;
	float valley=smoothstep(.22,.74,.39*chalk+.61*cuts);
	float wash=smoothstep(.13,.74,.46*etch+.54*grain);
	float mid=texture(hide,vec2(UV.x*2.,UV.y*1.76)+.12*chart).g;
	float hair=texture(fleece,chart*vec2(4.1,1.34)+vec2(.041*UV.y,.01*grain)).r;
	vec3 reflected=vec3(.17,.57,.67);
	if(livery==1)reflected=vec3(.42,.64,.98);
	if(livery==2)reflected=vec3(.04,.65,.43);
	float luma=dot(tint,vec3(.2126,.7152,.0722));
	tint=mix(tint,vec3(luma)*vec3(.935,.992,1.04),.19);
	vec3 dye=tint;
	vec3 glint=vec3(0.);
	float metal=0.;
	float rough=.49;
	float spec=.38;
	float depth=.0;
	float fine=clamp(.27*etch+.73*grain,0.,1.);
	if(k<.5){
		// Burnished, overlapping scales. Darken the recessed surface.
		dye*=.36+.63*mid+.24*grain+.36*valley;
		rough=.46-.16*mid;
		depth=.0057*mid+.0019*fine+.0026*cuts;
		glint=tint*grazing*.065;
	}else if(k<1.5){
		vec2 direction=vec2(bind_pos.y+.31*bind_pos.z-.13*bind_pos.x,bind_pos.z-.22*bind_pos.y+.35*bind_pos.x);
		float guard=texture(fleece,direction*vec2(13.7,1.91)+.093*hair+.071*chalk).g;
		float tuft=smoothstep(.14,.72,.44*hair+.56*guard);
		dye*=.44+.69*tuft+.27*wash+.14*chalk;
		depth=.0018*hair+.0016*guard+.0009*grain;
		rough=.69;
		spec=.27;
		RIM=.14+.25*tuft;
		RIM_TINT=.67;
	}else if(k<2.5){
		if(livery==1)dye=mix(dye,vec3(.52,.66,.85),.79);
		if(livery==2)dye=mix(dye,vec3(.45,.27,.11),.6);
		float tarnish=(1.-wash)*(1.-valley);
		dye=mix(dye,vec3(.043,.061,.056),tarnish*.79)*(.45+.44*etch+.51*valley);
		metal=.86-.32*tarnish;
		spec=.56;
		rough=.235+.17*tarnish+.082*fine;
		depth=.001*etch+.0017*cuts;
		glint=dye*(.049+.073*grazing);
	}else if(k<3.5){
		vec3 facet=mix(tint,reflected,.21*rim);
		float caustic=smoothstep(.42,.92,etch+.22*mid);
		dye=facet*(.55+.45*caustic);
		glint=facet*(.035+.16*caustic+.24*grazing)+.046*grazing;
		rough=.111;
		spec=.57;
		metal=.24;
		BACKLIGHT=facet*.32;
	}else if(k<4.5){
		float pulse=.5+.5*sin(TIME*1.93+dot(bind_pos,vec3(.82,.43,1.17)));
		dye=tint*.37;
		glint=tint*(.47+.17*pulse+.28*aloft);
		rough=.2;
	}else if(k<5.5){
		float barbs=texture(fleece,UV*vec2(.78,4.2)+vec2(.12*UV.y,.13*mid)).g;
		dye*=.64+.43*barbs+.42*grain;
		depth=.0021*barbs+.0006*etch;
		glint=dye*rim*(.17+.28*aloft);
		rough=.42;
		BACKLIGHT=tint*.56;
	}else if(k<6.5){
		float current=.5+.5*sin(7.*bind_pos.z-2.1*TIME+5.*grain+3.*etch);
		glint=tint*(.085+.30*grazing+.12*current)+reflected*aloft*(.033+.21*current);
		dye*=.43+.4*grain;
		rough=.26;
		depth=.002*grain;
		BACKLIGHT=tint*.44;
	}else if(k<7.5){
		if(livery!=0)dye=mix(dye,reflected*.52,.49);
		dye*=.75+.41*hair+.21*fine;
		depth=.0015*hair;
		rough=.56;
	}else{
		dye*=.34+.42*etch+.36*mid+.13*grain+.44*valley;
		depth=.0035*etch+.002*mid+.0031*cuts;
		rough=.38+.21*grain;
	}
	if(species>11.5 && species<16.5 && (k<.5 || (k>4.5 && k<6.5) || k>7.5)){
		// Adjacent scutes share a weathered surface, even where their charts end.
		vec2 layer=vec2(dot(bind_pos,vec3(.62,-.09,.78)),dot(bind_pos,vec3(-.39,.86,.27)));
		vec3 rock=texture(slate,layer*vec2(1.63,-1.27)+.014*vec2(chalk,grain)).rgb;
		vec3 pores=texture(slate,reverse_chart*vec2(-4.81,5.61)+.021*vec2(cuts,etch)).rgb;
		if(OUTPUT_IS_SRGB){rock=pow(rock,vec3(2.2));pores=pow(pores,vec3(2.2));}
		vec3 scale=.45*rock+.55*pores;
		float salt=smoothstep(.011,.168,scale.g);
		vec3 inherited=vec3(.009,.013,.019)+scale*vec3(.84,.76,.68);
		float enamel=k>8.5 && k<9.5?1.:0.;
		float keratin=k<.5||k>7.5?.6:.36;
		if(k>5.5 && k<6.5){
			// A phosphorescent seam in the skin instead of an illuminated flank.
			glint*=.104+.25*salt;
			dye=mix(dye,tint*.46,.65);
			keratin=.58;
		}
		float worn=.45*keratin+.084*(1.-smoothstep(.06,.3,luma));
		dye=mix(dye*(.77+.47*salt),inherited*(.83+.8*luma),worn);
		dye=mix(dye,dye*vec3(.85,.78,.70),enamel);
		glint+=dye*(.117+.081*salt)+vec3(.0019,.0037,.0053)*(.64+.36*valley);
		depth=.42*depth+.0057*scale.g+.00068*grain;
		spec=mix(.29,.397,salt);
		rough=mix(.585,.318,salt)-enamel*.062;
	}else if(species<11.5 || species>16.5){
		// Dark nacre is exposed on the leading surface of bone and shell.
		// Two scales of sediment break up the reflection on the broad planes.
		vec2 seabed=vec2(dot(bind_pos,vec3(.57,-.27,.85)),dot(bind_pos,vec3(-.29,.87,.41)));
		vec3 pat=texture(slate,seabed*vec2(1.33,-1.47)+.009*vec2(cuts,etch)).rgb;
		vec3 pits=texture(slate,reverse_chart*vec2(5.43,-6.53)+.017*vec2(grain,hair)).rgb;
		if(OUTPUT_IS_SRGB){pat=pow(pat,vec3(2.2));pits=pow(pits,vec3(2.2));}
		vec3 wear=.61*pat+.39*pits;
		float tide=smoothstep(.011,.147,wear.g);
		vec3 dust=(.018+wear)*vec3(.66,.77,.81);
		bool swimmer=(species>21.5 && species<25.5) || species==30. || species==33. || species==35.;
		bool fur=species==36. || species==34. || species==32. || species<11.5 || (species>25.5 && species<27.5);
		if(k<.5 || k>7.5){
			vec3 worn=dye*(.59+.69*tide)+dust*(.18+.16*luma);
			dye=mix(worn,dust*(.78+.12*luma),swimmer?.135:.218);
			glint=dye*(.112+.049*tide)+vec3(.001,.002,.003);
			depth=depth*.35+wear.g*(swimmer?.0052:.0096);
			rough=mix(.61,.32,tide)-(swimmer?.076:.0);
			spec=.318;
		}else if(k<1.5 && fur){
			vec2 sweep=vec2(bind_pos.y+.31*bind_pos.x-.139*bind_pos.z,bind_pos.z+.19*bind_pos.y+.176*bind_pos.x);
			sweep.x+=.018*sin(12.4*sweep.y+4.*sweep.x)+.038*pat.r+.009*chalk;
			float nap=texture(fleece,sweep*vec2(15.7,1.48)).g;
			float strands=texture(fleece,sweep*vec2(32.84,4.27)+.044*nap).b;
			float clump=smoothstep(.19,.62,nap*.46+strands*.35+hair*.19);
			vec3 down=mix(vec3(.015,.021,.027),dust,.28+.19*clump);
			dye=dye*(.58+.52*clump+.29*tide)+down*(.29+.17*tide);
			depth=.001*clump+.0011*hair+.0007*strands;
			glint=dye*(.102+.06*tide);
			RIM=.047+.12*clump;
			rough=.761-.171*clump;
		}else if(k>2.5 && k<3.5){
			dye=mix(dye*(.37+.449*tide),dust,.19);
			glint*=.44+.35*tide;
			rough=.21+.195*(1.-tide);
			depth=wear.r*.003;
		}else if(k>3.5 && k<4.5){
			glint*=.52+.25*tide;
		}else if(k>4.5 && k<5.5){
			// A feather has two banks of fine barbs with opposite rakes.
			float crosswise=abs(UV.x-.5);
			float vane=UV.y-.29*crosswise+.013*mid+.023*pat.g;
			float comb=sin(vane*382.)*(1.-smoothstep(.003,.017,fwidth(vane)));
			float shaft=1.-smoothstep(.0,.038+fwidth(UV.x),crosswise);
			dye=dye*(.68+.46*tide+.13*comb)+dust*(.113+.193*shaft);
			depth=depth*.64+shaft*.0014+comb*.00052+wear.g*.004;
			glint=glint*.5+dye*.099;
			rough=.598-.17*tide;
		}else if(k>5.5 && k<6.5){
			dye=mix(dye*(.6+.62*tide),dust,.164);
			glint*=.24+.38*tide;
			depth+=.0023*wear.g;
		}
		float warm=smoothstep(.012,.22,dye.r-max(dye.g,dye.b)*1.13);
		dye=mix(dye,dye.gbr*vec3(.52,.97,.72),warm*.82);
		glint=mix(glint,glint.gbr*vec3(.38,1.,.72),smoothstep(.02,.18,glint.r-max(glint.g,glint.b)*1.23));
	}
	// Sea glass and shell have a quiet angle-dependent shimmer. Nap on the
	// cats and bears follows the silhouette instead of glowing in shadow.
	if(k<7.5){
		float tidefilm=.5+.5*cos(dot(bind_pos,vec3(3.13,5.74,-2.16))+grazing*6.2+wash*1.52);
		vec3 opal=mix(vec3(.13,.41,.42),vec3(.52,.38,.18),tidefilm);
		bool marine=(species>=19. && species<=25.) || species==29. || species==30. || species==33. || species==35.;
		bool plume=k>=4.5 && k<5.5;
		float polish=marine?.23:(plume?.29:.12);
		float silk_edge=grazing*(.35+.65*valley);
		dye=mix(dye,max(tint,dye),.081+.092*wash);
		if(k>1.5 && k<2.5){
			dye=mix(dye,vec3(.067,.18,.146),.28*(1.-wash)*(1.-valley));
			glint+=vec3(.167,.107,.041)*silk_edge;
		}else{
			glint+=opal*silk_edge*polish;
			rough=clamp(rough-polish*wash*.48,.139,.92);
			if(k<1.5 && !marine && species<12.)glint+=sqrt(max(dye,vec3(.0)))*silk_edge*.2;
		}
	}
	// Enamel pinfeathers, silk banding and a translucent edge to the fins.
	if (species==32. && k<5.5) {
		float bronze=smoothstep(.03,.24,tint.r-tint.b);
		dye=mix(dye,tint*(.48+.38*wash),bronze*.92);
		glint+=vec3(.69,.192,.025)*bronze*(.14+.26*grazing+.12*aloft);
	} else if (species==31. && k>4.5 && k<5.5) {
		float band=sin(14.*length(bind_pos.xz)+1.2*grain);
		float vein=smoothstep(.83,.99,band);
		dye*=.84+.19*band;
		glint+=mix(vec3(.021,.071,.091),vec3(.114,.077,.025),vein)*(.48+grazing);
	} else if (species==30. && k>4.5 && k<5.5) {
		glint+=vec3(.047,.208,.184)*pow(UV.y,3.);
	}
	// Fractured amber under lacquer, dark oxidised bronze between its ribs.
	// Keep the grain on the hide as the joints bend and the camera orbits.
	vec2 glass=fract(reverse_chart*.77+vec2(.34,.48)+.014*vec2(grain,hair));
	vec3 fossil=textureGrad(amber,vec2(.012,.512)+.476*glass,dFdx(reverse_chart)*.3665,dFdy(reverse_chart)*.3665).rgb;
	float junction=smoothstep(.02,.13,min(min(glass.x,glass.y),min(1.-glass.x,1.-glass.y)));
	float fault=junction*smoothstep(.039,.58,fossil.r);
	vec3 sky_face=mat3(INV_VIEW_MATRIX)*n;
	float enamel=smoothstep(.04,.31,tint.r-tint.b);
	if(k<7.5){
		float breeze=.35+.65*max(0.,dot(sky_face,vec3(-.57,.79,.22)));
		float bounce=(.018+.12*grazing+.091*valley)*breeze;
		glint+=vec3(.18,.48,.56)*bounce*mix(.56,1.,wash);
		if((k>1.5 && k<2.5) || (species==32. && enamel>.21)){
			float bronze=clamp(.19+fault*.68+.41*valley,.0,1.);
			dye=mix(dye*.69,vec3(.41,.21,.076),.31*bronze);
			glint*=.34+.42*valley+.28*wash;
			glint+=vec3(.64,.36,.15)*(.027+.44*fault)*breeze;
			metal=.43+.53*bronze;
			rough=.46-.27*bronze;
			depth+=.0043*fault;
		}else if(k>4.5 && k<5.5){
			float shaft=abs(2.*UV.x-1.);
			float hairs=UV.y*45.+3.7*shaft+.69*grain;
			float silk_vein=smoothstep(.69,.98,cos(TAU*hairs))*(1.-smoothstep(.06,.48,fwidth(hairs)));
			float grain_line=1.-smoothstep(.0,.08,shaft);
			float shine=.29*grain_line+.14*silk_vein+.78*fault;
			vec3 shift=mix(vec3(.037,.193,.162),vec3(.29,.17,.052),.5+.5*cos(wash*2.+rim*5.));
			glint+=shift*(.097+shine+.18*rim);
			dye*=.64+.39*wash+.49*fault;
			depth+=.0023*shine;
			rough=clamp(.43-.19*shine,.16,.63);
		}else if(k<1.5){
			float film=wash*valley+.44*fault;
			glint+=vec3(.24,.57,.53)*breeze*(.029+film*.113)*(.68+.32*aloft);
			depth+=.0015*film;
		}
	}
	if(species==36. && k>5.5 && k<6.5){
		float catchlight = pow(max(.0, sin(13.*bind_pos.y+4.*bind_pos.x+1.55*TIME)), 8.);
		dye=mix(dye,tint,.62);
		glint+=tint*(.08+.31*grazing+.17*catchlight);
		rough=.21+.1*wash;
	}
	if(species==34. && k>4.5 && k<5.5){
		// Damp fern blades catch a thin band of light over the antler tines.
		dye=mix(dye,tint*(.61+.56*valley),.52);
		glint+=tint*grazing*(.27+.25*wash);
		rough=.38+.21*wash;
	}
	NORMAL=chase(VERTEX,n,depth);
	ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(.0),dye),vec3(.454545)):dye;
	EMISSION=glint+dye*(.047+.027*max(n.y,0.));
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=spec;
	if(k>19.5 && k<39.5){
		float layer=mod(floor(k+.5),4.);
		METALLIC=0.;
		if(layer<.5){
			vec3 iris=ancient_iris(UV,bind_pos,mat3(INV_VIEW_MATRIX)*n,mat3(INV_VIEW_MATRIX)*VIEW,attention,TIME);
			float grey=dot(iris,vec3(.21,.72,.07));
			float hood=1.-.52*smoothstep(.35,.597,UV.y);
			// A trace of reflected colour in the old silver. Stable dyes
			// affect the harness but leave the animal's eye unchanged.
			vec3 silver=vec3(.422,.484,.379);
			if(k>23.5)silver=vec3(.538,.495,.421);
			if(k>27.5)silver=vec3(.441,.462,.538);
			if(k>31.5)silver=vec3(.523,.501,.483);
			if(k>35.5)silver=vec3(.514,.407,.489);
			EMISSION=mix(iris,vec3(grey),.703)*silver*hood;
			ALBEDO=vec3(.002,.006,.009);
			NORMAL=n;
			SPECULAR=.16;
			ROUGHNESS=.235;
		}else if(layer>1.5 && layer<2.5){
			NORMAL=n;
			ALBEDO=vec3(.008,.015,.022);
			SPECULAR=.47;
			ROUGHNESS=.179;
			EMISSION=vec3(.031,.057,.068)*(.25+.75*grazing);
		}else{
			EMISSION+=dye*(.182+.056*valley);
			ROUGHNESS=.623;
			SPECULAR=.267;
		}
	}
}

