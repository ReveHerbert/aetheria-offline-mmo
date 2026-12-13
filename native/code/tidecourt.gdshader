shader_type spatial;
render_mode cull_disabled;
uniform sampler2D slate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D etch : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 undertone : source_color;
uniform vec3 nacre : source_color;
uniform float seal;
uniform float gallery = 0.;
instance uniform float tracery = 0.;
uniform vec2 span;
varying vec3 local;
void vertex(){ local=VERTEX; }
float line(float x,float width){
	float aa=max(.0006,fwidth(x)*.68);
	return 1.-smoothstep(width-aa,width+aa,abs(x));
}
float cells(vec2 p){
	vec2 id=floor(p);
	return fract(52.982*fract(dot(id,vec2(.06711056,.00583715))));
}
void fragment(){
	vec2 p=local.xz;
	vec2 q=p-vec2(2.15,0.);
	float r=length(q);
	float ang=atan(q.y,q.x+.00001);
	float spokes=6.+2.*mod(seal,5.);
	float edge=min(span.x-abs(p.x),span.y-abs(p.y));
	float bevel=(span.x+span.y-3.85-abs(p.x)-abs(p.y))*.7071;
	edge=min(edge,bevel);
	float spiral=ang+.23*seal;
	float ray=abs(fract(spiral*spokes/6.2831853+.5)-.5);
	float taper=clamp(1.-ray*5.2,0.,1.);
	float wheel=1.-smoothstep(4.49,4.52,r);
	// The courses bend into a fan of individually quarried keystones.
	float skew=mod(seal,3.)*.151;
	mat2 basis=mat2(vec2(cos(skew),-sin(skew)),vec2(sin(skew),cos(skew)));
	vec2 flake=texture(rock,p*.19+.07).rg*2.-1.;
	vec2 block=basis*(p+.064*flake)/vec2(1.63,.93);
	block.x+=.5*mod(floor(block.y),2.);
	vec2 voussoir=vec2(ang*floor(5.+max(1.,floor(r/.75))*4.)/6.2831853,r/.75);
	vec2 tile=mix(block,voussoir,wheel);
	vec2 v=abs(fract(tile)-.5);
	float seam=max(v.x,v.y);
	float chip=cells(tile);
	vec2 offset_uv=vec2(chip,chip*.63);
	vec3 grain=texture(slate,p*.31+offset_uv).rgb;
	vec3 leaf=texture(etch,p*.123+grain.rg*.021).rgb;
	float ao=1.-smoothstep(.451,.50,seam+.012*grain.b);
	float water=smoothstep(.065,.33,leaf.g+grain.g*.64);
	vec3 stone=mix(vec3(.028,.046,.054),undertone,.46+chip*.27);
	stone*=.58+grain.g*1.14+leaf.r*.62+chip*.23;
	stone*=.64+.36*ao;
	float edgework=line(edge-.24,.024)+line(edge-.36,.012)+line(edge-.88,.03);
	float star=line(r-(1.26+2.18*taper),.043)*smoothstep(.015,.092,taper);
	float leaves=line(r-3.93-.21*sin(spokes*spiral),.023)
		+line(r-3.93+.21*sin(spokes*spiral),.023);
	float spokeset=line(r*ray,.014)*smoothstep(.48,1.34,r)*(1.-smoothstep(3.21,3.54,r));
	float rose=line(r-.75,.032)+line(r-.99,.014)+line(r-3.54,.034)+line(r-3.66,.018)
		+line(r-4.25,.04)+line(r-4.47,.018)+leaves+spokeset+star;
	// The outer hall carries a worn shell engraving. Its growth lines
	// become a pair of interlaced currents in the inner gallery. Keep the
	// central compass unique to the boss and the moving marks to combat.
	float pearl=0.;
	if (gallery>.5) {
		float weather=.48+.42*smoothstep(.18,.56,grain.r+leaf.r*.32);
		float ribs=mod(seal,4.)+6.;
		float inner=smoothstep(.42,.88,r)*(1.-smoothstep(3.88,4.14,r));
		float rim=line(r-4.24,.037)+line(r-4.38,.014);
		float dial=abs(fract(ang*12.732395+.5)-.5);
		float ticks=line(dial,.073)*(1.-smoothstep(.056,.076,abs(r-4.1)));
		if (gallery<1.5) {
			float chamber=spiral+log(max(.18,r))*2.86;
			float sweep=r*(fract(chamber/1.57079633+.5)-.5);
			float thread=line(sweep,.021)+line(sweep-.097,.008);
			float shell=r*(fract((spiral+r*.43+.072*sin(4.*chamber))*ribs/6.2831853+.5)-.5);
			float septa=line(shell,.012)*smoothstep(.12,.27,abs(sweep));
			rose=rim+ticks*.58+inner*(thread+.61*septa)+line(r-.51,.034);
			pearl=line(sweep+.058,.027)*inner;
		} else {
			float turns=floor(ribs*.5);
			float wave=sin(spiral*turns)*.62;
			float loopA=abs(r-2.66-wave);
			float loopB=abs(r-2.66+wave);
			float crossfade=smoothstep(.02,.13,cos(spiral*turns));
			float weaveA=mix(smoothstep(.11,.18,loopB),1.,crossfade);
			float weaveB=mix(1.,smoothstep(.11,.18,loopA),crossfade);
			float knot=line(loopA-.082,.022)*weaveA+line(loopB-.082,.022)*weaveB;
			rose=rim+ticks*.58+knot+line(r-3.62,.023)+line(r-1.7,.023)+line(r-1.47-.108*cos(2.*ribs*spiral),.018);
			pearl=inner*(line(loopA,.041)*weaveA+line(loopB,.041)*weaveB);
		}
		rose*=weather;
		pearl*=weather;
	}
	// Each eastern rose is echoed in the floor of its court. On the way
	// there the brass trefoils are confined to the edges of the galleries.
	vec3 reflection=vec3(0.);
	if (tracery>0.) {
		float bay=fract((p.x+.37)/2.8)-.5;
		vec2 pier=vec2(2.8*abs(bay),abs(p.y)-6.24);
		float arc=length(pier+vec2(.72,0.))-1.86;
		float band=smoothstep(.04,.16,pier.y)*(1.-smoothstep(8.7,9.3,abs(p.x)));
		float foil=abs(length(pier-vec2(.0,.74))-.364);
		edgework+=band*(line(arc,.034)+line(arc+.116,.014)+line(foil,.019));
		// Static, diffuse teal and amber light, broken by the mullions.
		// No bright pulses or animated circles near the telegraphs.
		float sun=p.x+.36*p.y-1.42*gallery;
		float panel=abs(fract(sun/4.18)-.5);
		float bars=smoothstep(.035,.081,panel)*(1.-smoothstep(.338,.45,panel));
		float window=smoothstep(-9.,-5.,p.y)*(1.-smoothstep(-5.,.65,p.y));
		vec3 pane=mix(nacre,vec3(.98,.5,.16),.58*step(.5,fract(sun/8.36)));
		reflection=pane*window*bars*(.038+.126*grain.g)*(.34+.66*ao);
		stone*=mix(vec3(.84,.9,.98),vec3(.57,.74,.85),band);
		if (gallery<.5) {
			float step_angle=6.2831853/tracery;
			float k=mod(ang+.5*step_angle,step_angle)-.5*step_angle;
			vec2 petal=vec2(r*abs(sin(k)),r*cos(k));
			float bow=length(petal-vec2(-.82,1.71))-(1.4+4.4/tracery);
			float rim=line(r-3.82,.032)+line(r-3.96,.014);
			float arch=line(bow,.033)+line(bow+.13,.014);
			float eye=length(petal-vec2(.0,2.38))-(.27+1.6/tracery);
			float carving=(arch+line(eye,.024))*smoothstep(.84,1.,r);
			rose=carving+rim+line(r-.83,.036)+line(r-4.35,.034);
			pearl+=.62*line(eye+.076,.022);
			stone=mix(stone,stone*vec3(.44,.8,.86),smoothstep(.0,.1,-bow)*smoothstep(1.,1.4,r));
		}
	}
	float brass=clamp(edgework+rose+line(abs(p.y)-5.25,.018),0.,1.);
	float cut=clamp((grain.r+.2*grain.b+.095)*2.1,0.,1.);
	vec3 gilt=mix(vec3(.086,.119,.092),vec3(.69,.42,.155),cut);
	float nacre_band=line(edge-.65,.042)+line(r-4.36,.018)+pearl;
	// Quiet, tarnished metal stays below the spell telegraphs. The darker
	// marble keeps a trace of each room's tide colour at the joints.
	stone=mix(stone,vec3(1.05,.94,.75)*dot(stone,vec3(.24,.63,.13)),.42);
	vec2 edge_uv=vec2(abs(fract(p.x*.31+.5)-.5)*3.2258,edge);
	float loop=abs(length((edge_uv-vec2(.73,.79))*vec2(.88,1.))-.49);
	float edging=line(loop-.086,.024)+line(loop+.038,.013);
	brass=max(brass,.72*edging*(1.-smoothstep(.85,1.6,edge)));
	// The slabs are bedded into a sloping mortar lip. A second much
	// broader patch of damp follows the floor, independent of tile UVs.
	vec2 tide_uv=mat2(vec2(.73,.68),vec2(-.68,.73))*p;
	vec3 tide=texture(slate,tide_uv*.067+vec2(.17*seal,.04)).rgb;
	float puddle=smoothstep(.123,.265,tide.g+.22*leaf.r+.13*grain.r);
	float wet=clamp(.24*water+.66*puddle+.26*(1.-ao),0.,1.);
	float wear=smoothstep(.055,.35,grain.g+.33*leaf.g);
	vec3 patina=mix(vec3(.026,.12,.086),gilt,wear);
	float fade=1.-smoothstep(.06,.32,length(fwidth(p)));
	vec2 lip=fract(tile)-.5;
	vec2 facet=smoothstep(vec2(.414),vec2(.484),abs(lip))*sign(lip);
	facet*=1.-smoothstep(vec2(.484),vec2(.50),abs(lip));
	vec2 radial=q/max(.12,r);
	vec2 edge_dir=mix(transpose(basis)*facet,vec2(-radial.y,radial.x)*facet.x+radial*facet.y,wheel);
	vec2 detail=texture(rock,p*.27).rg*2.-1.;
	vec2 pore=texture(rock,tide_uv*1.15+offset_uv).rg*2.-1.;
	vec2 normal=(detail*.54+pore*.17*fade)*(1.-wet*.71)+edge_dir*.31*fade;
	normal*=1.-brass*.62;
	stone*=mix(vec3(.94,.97,.99),vec3(.39,.55,.49),wet)*(.71+.29*ao);
	// Dried sea salt follows the worn stair joints, with dark moss at
	// the waterline. Leave the central rose and telegraphs unobstructed.
	float silicate=smoothstep(.036,.235,tide.r+grain.g*.82+leaf.b*.32);
	float moss=smoothstep(.16,.76,silicate+.22*flake.x+.14*water);
	float waterline=clamp(smoothstep(3.2,6.8,abs(p.y))+.45*(1.-ao),0.,1.);
	stone*=mix(vec3(.64,.74,.74),vec3(1.95,1.66,1.24),silicate);
	stone=mix(stone,vec3(.047,.079,.053)*(.55+grain.g*3.3),waterline*moss*.55);
	stone+=vec3(.096,.071,.037)*silicate*(1.-ao)*fade*.51;
	ALBEDO=mix(stone,patina,brass*.91)+nacre*nacre_band*.084;
	EMISSION=nacre*(.052*nacre_band+.007*water)+patina*.019*brass+stone*.023+reflection*(.31+.8*wet);
	ROUGHNESS=mix(.81-.59*wet,.26+.36*(1.-wear),brass);
	METALLIC=.032+.68*brass*wear;
	SPECULAR=.43;
	AO=.56+.44*ao;
	AO_LIGHT_AFFECT=.52;
	NORMAL_MAP=normalize(vec3(normal.x,-normal.y,1.))*.5+.5;
	NORMAL_MAP_DEPTH=1.;
}
