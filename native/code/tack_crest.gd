extends RefCounted

# A cantle crest faces the rider's following camera. Two carved skirts sit
# behind the stirrups, leaving the forward edge free for knees and wings.
const Form=preload("res://code/legend_form.gd")
const Stature=preload("res://code/mount_stature.gd")
const DYES:=[
	"356969","376287","2b536e","2a6677","477056",
	"1e716a","47365b","433765","355f72","376768","344b66","543867",
	"387b6d","6a467a","32648c","505578","864e70","7a4f3d","347478",
	"455e4c","305359","447955","345877","377b7a","4d6591","376975",
	"454358","29617b","685580","485c91","29777c","92659c","965039","417ca4","57743a","9d432b","405d7b"]
static var library:={}
static var finish:ShaderMaterial

static func dress(figure:Node3D,id:int,style:int)->void:
	var chest:Node3D=figure.get_node("Joint0/Joint1")
	var mount:=chest.get_node_or_null("TideCrest") as MeshInstance3D
	if not mount:
		mount=MeshInstance3D.new()
		mount.name="TideCrest"
		chest.add_child(mount)
	var token:=id*3+style
	if not library.has(token):
		if library.size()>=12:library.erase(library.keys()[0])
		library[token]=_carve(id,style)
	mount.mesh=library[token]
	mount.visible=true
	var seat:=Vector3(0,1.425,-.113)
	if id in [1,3]:seat=Vector3(0,1.253 if id==1 else 1.198,0)
	if id==2:seat=Vector3(0,1.419,-.129)
	seat.y+=Stature.rise(id)
	mount.position=seat
	mount.scale=Vector3(1.13,1.,1.) if id in [1,3,19,20,21,25,28,29,33,35] else Vector3.ONE

static func _carve(id:int,style:int)->ArrayMesh:
	var m:=Form.new()
	var base:=Color(DYES[id])
	var hue:=base if style==0 else base.lerp(Color("448ac1") if style==1 else Color("367367"),.69)
	var gold:=Color("caad71") if style==0 else Color("a8c6cb") if style==1 else Color("cf9654")
	var black:=Color("372c26")
	var pale:=hue.lerp(Color("e6f4ca"),.69)
	var broad:=id in [1,3,19,20,21,25,28,29,33,35]
	var crown:=Vector3(0,.026,-.411)
	# Serrated dragon scales, half shells, carved flight feathers and soft
	# leather tabs have different silhouettes against the animal's flanks.
	var drake:=id in Stature.DRAGONS
	var plumes:=id in [4,17,18,27]
	var leaves:=7 if drake else 5 if plumes else 4 if broad else 3
	var tip:=.28 if broad else .398 if drake else .43 if plumes else .337
	for side:float in [-1,1]:
		var inner:=Vector3(.191*side,-.043,-.195)
		var rear:=Vector3(.344*side,-.079,-.34)
		m.tube([Vector3(.208*side,-.08,.04),inner,rear,crown],[.039,.068,.071,.061],black,0,9)
		m.tube([inner+Vector3.UP*.049,rear+Vector3.UP*.057,crown+Vector3.UP*.058],[.015,.014,.017],gold,2,7)
		var pendant:=Vector3(.458*side,-.164,-.43)
		m.tube([rear,pendant],[.037,.057],hue,1,7)
		for j in leaves:
			var u:=(float(j)/float(leaves-1)-.5)
			var neck:=rear.lerp(pendant,.35)+Vector3(.018*side,.012,u*.165)
			var mid:=pendant+Vector3(.02*side,-.012,u*.335)
			var end:=Vector3(.52*side,-tip+.159*absf(u),-.457+u*(.65 if plumes else .468))
			if drake:end.z-=.12
			var normal:=Vector3(side,0,-.35)
			m.blade(neck,mid,end,.18/leaves,black,0,normal)
			m.blade(neck,mid+normal*.018,end+normal*.012,.141/leaves,hue.lightened(.047*(j%3)),1,normal)
			m.tube([mid,end+normal*.012],[.009,.004],gold,2,5)
		var rim:=pendant+Vector3(.058*side,0.,0.)
		m.ball(rim,Vector3(.026,.073,.073),hue,1,Vector3.ZERO,10)
		m.ring(rim,Vector3.RIGHT,.073,.012,gold)
		m.gem(rim,rim+Vector3(.052*side,0,0),.044,pale,3)
		m.tube([pendant,rear+Vector3(0.,-.032,-.143),crown],[.012,.013,.012],gold,2,7)
	var spokes:=5+posmod(id,6)
	m.ball(crown,Vector3(.127,.127,.042),hue,1,Vector3.ZERO,16)
	m.ring(crown,Vector3.FORWARD,.128,.015,gold)
	for j in spokes:
		var ray:=Vector3.UP.rotated(Vector3.BACK,TAU*j/spokes)
		m.gem(crown+ray*.035+Vector3.FORWARD*.045,crown+ray*.109+Vector3.FORWARD*.031,.017,gold,2)
	m.ball(crown+Vector3.FORWARD*.051,Vector3.ONE*.037,pale,3,Vector3.ZERO,10)
	var mesh:ArrayMesh=m.finish().body[0]
	if not finish:
		finish=ShaderMaterial.new()
		finish.shader=preload("res://code/reaches_masonry.gdshader")
		finish.set_shader_parameter("slate",preload("res://art/slate.webp"))
		finish.set_shader_parameter("etch",preload("res://art/etching.webp"))
	mesh.surface_set_material(0,finish)
	return mesh

