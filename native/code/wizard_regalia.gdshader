shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brocade : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform int surface_kind = 3;
uniform int wearer = -1;
uniform int raiment = 0;
varying vec3 local_point;
varying vec3 local_normal;
varying float drape;

// The cape is cut in elliptical courses around its shoulder joint. Compare
// each vertex with the unpleated pattern to locate real hollows and ridges.
// The skirt, arms and mantle are built around their own local origins.
float cape_drape(vec3 point) {
	float drop = -point.y;
	if (drop < .10 || (drop < .50 && point.z > -.145)) {
		return 1.;
	}
	// The mounted pattern shortens the last two courses.
	float hem = drop > .79 && drop < 1.0 ? .84 : 1.255;
	vec3 section = mix(vec3(.325,.134,-.026), vec3(.311,.144,-.138),
			clamp((drop-.20)/.51,0.,1.));
	section = mix(section, vec3(.51,.21,-.255), clamp((drop-.71)/(hem-.71),0.,1.));
	if (drop > hem+.015) {
		section = vec3(.53,.215,-.285);
	}
	vec2 cut = vec2(point.x,point.z-section.z)/section.xy;
	float ridge = smoothstep(.89,1.105,length(cut));
	float under_yoke = mix(.69,1.,smoothstep(.16,.65,drop));
	return mix(.59,1.10,ridge) * under_yoke;
}

// A salt-stiff fold fans at the lower hem. The facing, relief and
// underlying cloth share this pattern as it articulates at the hips.
float sea_fold(vec3 cut) {
	float drop = clamp(1.02 - abs(cut.y),0.,1.);
	float a = atan(cut.x, cut.z+.043+.00001);
	float fan = a*9. + .71*sin(a*3.+.93) + 1.6*cut.y + .64*sin(6.7*cut.y+a*3.);
	return .64*cos(fan)+.28*cos(2.*fan+drop*2.)+.15*sin(3.*fan+.6);
}

void vertex() {
	local_point = VERTEX;
	local_normal = NORMAL;
	drape = surface_kind == 3 ? cape_drape(VERTEX) : 1.;
	if (wearer==0 && surface_kind==3 && raiment==0) {
		float spread = smoothstep(.49,1.27,-VERTEX.y);
		float lower = smoothstep(.09,.24,VERTEX.y)*(1.-smoothstep(.59,1.01,VERTEX.y));
		float roll = sea_fold(VERTEX);
		vec2 outward = VERTEX.xz/max(length(VERTEX.xz),.15);
		VERTEX.xz += outward*roll*(.024*spread+.014*lower);
		VERTEX.y -= spread*(.006+.026*roll+.019*cos(VERTEX.x*14.-.2));
	}
	if (wearer>=0 && surface_kind==3 && VERTEX.y<-.46) {
		float loose = smoothstep(.49,1.31,-VERTEX.y);
		float lean = wearer==1 ? .13 : (wearer==4 ? -.106 : .049);
		float sweep = sin(1.34*TIME+MODEL_MATRIX[3].x*.66+VERTEX.x*5.7+VERTEX.y*2.);
		VERTEX.x += loose*(lean+.034*sweep);
		VERTEX.z -= loose*(.066+.038*sweep);
		VERTEX.y += loose*(.028+.014*sweep+.036*sin(10.*VERTEX.x));
	}
}

// Stitch widths are in garment space. Integrate thin threads over a pixel
// so the gilt outline holds together at the oblique field camera.
float stitch(float distance_to_line, float width, float footprint) {
	float blur = max(footprint * .5, .0005);
	return (1. - smoothstep(max(0.,width-blur), width+blur, abs(distance_to_line)))
			* min(1.,width/blur);
}

// Unroll the elliptical skirt around its forward seam. Both halves of the
// border are cut from the same paper pattern, one turned face down. Only
// the surface-space texture perturbs the individual stitches.
// The three channels carry silver wire, pearl inlay and dark silk backing.
vec3 nacre_border(vec3 at, float pixel, float grain) {
	float taper = clamp((at.y-.205)/.655,0.,1.);
	vec2 section = vec2(at.x,(at.z+.07*(1.-taper))*1.18);
	if (at.y<.205 || at.y>.91 || length(section)<.207) {
		return vec3(0.);
	}
	float azimuth = atan(abs(section.x),section.y);
	float along = azimuth*.432;
	float segment = PI*.432/6.;
	float s = mod(along,segment)-segment*.5;
	float f = mix(1.,1.62,taper);
	float px = pixel*f;
	float fine = 1.-smoothstep(.007,.026,px);
	float worn = (.0027*(grain-.5)+.0014*sin(along*69.))*fine;
	float rise = at.y-.24+.012*sin(azimuth*3.)+worn;
	float base = stitch(rise,.0065,px);
	float edge = stitch(rise-.018,.0027,px);
	float half_wave = cos(PI*s/segment);
	float sweep = .054+.144*half_wave;
	float arch = stitch((rise-sweep)*.78,.0047,px);
	float lining = 1.-smoothstep(.002,.028,rise-sweep);
	lining *= smoothstep(-.026,-.009,rise);
	float silver = max(base,max(edge*.87,arch));
	float pearl = 0.;
	if (rise<.225) {
		// Adjacent turns share the same radius at the polar cut. Each
		// partition bows toward the opening of the last chamber.
		vec2 q = vec2(s-.004,(rise-.099)*.92);
		q.y += q.x*.24;
		float radius = max(.001,length(q));
		float phase = atan(q.y,q.x+.00001);
		float coil = log2(radius/.082)*.80+phase/TAU;
		float distance_to_coil = abs(fract(coil+.5)-.5)*radius*.866;
		float lip = 1.-smoothstep(.074,.085,radius);
		float inner = smoothstep(.009,.026,radius);
		float thread = stitch(distance_to_coil,.0045,px)*inner;
		float rib = abs(sin(phase*6.+radius*23.))*radius/6.;
		float partition = stitch(rib,.0019,px)*fine*inner;
		float pearl_eye = stitch(radius,.010,px);
		float bay = smoothstep(.10,.39,fract(coil))*(1.-smoothstep(.57,.94,fract(coil)));
		pearl = max(pearl_eye,lip*inner*bay*.42*fine);
		silver = max(silver,lip*max(thread,partition*.66));
		// Gaps between shells are closed with short, slanted stitches.
		float dash = .61+.39*cos((along+rise*.64)*370.)*fine;
		silver *= mix(1.,dash,edge);
	}
	// A tapered pair of ivory ribs rises out of the first arch under
	// the belt. The open center lets a stole or the wool show through.
	float t = clamp((rise-.155)/.486,0.,1.);
	float fin = .112*(1.-t)+.016*sin(TAU*t);
	float spine = along-fin;
	float gate = smoothstep(.135,.175,rise)*(1.-smoothstep(.585,.655,rise));
	float return_line = spine+.039*sin(PI*t);
	float seam = max(stitch(spine,.0056,px),stitch(return_line,.0028,px));
	float bead = stitch(length(vec2(along,(rise-.383)*.50)),.014,px);
	float setting = stitch(along+.46*abs(rise-.383)-.031,.0038,px);
	pearl = max(pearl,bead);
	silver = max(silver,max(gate*seam,setting));
	lining = max(lining,gate*(1.-smoothstep(.012,.036,abs(spine))));
	return vec3(silver,pearl,lining);
}

// A sailor's lodestar between two swept crescents. The coordinates follow
// the cape joint through a cast, a fall and the shorter mounted pose.
float lodestar(vec3 point) {
	vec2 p = vec2(point.x, (point.y+.493)*.76);
	vec2 q = abs(p);
	float pixel = max(fwidth(p.x),fwidth(p.y));
	float radius = length(p);
	float north = .21*max(q.x,q.y) + min(q.x,q.y);
	float diagonal = .707*(abs(q.x-q.y) + .19*(q.x+q.y));
	float points = stitch(min(north-.034,diagonal-.021),.0045,pixel);
	float needle = stitch(north,.018,pixel);
	float arc = length(vec2(q.x+.052,p.y+.006))-.184;
	float crescent = stitch(arc,.006,pixel) * smoothstep(.009,.077,q.x);
	float orbit = stitch(radius-.102,.004,pixel);
	float gold = max(max(points,needle),max(crescent,orbit));
	return gold * smoothstep(.15,.205,-point.z);
}

// Screen derivatives recover the surface gradient even where a sleeve
// has no UV chart. Limit the slope on silhouette triangles.
vec3 raised_thread(vec3 position, vec3 normal, float height) {
	vec3 dx = dFdx(position);
	vec3 dy = dFdy(position);
	vec3 across = cross(dy,normal);
	vec3 along = cross(normal,dx);
	float det = dot(dx,across);
	vec3 slope = across*dFdx(height) + along*dFdy(height);
	float scale = max(max(abs(det),length(slope)*2.5),1e-10);
	return normalize(normal - slope*sign(det)/scale);
}

void fragment() {
	vec2 textile_uv = vec2(local_point.x + local_point.z * 0.62, local_point.y - local_point.z * 0.27);
	float grain = dot(texture(weave, textile_uv * 8.5).rgb, vec3(0.25, 0.55, 0.2));
	if (OUTPUT_IS_SRGB) {
		grain = pow(grain,2.2);
	}
	float nap = smoothstep(.027,.18,grain);
	// The dyes belong to the garment. The sampled yarn alters their value
	// within a narrow range, preserving both the black cloth and pale linen.
	if (surface_kind == 3) {
		vec2 threads = textile_uv * vec2(430., 340.);
		vec2 footprint = fwidth(threads);
		vec2 filtered = 1. - smoothstep(vec2(.20), vec2(.85), footprint);
		vec2 warp_weft = cos(fract(threads) * 6.28318) * filtered;
		// The larger two-over-two twill stays readable when the separate
		// warp and weft have already fallen below a pixel.
		float bias = dot(textile_uv,vec2(71.,-94.));
		float twill = cos(TAU*bias)*(1.-smoothstep(.24,.75,fwidth(bias)));
		float cloth_pixel = max(.0007,max(length(dFdx(local_point)),length(dFdy(local_point))));
		vec3 trim = nacre_border(local_point,cloth_pixel,nap);
		float pleat_height = 0.;
		// Project the cloth from three axes so the repeat keeps its width
		// around the shoulders, the raised collar and the back of the cape.
		vec3 weight = pow(abs(normalize(local_normal)),vec3(6.));
		weight /= max(dot(weight,vec3(1.)),.001);
		vec3 p = local_point * 1.15;
		vec3 thread = texture(brocade,vec2(p.z,-p.y)+.5).rgb * weight.x;
		thread += texture(brocade,p.xz+.5).rgb * weight.y;
		thread += texture(brocade,vec2(p.x,-p.y)+.5).rgb * weight.z;
		// These vertex dyes are baked in linear color. Evaluate them and the
		// photographed cloth in one space before limiting the brightest silk.
		vec3 dye = pow(max(COLOR.rgb,vec3(0.)),vec3(1./2.2));
		vec3 yarn = OUTPUT_IS_SRGB ? thread : pow(max(thread,vec3(0.)),vec3(1./2.2));
		float glint = smoothstep(.26,.60,dot(yarn,vec3(.25,.55,.2)));
		vec3 cloth = mix(yarn,dye,.38);
		float peak = max(cloth.r,max(cloth.g,cloth.b));
		float excess = max(peak-.30,0.);
		cloth *= 1. - excess*excess / ((excess+.14)*max(.001,peak));

		// A turned hem follows the curl at the foot of the full-length cape.
		// A thin aged braid above the facing softens to its footprint at distance.
		float edge = local_point.y + 1.335 - .056*clamp((local_point.z+.285)/.215,-1.,1.);
		float facing = 1. - smoothstep(.062,.085,edge);
		float footprint_y = max(.004,fwidth(edge));
		float braid = stitch(edge-.086,.007,footprint_y);
		float twist = .013 * cos(local_point.x*70.) * (1.-smoothstep(.02,.05,fwidth(local_point.x)));
		float knot = stitch(abs(edge-.043)-abs(twist),.004,footprint_y);
		float gilt = max(max(braid,knot),lodestar(local_point));
		if (raiment > 0) {
			// Keep the warp and weathering of the underlying wool. The two
			// brocades use a scalloped lunar border and a crossing wave.
			float lightness = dot(cloth,vec3(.23,.63,.14));
			vec3 tint = raiment==1 ? vec3(.31,.50,.74) : vec3(.20,.54,.52);
			cloth = tint*(.115+1.02*lightness+.113*glint);
			float phase = local_point.x*31.;
			float band = edge - .16;
			float wave = raiment==1 ? .064*abs(cos(phase*.52)) : .037*sin(phase);
			float seam = stitch(abs(band)-abs(wave),.004,max(footprint_y,fwidth(wave)));
			gilt = max(gilt,seam);
		}
		if (wearer>=0 && raiment==0) {
			// A broad, darker stroke down the shadow fold. Paint it in
			// garment coordinates so it stays sewn to the moving cloth.
			float streak = p.x*15.+p.y*2.7+.61*sin(p.z*8.6+p.y*5.)+.13*(nap-.5);
			float pooling = smoothstep(-.73,.46,sin(streak));
			float soft = .77+.21*pooling+.044*sin(streak*3.);
			vec3 pigment=vec3(.71,.81,.92);
			if (wearer==1) pigment=vec3(.50,.69,1.03);
			if (wearer==2) pigment=vec3(.60,.71,.83);
			if (wearer==3) pigment=vec3(1.,.959,.86);
			if (wearer==4) pigment=vec3(.46,.79,.69);
			if (wearer==5) pigment=vec3(.49,.54,.79);
			cloth*=pigment*(soft+(wearer==3?.108:.0));
			if (wearer!=2) gilt*=.37;
			if (wearer==0 || wearer==4) trim*=.29;
			if (wearer==0) {
				float drop = smoothstep(.39,1.05,-local_point.y);
				float panel = smoothstep(.11,.18,local_point.y)*(1.-smoothstep(.78,1.10,local_point.y));
				float roll = sea_fold(local_point)*(1.-smoothstep(.025,.107,cloth_pixel));
				float fold = roll*(.44+.56*max(drop,panel));
				float crest = smoothstep(.22,.91,fold);
				vec3 deep = vec3(.51,.68,.94);
				vec3 indigo = vec3(.86,.95,1.24);
				cloth *= mix(deep,indigo,smoothstep(-.4,.15,fold));
				cloth *= .83+.38*fold+.32*crest;
				cloth += vec3(.054,.084,.093)*(crest+nap*.47);
				pleat_height = fold*.0091;
				// Worn paired piping follows both curved hems. The top
				// strand is broken at the ridges of the lowest folds.
				float facing_edge = mix(edge,local_point.y-.155,panel);
				float width = max(.004,fwidth(facing_edge));
				float band = max(drop,panel);
				float lead = stitch(facing_edge-.119,.009,width);
				float fine = stitch(facing_edge-.145,.005,width);
				float chipped = .49+.51*smoothstep(.15,.83,nap+.27*crest);
				trim.x = max(trim.x,lead*band*.84);
				trim.y = max(trim.y,fine*band*chipped);
			}
		}
		cloth *= mix(vec3(1.),vec3(.57,.62,.67),facing);
		// Dried sea salt and the dark waterline extend up the boot-facing
		// side of the cloak and the separately hinged skirt.
		float skirt = smoothstep(.10,.145,local_point.y)*(1.-smoothstep(.55,.65,local_point.y));
		float waterline = mix(edge,local_point.y-.155,skirt);
		float tide = waterline + .026*sin(19.*local_point.x) + .043*(nap-.5);
		float bottom = max(skirt,1.-smoothstep(-.96,-.93,local_point.y));
		float wet = (1.-smoothstep(.01,.305,tide))*bottom;
		float salt = stitch(tide-.129,.011,cloth_pixel+.006)*bottom;
		cloth *= mix(vec3(1.),vec3(.43,.57,.65),wet);
		cloth += vec3(.052,.073,.078)*nap*(.46*wet+salt);
		// A single repaired fold cuts above the old waterline, tapering
		// into the wool on the wearer's left side.
		float fold = local_point.x-.224;
		float slant = fold+.21*(local_point.y-.52)+.033*sin(12.4*local_point.y);
		float splice = stitch(slant+.002*(nap-.5),.0042,cloth_pixel);
		splice *= smoothstep(.16,.23,local_point.z)*smoothstep(.366,.455,local_point.y);
		splice *= 1.-smoothstep(.60,.82,local_point.y);
		float basting = sin(392.*local_point.y)*.23*(1.-smoothstep(.006,.016,cloth_pixel));
		trim.x = max(trim.x,splice*(.52+basting));
		// The separate forearm joint runs toward +Z. Shadow the bell at
		// its turned opening and edge the inside fold in dull silver.
		float cuff = (1.-smoothstep(.09,.124,abs(local_point.y+.395)))*smoothstep(.047,.132,local_point.z);
		cloth *= mix(vec3(1.),vec3(.47,.56,.63),cuff);
		float cuff_seam = abs(local_point.z-.141)-.014;
		trim.x = max(trim.x,cuff*.86*stitch(cuff_seam,.0037,cloth_pixel));
		vec3 bullion = mix(vec3(.41,.37,.302),vec3(.594,.553,.457),nap);
		if (raiment==1) bullion = vec3(.60,.74,.87)*(.80+.2*nap);
		if (raiment==2) bullion = vec3(.74,.67,.40)*(.80+.2*nap);
		cloth = mix(cloth,bullion,gilt*.91);
		float edging = max(trim.x,trim.y);
		vec3 silver = raiment==2 ? vec3(.65,.79,.69) : vec3(.69,.78,.85);
		vec3 nacre = raiment==1 ? vec3(.60,.82,.96) : vec3(.38,.81,.76);
		float lustre = .78+.18*nap+.10*glint+.08*twill;
		cloth *= mix(vec3(1.),vec3(.55,.65,.76),trim.z);
		cloth = mix(cloth,silver*lustre,trim.x*.93);
		cloth = mix(cloth,nacre*lustre,trim.y*.96);
		float relief = .0013*glint + .00053*nap + .0016*gilt + .00025*twill;
		relief += .0028*trim.x*lustre + .0031*trim.y + pleat_height;
		NORMAL = raised_thread(VERTEX,NORMAL,relief);
		float hollow = 1.-smoothstep(.37,.99,drape);
		cloth *= mix(.55,1.07,smoothstep(.33,1.10,drape));
		cloth *= .951 + nap*.091 + .028*(warp_weft.x+warp_weft.y)+.043*twill;
		ALBEDO = OUTPUT_IS_SRGB ? cloth : pow(cloth,vec3(2.0));
		AO = 1.-.35*hollow;
		AO_LIGHT_AFFECT = .23;
		METALLIC = max(.38*gilt,.49*trim.x);
		ROUGHNESS = .91 - .13*glint - .033*twill - max(.25*gilt,.38*edging);
		SPECULAR = .17 + .065*glint + max(.13*gilt,.21*edging);
	} else if (surface_kind == 2) {
		// Darken the recessed casting and bring back burnished edges
		// where the staff meets the flared socket below its crystal.
		float y = local_point.y;
		float pixel = fwidth(y);
		float bands = stitch(abs(y-.505)-.023,.005,pixel);
		bands = max(bands,stitch(abs(y-.631)-.017,.004,pixel));
		float rubbed = max(nap,bands);
		vec3 alloy = mix(vec3(.43,.58,.65),vec3(.82,.88,.97),rubbed);
		vec3 casting = COLOR.rgb*alloy;
		casting = mix(casting,vec3(.25,.221,.173),bands*.87);
		ALBEDO = OUTPUT_IS_SRGB ? pow(casting,vec3(1./2.2)) : casting;
		NORMAL = raised_thread(VERTEX,NORMAL,.00036*nap + .001*bands);
		METALLIC = .58 + .14*rubbed;
		ROUGHNESS = .70 - .18*rubbed;
		SPECULAR = .32;
	} else {
		ALBEDO = COLOR.rgb * (.96 + grain * .13);
		ROUGHNESS = .77;
		SPECULAR = .24;
	}
}
