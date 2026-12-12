extends RefCounted

# Sixteen places per room cover the escort and both waves of bound guards.
# Permute all 21 × 3 × 16 places before choosing syllables, without RNG.
const ROOTS:=["Ae","Au","Bae","Be","Bri","Ca","Ce","Da","Dru","Ei","Fa","Fe",
	"Ga","Gre","Ha","He","Ia","Ja","Ka","Ke","La","Li","Ma","Me",
	"Nae","Ne","Io","Pa","Ra","Ri","Sa","Sha","Ta","U","Ve","Za"]
const ENDS:=["dar","dek","gael","gor","hal","hir","ka","kis","len","lor","mir","mor",
	"nai","nys","ra","ryn","sal","sen","thra","tis","va","ven","wyn","zir"]
const TYPES:={"C":"Warden","J":"Medusa","S":"Serpent","D":"Drake","W":"Wyrm"}
const SOCKETS:={
	"C":["Joint2/Joint47"], "J":["Joint3"], "S":["Joint6/Joint7","Joint3/Joint4"],
	"D":["Joint14/Joint15","Joint7/Joint8"], "W":["Joint14/Joint15","Joint7/Joint8"]}
# Local anchors sampled along the crests of the actual animated wing bones.
const RIDGES:={
	"S":[Vector3(.581,.434,.116),Vector3(.701,.471,.132),Vector3(.878,.502,.146),Vector3(1.048,.531,.147),Vector3(1.217,.559,.136)],
	"W":[Vector3(1.287,1.661,.102),Vector3(1.682,1.816,.026),Vector3(1.98,1.936,-.164),Vector3(2.273,1.944,-.241),Vector3(2.410,1.924,-.327)],
	"D":[Vector3(1.904,2.28,-.001),Vector3(2.116,2.137,-.062),Vector3(2.342,2.032,-.132),Vector3(2.668,1.808,-.302),Vector3(3.071,1.452,-.599)]}
const PIGMENT:=["93ab7d","84b6d6","d5a871","8ac6af","938fc0","e4ce94","80adb1","ba9a86"]
const SHELL:={"C":"406767","J":"6589b8","S":"3a736e","D":"3e4056","W":"b6cecc"}
const Carver=preload("res://code/season_jewels.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
static var _finish:ShaderMaterial
static var _carvings:={}

static func first_name(site:int,leg:int,index:int)->String:
	var place:=(site*3+leg)*16+index
	if site>=18:
		var extra:=posmod((place-864)*29+7,144)
		return ["Ost","Pha","Vil","Or","Thy","Lue"][extra%6]+ENDS[extra/6]
	var key:=posmod(place*137+319,ROOTS.size()*ENDS.size())
	return ROOTS[key%ROOTS.size()]+ENDS[key/ROOTS.size()]

static func dress(actor:Dictionary,site:int,leg:int,index:int)->void:
	if actor.get("boss",false) or not TYPES.has(actor.get("kind","")):return
	var kind:String=actor.kind
	var bound:bool=actor.get("reinforcement",false)
	var name:=first_name(site,leg,index)
	actor.first_name=name
	actor.tag=("Bound " if bound else "")+name+" · "+TYPES[kind]
	var mark:=posmod(site*7+leg*13+index*11,32)
	var mirror:=mark>=16
	var sockets:Array=SOCKETS[kind]
	var part:=actor.figure.get_node_or_null("Joint0/Joint1/"+sockets[1 if mirror and sockets.size()>1 else 0]) as Node3D
	if not part or part.has_node("TideCrest"):return
	var key:=kind+str(mark%16)+("b" if bound else "")
	if not _carvings.has(key):_carvings[key]=_sculpt(kind,mark%16,bound)
	# Cosmetic only. The caller has already computed the original plate anchor
	# and cached its precise pick meshes, including the ossuary shield.
	var item:=MeshInstance3D.new()
	item.name="TideCrest"
	item.mesh=_carvings[key]
	if mirror:item.scale.x=-1.
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	part.add_child(item)

static func _sculpt(kind:String,mark:int,bound:bool)->ArrayMesh:
	if not _finish:
		_finish=ShaderMaterial.new()
		_finish.shader=Shader.new()
		_finish.shader.code=Carver.ENAMEL
	var art:=Carver.new()
	art._mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	art._mesh.set_material(_finish)
	art._mesh.set_smooth_group(-1)
	var nacre:=Color(PIGMENT[mark%8])
	var root:=Color(SHELL[kind]).lerp(nacre,.23)
	var lip:=Color("d8b27f") if bound else nacre.lightened(.18)
	var count:=3+mark%3
	var span:=.85+.22*(mark/8)+.035*(mark%4)
	match kind:
		"C":
			# Salt-chipped opercula rising from the right or left shell plate.
			for i in count:
				var a:=i*2.39
				var center:=Vector3(.465+.132*sin(a),.448-.042*sin(a),-.061+.149*cos(a))
				var r:=.105*span*(1.-.103*i)
				var tilt:=(Y+X*.37-Z*.25).normalized()
				art._cut(center-tilt*.169,center+tilt*r*1.17,X*r,Z*r,root)
				art._band(center+tilt*.47*r,(X-Y*.37)*r*.76,(Z+Y*.25)*r*.76,tilt*r*.27,lip,.09,7)
				art._cut(center+tilt*r*.37,center+tilt*r*.98,X*r*.61,Z*r*.59,nacre,.14)
		"J":
			# A broken radial crown over the bell. Leave the luminous centre bare.
			for i in count+2:
				var a:=TAU*i/(count+2.)+.07*mark
				var ray:=X*sin(a)+Z*cos(a)
				var across:=Y.cross(ray)
				var base:=Y*1.421+ray*.254
				var tip:=base+ray*.228+Y*span*(.16+.107*sin(a))+.075*across
				art._cut(base,tip,across*.102,Y*.082,root)
				art._cut(base+Y*.041,tip+Y*.012,across*.068,Y*.063,nacre,.15)
				art._cut(tip-Y*.052,tip+Y*.047,across*.025,ray*.03,lip,.31)
		_:
			# The serpent has low webbed fins, the wyrm swept vanes and
			# the drake a row of short mineral horns along one leading edge.
			var ridge:Array=RIDGES[kind]
			var quill:=Vector3(.09,.154,-.245) if kind=="S" else Vector3(.112,.238,-.394) if kind=="W" else Vector3(.114,.27,.078)
			var width:=.077 if kind=="S" else .13
			var before:=Vector3.ZERO
			for i in count:
				var p:Vector3=ridge[i]
				var tip:=p+quill*span*(1.12-.081*i)
				var start:=p-Y*.075
				art._cut(start,tip,X*width,Z*width*.71,root)
				art._cut(p,tip+Y*.012,X*width*.72,Z*width*.62,nacre,.084)
				art._cut(p.lerp(tip,.64),tip+quill*.048,X*width*.31,Z*width*.29,lip,.15)
				if kind=="S" and i:
					art._quad(ridge[i-1]-Y*.045,start,tip.lerp(p,.27),before,root)
				before=tip.lerp(p,.27)
	art._mesh.generate_normals()
	art._mesh.index()
	return art._mesh.commit()
