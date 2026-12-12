extends MeshInstance3D
# A cosmetic emote. No item, combat modifier, inventory cost or saved state.
const Briar=preload("res://code/churchwarden.gd")
var host
var original:MeshInstance3D

static func toggle(g)->void:
	var x:String=g.key_label(KEY_X)
	if not g.town or g.gates.where(g) not in [g.gates.HOME,g.gates.HARBOR]:
		g.hud.toast("Use the pipe in the college courtyard or on the quay.",2.)
		return
	if g.riding:
		g.hud.toast("Dismount to light the pipe.",2.)
		return
	var fig:Node3D=g.player.get_node("Figure")
	var face:Node3D=fig.get_node(Briar.HEAD)
	if face.has_node("ChurchwardenLit"):
		face.get_node("ChurchwardenLit").put_away()
		g.hud.toast("The pipe is out.",1.4)
		return
	var stem=load("res://code/harbor_pipe.gd").new()
	stem.name="ChurchwardenLit"
	stem.host=g
	stem.original=fig.find_child("Churchwarden",true,false)
	if is_instance_valid(stem.original):stem.original.hide()
	stem.mesh=Briar._build(false)
	stem.position=Vector3(-.013,Briar.LIP_HEIGHT[g.profile.look],.098)
	face.add_child(stem)
	stem.curls()
	g.hud.toast("Moonleaf cannabis    ·    Churchwarden    /    %s to put away"%x,3.)

func put_away()->void:
	if is_instance_valid(original):original.show()
	name="Spent"
	hide()
	queue_free()

func _process(_dt:float)->void:
	if host.riding or not host.town or host.gates.where(host) not in [host.gates.HOME,host.gates.HARBOR]:
		put_away()

func curls()->void:
	var haze:=MeshInstance3D.new()
	haze.name="Moonleaf"
	haze.mesh=QuadMesh.new()
	haze.mesh.size=Vector2(.94,1.22)
	haze.position=Briar.BOWL+Vector3(0,.655,0.)
	haze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paper:=ShaderMaterial.new()
	paper.shader=Shader.new()
	paper.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float h=1.-UV.y;
	float t=TIME*1.41;
	float k=9.7*h-t;
	float x=UV.x-.5-h*(.105*sin(k)+.067*cos(k*1.7+t*.62)-.115);
	float width=.018+.127*h;
	float w=x/width;
	float veil=.47*exp(-w*w)+.36*exp(-9.*pow(abs(w+.78*sin(k*2.7)),2.));
	float u=fract(TIME*.192);
	vec2 cloud=(vec2(x-.06*u,h-.1-.82*u))*vec2(1.,1.97);
	float ring=exp(-pow(abs(length(cloud)-.035-u*.19)/(.014+.039*u),2.));
	ALBEDO=mix(vec3(.71,.81,.76),vec3(.39,.66,.68),h);
	ALPHA=(veil*(.65+.21*sin(k*1.3))+.43*ring*sin(3.14159*u))*smoothstep(.0,.05,h)*(1.-smoothstep(.38,1.,h));
}
"""
	haze.material_override=paper
	add_child(haze)

