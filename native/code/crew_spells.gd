extends RefCounted

# The shared spell clock owns the lifetime. All filaments, sparks and facets of
# one cast are baked into a single surface, including both secondary arcs.
const LIFE := {"Warden":.49,"Mender":.43,"Evoker":.28,"Invoker":.50,"Seer":.36}
const UP := Vector3.UP
const BRASS := Color(1.,.51,.075)
const SUN := Color(1.,.87,.46)
const SKY := Color(.075,.47,1.)
const ICE := Color(.36,.88,1.)
const IRIS := Color(.56,.17,1.)
static var ink:ShaderMaterial

static func links(g,foe:Dictionary)->Array:
	var result := []
	var seen := [foe.node]
	for i in 2:
		var other:Dictionary = g.nearest(foe.node.position,g.enemies,5.,seen)
		if other.is_empty():break
		result.append(other)
		seen.append(other.node)
	return result

static func cast(g,a:Dictionary,foe:Dictionary)->void:
	if not LIFE.has(a.role) or not is_instance_valid(a.node) or not is_instance_valid(foe.node):return
	var busy := 0
	for mark in g.magic.flashes:
		if mark.has("crew"):
			busy += 1
			if busy >= 7:return
	var s := Stroke.new()
	s.energy = 1. / (1. + busy*.21)
	var hand:Vector3 = a.node.position + UP*1.17*a.node.scale.y
	var hit:Vector3 = foe.node.position + UP*clampf(foe.node.scale.y,.91,1.66)
	var forward := (hit-hand).slide(UP).normalized()
	if forward.is_zero_approx():forward = Vector3.FORWARD
	var side := forward.cross(UP)
	match a.role:
		"Warden":s.warden(hand,hit,forward,side)
		"Mender":s.mender(hand,hit,side)
		"Evoker":
			s.bolt(hand,hit,0)
			var hop := 0
			for e in links(g,foe):
				hop += 1
				var next:Vector3 = e.node.position + UP*clampf(e.node.scale.y,.91,1.66)
				s.bolt(hit,next,hop)
				hit = next
		"Invoker":s.invoker(hand,hit,side)
		"Seer":s.seer(hand,hit,forward,side)
	if s.indices.is_empty():return
	if not ink:
		ink = ShaderMaterial.new()
		ink.shader = Shader.new()
		ink.shader.code = SHADER
	var stroke:MeshInstance3D = g.magic.mesh(g.magic,s.finish(),ink,Vector3.ZERO)
	stroke.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	stroke.extra_cull_margin = 1.8
	var life:float = LIFE[a.role]
	g.magic.flashes.append({"node":stroke,"left":life,"max":life,"floor_flash":true,"crew":a.role})

class Stroke:
	var vertices := PackedVector3Array()
	var tangents := PackedVector3Array()
	var stroke_uv := PackedVector2Array()
	var timing := PackedVector2Array()
	var shades := PackedColorArray()
	var indices := PackedInt32Array()
	var energy := 1.

	# Screen-facing ribbon, with its own leading edge, release and optional
	# vertical travel. Narrow ends prevent disconnected elbows at a distance.
	func line(path:PackedVector3Array,width:float,tone:Color,start:float,travel:float,life:float,fall:=0.)->void:
		var end := path.size()-1
		var tint := Color(tone,energy*tone.a)
		for i in path.size():
			var t := float(i)/end
			var dir := (path[mini(end,i+1)]-path[maxi(0,i-1)]).normalized()
			if dir.is_zero_approx():dir = Vector3.RIGHT
			var w := width*(.36+.64*sin(PI*t))
			var k := vertices.size()
			for j in 2:
				vertices.append(path[i])
				tangents.append(dir)
				shades.append(tint)
				stroke_uv.append(Vector2(start+t*travel,w*(2*j-1)))
				timing.append(Vector2(life,fall))
			if i:
				indices.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))

	func ray(a:Vector3,b:Vector3,w:float,c:Color,at:float,travel:float,life:float,fall:=0.)->void:
		line([a,(a+b)*.5,b],w,c,at,travel,life,fall)

	func warden(a:Vector3,b:Vector3,f:Vector3,s:Vector3)->void:
		# A gilded hammer seal descends between twin swept arcs. Its hanging
		# escutcheon stays lit for a moment after the single impact.
		var h := b+UP*.21
		line([a,a.lerp(h,.48)+UP*.78,h],.131,BRASS,0.,.16,.35)
		ray(h-f*.34+UP*.08,h-f*1.19+UP*1.03,.185,BRASS,0.,.08,.54,1.2)
		ray(h-s*.68,h+s*.68,.47,BRASS,.02,0.,.54,1.2)
		for signum:float in [-1.,1.]:
			var v := s*signum
			line([h+UP*.20,h+v*.48+UP*.20,h+v*.65+UP*.29,h+v*.73,h+v*.65-UP*.29,h+v*.48-UP*.20,h-UP*.20],.105,SUN,0.,.05,.51,1.2)
			line([h-f*.88+UP*1.71+v*.33,h-f*.31+UP*1.18+v*.58,h+v*.57],.108,BRASS,0.,.28,.19)
			line([b+UP*.32,b+v*.49+UP*.15,b+v*.38-UP*.17,b-UP*.48],.119,SUN,.29,.12,.56)
			for j in 3:
				ray(b+v*.3,b+v*(.83+j*.16)+UP*(j*.38-.18),.088,BRASS,.28,.2,.3)

	func mender(a:Vector3,b:Vector3,s:Vector3)->void:
		ray(a,b,.203,SUN,0.,.12,.73)
		for signum:float in [-1.,1.]:
			var strand := PackedVector3Array()
			for i in 17:
				var t := i/16.
				strand.append(a.lerp(b,t)+(s*cos(t*TAU*1.6)+UP*sin(t*TAU*1.6))*sin(t*PI)*signum*.19)
			line(strand,.071,BRASS,.04,.16,.51)
		var crown := b+UP*.35
		for i in 8:
			var v := s*cos(i*PI*.25)+UP*sin(i*PI*.25)
			ray(crown+v*.15,crown+v*(.78 if i%2==0 else .44),.10,SUN,.15,.13,.61,-.25)

	func bolt(a:Vector3,b:Vector3,hop:int)->void:
		var d := a.distance_to(b)
		var count := clampi(ceili(d*2.35),6,20)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([a,b,hop])
		var s := (a-b).cross(UP).normalized()
		var knots := PackedVector3Array()
		var at := hop*.13
		var width := .158 if hop==0 else .108
		for i in count+1:
			var t := float(i)/count
			var kink := s*rng.randf_range(-.36,.36)+UP*rng.randf_range(-.18,.34)
			knots.append(a.lerp(b,t)+kink*sin(PI*t)*minf(1.,d*.37))
		line(knots,width,ICE,at,.13,.48)
		for i in [int(count*.36),int(count*.73)]:
			var v:Vector3 = s*(.63 if i>count*.5 else -.63)+UP*.39
			var k:Vector3 = knots[i]
			line([k,k+v*.53,k+v*.64-UP*.13,k+v+(b-a).normalized()*.41],width*.57,SKY,at+.08,.14,.29)
		ray(b-UP*.26,b+UP*.69,width,ICE,at+.11,.04,.48)

	func invoker(a:Vector3,b:Vector3,s:Vector3)->void:
		line([a,a.lerp(b,.31)+UP*.65+s*.19,a.lerp(b,.72)+UP*.71,b],.19,SKY,0.,.18,.36)
		# Eight broken spokes on two tilted planes, never a solid floor ring.
		for i in 8:
			var v := s.rotated(UP,i*PI*.25)
			var rise := .74 if i%2 else -.35
			var tip := b+v*3.4+UP*rise
			var elbow := b+v*1.58+UP*rise*.9
			line([b+v*.18,elbow,tip],.123,SKY,.16,.33,.31)
			line([elbow,tip-v*.41+UP*.14,tip,tip-v*.41-UP*.14,elbow],.065,ICE,.38,.1,.43)
		ray(b-UP*.43,b+UP*1.32,.236,ICE,.15,.1,.61)

	func seer(a:Vector3,b:Vector3,f:Vector3,s:Vector3)->void:
		ray(a,b+f*.42,.193,IRIS,0.,.21,.51)
		var tail := b-f*1.23
		for v:Vector3 in [s,-s,UP,-UP]:
			line([tail+v*.05,b-f*.63+v*.23,b+f*.49],.097,IRIS,.1,.12,.64)
			ray(b+v*.29,b+v*.59+f*.33,.064,Color(.91,.54,1.),.24,.19,.46)
		ray(b-f*.77,b+f*.65,.124,Color(.91,.54,1.),.17,.1,.58)

	func finish()->ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = tangents
		arrays[Mesh.ARRAY_TEX_UV] = stroke_uv
		arrays[Mesh.ARRAY_TEX_UV2] = timing
		arrays[Mesh.ARRAY_COLOR] = shades
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return mesh

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;
instance uniform float elapsed = 0.;
varying float across;
void vertex(){
	float t = clamp((elapsed-UV.x)/UV2.x,0.,1.);
	vec3 p = VERTEX;
	p.y += UV2.y * (1.-smoothstep(0.,.31,elapsed));
	if (UV2.y < 0.) p.y = VERTEX.y-UV2.y*t;
	vec4 eye = MODELVIEW_MATRIX * vec4(p,1.);
	vec2 along = (MODELVIEW_MATRIX * vec4(NORMAL,0.)).xy;
	vec2 side = vec2(-along.y,along.x)/max(.001,length(along));
	eye.xy += side * UV.y * (1.-.44*t*t);
	across = sign(UV.y);
	POSITION = PROJECTION_MATRIX*eye;
}
void fragment(){
	float t = clamp((elapsed-UV.x)/UV2.x,0.,1.);
	float r = abs(across);
	float core = 1.-smoothstep(.055,.185+min(.19,.28*fwidth(r)),r);
	float bloom = exp(-3.8*r)*(1.-smoothstep(.62,1.,r));
	float pulse = smoothstep(0.,.085,t)*(1.-smoothstep(.17,1.,t));
	ALBEDO = mix(COLOR.rgb,vec3(1.),.51*core*(1.-t))*(1.+.39*core);
	ALPHA = COLOR.a*pulse*(.54*core+.44*bloom)*(1.-smoothstep(.8,1.,elapsed));
}
"""
