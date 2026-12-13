extends Node3D

## Local visual timeline for the Twin Lights. All travel and impact clocks
## advance exclusively from the match. No independent timers, audio or hits.
const Magic = preload("res://code/magic.gd")
const Litany = preload("res://code/spell_litany.gd")
const Contact = preload("res://code/spell_contact.gd")
const U := Vector3.UP
const Z := Vector3.BACK
const SQUALL := Color("a5e3ff")
const JADE := Color("57edd2")
const AMBER := Color("ffbc50")
const GLASS := Color("54f7d1")
const MOON := Color("8ba3fc")
const FOAM := Color("dcece4")
const FLEET := [JADE,AMBER]
const LIMIT := 36
const CREW_LIMIT := 23
enum { BOLT, CUT, FREEZE, RIPPLE, CHIPS, DRAG }

class Trace extends MeshInstance3D:
	var phase := Vector4.ZERO
	var duration := .0
	var weight := 0

static var _patterns := {}
static var _pigment:ShaderMaterial
var _magic:Magic
var _live:Array[Trace] = []
var _idle:Array[Trace] = []
var _sequence := 0

func _ready() -> void:
	_prepare()

func _prepare() -> void:
	if not _magic:
		_magic = Magic.new()
		_magic.name = "SchoolCasts"
		add_child(_magic)
	if _pigment:
		return
	_pigment = ShaderMaterial.new()
	_pigment.shader = Shader.new()
	_pigment.shader.code = TIDE
	_pigment.render_priority = 1
	_pigment.set_shader_parameter("brine",preload("res://art/slate.webp"))
	_pigment.set_shader_parameter("grain",preload("res://art/etching.webp"))
	_patterns[BOLT] = _pattern(BOLT,2,16)
	_patterns[CUT] = _pattern(CUT,3,36)
	_patterns[FREEZE] = _pattern(FREEZE,6,26)
	_patterns[RIPPLE] = _pattern(RIPPLE,2,76)
	_patterns[DRAG] = _pattern(DRAG,5,21)

func clear() -> void:
	if is_instance_valid(_magic):
		_magic.clear()
		for finished in _magic.get_children():
			# Magic.clear() silences the contact voices and reuses them next match.
			if finished is AudioStreamPlayer3D:continue
			finished.free()
	for piece in _live:
		piece.free()
	for piece in _idle:
		piece.free()
	_live.clear()
	_idle.clear()
	_sequence = 0

func advance(dt:float) -> void:
	if dt<=0.:
		return
	if _magic:
		_magic.advance(dt)
	for i in range(_live.size()-1,-1,-1):
		var part := _live[i]
		part.phase.x += dt/part.duration
		if part.phase.x>=1.:
			_live.remove_at(i)
			part.visible = false
			_idle.append(part)
		else:
			part.set_instance_shader_parameter("tide",part.phase)

func _point(p:Vector2,h:=.0) -> Vector3:
	return Vector3(p.x,h,p.y)

func _facing(match_state) -> Vector3:
	var bearing := _point(match_state.player.face)
	return bearing.normalized() if not bearing.is_zero_approx() else Vector3.RIGHT

func _team(team:int) -> Color:
	return FLEET[clampi(team,0,1)]

func cue(event:Array,match_state,muzzle:Vector3=Vector3.INF) -> void:
	if event.is_empty():
		return
	if not _magic:
		_prepare()
	match event[0]:
		"attack":
			_attack(event,match_state,muzzle)
		"spell":
			_invoke(event,match_state,muzzle)
		"arc":
			var a := _point(event[1],1.02)
			var b := _point(event[2],.91)
			var tone:Color = Contact.HUES[match_state.school]
			_emit(BOLT,a,b,.133,.237,tone,1.31,3,1.)
			_magic.contacts.strike(_magic,b,b-a,match_state.school,.68,.135)
		"dash":
			var a := _point(event[1],.86)
			var b := _point(event[2],.86)
			var runner:bool = match_state.fighter==2
			_emit(DRAG,a,b,1.37 if runner else .83,.372,MOON if runner else JADE,.98,3)
			_swell(b,.98,FOAM,.55,.31,3)
		"ward":
			var p := _point(event[1])
			var r:float = event[2]
			var school:int = match_state.school
			var dye := SQUALL if match_state.fighter==3 else GLASS
			var facet := [0,4,5,1][match_state.fighter] as int
			Litany.cast(_magic,school,4,facet,0,p+U*1.13,p,_facing(match_state),2)
			_swell(p,r,dye,1.06,.78,3,1.)
			_magic.contacts.strike(_magic,p+U*.58,U,Contact.MEND,1.04)
		"mend":
			var a := _point(event[1],1.21)
			var b := _point(event[2],1.04)
			if a.distance_squared_to(b)>.16:
				_emit(BOLT,a,b,.133,.429,GLASS,.75,1,2.)
			_swell(b,.755,GLASS,.6,.44,1,1.)
		"rise":
			_swell(_point(event[1]),1.45,_team(event[2]),.93,.836,2,1.)
		"break":
			_swell(_point(event[1]),1.08,FOAM,.777,.283,2,-1.)
		"down":
			var p := _point(event[1])
			var fort:bool = event[2] in ["core","tower"]
			var big:bool = event[2] in ["hero","mage"]
			if fort:
				_magic.contacts.strike(_magic,p+U*1.45,-U,Contact.CINDER,1.41)
				_swell(p,3.54 if event[2]=="core" else 2.71,_team(event[3]),1.58,.613,3)
			elif big:
				_swell(p,1.27,_team(event[3]),.85,.45,2,-1.)

# The position payload is authoritative. A dead target may already have
# left the unit table when a later simulation tick delivers the message.
func _attack(event:Array,state,muzzle:Vector3) -> void:
	var a := _point(event[1])
	var b := _point(event[2])
	var team:int = event[3]
	var kind:String = event[4]
	var source = state.unit(event[5]) if event.size()>5 else null
	var target = state.unit(event[6]) if event.size()>6 else null
	var hero:bool = source==state.player if source else kind=="hero"
	var hit_y := .95
	if target:
		match target.kind:
			"tower":hit_y = 1.22
			"core":hit_y = 1.46
			"guard","seer":hit_y = .71
	if not hero:
		var high := 1.22
		var extent := .09
		match kind:
			"core":
				high = 4.08
				extent = .189
			"tower":
				high = 2.20
				extent = .149
			"guard":
				high = .67
				extent = .078
			"seer":
				high = .84
		var priority := 2 if target==state.player or kind in ["core","tower"] else 1
		var power := 1.08 if priority==2 else .64
		var to := b+U*hit_y
		var travel := a.distance_to(b)
		var life := .138+minf(.153,.023*travel)
		if kind=="guard":
			_emit(CUT,a+U*.72,b+U*.72,clampf(travel,.55,1.32),.188,_team(team),.45,priority,.63)
		else:
			_emit(BOLT,a+U*high,to,extent,life,_team(team),power,priority)
		return
	var from := a+U*1.385
	var hit := b+U*hit_y
	var school:int = state.school
	match int(state.fighter):
		0:
			Litany.cast(_magic,school,1,0,0,from,b,_facing(state))
			_magic.contacts.strike(_magic,hit,hit-from,school,.916,.074)
		1,2:
			_slash(a,b,state,0)
		3:
			_breath(a,b,state,muzzle,true,false)

func _invoke(event:Array,state,muzzle:Vector3) -> void:
	var a := _point(event[1])
	var b := _point(event[2])
	var key:int = event[4]
	var radius:float = event[5]
	var school:int = event[6]
	var big := key==4
	var power := 1.38 if big else 1.08
	var dye:Color = Contact.HUES[school]
	var facing := _facing(state)
	match int(state.fighter):
		0:
			Litany.cast(_magic,school,key+1,0,0,a+U*1.385,b,facing)
			_magic.contacts.strike(_magic,b+U*.6,b-a,school,power,.128)
		1,2:
			_slash(a,b,state,key)
			dye = GLASS if state.fighter==1 else MOON
			if big:
				var aspect := 4 if state.fighter==1 else 5
				Litany.cast(_magic,school,5,aspect,0,a+U,b,facing,2)
		3:
			_breath(a,b,state,muzzle,false,big)
			Litany.cast(_magic,Litany.FROST,key+1,0,0,a+U,b,facing,2)
			dye = SQUALL
	_swell(b,radius,dye,.74*power,.658 if big else .486,3)

func _slash(a:Vector3,b:Vector3,state,key:int) -> void:
	var twin:bool = state.fighter==2
	var radius := clampf(a.distance_to(b),1.01,2.075 if twin else 2.697)
	var hand := -1. if int(state.player.attacks)%2==0 and twin else 1.
	var dye := MOON if twin else GLASS
	var power := 1.42 if key==4 else .946 if twin else 1.13
	var h := .943 if twin else 1.072
	if a.distance_squared_to(b)<.001:
		b = a+_facing(state)*.61
	_emit(CUT,a+U*h,b+U*h,radius,.303 if twin else .396,dye,power,3,hand)
	if twin:
		_emit(CUT,a+U*.763,b+U*.763,radius*.92,.329,GLASS,.84*power,3,-hand*1.46)
	if key>0 or a.distance_to(b)>radius+.41:
		_emit(DRAG,a+U*h,b+U*.51,.873,.274,dye,.842,3)
	_magic.contacts.strike(_magic,b+U*.793,b-a,Contact.STAR if twin else Contact.WATER,1.045,.131)

func _breath(a:Vector3,b:Vector3,state,muzzle:Vector3,line:bool,big:bool) -> void:
	var dir := a.direction_to(b) if a.distance_squared_to(b)>.0001 else _facing(state)
	var start := a+dir*1.287+U*1.347
	if muzzle.is_finite():
		start = to_local(muzzle) if is_inside_tree() else muzzle
	# Rime breath sweeps the entire lane, including enemies behind the
	# selected target. A strike on a structure may reach slightly farther.
	var reach := maxf(sqrt(60.),a.distance_to(b)) if line else a.distance_to(b)
	var end := a+dir*reach+U*.364
	_emit(FREEZE,start,end,1.45 if line else .82,.535 if big else .443,SQUALL,1.27 if big else 1.,3)
	_magic.contacts.strike(_magic,b+U*.635,dir,Contact.FROST,1.32 if big else .992,.082)

func _swell(p:Vector3,radius:float,hue:Color,power:float,life:float,weight:int,style:=.0) -> void:
	p.y = .071
	_emit(RIPPLE,p,p+Z,radius,life,hue,power,weight,style)

# Never let a wave occupy the reserve for hero skills. Replace the oldest
# weak cue first when several units happen to attack on the same tick.
func _borrow(weight:int) -> Trace:
	if weight<=1 and _live.size()>=CREW_LIMIT:
		return null
	if _live.size()>=LIMIT:
		var lowest := weight
		var retire := -1
		var age := -.01
		for i in _live.size():
			var candidate := _live[i]
			if candidate.weight>lowest:
				continue
			if candidate.weight<lowest or candidate.phase.x>age:
				lowest = candidate.weight
				age = candidate.phase.x
				retire = i
		if retire<0:
			return null
		return _live.pop_at(retire)
	if not _idle.is_empty():
		return _idle.pop_back()
	var trace := Trace.new()
	trace.name = "Spray"
	trace.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trace)
	return trace

func _emit(glyph:int,a:Vector3,b:Vector3,width:float,duration:float,dye:Color,power:float,weight:int,style:=.0) -> void:
	if not a.is_finite() or not b.is_finite():
		return
	var part := _borrow(weight)
	if not part:
		return
	var delta := b-a
	var flat := delta.slide(U)
	var range_x := flat.length()
	var forward := flat/range_x if range_x>.001 else Z
	part.transform = Transform3D(Basis(U.cross(forward),U,forward),a)
	part.mesh = _patterns[glyph]
	var size := width+.57
	var low := minf(0.,delta.y)-1.48
	part.custom_aabb = AABB(Vector3(-size,low,-size),Vector3(2.*size,absf(delta.y)+3.6,range_x+2.*size))
	part.phase = Vector4(0.,range_x,delta.y,width)
	part.duration = duration
	part.weight = weight
	part.visible = true
	_sequence = (_sequence+1)%997
	var tint := dye.srgb_to_linear()
	part.set_instance_shader_parameter("tide",part.phase)
	part.set_instance_shader_parameter("source_ink",Vector4(tint.r,tint.g,tint.b,power))
	part.set_instance_shader_parameter("sweep",Vector2(style,fposmod(.6180339*_sequence,1.)))
	_live.append(part)

# A single static two-sided ribbon per wisp. The jets and the scattered
# pieces of chipped ice share their own surface and draw call.
func _pattern(kind:int,threads:int,steps:int) -> ArrayMesh:
	var bed := SurfaceTool.new()
	bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	bed.set_material(_pigment)
	var n := 0
	for strand in threads:
		for i in steps+1:
			var t := float(i)/steps
			for j in 2:
				bed.set_uv(Vector2(t,j))
				bed.set_uv2(Vector2(kind,strand))
				bed.add_vertex(Vector3(j-.5,strand*.01,t))
				n += 1
			if i:
				for k in [-4,-3,-2,-2,-3,-1]:
					bed.add_index(n+k)
	if kind==FREEZE:
		for i in 29:
			var phase := i*2.399963
			var spin := Vector3(cos(phase),sin(phase),.0)
			var seed_value := (i+.5)/29.
			for j in 3:
				for k in 2:
					var angle := TAU*(j+k)/3.
					var v := Vector3(cos(angle),sin(angle),0.)*.044
					bed.set_uv(Vector2(seed_value,.0))
					bed.set_uv2(Vector2(CHIPS,i))
					bed.add_vertex(v+spin*.017)
				bed.set_uv(Vector2(seed_value,1.))
				bed.set_uv2(Vector2(CHIPS,i))
				bed.add_vertex(Vector3(0.,.04,.24))
				for k in 3:
					bed.add_index(n+k)
				n += 3
	return bed.commit()

const TIDE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform sampler2D brine : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
instance uniform vec4 tide;
instance uniform vec4 source_ink;
instance uniform vec2 sweep;
varying float heat;
varying float porcelain;
void vertex(){
	int kind=int(UV2.x+.5);
	float j=UV2.y;
	float u=UV.x;
	float v=UV.y-.5;
	float t=tide.x;
	float reach=tide.y;
	float fall=tide.z;
	float width=tide.w;
	float seed=sweep.y*TAU;
	float edge=sin(PI*u);
	heat=1.;
	porcelain=.0;
	if(kind==0){
		float travel=t-u*.51;
		float a=j*1.571+.43*seed+u*2.51;
		vec2 side=vec2(cos(a),sin(a));
		vec2 lift=vec2(-side.y,side.x)*width*edge*.29;
		float rising=sweep.x>1.5?.71:.32;
		vec2 offset=side*v*width*(1.34+.67*edge)+lift;
		offset.y+=edge*rising;
		if(sweep.x>.5 && sweep.x<1.5)
			offset+=vec2(sin(29.*u+seed),cos(u*39.-seed))*edge*.109;
		VERTEX=vec3(offset.x,offset.y+fall*u,reach*u);
		heat=smoothstep(.0,.07,travel)*(1.-smoothstep(.065,.48,travel));
		porcelain=1.-smoothstep(.0,.095,abs(travel-.06));
	} else if(kind==1){
		// The glancing edge, bead of foam and the thin wake travel together.
		float bias=abs(sweep.x)>1.1?.159:0.;
		float travel=t-bias-.426*u-.024*j;
		float arc=sign(sweep.x)*(u-.5)*2.65;
		float r=width*(.63+.378*edge)+(.397*v*(.071+.94*edge)-.11*j)*min(width*.58,1.);
		float lift=sin(arc)*width*.267*sign(sweep.x)+.088*j+.172*v;
		VERTEX=vec3(sin(arc)*r,lift,cos(arc)*r);
		heat=(.83-.22*j)*smoothstep(.0,.079,travel)*(1.-smoothstep(.092,.42,travel));
		porcelain=.32+.68*(1.-smoothstep(.03,.24,travel));
	} else if(kind==2){
		float travel=t-.328*u;
		float a=1.198*j+seed-2.37*u+2.6*t;
		vec2 side=vec2(cos(a),sin(a));
		vec2 lift=vec2(-side.y,side.x);
		float spread=(.046+.93*pow(u,.72))*width;
		float twist=(.026+j*.079)*sin(u*9.1+t*5.12+seed+j);
		vec2 cross_section=(v*side*1.36+(lift*twist))*spread;
		cross_section.y*=.613;
		VERTEX=vec3(cross_section.x,fall*(1.-pow(1.-u,2.2))+cross_section.y,u*reach);
		heat=smoothstep(.0,.09,travel)*(1.-smoothstep(.17,.61,travel));
		porcelain=.74-.07*j;
	} else if(kind==3){
		float a=TAU*u;
		float growth=1.-pow(1.-smoothstep(.0,.79,t),2.);
		float rise=sweep.x>0.?sin(PI*t)*.51:0.;
		float r=width*(sweep.x<0.?1.-.73*growth:.098+.902*growth);
		r+=min(1.13,width*.59)*(.245*v-.18*j);
		float h=.019+.016*j+rise*j*(.5+v);
		VERTEX=vec3(cos(a)*r,h,sin(a)*r);
		heat=(.927-.33*j)*smoothstep(.0,.103,t)*(1.-smoothstep(.45,1.,t));
		porcelain=.21+.43*j;
	} else if(kind==4){
		float travel=clamp((t-.18*u-.063)*1.79,0.,1.);
		float q=travel*(.71+.245*u);
		vec2 axis=vec2(cos(j*2.39996+seed),sin(j*2.39996+seed));
		vec2 drift=axis*width*(.017+.85*q);
		VERTEX*=.58+.39*sin(j*6.37);
		VERTEX.x+=drift.x;
		VERTEX.y+=fall*q+drift.y*.54+travel*(.91-1.42*travel);
		VERTEX.z+=q*reach;
		heat=smoothstep(.0,.1,travel)*(1.-smoothstep(.53,1.,travel));
		porcelain=.88;
	} else {
		float a=j*2.398+seed+.97*u;
		vec2 side=vec2(cos(a),sin(a));
		float trail=t-.19*u-.011*j;
		vec2 jet=width*side*((.21+.047*j)*edge+.154*v);
		VERTEX=vec3(jet.x,jet.y+fall*u,reach*u);
		heat=smoothstep(.0,.05,trail)*(1.-smoothstep(.081,.53,trail));
		porcelain=.44+.26*sin(a);
	}
}
void fragment(){
	float t=tide.x;
	float j=UV2.y;
	int kind=int(UV2.x+.5);
	float u=UV.x;
	float v=UV.y;
	vec2 p=vec2(u*1.45-t*1.3,v*.394+j*.32+sweep.y);
	float drift=texture(brine,p).g;
	float salt=texture(grain,p*1.45+vec2(.047*drift,.126*drift)).r;
	float ridge=abs(v-.5);
	float streak=1.-smoothstep(.072,.446,ridge);
	float wire=1.-smoothstep(.009,.065,ridge);
	float glow=heat*(.79*streak+.7*wire);
	if(kind==1){
		float lip=1.-smoothstep(.008,.066,abs(v-.741));
		glow=heat*(.28+1.57*lip+.7*streak)*(.23+.81*drift+.4*salt);
		glow*=smoothstep(.012,.19,u)*(1.-smoothstep(.85,1.,u));
	} else if(kind==2){
		float curl=1.-smoothstep(.041,.44,abs(v-.5+.39*(salt-.32)));
		float cloud=smoothstep(.26,.814,.66*drift+.71*salt);
		glow=heat*curl*(.06+.34*cloud+.124*wire)*(1.-smoothstep(.65,1.,u));
	} else if(kind==3){
		float leak=smoothstep(.17,.73,drift*.64+salt*.52);
		glow*=.43+.71*leak;
	} else if(kind==4){
		glow=heat*(.49+.53*v);
	} else if(kind==5){
		glow*=.61*drift+.49*salt;
	}
	vec3 foam=mix(source_ink.rgb,vec3(.87,.968,1.),.66*porcelain);
	ALBEDO=foam*source_ink.a*(1.32+.25*drift);
	ALPHA=clamp(glow,0.,1.);
}
"""
