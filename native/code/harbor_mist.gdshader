shader_type fog;

uniform sampler2D currents : repeat_enable, filter_linear_mipmap;

void fog() {
	vec3 p = WORLD_POSITION;
	float sill = -4.72 + abs(p.x-.34)*.17;
	float behind = 1.-smoothstep(sill-1.6,sill+1.6,p.z);
	float height = p.y - behind*.73;
	vec2 flow = p.xz - vec2(.43,.076)*TIME;
	float wind = textureLod(currents, flow*vec2(.017,.036) + p.y*.019, 1.).r;
	float eddy = textureLod(currents, flow*vec2(.036,.064) + vec2(.041*height,wind*.15) + TIME*.0018, 1.4).r;
	float sea = smoothstep(.19,.83,wind*.44 + eddy*.56);
	// Sea fog gathers on the cold stair and spills between the arches.
	float rim = max(smoothstep(4.6,8.5,abs(p.x)), smoothstep(4.5,8.,p.z));
	float shore = 1.-smoothstep(sill+.17,sill+3.45,p.z);
	float clear = max(rim,shore);
	float lift = height - .14 - (wind-.5)*1.08;
	float depth = .41 + sea*.42 + behind*.71;
	float billow = exp(-lift*lift/(depth*depth));
	float boundary = 1.-smoothstep(.76,1.,max(max(abs(UVW.x*2.-1.),abs(UVW.y*2.-1.)),abs(UVW.z*2.-1.)));
	if (SIZE.x > 50.) {
		// A deeper cold bank rolls along the open water behind the quay.
		float swell = p.y - .46 - (wind-.5)*3.1;
		float veil = exp(-swell*swell/(7.+19.*sea));
		DENSITY = boundary * veil * (.138 + .163*sea);
		ALBEDO = vec3(.33,.51,.71);
		EMISSION = mix(vec3(.028,.081,.14), vec3(.059,.16,.21),sea);
	} else {
		DENSITY = boundary * clear * billow * (.035+.136*sea) * (.78+behind*.58);
		ALBEDO = vec3(.32,.54,.67);
		EMISSION = mix(vec3(.024,.068,.134),vec3(.041,.183,.156),smoothstep(.26,.86,sea));
	}
}
