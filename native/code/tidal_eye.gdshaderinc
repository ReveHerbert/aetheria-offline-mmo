// Radial pigment grows out of a dark limbal ring. Sample on the curved
// surface using distance in millimetres, not the shape of the eyelid.
float salt_grain(float x) {
	return fract(sin(x*34.7)*4358.521);
}
float fibre(float x) {
	float n=floor(x);
	float f=fract(x);
	return mix(salt_grain(n),salt_grain(n+1.),smoothstep(0.,1.,f));
}
float frond(float offset, float r, float count) {
	float sample_id = count*offset+1.4*sin(12.*r+offset*9.)+.52*sin(r*35.+offset*31.);
	float focus=1.-smoothstep(.21,1.27,fwidth(sample_id));
	return mix(.48,fibre(sample_id),focus);
}
vec3 ancient_iris(vec2 coords, vec3 point, vec3 normal_world, vec3 to_view, vec4 ask, float phase) {
	// The cup is some distance behind the film of water. Its apparent
	// centre shifts with viewpoint. Looking across it shortens the slit.
	vec2 p=(coords-.5)*vec2(4.32,4.32);
	float sign_side=sign(point.x);
	float sidelong=ask.y*sign_side;
	p-=vec2(.127+.28*sidelong,-.043+ask.z*.22);
	p=mat2(vec2(.955,-.296),vec2(.296,.955))*p;
	float r=length(p);
	float a=atan(p.y,p.x);
	float turn=a/TAU+.5;
	float aa=max(.007,fwidth(r)*.70);
	float veins=frond(turn,r,137.);
	float bracts=frond(turn,r,67.);
	float lace=frond(turn,r,227.);
	float midrift=.52+.19*(bracts-.5)+.049*(veins-.5)+.02*sin(49.*r+9.*a);
	float motes=smoothstep(.72,.961,veins)*smoothstep(.32,.68,lace);
	float ring=1.-smoothstep(.03,.094+aa,abs(r-midrift));
	float warm=smoothstep(.44,.8,frond(turn,r,29.))*.44;
	vec3 bed=mix(vec3(.015,.068,.106),vec3(.074,.236,.3),bracts);
	vec3 limbal=mix(vec3(.067,.345,.406),vec3(.331,.472,.435),warm);
	vec3 fibres=mix(bed,limbal,veins*.92)*(.43+.72*lace);
	vec3 aurora=mix(vec3(.083,.384,.422),vec3(.329,.599,.601),bracts);
	vec3 pigment=mix(fibres,aurora,ring*(.27+.29*veins));
	pigment+=vec3(.237,.308,.237)*motes*smoothstep(.25,.73,r);
	pigment*=mix(.72,1.47,1.-smoothstep(-.59,.48,p.y));
	float edge=1.-smoothstep(.82-aa,1.04+aa,r+.042*veins);
	float pupil_width=.145+.153*ask.w+.009*sin(phase*.74);
	float pupil=length(vec2(p.x/pupil_width,p.y/.881))+.101*p.y*p.y;
	float blur=max(.056,fwidth(pupil)*.55);
	float closed=1.-smoothstep(.9-blur,1.04+blur,pupil);
	vec3 under=vec3(.0012,.0046,.0077);
	float inner=1.-smoothstep(.03,.086+blur,abs(pupil-1.11));
	pigment+=inner*vec3(.084,.217,.231)*(.37+.72*lace);
	vec3 shell=mix(under,pigment,edge*(1.-closed));
	// Tiny hairlines in the old eye, a crescent of sky in the wet cornea
	// and a much dimmer reflection of the sea below the brow.
	float web=1.-smoothstep(.009,.028+aa,abs(.31+p.x-.125*sin(p.y*4.+.31)+.03*sin(p.y*19.)));
	shell+=vec3(.036,.073,.095)*web*smoothstep(.1,.51,p.y);
	vec3 reflection=normalize(reflect(-normalize(to_view),normalize(normal_world)));
	float moon=pow(clamp(dot(reflection,normalize(vec3(-.72,.45,.56))),0.,1.),112.);
	float sky=smoothstep(.12,.84,reflection.y);
	vec2 glint=p+vec2(.19-.04*sidelong,-.16+ask.z*.24);
	float wet=exp(-92.*dot(glint,glint));
	vec2 shine=glint+vec2(-.136,.064);
	wet+=.24*exp(-356.*dot(shine,shine));
	vec3 film=vec3(.062,.12,.199)*sky*.54 + vec3(.5,.71,.83)*(.52*moon+.75*wet);
	float canthus=smoothstep(0.,.20,coords.x)*(1.-smoothstep(.75,.99,coords.x));
	float hood=1.-.78*smoothstep(.477,.629,coords.y);
	return (shell*.83+film)*canthus*hood*(1.-smoothstep(.84,1.,ask.x));
}
