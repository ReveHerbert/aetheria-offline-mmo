shader_type sky;
uniform sampler2D silk : repeat_enable, filter_linear_mipmap;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap;

// Sliced stratocumulus at blue hour. The lunar break, cloud base and
// curtains of rain occupy different angular frequencies above the tide.
float stones(vec2 v) {
	vec3 p=fract(vec3(v.xyx)*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float folds(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(stones(i),stones(i+vec2(1,0)),f.x),
	           mix(stones(i+vec2(0,1)),stones(i+vec2(1,1)),f.x),f.y);
}
float veil(vec2 p) {
	float n=0.;
	float weight=.51;
	for(int i=0;i<6;i++) {
		n+=weight*folds(p);
		p=mat2(vec2(1.71,1.08),vec2(-1.08,1.71))*p+vec2(3.21,4.92);
		weight*=.51;
	}
	return n;
}
vec3 winter_light(vec3 dir, vec2 co){
	vec2 chart=vec2(co.x*2.7+co.y*1.6,co.y*5.7);
	float vapor=veil(chart+4.23);
	float curl=veil(chart*3.1+vapor*2.9);
	float cracks=veil(chart*8.74+vec2(curl,vapor));
	float mass=clamp(vapor*.55+curl*.35+cracks*.20,0.,1.);
	float gap=smoothstep(.285,.663,.96-mass);
	float high=smoothstep(-.16,.41,dir.y);
	vec3 soot=mix(vec3(.016,.039,.079),vec3(.004,.008,.021),high);
	vec3 haze=mix(vec3(.118,.178,.227),vec3(.073,.112,.175),high);
	vec3 color=mix(soot,haze,gap);
	vec3 source=normalize(vec3(-.381,.23,-.83));
	float distance_to_moon=length(dir-source);
	float falloff=exp(-distance_to_moon*3.97);
	float ice=texture(silk,chart*.8+vec2(vapor,curl)*.23).g;
	float sleet=texture(salt,vec2(chart.x*15.+dir.y*32.,chart.y*.86)).r;
	color*=.63+.57*ice+.20*sleet;
	color+=vec3(.48,.62,.75)*falloff*(.07+gap*1.53);
	color+=vec3(1.73,2.,2.2)*(1.-smoothstep(.030,.032,distance_to_moon))*(.089+gap);
	float shore=exp(-abs(dir.y-.014)*6.);
	float rain=veil(vec2(co.x*26.+dir.y*11.,co.y*2.8));
	color=mix(color,vec3(.14,.213,.269)*(.36+.83*rain),shore*.68);
	float rough=folds(vec2(co.x*35.,3.))*.038+folds(vec2(co.x*144.,6.))*.016;
	float tooth=folds(vec2(co.x*396.,7.))*.01;
	float bank=smoothstep(.49,.76,folds(vec2(co.x*6.,8.21)));
	float cliffs=bank*(.12+rough)+.3*rough+tooth;
	color=mix(color,vec3(.042,.083,.118)*(.66+rain*.6),(.2+.48*bank)*(1.-smoothstep(cliffs-.003,cliffs,dir.y)));
	// Ivory breaks in a sky of smoked green, reflected by the sea.
	float silver=dot(color,vec3(.21,.72,.07));
	vec3 ember=mix(vec3(.08,.47,.42),vec3(.31,.82,.59),smoothstep(.07,.38,silver));
	ember+=vec3(.19,.26,.15)*falloff;
	color=mix(color*vec3(.28,.76,.53),silver*ember,.86);
	return color;
}

void sky(){
	vec3 dir=normalize(EYEDIR);
	float latitude=asin(clamp(dir.y,-1.,1.));
	float longitude=atan(dir.z,dir.x);
	// The sky chart ends over the western water. Blend two overlapping
	// charts here so even the derivatives used for mipmaps stay local.
	const float WIDTH=.18;
	if (abs(longitude)>PI-WIDTH){
		float west=atan(-dir.z,-dir.x);
		vec3 north=winter_light(dir,vec2(west+PI,latitude));
		vec3 south=winter_light(dir,vec2(west-PI,latitude));
		COLOR=mix(north,south,smoothstep(-WIDTH,WIDTH,west));
	} else {
		COLOR=winter_light(dir,vec2(longitude,latitude));
	}
}
