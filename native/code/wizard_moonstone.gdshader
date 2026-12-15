shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

varying vec3 stone;

void vertex() {
	stone = VERTEX / .063;
}

void fragment() {
	// Recover each cut plane from the original octahedron. The stone
	// is stretched along its local axis and turns with the staff.
	vec3 cut = cross(dFdx(VERTEX),dFdy(VERTEX));
	cut /= max(length(cut),.0000001);
	cut *= sign(dot(cut,VIEW));
	float face = clamp(dot(cut,VIEW),0.,1.);
	float flash = clamp(.48 + dot(cut,vec3(-.43,.56,.11)),0.,1.);
	float slope = stone.y+.36*stone.x-.18*stone.z;
	float fissure = abs(slope-.06+.19*abs(stone.z+.47*stone.x));
	float vein = (1.-smoothstep(.018,.056+.49*fwidth(fissure),fissure))
			* min(1.,.074/max(.001,fwidth(fissure)));
	float core = smoothstep(.19,.94,face)*(.86+.14*cos(slope*7.));
	vec3 glass = mix(vec3(.032,.086,.14),vec3(.135,.32,.38),flash);
	vec3 light = vec3(.034,.12,.17)*(.21+.41*flash) + vec3(.24,.56,.65)*core;
	light += (.15*vein+.055*(1.-face))*vec3(.69,.94,1.);
	ALBEDO = OUTPUT_IS_SRGB ? glass : glass*glass;
	EMISSION = OUTPUT_IS_SRGB ? light : light*light*1.52;
	NORMAL = normalize(mix(NORMAL,cut,.78));
	ROUGHNESS = .31;
	SPECULAR = .33;
}
