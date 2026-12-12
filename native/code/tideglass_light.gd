extends Node3D

# Local to Tideglass Hall. One indexed sheet beneath the windows and one
# instanced flock. No dynamic lights, external assets or gameplay callbacks.
const FLOCK := 52
const BAY := 4.5
const QUAD := [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,1)]
const START := [-1.21,.06,1.42,3.55]
const SPEED := [.163,.181,.147,.207]
const GLASS := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform float tide = 0.;
uniform vec2 visitor = vec2(100.,100.);
varying vec2 tile;

void vertex() {
	tile = VERTEX.xz;
}

void fragment() {
	// Refraction bends the virtual leadwork just a little. Both layers
	// travel across the floor in metres so neighbouring bays stay in phase.
	vec2 p = tile*vec2(1.09,1.23);
	vec2 drift = vec2(tide*.36,-tide*.29);
	vec2 swell = sin(p.yx*1.49+drift+cos(p*.87-drift*.67));
	vec2 reef = p+.30*swell+.11*sin(p.yx*3.47-drift*1.83);
	vec2 surge = cos(reef*3.23+drift+sin(reef.yx*2.7-drift));
	float crest = dot(surge,vec2(.64,.54))+.14*cos(dot(reef,vec2(7.5,-4.6))+tide*.54);
	float aa = clamp(fwidth(crest)*.53,.014,.28);
	float thread = 1.-smoothstep(.0,.062+aa,abs(crest));
	float halo = 1.-smoothstep(.03,.33+aa,abs(crest));
	float fire = (.55*thread+.27*halo)*(.65+.25*swell.x);

	// Follow the shape of the six pairs of pointed aisle windows, including
	// the eight divisions in the glass and a small quatrefoil in the crown.
	vec2 q = UV+vec2(.024,.009)*swell;
	float u = abs(q.x);
	float arch = .56+.425*sqrt(max(.0,1.-u*(.52+.48*u)));
	float border = min(arch-q.y,(1.-u)*.5);
	float aperture = smoothstep(.0,.048,border)*smoothstep(.02,.19,q.y);
	vec2 pane = vec2(q.x*4.,q.y*8./arch);
	vec2 cell = abs(fract(pane)-.5);
	float leading = smoothstep(.015,.14,.5-cell.x);
	float diamond = 1.-smoothstep(.27,.53,cell.x+cell.y);
	float sea = .5+.5*cos(floor(pane.y)*2.71+floor(abs(pane.x))*1.64+UV2.x);
	float rim = exp(-91.*abs(border-.064));
	vec2 rose = vec2(q.x,(q.y-.727)*3.54);
	float radius = length(rose);
	float angle = atan(rose.y,rose.x+.00001);
	float leaf = .19+.095*cos(angle*4.);
	float foil = exp(-31.*abs(radius-leaf))+exp(-46.*abs(radius-.35));
	float lit = (.33+.67*leading)*(.20+.20*diamond+.18*sea+.07*rim);
	vec3 emerald = mix(vec3(.019,.37,.247),vec3(.11,.79,.51),sea);
	vec3 light = emerald*lit + vec3(.34,1.,.79)*fire + vec3(.56,.59,.22)*(.22*rim+.31*foil);
	// Leave room for both the compass inlay and the wizard's foot shadow.
	float compass = .32+.68*smoothstep(1.72,2.77,length(tile));
	float shade = .36+.64*smoothstep(.22,1.18,distance(tile,visitor));
	ALBEDO = light;
	ALPHA = aperture*compass*shade*UV2.y;
}
"""

const LANTERN := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
varying vec3 tint;
varying float energy;
varying float moth;

void vertex() {
	// Wings hinge on the local spine. Only the faint luminous envelope
	// faces the lens, so a banking moth changes silhouette at either zoom.
	moth = INSTANCE_CUSTOM.x;
	float flap = INSTANCE_CUSTOM.y;
	float hue = INSTANCE_CUSTOM.z;
	energy = INSTANCE_CUSTOM.w;
	vec3 mint = mix(vec3(.18,.95,.6),vec3(.58,1.14,.91),hue);
	tint = mix(mint,vec3(1.32,.82,.29),smoothstep(.84,.9,hue));
	vec3 p = VERTEX;
	vec4 eye;
	if (UV2.x < .5) {
		eye = MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
		eye.xy += p.xy*(.067+.069*moth+.014*hue);
	} else {
		float wing = flap*1.31-.38;
		p.y += abs(p.x)*sin(wing);
		p.x *= cos(wing);
		p.y += p.z*.32;
		eye = MODELVIEW_MATRIX*vec4(p*(.073+.028*hue),1.);
		energy *= moth;
	}
	energy *= smoothstep(.72,2.1,-eye.z);
	POSITION = energy < .001 ? vec4(2.,2.,2.,1.) : PROJECTION_MATRIX*eye;
}

void fragment() {
	float opacity;
	vec3 light;
	if (UV2.x < .5) {
		float d = length(UV);
		float heart = exp(-61.*d*d);
		float veil = exp(-4.4*d)*(1.-smoothstep(.6,.99,d));
		light = mix(tint,vec3(1.24,1.32,1.08),.53*heart);
		opacity = .49*veil+(.87-.46*moth)*heart;
	} else {
		float vein = .5+.5*cos(UV.y*19.-UV.x*4.);
		vec2 eye = vec2(.73,.29);
		float spot = exp(-85.*dot(UV-eye,UV-eye));
		float frost = .15+.38*vein+.39*smoothstep(.65,.94,UV.x);
		light = mix(tint,vec3(1.04,1.19,.81),frost)+vec3(1.,.73,.26)*spot*.64;
		opacity = .48+.34*frost;
	}
	ALBEDO = light;
	ALPHA = clamp(opacity*energy,0.,.94);
}
"""

var _player: Node3D
var _sheet: ShaderMaterial
var _flock: MultiMesh
var _data := PackedFloat32Array()
var _elapsed := .0
var _visitor := Vector2(100.,100.)

func bind(player: Node3D) -> void:
	_player = player
	if is_node_ready():
		_update(.0)

func _ready() -> void:
	_sheet = _material(GLASS)
	var floor_light := MeshInstance3D.new()
	floor_light.name = "RefractedWindows"
	floor_light.mesh = _windows()
	floor_light.material_override = _sheet
	_attach(floor_light)
	_flock = MultiMesh.new()
	_flock.transform_format = MultiMesh.TRANSFORM_3D
	_flock.use_custom_data = true
	_flock.mesh = _wings()
	_flock.instance_count = FLOCK
	_flock.custom_aabb = AABB(Vector3(-6.,.0,-12.9),Vector3(12.,4.,25.8))
	_data.resize(FLOCK*16)
	var stream := MultiMeshInstance3D.new()
	stream.name = "LanternMoths"
	stream.multimesh = _flock
	stream.material_override = _material(LANTERN)
	_attach(stream)
	_update(.0)

func _attach(visual: GeometryInstance3D) -> void:
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(visual)

func _material(source: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = source
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

func _windows() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for side: float in [-1.,1.]:
		for i in 6:
			var z := (i-2.5)*BAY
			var tilt := -.73*signf(z)+.21*side
			var light := .33+.074*cos(1.48*i+side)
			mesh.set_uv2(Vector2(float(i%3),light))
			for uv: Vector2 in QUAD:
				var x := side*(6.96-6.82*uv.y)
				var along := z+uv.x*(1.54+.12*uv.y)+uv.y*tilt
				mesh.set_uv(uv)
				mesh.add_vertex(Vector3(x,.026,along))
			for j: int in [0,1,2,0,2,3]:
				mesh.add_index(base+j)
			base += 4
	return mesh.commit()

func _wings() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_uv2(Vector2.ZERO)
	for id: int in [0,1,2,0,2,3]:
		var uv: Vector2 = QUAD[id]
		uv.y = uv.y*2.-1.
		mesh.set_uv(uv)
		mesh.add_vertex(Vector3(uv.x,uv.y,0.))
	# Forewing, split scallop, hindwing and long narrow swallowtail.
	var outline := PackedVector2Array([Vector2(.01,.13),Vector2(.42,.49),Vector2(.88,.64),
		Vector2(1.,.5),Vector2(.94,.21),Vector2(.71,-.02),Vector2(.39,-.08),
		Vector2(.68,-.19),Vector2(.65,-.42),Vector2(.56,-.56),Vector2(.49,-.93),
		Vector2(.4,-.54),Vector2(.23,-.52),Vector2(.0,-.17)])
	mesh.set_uv2(Vector2.RIGHT)
	for sign_x: float in [-1.,1.]:
		for i in outline.size()-1:
			for uv: Vector2 in [Vector2(.025,-.04),outline[i],outline[i+1]]:
				mesh.set_uv(uv)
				mesh.add_vertex(Vector3(uv.x*sign_x,.0,uv.y))
	return mesh.commit()

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_update(delta)

func _update(delta: float) -> void:
	_elapsed += delta
	_visitor = Vector2(100.,100.)
	if is_instance_valid(_player) and _player.is_inside_tree():
		var feet := to_local(_player.global_position)
		_visitor = Vector2(feet.x,feet.z)
	_sheet.set_shader_parameter("tide",_elapsed)
	_sheet.set_shader_parameter("visitor",_visitor)
	for i in FLOCK:
		_fly(i)
	_flock.buffer = _data

func _fly(i: int) -> void:
	# Four groups migrate on long returning loops. A passing wizard turns
	# the surrounding current into a small ascending eddy, then releases it.
	var group := i%4
	var rank := floorf(i*.25)-6.
	var key := i*2.39996323
	var t := _elapsed
	var angle: float = START[group]+t*SPEED[group]+rank*.081
	var curl := t*(.88+.12*sin(key))+key
	var z := -10.87*sin(angle)+.48*cos(curl)
	var x := 1.68*sin(.41*z+.63*group)+1.2*cos(angle)+.68*sin(curl)
	var y := 1.29+.55*sin(.71*curl+.87*key)+.43*sin(angle*2.1+key)
	var radial := Vector2(x,z)-_visitor
	var pull := 1.-smoothstep(.53,2.78,radial.length())
	var whirl := curl+t*2.51
	x += .75*cos(whirl)*pull
	z += .75*sin(whirl)*pull
	y += pull*(.5+.22*sin(whirl*1.51))
	var shade := smoothstep(.29,1.04,Vector2(x,z).distance_to(_visitor))
	var hue := fposmod(.29+i*.381966,1.)
	var moth := i%3 == 0
	var energy := (.74+.19*sin(curl*2.14))*(.12+.88*shade)
	var heading := .56*sin(curl)+.43*pull*sin(whirl)+PI*smoothstep(-.32,.32,cos(angle))
	var c := cos(heading)
	var s := sin(heading)
	# Row-major Transform3D followed by four per-instance shader values.
	# Unused entries stay zero. Upload all 52 transforms in one buffer.
	var o := i*16
	_data[o] = c
	_data[o+2] = s
	_data[o+3] = x
	_data[o+5] = 1.
	_data[o+7] = y
	_data[o+8] = -s
	_data[o+10] = c
	_data[o+11] = z
	_data[o+12] = 1. if moth else .0
	_data[o+13] = .5+.5*sin(t*(12.6+1.9*cos(key))+key)
	_data[o+14] = hue
	_data[o+15] = energy
