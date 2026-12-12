extends RefCounted

# Keel pressure. One transparent batch per living boss. Independent world
# positions keep the last stones and breakers still while the owner turns.
# No collision, no light, no physical particles and no combat state writes.
const MAX_MARKS:=12
const FLOOR:=.029
const AIRY:=[1,7,13,19]
const COIL:=[3,8,10,11]
static var _surface:ArrayMesh
static var _ink:ShaderMaterial

class Contact:
	var bone:Node3D
	var sole:Vector3
	var beat:float
	var force:float
class Print:
	var age:=INF
	var duration:=.7
	var frame:Transform3D
	var seed:float
	var force:float
var _root:Node3D
var _anim:AnimationPlayer
var _fx:MultiMeshInstance3D
var _batch:MultiMesh
var _contacts:Array[Contact]=[]
var _pool:Array[Print]=[]
var _span:=Vector2.ONE
var _foot:=.42
var _wet:=.5
var _wake:=false
var _phase:=-1.
var _previous:=Vector3.ZERO
var _pace:=.0
var _next:=0
var _serial:=0
var _strength:=1.

func bind(_game,boss:Dictionary,site:int)->void:
	release()
	_root=boss.get("node") as Node3D
	var figure:=boss.get("figure") as Node3D
	if not is_instance_valid(_root) or not is_instance_valid(figure):return
	_anim=figure.get_node_or_null("Animator") as AnimationPlayer
	if not _anim:return
	_fit(figure,site)
	if _contacts.is_empty():return
	_previous=_root.global_position
	if not _surface:_make_surface()
	_batch=MultiMesh.new()
	_batch.transform_format=MultiMesh.TRANSFORM_3D
	_batch.use_custom_data=true
	_batch.mesh=_surface
	_batch.instance_count=MAX_MARKS+1
	_batch.visible_instance_count=0
	_batch.custom_aabb=AABB(Vector3(-13.,-.3,-13.),Vector3(26.,2.8,26.))
	for i in MAX_MARKS:_pool.append(Print.new())
	_fx=MultiMeshInstance3D.new()
	_fx.name="KeelPressure"
	_fx.multimesh=_batch
	_fx.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_fx.top_level=true
	_root.add_child(_fx)
	_draw(.0)

func release()->void:
	if is_instance_valid(_fx):_fx.free()
	_fx=null
	_root=null
	_anim=null
	_batch=null
	_pool.clear()
	_contacts.clear()
	_phase=-1.
	_next=0
	_serial=0
	_strength=1.
	_pace=.0

func _tip(f:Node3D,id:int,p:Vector3,phase:float,strength:=1.)->void:
	var part:=f.find_child("Joint%d"%id,true,false) as Node3D
	if not part:return
	var c:=Contact.new()
	c.bone=part
	c.sole=p
	c.beat=phase
	c.force=strength
	_contacts.append(c)

func _fit(f:Node3D,site:int)->void:
	# Sockets from the lowest vertices on each animated mesh, in that
	# mesh's own units. Contact phases are fractions of one walk clip.
	_wake=site in AIRY or site in COIL
	_wet=.94 if site in [0,1,6,8,10,11,13,16,17] else .46 if _wake else .075
	match site:
		0:
			_span=Vector2(2.14,1.56)
			_foot=.46
			for i in 2:
				var s:=2.*i-1.
				var p:=i*.5
				_tip(f,7+8*i,Vector3(1.18*s,-.61,.255),p+.012,.92)
				_tip(f,9+8*i,Vector3(1.30*s,-.61,.025),.525-p,.74)
				_tip(f,11+8*i,Vector3(1.20*s,-.61,-.295),p+.045,.67)
				_tip(f,13+8*i,Vector3(1.03*s,-.61,-.575),.564-p,.62)
		6,18:
			_span=Vector2(1.22,.96)
			_foot=.318
			for i in 2:
				var s:=2.*i-1.
				var p:=i*.5
				_tip(f,5+22*i,Vector3(.25*s,-.683,-.022),p+.01,.89)
				_tip(f,9+22*i,Vector3(.25*s,-.683,-.024),.523-p,.64)
				_tip(f,13+22*i,Vector3(.25*s,-.683,-.026),p+.035,.67)
				_tip(f,17+22*i,Vector3(.25*s,-.683,-.028),.552-p,.62)
		1:
			# Velis has no feet. Passing tentacle tips stir the surface.
			_span=Vector2(1.86,1.68)
			_foot=.61
			_tip(f,102,Vector3(-.161,-.563,-.521),.58,.44)
			_tip(f,67,Vector3(.002,-.545,.493),.71,.56)
			_tip(f,77,Vector3(-.247,-.559,.099),.76,.37)
			_tip(f,82,Vector3(-.504,-.454,-.104),.82,.46)
		7,13,19:
			_span=Vector2(.59,.62)
			_foot=.42
			_tip(f,3,Vector3(-.24,.14,-.07),.36,.41)
			_tip(f,3,Vector3(.24,.14,-.15),.88,.45)
		3,8,10,11:
			# A swept-back stagger under the long underside of the eel.
			_span=Vector2(.64,1.24)
			_foot=.48
			_tip(f,8,Vector3(.22,.15,-.65),.058,.48)
			_tip(f,8,Vector3(-.28,.15,-1.23),.43,.57)
			_tip(f,8,Vector3(-.50,.12,-2.28),.76,.49)
		17:
			_span=Vector2(1.86,2.21)
			_foot=.716
			for i in 2:
				var x:=.464*(2.*i-1.)
				_tip(f,13+6*i,Vector3(x,-.888,.32),.077+.5*i,.92)
				_tip(f,15+6*i,Vector3(x,-.888,.32),.596-.5*i)
		4,16:
			_span=Vector2(.91,1.14)
			_foot=.418
			for i in 2:
				var x:=.475*(2.*i-1.)
				_tip(f,4+7*i,Vector3(x,-.87,.297),.075+.5*i,.89)
				_tip(f,6+7*i,Vector3(x,-.87,.297),.605-.5*i)
		2,5,9,12,14,15,20:
			_span=Vector2(1.04,1.26)
			_foot=.49
			for i in 2:
				var s:=2.*i-1.
				_tip(f,4+7*i,Vector3(.61*s,-.871,-.313),.609-.5*i,.86)
				_tip(f,6+7*i,Vector3(.915*s,-.871,.696),.047+.5*i)

func _land(socket:Contact,velocity:Vector3,mass:float)->void:
	var point:=socket.bone.global_transform*socket.sole
	point.y=_root.global_position.y+FLOOR
	var mark:=_pool[_next]
	_next=(_next+1)%MAX_MARKS
	_serial+=1
	mark.seed=fposmod(.618033989*_serial,.968)
	var speed:=smoothstep(.0,1.68,_pace)
	var width:=_foot*(.84+.16*speed)*(.48+.52*mass)*(.89+.2*mark.seed)
	var depth:=width*(1.34 if _wake else .87+.21*mark.seed)
	var yaw:=atan2(velocity.x,velocity.z)+(.17 if _wake else .56)*(mark.seed-.5)
	mark.frame=Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3(width,width,depth)),point)
	mark.duration=(.79 if _wake else .53)+.12*mark.seed+.086*mass
	mark.force=clampf((.46+.47*speed)*(.65+.2*mass)*socket.force,.0,.98)
	mark.age=.0

func advance(dt:float)->void:
	if dt<=0. or not is_instance_valid(_fx) or not is_instance_valid(_anim):return
	var here:=_root.global_position
	var delta:=(here-_previous).slide(Vector3.UP)
	_previous=here
	var velocity:=delta/maxf(.0001,dt)
	var speed:=velocity.length()
	var mass:=clampf(_root.global_basis.y.length(),.45,3.8)
	var walking:=_anim.current_animation==&"walk" and _anim.is_playing()
	if speed>8. or dt>.28:
		# Suppress sweeping tracks across a warp or an interrupted room.
		for mark in _pool:mark.age=INF
		_phase=-1.
		_pace=.0
	elif walking and speed>.045:
		_pace=lerpf(_pace,speed,1.-exp(-16.*dt))
		var cycle:=fposmod(_anim.current_animation_position/maxf(.001,_anim.current_animation_length),1.)
		var arc:=fposmod(cycle-_phase,1.) if _phase>=0. else minf(.065,cycle+.002)
		if arc>.000001 and arc<.39:
			for tip in _contacts:
				if fposmod(cycle-tip.beat,1.)<arc:_land(tip,velocity,mass)
		_phase=cycle
	else:
		_phase=-1.
		_pace=move_toward(_pace,.0,7.*dt)
	_strength=lerpf(_strength,1. if walking or _anim.current_animation==&"idle" else .42,1.-exp(-12.*dt))
	_draw(dt)

func _draw(dt:float)->void:
	var pos:=_root.global_position
	_fx.global_position=pos
	var mass:=clampf(_root.global_basis.y.length(),.45,3.8)
	var face:=_root.global_basis.z
	var frame:=Basis(Vector3.UP,atan2(face.x,face.z))
	var scale:=Vector3(_span.x*mass,1.,_span.y*mass)
	_batch.set_instance_transform(0,Transform3D(frame.scaled_local(scale),Vector3.UP*FLOOR))
	_batch.set_instance_custom_data(0,Color(.0,.54*_strength,_wet,1.))
	var count:=1
	for mark in _pool:
		if mark.age>=mark.duration:continue
		var placement:=mark.frame
		placement.origin-=pos
		_batch.set_instance_transform(count,placement)
		_batch.set_instance_custom_data(count,Color(mark.age/mark.duration,mark.force*_strength,_wet,mark.seed))
		mark.age+=dt
		count+=1
	_batch.visible_instance_count=count

static func _patch(tool:SurfaceTool,kind:float,number:float)->void:
	for corner in [Vector2(-1.,-1.),Vector2(-1.,1.),Vector2(1.,1.),Vector2(-1.,-1.),Vector2(1.,1.),Vector2(1.,-1.)]:
		tool.set_uv(corner)
		tool.set_uv2(Vector2(kind,number))
		tool.add_vertex(Vector3(corner.x,0.,corner.y))

static func _make_surface()->void:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_patch(tool,0.,0.)
	for i in 6:_patch(tool,1.,float(i))
	for i in 16:_patch(tool,2.,float(i))
	_surface=tool.commit()
	_ink=ShaderMaterial.new()
	_ink.shader=Shader.new()
	_ink.shader.code=FOREWASH
	_ink.render_priority=-14
	_surface.surface_set_material(0,_ink)

const FOREWASH:="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float density:hint_range(0.,1.)=.92;
varying vec4 pulse;
varying float grain;
void vertex(){
    pulse=INSTANCE_CUSTOM;
    float t=pulse.r;
    float wet=pulse.b;
    float index=UV2.y;
    grain=fract(index*.618034+pulse.a);
    if(UV2.x>.5){
        if(pulse.a>.98){
            VERTEX=vec3(0.);
        }else{
            float angle=index*2.399963+6.283185*pulse.a;
            vec3 outwards=vec3(cos(angle),0.,sin(angle));
            vec3 side=vec3(-outwards.z,0.,outwards.x);
            float f=clamp((t-.05*grain)*mix(1.21,2.12,grain),0.,1.);
            if(UV2.x<1.5){
                // Small, torn curtains vent outward at the heel.
                float lift=(UV.y+1.)*.5;
                float r=.16+(.38+.21*grain)*f+.096*lift;
                VERTEX=outwards*r+side*UV.x*(.095+f*.23);
                VERTEX.y=(.04+.26*f)*lift*(1.-f*.36);
            }else{
                // Ballistic flecks spread in a fan, pitching down on return.
                float extent=.28+.38*grain;
                float arc=(.13+.14*grain)*(.64+.55*wet);
                float y=4.*f*(1.-f)*arc;
                float w=.004+.012*fract(index*.397+grain);
                vec3 tangent=normalize(outwards*extent+vec3(0.,4.*arc*(1.-2.*f),0.));
                VERTEX=outwards*(.1+extent*f)+vec3(0.,y+.006,0.);
                VERTEX+=side*UV.x*w*(1.-.44*UV.y)+tangent*UV.y*w*(1.5+wet*2.1);
            }
            pulse.r=f;
        }
    }
}
void fragment(){
    vec2 p=UV;
    float t=pulse.r;
    float wet=pulse.b;
    float fade=pulse.g;
    vec3 shale=mix(vec3(.30,.253,.185),vec3(.118,.219,.246),wet);
    vec3 pearl=mix(vec3(.61,.557,.43),vec3(.51,.727,.773),wet);
    vec3 tint=shale;
    float alpha=0.;
    if(UV2.x<.5){
        float r=length(p);
        if(pulse.a>.98){
            tint=vec3(.006,.013,.018);
            alpha=.43*(1.-smoothstep(.14,1.,r));
        }else{
            float wave=sin(p.x*19.+pulse.a*18.+sin(p.y*8.6))*cos(p.y*15.-p.x*6.);
            float flint=sin(p.x*33.+p.y*41.+wave*4.);
            float ridge=.11+.732*t*(2.-t);
            float rim=r-ridge+.031*wave+.012*flint;
            float crest=1.-smoothstep(.006,.042+fwidth(r)*.65,abs(rim));
            float back=1.-smoothstep(.004,.032+fwidth(r)*.7,abs(rim+.131*t+.04));
            float wash=1.-smoothstep(.02,.23,abs(rim+.062));
            float broken=smoothstep(-.7,.74,wave+.46*flint+.21);
            float rise=smoothstep(.0,.052,t)*(1.-smoothstep(.26,1.,t));
            tint=mix(shale,pearl,.18+crest*.69);
            alpha=((crest+.51*back)*(.185+.26*wet)*broken+wash*(.19-.11*wet))*rise;
            alpha*=1.-smoothstep(.90,1.,r);
        }
    }else if(UV2.x<1.5){
        float curl=sin(p.x*7.+grain*9.+p.y*2.4+t*3.);
        vec2 v=p+vec2(.09*curl,.15*curl);
        float puff=1.-smoothstep(.0,1.,dot(v,v));
        tint=mix(shale,pearl,.24+.19*p.y);
        alpha=puff*(.27-.13*wet)*smoothstep(.0,.16,t)*(1.-smoothstep(.20,1.,t));
    }else{
        tint=mix(shale,pearl,.37+.56*grain);
        alpha=(.44+.24*wet)*(1.-smoothstep(.52,1.,dot(p,p)))*smoothstep(.0,.09,t)*(1.-smoothstep(.49,1.,t));
    }
    ALBEDO=tint;
    ALPHA=alpha*fade*density;
}
"""
