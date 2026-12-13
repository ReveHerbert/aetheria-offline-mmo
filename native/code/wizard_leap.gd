extends RefCounted

# A separate height channel keeps the floor route, target lock and wizard
# hit radius stable. Combat and player input continue through the arc.
const AIR_TIME:=.63
const APEX:=1.14
const BUFFER:=.145
var height:=0.
var hub:=preload("res://code/hub_step.gd").new()
var _age:=-1.
var _queued:=0.
# These clocks only drive the rig. The hub, expedition and arena keep
# their own motion, collision, invulnerability and cooldown rules.
const SETTLE:=.255
var _push:=Vector3.ZERO
var _sweep:=-1.
var _duration:=0.
var _touch:=-1.
var _load:=0.
var _body:Node3D
var _shade:MeshInstance3D
static var _shadow:PlaneMesh

func dash(path:Vector3,duration:float)->void:
	var flat:=path.slide(Vector3.UP)
	if flat.length_squared()<.0025:return
	_push=flat.normalized()*clampf(flat.length()/2.6,.24,1.)
	_sweep=0.
	_duration=duration
	_touch=-1.

func press(remaining:float)->void:
	# One fresh press buys one jump, never a repeated hop or a delayed
	# dash. A buffered landing cannot start a jump past the recharge.
	_queued=minf(remaining,BUFFER)

func release(cancel:=false)->void:
	hub.release(cancel)
	if cancel:_queued=0.

func reset()->void:
	release(true)
	hub.cooldown=0.
	_push=Vector3.ZERO
	_sweep=-1.
	_touch=-1.
	_age=-1.
	height=0.
	if is_instance_valid(_body):
		_body.position.y=0.
		if _body.has_meta(&"footwork"):_body.get_meta(&"footwork").gait.air(-1.)
	_body=null
	if is_instance_valid(_shade):_shade.hide()
	_shade=null

func _contact(pivot:Node3D)->void:
	_shade=pivot.get_node_or_null("LeapShadow")
	if _shade:return
	if not _shadow:
		_shadow=PlaneMesh.new()
		_shadow.size=Vector2(1.13,.97)
		var ink:=ShaderMaterial.new()
		var shade:=Shader.new()
		shade.code="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
 float r = length(UV*2.-1.);
 ALBEDO = vec3(.009,.021,.024);
 ALPHA = .47*(1.-smoothstep(.15,.98,r));
}"""
		ink.shader=shade
		_shadow.material=ink
	_shade=MeshInstance3D.new()
	_shade.name="LeapShadow"
	_shade.mesh=_shadow
	_shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.position.y=.044
	pivot.add_child(_shade)

func tick(pivot:Node3D,dt:float,may_start:=true)->void:
	if _age<0. and may_start and _queued>0.:
		_age=0.
		_queued=0.
		_body=pivot.get_node("Figure")
		_contact(pivot)
		_shade.show()
	_queued=maxf(.0,_queued-dt)
	if _age<0. and _touch<0. and _sweep<0.:return
	_body=pivot.get_node("Figure")
	var surge:=Vector3.ZERO
	if _sweep>=0.:
		_sweep+=dt
		# Arena steps are instantaneous. Only show their landing.
		if _sweep>=_duration:
			_sweep=-1.
			_touch=0.
			_load=.78*_push.length()
		else:
			var u:=_sweep/_duration
			surge=_push*smoothstep(.0,.25,u)*(1.-smoothstep(.63,1.,u))
	var t:=-1.
	if _age>=0.:
		_touch=-1.
		_age+=dt
		t=clampf(_age/AIR_TIME,0.,1.)
		height=4.*APEX*t*(1.-t)
		_body.position.y=height
		_shade.scale=Vector3.ONE*(1.-.24*height)
		if t>=1.:
			_shade.hide()
			_age=-1.
			t=-1.
			_touch=0.
			_load=1.
	var press_down:=0.
	if _touch>=0.:
		_touch+=dt
		press_down=_load*smoothstep(0.,.065,_touch)*(1.-smoothstep(.065,SETTLE,_touch))
		if _touch>=SETTLE:_touch=-1.
	var stride=preload("res://code/wizard_stride.gd").bind_figure(_body)
	if stride.bound:stride.gait.air(t,surge,press_down)
