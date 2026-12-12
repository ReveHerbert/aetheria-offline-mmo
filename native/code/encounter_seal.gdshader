shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 silver : source_color = vec3(.70, .83, .87);
uniform vec3 bronze : source_color = vec3(.72, .49, .31);
uniform vec3 gold : source_color = vec3(1., .80, .60);
instance uniform vec4 pattern = vec4(0., 2., 2., 0.);
instance uniform float closure = 0.;
varying vec3 stone_position;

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
		float bezel = stroke(radius - .997, .006, feather);
		float cut = stroke(radius - .947, .004, feather) * (.30+.70*smoothstep(.03,.29,hour));
		float timed = smoothstep(-.012, .012, closure-turn);
		line = max(bezel * .88, cut * .64);
		inlay = max(stroke(radius-.973,.010,feather)*timed, teeth*(.23+.72*timed));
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
		if (inner > 0.) line = max(line, .83*stroke(radius-inner,.008,feather));
		wash = interior*(.065+.050*temper);
	} else {
		vec2 meters = abs(p) * pattern.yz;
		if (pattern.x < 1.5) {
			float side = (1.-abs(p.x))*pattern.y;
			float end = (1.-abs(p.y))*pattern.z;
			float distance_to_edge = min(side,end);
			line = stroke(distance_to_edge, .032, .030);
			float hatch = stroke(fract((stone_position.x + stone_position.z)*.85)-.5,.040,.060);
			inlay = hatch * (1.-smoothstep(.10,.30,side)) * (.44+.48*closure);
			wash = .075 + .048*temper;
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
			line = stroke(edge,.025,.025)*steps*.62;
		}
	}
	float grain = .92 + .08 * sin(stone_position.x*52. + 2.5*sin(stone_position.z*27.));
	vec3 metal = mix(bronze, gold, clamp(inlay*.76+temper*.26,0.,1.));
	ALBEDO = mix(metal, silver, line*(1.-inlay)*(.55-.22*temper));
	EMISSION = ALBEDO * (.12*line + (.14+.21*temper)*inlay);
	ALPHA = clamp((wash + max(line,inlay)*grain)*support, 0., .94);
}
