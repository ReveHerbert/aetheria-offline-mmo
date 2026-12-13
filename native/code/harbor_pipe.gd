extends MeshInstance3D
# The ceramic foot is the contact point. The left arm is solved in torso
# space after the ordinary idle/walk pose. The right staff never moves.
const Briar=preload("res://code/churchwarden.gd")
const PALM:=Vector3(-.072,-.106,.330)
const UP:=Vector3.UP
const CUP:=Vector3.DOWN
const PERIOD:=8.4
const SHOULDER:=Vector3(-.293,1.465,.011)
static var _smoke:ShaderMaterial
static var _curved:={}
var host
var original:MeshInstance3D
var arm:Node3D
var elbow:Node3D
var head:Node3D
var wrist:MeshInstance3D
var ordinary:Mesh
var grasp:Mesh
var rig:Node3D
var look:int
var owner_player:=false
var anim:AnimationPlayer
var inhaled:MeshInstance3D
var phase:=0.
var previous:=false

static func toggle(g)->void:
	if not g.town or g.gates.where(g) not in [g.gates.HOME,g.gates.HARBOR]:
		g.hud.toast("Use the pipe in the college courtyard or on the quay.",2.)
		return
	if g.riding:
		g.hud.toast("Dismount to light the pipe.",2.)
		return
	g.profile.moonleaf=not g.profile.moonleaf
	var failed:bool=g.save()!=OK
	g.hud.toast(("Churchwarden    ·    Moonleaf cannabis" if g.profile.moonleaf else "The pipe is out.")+("    ·    Session only" if failed else ""),2.)

static func fit(g,fig:Node3D,id:int,personal:=false)->void:
	var body:=fig.get_node_or_null("Joint0/Joint1/Joint2") as Node3D
	if not body or body.has_node("ChurchwardenLit"):return
	var stem=load("res://code/harbor_pipe.gd").new()
	stem.name="ChurchwardenLit"
	stem.host=g
	stem.owner_player=personal
	stem.look=id
	stem.original=fig.find_child("Churchwarden",true,false)
	stem.rig=body
	stem.head=body.get_node("Joint10")
	stem.anim=fig.get_node("Animator")
	for part in body.get_children():
		if part is Node3D and part.position.is_equal_approx(SHOULDER):
			stem.arm=part
			for child in part.get_children():
				if child is Node3D and not child is MeshInstance3D and child.position.y<-.3:
					stem.elbow=child
					for m in child.get_children():
						if m is MeshInstance3D and m.position.y>.30:stem.wrist=m
	if not stem.wrist:
		stem.free()
		return
	stem.ordinary=stem.wrist.mesh
	stem.grasp=_cup(stem.ordinary)
	if not Briar.smoking_pipe:Briar.smoking_pipe=Briar._build(false)
	stem.mesh=Briar.smoking_pipe
	stem.process_priority=30
	stem.phase=0. if personal else fposmod(float(fig.get_instance_id()%143)*.747,PERIOD)
	stem.hide()
	body.add_child(stem)
	stem.haze()
	stem._process(0.)

static func _cup(source:Mesh)->Mesh:
	if _curved.has(source):return _curved[source]
	var sculpt:=ArrayMesh.new()
	for i in source.get_surface_count():
		var arrays:=source.surface_get_arrays(i)
		var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normal:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for k in v.size():
			# Fingers extend from the knuckles in +Z. Bend each around
			# the lower rim, with a shorter arc at the little finger.
			var p:=v[k]
			if p.z<=.277 or p.x>-.11:continue
			var radius:=.066 if p.x>-.18 else .054
			var a:float=(p.z-.277)/radius
			var dy:=p.y+.385
			p.y=-.385-radius+(radius+dy)*cos(a)
			p.z=.277+(radius+dy)*sin(a)
			v[k]=p
			if not normal.is_empty():normal[k]=normal[k].rotated(Vector3.RIGHT,a)
		arrays[Mesh.ARRAY_VERTEX]=v
		arrays[Mesh.ARRAY_NORMAL]=normal
		sculpt.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays)
		sculpt.surface_set_material(i,source.surface_get_material(i))
	_curved[source]=sculpt
	return sculpt

static func axes(ray:Vector3,normal:Vector3)->Basis:
	var z:=ray.normalized()
	var x:=normal.cross(z).normalized()
	return Basis(x,z.cross(x),z)

func hold(t:float)->void:
	var raise:=smoothstep(.28,1.83,t)*(1.-smoothstep(4.09,5.79,t))
	var arc:=sin(PI*raise)
	var draw:=smoothstep(1.86,2.77,t)*(1.-smoothstep(3.64,4.15,t))
	var breathe:=sin(t*TAU/PERIOD)
	var lip:=head.transform*Vector3(-.013,Briar.LIP_HEIGHT[look],.098)
	var rot:=Basis(UP,-.38*(1.-raise))*Basis(Vector3.BACK,.08+.054*raise+.012*draw)
	var rest:=Vector3(-.455,1.132+.019*breathe,.417)
	var target:=rest.lerp(lip+rot*Briar.BOWL,raise)+Vector3(-.041,.023,.079)*arc
	transform=Transform3D(rot,target-rot*Briar.BOWL)
	var ray:=target-arm.position
	var d:=ray.length()
	var axis:=ray/d
	var u:=elbow.position.length()
	var v:=PALM.length()
	var along:=(d*d+u*u-v*v)/(2.*d)
	var pole:=Vector3(-.64-.38*raise,-1.,-.12).slide(axis).normalized()
	var bent:=axis*along+pole*sqrt(maxf(0.,u*u-along*along))
	arm.basis=Basis(Quaternion(elbow.position.normalized(),bent.normalized()))
	var support:=axes(ray-bent,Vector3(.32,1.,-.31))*axes(PALM,CUP).transposed()
	elbow.basis=arm.basis.transposed()*support
	var breath:=clampf((t-4.1)/2.12,0.,1.)
	inhaled.visible=breath>0. and breath<1.
	inhaled.position=lip+Vector3(.035+.115*breath,.02+.34*breath,.054+.28*breath)
	inhaled.set_instance_shader_parameter("breath",breath)

func _process(dt:float)->void:
	var yes:bool=host.town and host.arena.state=="" and host.gates.where(host) in [host.gates.HOME,host.gates.HARBOR] and anim.current_animation in ["","idle","walk"]
	if owner_player:yes=yes and host.profile.moonleaf and not host.riding and host.leap.height<.01 and host.cast_time<=0.
	if yes!=previous:
		previous=yes
		visible=yes
		if is_instance_valid(original):original.visible=not yes
		wrist.mesh=grasp if yes else ordinary
		if not yes:
			inhaled.hide()
			phase=0. if owner_player else phase
			if not anim.is_playing():
				arm.basis=Basis(Vector3.BACK,-.08)
				elbow.basis=Basis.IDENTITY
	if yes:
		if host.hud.page=="":phase=fposmod(phase+dt,PERIOD)
		hold(phase)

func haze()->void:
	if not _smoke:
		_smoke=ShaderMaterial.new()
		_smoke.shader=Shader.new()
		_smoke.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float breath=-1.;
instance uniform float offset_time=0.;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	if(breath>=0.)VERTEX*=.18+.82*breath;
}
void fragment(){
	float h=1.-UV.y;
	float t=TIME*1.41+offset_time;
	float k=9.7*h-t;
	float x=UV.x-.5-h*(.105*sin(k)+.067*cos(k*1.7+t*.62)-.115);
	float w=x/(.015+.127*h);
	float veil=.41*exp(-w*w)+.29*exp(-9.*pow(abs(w+.78*sin(k*2.7)),2.));
	ALBEDO=mix(vec3(.71,.81,.76),vec3(.39,.66,.68),h);
	ALPHA=veil*(.65+.21*sin(k*1.3))*smoothstep(.0,.05,h)*(1.-smoothstep(.38,1.,h));
	if(breath>=0.){
		vec2 q=(UV-.5)*2.;
		float r=length(q+vec2(.036*cos(q.y*7.+t),.043*sin(q.x*8.+t)));
		float ring=exp(-pow(abs(r-.57)/(.08+.19*breath),2.));
		ALPHA=sin(3.14159*breath)*(.25*ring+.15*exp(-4.*r*r))*(1.-smoothstep(.7,1.,r));
	}
}
"""
	for i in 2:
		var w:=MeshInstance3D.new()
		w.name="Moonleaf" if i==0 else "Exhale"
		var quad:=QuadMesh.new()
		quad.size=Vector2(.59,.83) if not i else Vector2(.42,.34)
		w.mesh=quad
		w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.material_override=_smoke
		w.set_instance_shader_parameter("offset_time",phase)
		w.visibility_range_end=16. if owner_player else 10.
		if i==0:
			w.position=Briar.BOWL+Vector3(0,.459,0.)
			add_child(w)
		else:
			inhaled=w
			rig.add_child(w)
			w.hide()
