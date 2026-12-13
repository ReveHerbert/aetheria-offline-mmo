extends RefCounted

# Replacement signatures for the five advanced healer paths. Each cast is
# one indexed mesh. Its clock belongs to Magic, including pause and cleanup.
const ROOTS := 1
const HOLY := 2
const MIST := 3
const BLOOM := 4
const WATER := 5
const UP := Vector3.UP
const INK := [Color("#38bd67"),Color("#e9ac43"),Color("#4bbfa6"),Color("#ab89fa"),Color("#318be7")]
const PEARL := [Color("#cbf483"),Color("#fff2ac"),Color("#a1ffe9"),Color("#edd9ff"),Color("#92f7ff")]
const LIFE := [.42,.78,.95,.94,1.31]
const FINISH := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;
uniform vec3 ink : source_color;
uniform vec3 pearl : source_color;
uniform int school;
instance uniform float age = 0.;
varying float growth;
varying float fade;

void vertex() {
	// UV2.y selects thread, veil, leaf or luminous seed. Colour stores
	// arrival time, brightness, mineral tint and lift rather than albedo.
	float t = clamp((age-COLOR.r)/.56,0.,1.);
	float open = smoothstep(.0,.125,t);
	growth = t;
	fade = open * (1.-smoothstep(.31,1.,t)) * (1.-smoothstep(.84,1.,age));
	float ripple = sin(6.7*t+UV.x*9.4+VERTEX.x*.93);
	vec3 p = VERTEX;
	p.y += COLOR.a*t*t;
	if (UV2.y > 1.5 && UV2.y < 2.5) {
		// Unfurled leaves and petals lengthen from their own stem.
		p -= NORMAL*UV2.x*UV.x*(1.-open);
		p.y += .12*UV.x*UV.x*t;
	}
	vec4 eye = MODELVIEW_MATRIX*vec4(p,1.);
	if (UV2.y < 1.5) {
		vec2 along = (MODELVIEW_MATRIX*vec4(NORMAL,0.)).xy;
		vec2 across = vec2(-along.y,along.x)/max(.001,length(along));
		float swell = school==3 ? 1.+.27*ripple : 1.+.09*ripple;
		eye.xy += across*UV2.x*UV.y*swell*(.32+.68*open)*(1.-.44*t);
	} else if (UV2.y > 2.5) {
		eye.xy += UV*UV2.x*(.52+.58*open);
		eye.x += .093*t*ripple;
	}
	POSITION = PROJECTION_MATRIX*eye;
}

void fragment() {
	float t = growth;
	float x = UV.x;
	float y = abs(UV.y);
	float tip = exp(-48.*(t-.132)*(t-.132));
	float white = .0;
	float energy;
	if (UV2.y < 1.5) {
		float aa = clamp(fwidth(y)*.37,.02,.21);
		float heart = 1.-smoothstep(.04,.16+aa,y);
		float soft = exp(-3.65*y*y)*(1.-smoothstep(.58,1.,y));
		energy = .56*heart+.63*soft;
		white = heart*(.36+.56*tip);
		if (school==2) {
			// Passing bars of light pick out the ribs of the vault.
			float shaft = pow(.5+.5*cos(31.*x-11.*t),4.);
			white += .33*shaft*soft;
			energy += .21*shaft;
		}
		if (UV2.y > .5) {
			float flow = sin(13.*x-4.*t+1.23*sin(27.*x-UV.y*5.+3.*t));
			if (school==5) {
				// Glassy wave crests with a bright meniscus and fine caustics.
				float thread = exp(-13.*abs(UV.y-.47*flow));
				float edge = exp(-21.*abs(y-.78));
				energy = .38*soft+.72*thread+.63*edge;
				white = .58*thread+.73*edge;
			} else {
				float vapour = exp(-2.2*(UV.y-.21*flow)*(UV.y-.21*flow));
				energy = (.51*vapour+.18*soft+.16*flow*soft)*(1.-smoothstep(.53,1.,y));
				white = .2*soft+.16*tip;
			}
		}
	} else if (UV2.y < 2.5) {
		float rib = exp(-13.*y);
		float rim = smoothstep(.71,.99,y);
		float vein = .5+.5*cos(x*38.-y*6.4);
		energy = .34+.31*rim+.29*rib+.14*vein;
		white = .45*rim+.37*rib+.29*tip;
		if (school==4) white += .29*x*x;
		if (school==2) energy += .14*step(.0,UV.y);
	} else {
		float r = length(UV);
		float center = exp(-29.*r*r);
		float ray = exp(-16.*min(abs(x),y)-3.4*r);
		energy = (.46*exp(-4.3*r)+.91*center+.42*ray)*(1.-smoothstep(.61,.99,r));
		white = center+.31*ray;
	}
	vec3 jewel = mix(ink,pearl,COLOR.b);
	vec3 silver = school==2 ? vec3(1.67,1.39,.86) : vec3(1.26,1.48,1.44);
	ALBEDO = mix(jewel,silver,clamp(white,0.,1.))*(1.+.39*tip);
	ALPHA = clamp(fade*energy*COLOR.g,0.,.97);
}
"""

class Signature extends MeshInstance3D:
	var record: Dictionary
	func _process(_delta: float) -> void:
		set_instance_shader_parameter("age",clampf(1.-record.left/record.max,0.,1.))

static var _paints := {}
var _tool := SurfaceTool.new()
var _idx := 0
var _ground := Vector3.ZERO
var _axis := Vector3.FORWARD
var _right := Vector3.RIGHT
var _size := 1.
var _path := 0
var _slot := 0

static func cast(game,path:int,slot:int,origin:Vector3,target:Vector3) -> void:
	if path<1 or path>5 or slot<1 or slot>5: return
	if not origin.is_finite() or not target.is_finite(): return
	if not _paints.has(path):
		var shader := Shader.new()
		shader.code = FINISH
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("school",path)
		mat.set_shader_parameter("ink",INK[path-1])
		mat.set_shader_parameter("pearl",PEARL[path-1])
		_paints[path] = mat
	var group: Node3D = game.magic.group(LIFE[slot-1])
	var effect := Signature.new()
	effect.record = game.magic.flashes.back()
	effect.name = "SchoolSignature"
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	effect.extra_cull_margin = 1.4
	var maker := new()
	effect.mesh = maker._form(path,slot,target-origin)
	effect.material_override = _paints[path]
	effect.position = origin
	group.add_child(effect)

func _form(path:int,slot:int,offset:Vector3) -> ArrayMesh:
	_path = path
	_slot = slot
	_ground = offset
	var horizontal := offset.slide(UP)
	if horizontal.length_squared()>.0001:
		_axis = horizontal.normalized()
		_right = _axis.cross(UP)
	_size = [.77,1.04,1.24,1.08,1.48][slot-1]
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if slot!=4 and offset.length()>.32: _conduit()
	match path:
		ROOTS: _branches()
		HOLY: _vault()
		MIST: _silk()
		BLOOM: _flowers()
		WATER: _breakers()
	if slot==1:
		# Dawn Ray reaches the patient and leaves a brief glimmer at the caster.
		_spark(UP*1.27,.20,.27,.87,.19)
		for i in 4:
			var start := _ground+UP*.88
			var axis := _ray(i*PI*.5+.52)
			_leaf(start,start+axis*.38+UP*(.24 if i%2 else -.16),axis.cross(UP),.061,.26,.88)
	elif slot==4:
		_canopy()
	else:
		var count: int = [0,5,10,0,15][slot-1]
		for i in count:
			var axis := _ray(i*2.399963)
			var base := _ground+axis*_size*(.35+.48*absf(sin(i*3.7)))+UP*(.21+.85*absf(cos(i)))
			_spark(base,.09+.08*absf(cos(i*1.5)),.24+.17*absf(sin(i)),.79,.65)
	return _tool.commit()

func _ray(a:float) -> Vector3:
	return _axis*cos(a)+_right*sin(a)

func _quad(a:int,b:int,c:int,d:int) -> void:
	for id: int in [a,b,c,a,c,d]:
		_tool.add_index(id)

func _line(points:PackedVector3Array,width:float,onset:float,travel:float,hue:float,
		veil:=false,brightness:=.88,lift:=.085) -> void:
	for i in points.size():
		var u := float(i)/(points.size()-1)
		var tangent := points[maxi(i-1,0)].direction_to(points[mini(i+1,points.size()-1)])
		if tangent.is_zero_approx(): tangent = UP
		var span := .24+.76*sqrt(maxf(.0,sin(u*PI)))
		_tool.set_normal(tangent)
		_tool.set_color(Color(onset+travel*u,brightness,hue,lift))
		_tool.set_uv2(Vector2(width*span,1. if veil else .0))
		for k: float in [-1.,1.]:
			_tool.set_uv(Vector2(u,k))
			_tool.add_vertex(points[i])
		if i: _quad(_idx-2,_idx-1,_idx+1,_idx)
		_idx += 2

func _spark(p:Vector3,r:float,onset:float,hue:float,lift:float) -> void:
	_tool.set_normal(UP)
	_tool.set_color(Color(onset,.95,hue,lift))
	_tool.set_uv2(Vector2(r,3.))
	for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		_tool.set_uv(corner)
		_tool.add_vertex(p)
	_quad(_idx,_idx+1,_idx+2,_idx+3)
	_idx += 4

func _leaf(a:Vector3,b:Vector3,lateral:Vector3,width:float,onset:float,hue:float) -> void:
	var stem := a.direction_to(b)
	var side := lateral.slide(stem).normalized()
	if side.is_zero_approx(): side = stem.cross(_right).normalized()
	var rib := side.cross(stem)
	var length := a.distance_to(b)
	_tool.set_normal(stem)
	_tool.set_uv2(Vector2(length,2.))
	for i in 5:
		var u := i*.25
		var span := sin(u*PI)
		var bend := .39*span if _path!=HOLY else .0
		if _path==BLOOM: span *= .47+u
		var shaft := a.lerp(b,u)+rib*width*bend
		for edge: int in [-1,0,1]:
			_tool.set_color(Color(onset+.097*u,.91,hue,.17))
			_tool.set_uv(Vector2(u,edge))
			_tool.add_vertex(shaft+(side*edge-rib*.33*absf(edge))*width*span)
		if i:
			_quad(_idx-3,_idx-2,_idx+1,_idx)
			_quad(_idx-2,_idx-1,_idx+2,_idx+1)
		_idx += 3

func _conduit() -> void:
	var strands := 1 if _slot==1 else 2
	for i in strands:
		var course := PackedVector3Array()
		for j in 23:
			var u := j/22.
			var envelope := sin(u*PI)
			var spin := u*(7.2+.65*_path)+i*PI
			var curl := _right*sin(spin)+UP*cos(spin)
			var tip := (UP*1.42).lerp(_ground+UP*.88,u)
			if _path==HOLY: tip += _right*envelope*.09*(1.-2.*i)
			else: tip += (UP*.36+curl*(.26 if _path==MIST else .14))*envelope
			course.append(tip)
			if _path==ROOTS and j in [5,11,16]:
				_leaf(tip,tip+curl*.26-_axis*.16,_axis,.082,u*.264,.69)
			elif j in [5,10,16]:
				_spark(tip,.14,u*.264,.8,.24)
		var fluid := _path in [MIST,WATER]
		_line(course,.187 if fluid else .11,.0,.264,.4,fluid)
		if i==0: _line(course,.044,.017,.26,.97,false,.88,.0)

func _branches() -> void:
	var count: int = [2,3,5,4,7][_slot-1]
	for i in count:
		var angle := TAU*i/count
		var vine := PackedVector3Array()
		for j in 15:
			var t := j/14.
			var radial := _ray(angle+1.74*t)
			var reach := (.39+.28*sin(PI*t))*_size
			if _slot in [3,5]: reach *= .71+1.32*t
			var p := _ground+radial*reach+UP*(.095+1.14*t*_size)
			vine.append(p)
			if j in [5,10,14]:
				var twig := radial.cross(UP)*(.29 if j==10 else -.29)+UP*.24+radial*.12
				_leaf(p,p+twig*_size,radial,.106*_size,.17+.18*t,.46+.38*t)
		_line(vine,.076,.13,.26,.04)
		_spark(vine[14],.13,.37,.73,.32)

func _vault() -> void:
	var ribs: int = [3,4,6,5,8][_slot-1]
	var summit := _ground+UP*(1.16+1.13*_size)
	var span := [.53,.84,1.64,.98,2.15][_slot-1] as float
	for i in ribs:
		var radial := _ray(TAU*(i+.33)/ribs)
		var rib := PackedVector3Array()
		for j in 13:
			var t := j/12.
			var foot := _ground+radial*span+UP*.16
			var point := foot.lerp(summit,t)+radial*span*(t-t*t*t)
			rib.append(point)
		_line(rib,.081,.17,.22,.33)
		_leaf(rib[4],rib[9],radial.cross(UP),.081,.19,.52)
		_spark(rib[9],.16,.33,.79,.07)
	# A tilted rose of gold catches light from overhead and at shoulder level.
	for i in ribs*2:
		var ray := _ray(TAU*i/(ribs*2.))
		var tip := summit+ray*(.49 if i%2==0 else .29)*_size+UP*.16
		_leaf(summit,tip,ray.cross(UP),.067*_size,.32,.82)
	_spark(summit,.39,.39,.97,.18)

func _silk() -> void:
	var count: int = [2,3,4,3,5][_slot-1]
	for i in count:
		var vapor := PackedVector3Array()
		var seam := PackedVector3Array()
		for j in 33:
			var t := j/32.
			var a := TAU*i/count+5.23*t
			var radial := _ray(a)
			var reach := (.34+.46*sin(PI*t))*_size
			if _slot in [3,5]: reach *= 1.69
			var lift := .12+t*1.57*_size+.11*sin(a*3.)
			var point := _ground+radial*reach+UP*lift
			vapor.append(point)
			seam.append(point+radial*.08+UP*(.12*sin(PI*t)))
			if j in [11,23]: _spark(point,.14,.14+.26*t,.83,.49)
		_line(vapor,.25*_size,.11,.31,.16,true,.64,.34)
		_line(seam,.039,.12,.29,.88,false,.75,.41)

func _flowers() -> void:
	var count: int = [1,3,5,4,7][_slot-1]
	for i in count:
		var radial := _ray(TAU*i/count-.49)
		var span: float = [.18,.52,1.15,.84,1.64][_slot-1]
		var root := _ground+radial*span+UP*.12
		var bud := root+UP*(.69+.38*absf(sin(1.91*i)))*_size+radial*.14
		var stalk := PackedVector3Array([root,root.lerp(bud,.37)+radial*.16,bud])
		_line(stalk,.052,.11,.17,.24)
		var petals := 7 if count==1 else 5
		for j in petals:
			var opening := _ray(TAU*j/petals+i*.72)
			var point := bud+(opening*.34+UP*(.11+.093*sin(j*2.4)))*_size
			_leaf(bud,point,opening.cross(UP),.144*_size,.255+.018*j,.52+.35*absf(sin(i+j)))
		_spark(bud+UP*.045,.23,.31,.93,.35)

func _breakers() -> void:
	var count: int = [2,3,4,3,6][_slot-1]
	for i in count:
		var face := PackedVector3Array()
		var lip := PackedVector3Array()
		for j in 23:
			var t := j/22.
			var radial := _ray(TAU*i/count+1.82*t)
			var arch := sin(t*PI)
			var radius := (.31+.56*t+.17*arch)*_size
			if _slot in [3,5]: radius *= 1.47
			var p := _ground+radial*radius+UP*(.17+.24*t+arch*1.02*_size)
			face.append(p)
			lip.append(p+UP*(.14*arch)+radial*.051)
			if j in [7,11,15]:
				var tip := p+(radial*.17+UP*(.22+.16*absf(sin(j+i))))*_size
				_leaf(p,tip,radial.cross(UP),.05,.17+.21*t,.86)
				_spark(tip,.14,.24+.17*t,.95,.31)
		_line(face,.209*_size,.13,.27,.16,true,.86)
		_line(lip,.059,.14,.28,.96)

func _canopy() -> void:
	# The protective shell always closes high above the wearer, leaving the
	# floor visible for enemy tells. The material still follows the chosen path.
	for i in 6:
		var bow := PackedVector3Array()
		for j in 17:
			var t := j/16.
			var radial := _ray(i*TAU/6.+.38*t)
			var reach := .91*sqrt(maxf(0.,1.-t*t))
			bow.append(_ground+radial*reach+UP*(.27+2.01*t))
		_line(bow,.048,.03,.24,.8,false,.72,.01)
	_spark(_ground+UP*2.29,.29,.27,.96,.08)
