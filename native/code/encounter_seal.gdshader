shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 silver : source_color = vec3(.70, .83, .87);
uniform vec3 bronze : source_color = vec3(.80, .68, .39);
uniform vec3 gold : source_color = vec3(1., .91, .64);
instance uniform vec4 pattern = vec4(0., 2., 2., 0.);
instance uniform float closure = 0.;
instance uniform float exposure = 0.;
instance uniform vec4 joined_ab = vec4(0.);
instance uniform vec4 joined_cd = vec4(0.);
instance uniform float joined_radius = 0.;
instance uniform float island = 0.;
varying vec3 stone_position;

float nearer_disk(vec2 point, vec4 centers) {
	vec2 a = point - centers.xy;
	vec2 b = point - centers.zw;
	return min(dot(a,a),dot(b,b));
}

float stroke(float distance_to_line, float width, float feather) {
	return 1. - smoothstep(width, width + feather, abs(distance_to_line));
}

void vertex() {
	stone_position = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	// A seal is light caught by stone. Fade the engraving where the paving ends.
	float depth = textureLod(scene_depth, SCREEN_UV, 0.).r;
	vec4 underneath = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., depth, 1.);
	float clearance = VERTEX.z - underneath.z / max(.00001, underneath.w);
	float support = 1. - smoothstep(.40, 1., clearance);
	vec2 p = UV * 2. - 1.;
	float line = 0.;
	float inlay = 0.;
	float wash = 0.;
	float temper = smoothstep(.50, 1., closure);
	float border = 0.;
	float warning = 0.;
	float refuge = 0.;
	if (pattern.x < .5) {
		vec2 disk = p * 1.03;
		float radius = length(disk);
		float feather = clamp(fwidth(radius), .002, .022);
		float angle = atan(disk.y, disk.x + .00001);
		float turn = fract(angle / TAU + .25);
		float inner = pattern.w > 4.5 ? .48 : .0;
		float interior = smoothstep(inner, inner + .028, radius) * (1.-smoothstep(.97, 1., radius));
		float hour = abs(sin(12.*angle));
		float teeth = stroke(hour, .064, .14) * smoothstep(.84, .88, radius) * (1.-smoothstep(.945,.965,radius));
		float bezel = stroke(radius - .992, .009, feather);
		border = stroke(radius - .979,.039,feather);
		float cut = stroke(radius - .947, .004, feather) * (.30+.70*smoothstep(.03,.29,hour));
		float timed = smoothstep(-.012, .012, closure-turn);
		line = max(bezel * .88, cut * .64);
		inlay = max(stroke(radius-.968,.014,feather)*timed, teeth*(.23+.72*timed));
		// In the overlap, crossing a local rim still leaves the Wizard in
		// danger. Keep countdown and teeth on the true outside contour.
		float exposed_edge = 1.;
		if (joined_radius > 0.) {
			float nearest_sq = min(nearer_disk(stone_position.xz,joined_ab),
					nearer_disk(stone_position.xz,joined_cd));
			float edge = sqrt(nearest_sq) - joined_radius;
			exposed_edge = smoothstep(-.095,.015,edge);
			line *= mix(.12,1.,exposed_edge);
			border *= exposed_edge;
			inlay *= exposed_edge;
		}
		// Twelve inward notches advance to the fixed boundary at impact.
		float spoke = abs(fract(turn*12.+.5)-.5);
		float tip = .81 + .109*closure - spoke*.27;
		float tooth = stroke(radius-tip,.009,feather) * (1.-smoothstep(.15,.21,spoke));
		float rim = stroke(radius-(.62+.32*closure),.006,feather);
		warning = max(tooth, rim*(.19+.45*temper))*interior*exposed_edge;
		float furrow;
		if (pattern.w < .5) {
			// Three inward-curling currents, stippled where the channels wear away.
			furrow = sin(angle*3. + radius*8.6 - closure*1.7);
		} else if (pattern.w < 1.5) {
			furrow = sin((disk.x+.35*disk.y*disk.y)*16.);
		} else if (pattern.w < 2.5) {
			furrow = sin(angle*4.)*(.25+radius);
		} else if (pattern.w < 3.5) {
			furrow = sin(15.*(abs(disk.x)*.69 + disk.y*.84));
		} else {
			furrow = sin(radius*19. + .65*cos(3.*angle) - closure*2.7);
		}
		float struck = stroke(furrow,.028,.13) * smoothstep(.17,.41,radius) * (1.-smoothstep(.68,.87,radius));
		line = max(line, struck * interior * (.28+.13*cos(angle*2.)));
		if (inner > 0.) {
			refuge = stroke(radius-inner,.013,feather);
			border = max(border,stroke(radius-inner,.033,feather));
		}
		wash = interior*(.09+.046*temper+.085*exposure);
	} else {
		vec2 meters = abs(p) * pattern.yz;
		if (pattern.x > 1.5) {
			vec2 local = abs(stone_position.xz - vec2(island,0.));
			if (island < 0.) {
				if (local.x>16. || local.y>9.7 || local.x*1.13+local.y>21.) { discard; }
			} else if (local.x>18.4 || local.y>11.45 || local.x+local.y>26.) { discard; }
		}
		if (pattern.x < 1.5) {
			float side = (1.-abs(p.x))*pattern.y;
			float end = (1.-abs(p.y))*pattern.z;
			float distance_to_edge = min(side,end);
			line = stroke(distance_to_edge, .032, .030);
			float hatch = stroke(fract((stone_position.x + stone_position.z)*.85)-.5,.040,.060);
			inlay = hatch * (1.-smoothstep(.10,.30,side)) * (.44+.48*closure);
			border = stroke(distance_to_edge, .10,.035);
			warning = stroke(side-.32*(1.-closure),.022,.03)*(.55+.35*temper);
			wash = .1 + .048*temper+.084*exposure;
		} else if (pattern.x < 2.5) {
			float opening = meters.x - pattern.w;
			float bank = smoothstep(-.012,.025,opening);
			float lip = 1.-abs(p.y);
			line = bank * max(stroke(lip,.028,.046), stroke(opening,.045,.03));
			float foam = sin(p.y*9.5+sin(stone_position.x*2.1)*.86+closure*3.2);
			inlay = bank * stroke(foam,.055,.16) * (.14+.25*closure);
			wash = bank * (.085+.13*closure);
		} else {
			float edge = abs(meters.x - pattern.w);
			float steps = .34 + .66*smoothstep(.19,.42,abs(fract(stone_position.z*.58)-.5));
			refuge = stroke(edge,.036,.025)*steps*.88;
			border = stroke(edge,.065,.028)*steps;
		}
	}
	float grain = .92 + .08 * sin(stone_position.x*52. + 2.5*sin(stone_position.z*27.));
	vec3 metal = mix(bronze, gold, clamp(inlay*.76+temper*.26,0.,1.));
	ALBEDO = mix(metal, silver, line*(1.-inlay)*(.55-.22*temper));
	float ink = max(max(line,inlay),max(warning,refuge));
	ALBEDO = mix(ALBEDO, gold, warning);
	ALBEDO = mix(ALBEDO,vec3(.20,.87,.71),refuge);
	ALBEDO = mix(ALBEDO,vec3(.015,.039,.045),border*(1.-smoothstep(.05,.70,ink)));
	EMISSION = ALBEDO * (.14*line + (.26+.30*temper)*inlay + .30*refuge
		+ (.25+.73*exposure)*warning+.31*exposure*ink);
	ALPHA = clamp(max(wash + ink*grain, .62*border)*support, 0., .97);
}
