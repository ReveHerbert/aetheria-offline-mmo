extends RefCounted

# Salt ferns root in mortar and the lips of the sluices. One opaque batch
# per garden, shared cuts, no collision, light sources or frame callbacks.
const HERBS:=[
	["15382e","579b65","c9d995","edb457"],
	["39281e","9f562d","ebaf57","e6d896"],
	["153337","52877a","99d7cc","d0b570"]
]
static var cuts:={}
var _rng:=RandomNumberGenerator.new()
var _instances:Array[Transform3D]=[]
var _st:=SurfaceTool.new()

func _fan(x:float,z:float,h:float,spread:float=1.)->void:
	var angle:=_rng.randf_range(-PI,PI)
	for i in 3:
		var arm:=angle+i*2.39
		var r:=float(i)*.235*spread
		var scale_xz:=h*(1. if i==0 else _rng.randf_range(.41,.82))
		var size:=Vector3(scale_xz,scale_xz*_rng.randf_range(.69,1.1),scale_xz)
		var rot:=Basis(Vector3.UP,arm).scaled(size)
		_instances.append(Transform3D(rot,Vector3(x+cos(arm)*r,.014,z+sin(arm)*r)))

func college(host:Node3D)->void:
	_rng.seed=33169
	var center:=preload("res://code/college_plan.gd").COURT
	for i in 17:
		if i in [0,1,3,7,8,9,13,16]:continue
		var t:=TAU*(i+_rng.randf_range(-.13,.13))/17.
		var r:=_rng.randf_range(5.24,6.45)
		_fan(center.x+cos(t)*r,center.z+sin(t)*r,_rng.randf_range(.64,1.32))
	for i in 11:
		_fan(center.x-8.+_rng.randf()*15.,-5.7+_rng.randf()*.68,_rng.randf_range(.52,1.05))
	_plant(host,0)

func court(host:Node3D,id:int)->void:
	_rng.seed=3201+id
	for side in [-1.,1.]:
		for i in 9:
			var x:float=-14.+3.45*i+_rng.randf_range(-.68,.7)
			_fan(x,side*_rng.randf_range(8.7,10.),_rng.randf_range(.88,1.63))
			if i in [1,2,4,6,7]:
				_fan(x+_rng.randf_range(-1.,1.),side*_rng.randf_range(5.42,6.39),_rng.randf_range(.46,.86))
	_plant(host,1 if id in [5,9,12,15] else 2 if id in [1,2,4,7,8,11,14,16,17] else 0)

func isle(host:Node3D,pillars:Array,radius:float,breadth:float,stretch:float)->void:
	_rng.seed=2571
	for i in 35:
		if i%9 in [2,3,4,8] or _rng.randf()<.20:continue
		var t:=TAU*(i+_rng.randf_range(-.18,.18))/35.
		_fan(11.23*breadth*cos(t),6.61*stretch*sin(t),_rng.randf_range(.45,1.23),1.)
	for p:Vector3 in pillars:
		var t:=_rng.randf_range(-PI,PI)
		_fan(p.x+cos(t)*radius,p.z+sin(t)*radius,.62,.56)
	_plant(host,0)

func sluices(host:Node3D,channels:Array)->void:
	_rng.seed=77916
	for gap:Vector2 in channels:
		for side in [-1.,1.]:
			# Tufts in the basalt joints flank each bridge, clear of the deck.
			var north:=gap.x+1.4
			var south:=gap.y-1.4
			for z:float in [north,south]:
				_fan(side*5.64,z,_rng.randf_range(.72,1.16),.52)
			var bud:=north if side<0. else south
			_fan(side*6.05,bud+_rng.randf_range(-.65,.65),.48,.65)
	_plant(host,0)

func _plant(host:Node3D,palette:int)->void:
	var bed:=MultiMeshInstance3D.new()
	bed.name="SwardSaltFern"
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not cuts.has(palette):cuts[palette]=_cut(palette)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=cuts[palette]
	mm.instance_count=_instances.size()
	for i in _instances.size():mm.set_instance_transform(i,_instances[i])
	bed.multimesh=mm
	host.add_child(bed)
	_instances.clear()

func _tri(a:Vector3,b:Vector3,c:Vector3,tint:Color)->void:
	var n:=(c-a).cross(b-a).normalized()
	if n.y<0.:
		var swap:=a
		a=b
		b=swap
		n=-n
	_st.set_normal(n)
	_st.set_color(tint)
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)

# Slightly folded, paired leaflets, with sparser, lighter growth at the tips.
func _cut(palette:int)->ArrayMesh:
	_rng.seed=6778
	var dye:=HERBS[palette] as Array
	var root:=Color(dye[0]).srgb_to_linear()
	var sage:=Color(dye[1]).srgb_to_linear()
	var pale:=Color(dye[2]).srgb_to_linear()
	var rust:=Color(dye[3]).srgb_to_linear()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Slivers of slate and fallen bracts under the stems anchor each fan.
	for i in 22:
		var a:=i*2.39
		var forward:=Vector3(cos(a),0.,sin(a))
		var side:=Vector3(-forward.z,0.,forward.x)
		var distance:=_rng.randf_range(.15,.83)
		var center:=forward*distance
		var size:=_rng.randf_range(.08,.27)*(1.12-distance*.77)
		var head:=center+forward*size
		var tail:=center-forward*size
		var left:=center-side*size*.61
		var right:=center+side*size*.48
		var peak:=center+Vector3.UP*size*_rng.randf_range(.19,.62)
		var dye_chip:=Color("48493b").srgb_to_linear().lerp(root,.44)
		if i%4==0:dye_chip=rust.lerp(sage,.27).darkened(.39)
		_tri(left,peak,head,dye_chip)
		_tri(head,peak,right,dye_chip.darkened(.13))
		_tri(right,peak,tail,dye_chip.darkened(.28))
		_tri(tail,peak,left,dye_chip.darkened(.5))
	for i in 7:
		var a:=i*2.39
		var f:=Vector3(cos(a),0.,sin(a))
		var side:=Vector3(-f.z,0.,f.x)
		var span:=_rng.randf_range(.36,.76)
		var rise:=.26+(1.-span)*.57
		var stalk:=Vector3.ZERO
		for j in range(1,9):
			var t:=j*.125
			var p:=f*t*span+Vector3.UP*rise*t*(2.08-1.26*t)+side*t*t*.094
			var width:=side*.014*(1.24-t)
			var col:=root.lerp(sage,t).lerp(pale,t*t*.37)
			_tri(stalk-width,stalk+width,p+width,col)
			_tri(stalk-width,p+width,p-width,col)
			if j>1:
				for hand in [-1.,1.]:
					var lateral:Vector3=side*hand
					var end:=p+lateral*(.037+.124*sin(PI*t))+f*(.055+.064*t)+Vector3.UP*(.077-.085*t)
					var keel:=(stalk+end)*.5+Vector3.UP*.023
					_tri(stalk,keel,end,col.darkened(.21))
					_tri(keel,p,end,col)
					_tri(stalk,p,keel,col)
			stalk=p
	for j in 3:
		var crown:=Vector3(_rng.randf_range(-.22,.19),_rng.randf_range(.47,.67),_rng.randf_range(-.13,.18))
		_tri(Vector3.LEFT*.012,Vector3.RIGHT*.012,crown,rust.darkened(.38))
		for k in 5:
			var a:=TAU*k/5.
			var v:=Vector3(cos(a),.68,sin(a))*.057
			var edge:=Vector3(-v.z,0.,v.x)*.46
			_tri(crown,crown+v-edge,crown+v+edge,rust.lerp(pale,.12*k))
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.64
	_st.set_material(mat)
	return _st.commit()
