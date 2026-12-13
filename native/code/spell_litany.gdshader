shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;

// Two sheets of monochrome pigment. Field, tip and the figure's cut
// get their own hue in linear light. The pause-safe clock comes from Magic.
uniform sampler2D brine : filter_linear_mipmap,repeat_disable;
uniform sampler2D ash : filter_linear_mipmap,repeat_disable;
instance uniform vec4 span;
instance uniform vec4 deep;
instance uniform vec4 ember;
instance uniform float elapsed=0.;
varying float intensity;
varying float stage;
varying float gilding;
varying float breakup;

vec2 twist(vec2 p,float a){
	float c=cos(a), s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c))*p;
}

void vertex(){
	int part=int(UV2.x+.5);
	float variation=COLOR.a;
	float force=span.w;
	float contact=span.z;
	float t=elapsed;
	vec3 hand=vec3(0.,span.y,-span.x);
	vec3 p=VERTEX;
	vec2 offset=vec2(0.);
	float age=(t-contact)/max(.15,1.-contact)-COLOR.b;
	float u=clamp(age,0.,1.);
	float grow=1.-pow(1.-smoothstep(.0,.48,u),3.);
	float glow=smoothstep(.0,.075,u)*(1.-smoothstep(.24,.91,u));
	float lead=ember.a;
	stage=u;
	gilding=COLOR.r;
	breakup=0.;
	if(part==0){
		float a=t/max(.13,contact);
		p.xy=twist(p.xy,.16+.55*a);
		p*=min(force,.9)*(.54+.54*smoothstep(.0,.82,a));
		p+=hand;
		glow=smoothstep(0.,.24,a)*(1.-smoothstep(.84,2.4,a));
	} else if(part==1){
		float f=UV.x;
		float passed=t-COLOR.b-f*contact;
		float flow=sin(PI*f);
		float lift=.32+.9*force;
		p.xy=twist(p.xy,t*7.1+variation)*lift;
		p.y+=flow*(.53+.67*lift);
		p+=mix(hand,vec3(0.,1.,-lead),f);
		glow=smoothstep(0.,.054,passed)*(1.-smoothstep(.05,.34,passed))*smoothstep(.3,1.8,span.x);
		stage=clamp(passed*2.,0.,1.);
	} else if(part==2){
		p.xz*=force*(.76+.26*grow);
		p.xz=twist(p.xz,-.24+.17*grow);
	} else if(part==3){
		float wing_lag=variation>.6 ? .0 : .27;
		float spread=smoothstep(.0,.35,max(0.,u-.075*UV.x));
		p.x*=.14+.92*spread;
		p.y=.68+(p.y-.68)*(.19+.84*grow)+.21*u+UV.x*.24*sin(6.*u);
		p.z+=abs(p.x)*(.41-.53*spread+.47*u*u);
		p*=force;
		p.z-=lead*(.91+wing_lag);
		glow*=.46+.54*grow;
	} else if(part==4){
		p.xz=twist(p.xz,(variation-.5)*5.4*(u-.3));
		p.xz*=.47+.54*grow+.17*u;
		p.y=(p.y+.6*u)*(.4+.6*grow);
		p*=force;
		p.z-=lead*.19;
		breakup=1.;
	} else if(part==5){
		p.xz*=.63+.38*grow;
		p.y*=grow;
		p*=force;
		p.z-=lead*.39;
		glow*=.35+.31*grow;
	} else if(part==6 || part==9 || part==11){
		float radius=.34+.65*grow+.12*u;
		if(part==9){
			p.y+=u*1.1;
			breakup=.53;
		}
		p.xy=vec2(p.x,(p.y-2.))*radius+vec2(0.,2.);
		p*=force;
		p.z-=lead;
	} else if(part==7){
		p.x+=.38*sin(variation*21.+age*15.)*(1.-UV.x);
		p*=force;
		p.z-=lead*.63;
		glow*=1.-smoothstep(.21,.57,u);
	} else if(part==8){
		// Thermal embers arc away. Ice spall and petals fall with drag.
		float k=.26+.76*(1.-pow(1.-u,2.));
		p.xz=twist(p.xz*k,variation+u*.44);
		if(p.y<0.){
			p.y=-p.y+u*.16-4.9*u*u;
		}else{
			p.y=.49+p.y*u*1.92-3.71*u*u;
		}
		glow*=smoothstep(.0,.18,p.y);
		p*=force;
		vec2 edge=UV-.5;
		offset=twist(edge*vec2(.073,.25)*(.46+.75*variation),variation*19.+u*4.)*(.46+.54*force);
	} else if(part==10){
		p.xz=twist(p.xz,-.34*(1.-grow)+.19*u);
		p.xz*=.6+.43*grow;
		p.y*=grow;
		p*=force;
		p.z-=lead*.61;
	} else if(part==12){
		float descent=1.-clamp(t/contact,0.,1.);
		p+=vec3(3.3*descent,.48+8.1*descent,-4.58*descent);
		glow=smoothstep(.0,.06,t)*(1.-smoothstep(contact,contact+.18,t));
	} else if(part==13){
		p.xz=twist(p.xz*(.75+.25*grow),.15*(1.-grow));
		p.y*=grow;
		p*=force;
		glow*=smoothstep(UV.y*.21,UV.y*.21+.095,u);
	}
	vec4 eye=MODELVIEW_MATRIX*vec4(p,1.);
	eye.xy+=offset;
	float guard=smoothstep(.52,1.68,-eye.z);
	intensity=4.*COLOR.g*glow*deep.a*guard*(1.-smoothstep(.83,1.,t));
	POSITION=PROJECTION_MATRIX*eye;
}

void fragment(){
	int part=int(UV2.x+.5);
	int tile=int(UV2.y+.5);
	vec2 local=UV;
	vec2 q=local*2.-1.;
	float d=length(q);
	float heat=0.;
	float paint=0.;
	float light=gilding;
	if(tile<8){
		vec2 uv=(vec2(float(tile%2),float((tile/2)%2))+mix(vec2(.006),vec2(.994),local))*.5;
		float field=tile<4 ? texture(brine,uv).r : texture(ash,uv).r;
		float mask=1.-smoothstep(.934,1.,max(abs(q.x),abs(q.y)));
		if(part==2) mask*=1.-smoothstep(stage*3.1,stage*3.1+.29,d);
		if(part==3) mask*=(1.-smoothstep(stage*4.4,stage*4.4+.22,local.x))*(1.-smoothstep(.84,1.,local.x));
		if(part==10)mask*=smoothstep(.6-2.9*stage,.94-2.9*stage,local.y);
		float thread=sin(15.*q.x+5.*q.y+stage*11.);
		float thin=.06+.078*sin(stage*8.-q.y*4.)+.06*thread;
		float fade=breakup*max(0.,thin+.47*stage-.14);
		paint=pow(max(0.,field-fade),.79)*mask;
		heat=smoothstep(.61,.99,field);
		light=clamp(.85*light+.25*field+.18*(.5-local.y),0.,1.);
		if (tile==6)light=clamp(.93*light+.18*sin(atan(q.y,q.x+.00001)*3.+stage*4.),0.,1.);
		if(part==4 && tile==4)light=clamp(light+.19*thread,0.,1.);
	}else if(part==13){
		float crest=exp(-19.*abs(q.x));
		float rim=exp(-23.*abs(abs(q.x)-.68));
		paint=(.29*rim+.58*crest+.07*(1.-abs(q.x)))*(1.-smoothstep(.88,1.,UV.y));
		heat=crest*.58;
	}else if(part==5){
		float lip=pow(abs(q.x),8.);
		paint=.22+.46*lip+.28*UV.y+.16*cos(12.*UV.y-6.*stage);
		heat=.4*lip+.44*smoothstep(.83,1.,UV.y);
	}else if(part==7){
		paint=exp(-3.8*abs(q.y))+.18*(1.-abs(q.y));
		heat=exp(-7.3*abs(q.y));
	}else if(part==8){
		paint=exp(-3.3*d*d)*(1.-smoothstep(.58,1.,d));
		heat=.87;
	}else{
		paint=.87*exp(-6.*d*d)+.38*exp(-16.*abs(q.y)-2.5*d);
		paint*=1.-smoothstep(.72,.99,d);
	}
	vec3 colour=mix(deep.rgb,ember.rgb,smoothstep(.22,.96,light));
	ALBEDO=colour*1.92+heat*vec3(1.29,1.4,1.6);
	ALPHA=min(.91,max(0.,paint*intensity*.78));
}
