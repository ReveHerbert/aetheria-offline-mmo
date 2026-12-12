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
var _body:Node3D
var _shade:MeshInstance3D
static var _shadow:PlaneMesh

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
	if _age<0.:return
	_age+=dt
	var t:=clampf(_age/AIR_TIME,0.,1.)
	height=4.*APEX*t*(1.-t)
	_body.position.y=height
	_shade.scale=Vector3.ONE*(1.-.24*height)
	if _body.has_meta(&"footwork"):_body.get_meta(&"footwork").gait.air(t if t<1. else -1.)
	if t>=1.:
		_shade.hide()
		_age=-1.

