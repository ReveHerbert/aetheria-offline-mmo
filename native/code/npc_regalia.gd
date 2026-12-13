extends RefCounted

# Six cuts per guild, each with a personal dye and a chased shoulder device.
# Ordering belongs to the wardrobe, independent of party, school or rematch.
const HOUSES := [
	["Aveline","Lirien","Rhosyn","Irielle","Sorrel","Caelan"], # willow
	["Corven","Merle","Sevrin","Bastien","Ronan","Lyr"], # raven
	["Miriel","Enid","Yvaine","Maerin","Nimue","Idrys"], # astrolabe
	["Theon","Berenice","Aldin","Pharos","Aven","Tavia"], # beacon
	["Isolde","Cerys","Mereth","Oriel","Maris","Enne"], # shell
	["Silas","Adel","Darian","Kest","Veyrin","Aeron"], # stag
	["Edran","Kellan","Lowen","Thale","Senn","Fenric"], # basalt
	["Rowan","Nivelle","Ysra","Nessa","Cyllen","Brella"], # poppy
	["Veyra","Orla","Vesper","Vanis","Oren","Selkie"], # tide
	["Orrin","Elior","Kelan","Sollan","Idris","Orvane"], # flukes
	["Iona","Kora","Namir","Mirren","Adair","Asterin"], # star
]
const SILKS := [
	"438478 708751 815273 3f7480 8f763c 496e5f",
	"424663 416373 3c536c 4e456b 67474c 39494c",
	"427aa0 7477a5 715990 5062a0 38768d 5a4d76",
	"966739 b29463 7d5540 996136 7d7248 586789",
	"9ba79d 739d99 6c899c 98788d 508795 9d9378",
	"807349 52774a 725847 746852 4c6757 475c79",
	"474c59 4f6772 53675b 484670 55577c 54675f",
	"925a71 774f76 885875 876179 5d7287 936243",
	"326e6c 507e83 694e83 335981 518778 5185a6",
	"627792 737da0 6a866b 99774d 567383 42645f",
	"635789 517786 4f5786 645e94 466890 706293"
]
const METALS := ["d7b97e","aac9d4","d69062","cdc6aa","a2b9ba","e6c985"]
const GEMS := ["bdda82","acc7fb","8aecff","ffb35e","ffe7c0","acdfac","7bb9e7","ffac90","74edce","b0d7fa","debbff"]
const Robe=preload("res://code/wizard_regalia.gdshader")
const Jewels=preload("res://code/season_jewels.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
static var pieces:={}
static var fabrics:={}
static var embroidery:Shader
static var metal:ShaderMaterial
var art:=Jewels.new()
var silk:Color
var gilt:Color
var bead:Color

static func dress(figure:Node3D,look:int,tag:String)->void:
	if not is_instance_valid(figure) or look<0 or look>5:return
	var body:=figure.get_node_or_null(Jewels.BODY) as Node3D
	if not body:return
	var family:=-1
	var cut:=-1
	for i in HOUSES.size():
		cut=HOUSES[i].find(tag)
		if cut>=0:
			family=i
			break
	if family<0:return
	var dye:=Color(SILKS[family].split(" ")[cut])
	if not pieces.has(tag):
		var atelier:=new()
		pieces[tag]=atelier._cut(family,cut,dye)
	var crest:=body.get_node_or_null("HouseMantle") as MeshInstance3D
	if not crest:
		crest=MeshInstance3D.new()
		crest.name="HouseMantle"
		crest.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crest.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		body.add_child(crest)
	crest.mesh=pieces[tag]
	# Preserve the original drape, brocade, shading, wear and repaired hems.
	# One derived shader for every weaver, one cached material per dyed fabric.
	if embroidery==null:
		embroidery=Shader.new()
		embroidery.code=Robe.code.replace("uniform int wearer","uniform vec3 house_dye;\nuniform int wearer").replace(
			"cloth = mix(cloth,bullion", "cloth = mix(cloth,house_dye*(.22+1.66*dot(cloth,vec3(.27,.58,.15))+.11*glint),.83);\ncloth = mix(cloth,bullion")
	for part:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		if not part.mesh:continue
		for slot in part.mesh.get_surface_count():
			var source:=part.get_active_material(slot) as ShaderMaterial
			if not source or source.shader not in [Robe,embroidery] or source.get_shader_parameter("surface_kind")!=3:continue
			var key:=Vector2i(family*6+cut,look)
			if not fabrics.has(key):
				var dyed:=ShaderMaterial.new()
				dyed.shader=embroidery
				for prop in ["weave","brocade","surface_kind","wearer","raiment"]:
					dyed.set_shader_parameter(prop,source.get_shader_parameter(prop))
				dyed.set_shader_parameter("house_dye",Vector3(dye.r,dye.g,dye.b))
				fabrics[key]=dyed
			part.set_surface_override_material(slot,fabrics[key])

func _cut(family:int,cut:int,dye:Color)->ArrayMesh:
	if not metal:
		metal=ShaderMaterial.new()
		metal.shader=Shader.new()
		metal.shader.code=Jewels.ENAMEL
	silk=dye
	gilt=Color(METALS[cut])
	bead=Color(GEMS[family]).lerp(gilt,.13)
	art._mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	art._mesh.set_material(metal)
	art._mesh.set_smooth_group(-1)
	var main:=1 if cut%2==0 else -1
	for side:int in [-1,1]:
		var out:=X*side
		var strong:=side==main
		var count:=1+cut/2 if strong else 1
		# Scalloped capelet, bright piping and folded, tapered end tabs.
		for tier in count:
			var last:=PackedVector3Array()
			var rim:=PackedVector3Array()
			for j in 9:
				var u:=j*.125
				var wave:=sin(u*PI)
				var root:=out*(.118+.183*wave+.038*tier)+Y*(1.564+.128*wave-.069*tier)+Z*(.255-.572*u)
				var flap:=root+out*(.203+.055*wave)+Y*(-.085+.023*cos(u*TAU*3.))
				var strip:=PackedVector3Array([root,root+out*.121+Y*.018,flap,flap-Y*.022])
				if j:
					for k in 3:
						art._quad(last[k],strip[k],strip[k+1],last[k+1],gilt if k==2 else silk.darkened(.13*(tier+k)))
				rim.append(flap)
				last=strip
			art._wire(rim,.009,gilt)
		var p:=out*.293+Z*.266+Y*1.516
		var pin:=Y*(.089 if strong else .067)
		art._cut(p-pin,p+pin,out*.076,Z*.033,gilt)
		art._cut(p-pin*.8+Z*.022,p+pin*.8+Z*.022,out*.047,Z*.03,bead,.61)
		art._wire([p,X*side*.17+Y*(1.494-.017*cut)+Z*.286,Y*(1.468-.022*cut)+Z*.317],.009,gilt)
		if strong or cut>=4:
			var foot:=out*.432+Y*1.644-Z*.058
			_device(family,foot,out*(1. if strong else .76),Y*(.86+.048*cut if strong else .62),Z)
	art._mesh.generate_normals()
	art._mesh.index()
	return art._mesh.commit()

func _device(id:int,o:Vector3,x:Vector3,y:Vector3,z:Vector3)->void:
	var center:=o+y*.108+x*.08
	match id:
		0,5: # Bark with gilded tips or asymmetric stag tines.
			art._wire([o,o+x*.08+y*.11,o+x*.185+y*.216,o+x*.204+y*.317],.021,gilt)
			for i in 5:
				var root:=o+(x*.047+y*.058)*(i+.35)
				var tip:=root+x*(.111 if i%2 else -.032)+y*(.063 if i%2 else .144)-z*.055
				art._cut(root,tip,x*(.046 if id==0 else .015),z*.033,gilt if id==5 else bead,.17)
		1,4,9: # Swept plumage, pleated fan or split tail.
			for i in 7:
				var t:=i/3.-1.
				var tip:=o+x*(.16+.089*absf(t))+y*(.165+.14*t if id==1 else .27-.138*t*t)+z*(t*.215-.087)
				if id==9:tip+=y*(absf(t)*.32-.196)
				art._cut(o+z*t*.1,tip,x*.056,z*.046,gilt)
				art._cut(o+x*.041+z*t*.1,tip+x*.013,x*.044,z*.041,silk if id==1 else bead,.13)
		2,10: # Brass ephemeris and eight-point sidereal compass.
			center+=y*.043+x*.036
			for j in (2 if id==2 else 1):
				var axis:=x if not j else z
				var hoop:=PackedVector3Array()
				for i in 17:
					var a:=TAU*i/16.
					hoop.append(center+(.151 if not j else .123)*(axis*cos(a)+y*sin(a)))
				art._wire(hoop,.012,gilt)
			for i in (8 if id==10 else 4):
				var a:=TAU*i/8.
				art._cut(center,center+(y*cos(a)+x*sin(a))*(.202 if i%2==0 else .122),z*.021,(x*cos(a)-y*sin(a))*.043,gilt)
			art._cut(center-y*.079,center+y*.079,x*.065,z*.068,bead,.73)
		3,6: # Caged lamp or blue basalt organ pipes.
			for i in 5:
				var a:=TAU*i/5.
				var ray:=x*cos(a)+z*sin(a)
				if id==3:art._wire([o,center+ray*.086,center+ray*.075+y*.104,center+y*.179],.012,gilt)
				else:art._cut(o+ray*.051,center+ray*.128+y*(.104+.078*sin(a*2.)),x*.051,z*.052,silk.lightened(.18))
			art._cut(o,center+y*.245,x*.071,z*.069,bead,.71)
		7,8: # A many-petalled bloom, or surf curling over a pearl.
			for i in 8:
				var a:=TAU*i/8.
				var axis:=x*cos(a)+z*sin(a)
				if id==7:
					art._cut(o,center+axis*.154+y*(.114+.06*cos(2.*a)),y*.053,(z*cos(a)-x*sin(a))*.073,silk.lightened(.33),.15)
				else:
					var edge:=center+(x*cos(a)+y*sin(a))*.121
					art._cut(edge,edge+(y*cos(a)-x*sin(a))*.167-z*.064,z*.036,(x*cos(a)+y*sin(a))*.043,gilt if i%2 else bead,.24)
			art._cut(o,center+y*.167,x*.078,z*.07,bead,.54)
