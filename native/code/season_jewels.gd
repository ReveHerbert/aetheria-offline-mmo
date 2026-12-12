extends RefCounted

# Local +Z is the front of the imported wizard. Each moving joint gets
# at most one cached surface, including both hand pieces on the free arm.
const BODY := ^"Joint0/Joint1/Joint2"
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("#d7a564")
const GLINT := Color("#ffe4a0")
const BRONZE := Color("#886237")
const SALT := Color("#ddedea")
const STEEL := Color("#789aaa")
const OXIDE := Color("#254c51")
const NIGHT := Color("#172a34")
const PEARL := Color("#f1fff8")
const AMBER := Color("#ff951b")
const DAWN := Color("#ffd15f")
const IRIS := Color("#a566ff")
const LILAC := Color("#e6bcff")
const ENAMEL := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 point;
void vertex() {
	point = VERTEX;
	if (UV.y > .5) VERTEX.y += .008*sin(TIME*1.82);
}
void fragment() {
	if (dot(NORMAL,VIEW)<0.) NORMAL = -NORMAL;
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float jewel = smoothstep(.19,.62,UV.x);
	float shell = (1.-jewel)*step(.05,UV.x);
	float sheen = .5+.5*cos(dot(point,vec3(19.,7.,11.))+12.*rim);
	vec3 base = COLOR.rgb;
	base *= mix(vec3(1.),mix(vec3(.74,.97,1.),vec3(1.,.92,.76),sheen),shell*.57);
	ALBEDO = base;
	METALLIC = mix(.57,.16,max(shell,jewel));
	ROUGHNESS = mix(.34,.18,jewel)+.12*shell;
	SPECULAR = .54;
	EMISSION = base*(.055+.16*rim+UV.x*(.94+.39*sheen))
		+ vec3(.19,.31,.34)*rim*(shell+.57*jewel);
}
"""
static var _cache := {}
static var _finish: ShaderMaterial
var _mesh := SurfaceTool.new()
var _floating := .0

static func dress(figure:Node3D,mask:int) -> void:
	if not is_instance_valid(figure):return
	var body := figure.get_node_or_null(BODY) as Node3D
	if not body:return
	var upper := mask&24
	# The breastplate's moving central dial stands proud of the cloth.
	if (mask&8) and body.has_node("SeasonBreast"): upper |= 128
	_put(body,"TideMantle",upper)
	var head := body.get_node_or_null("Joint10") as Node3D
	if head:
		var circlet := _put(head,"TideCrown",mask&32)
		if circlet:
			# The broad hats have a swept plume. Rest the band around its
			# narrow upper portion. The smaller circlet sits closer to bare hair.
			var cap := head.get_node_or_null("Headpiece") as MeshInstance3D
			var height := cap.get_aabb().end.y if cap else .36
			var high := height>.50
			var broad := height>.40
			var size := 1. if high else (.91 if broad else .76)
			circlet.position = Vector3(0.,.521 if high else (.454 if broad else .343),-.016)
			circlet.scale = Vector3(size,1.,size)
	for id in ["Joint5","Joint7"]:
		var shin := body.get_node_or_null("Joint3/Joint4/"+id) as Node3D
		if shin:_put(shin,"TideBoot",mask&2)
	# Hat meshes shift all the later joint numbers. The upper arm and
	# its first child have stable bind offsets in every one of the six rigs.
	for joint in body.get_children():
		if not joint is Node3D or joint is MeshInstance3D or not joint.get_child_count():continue
		if absf(absf(joint.position.x)-.293)>.015 or absf(joint.position.y-1.465)>.025:continue
		var elbow := joint.get_child(0) as Node3D
		if not elbow:continue
		var left:bool = joint.position.x<0.
		var key := (mask&5) if left else (64 if (mask&4) else 0)
		_put(elbow,"TideHand",key)

static func _put(parent:Node3D,title:String,key:int) -> MeshInstance3D:
	var node := parent.get_node_or_null(title) as MeshInstance3D
	if key==0:
		if node:node.free()
		return null
	if not _cache.has(key):
		var maker := new()
		_cache[key] = maker._shape(key)
	if not node:
		node = MeshInstance3D.new()
		node.name = title
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		parent.add_child(node)
	node.mesh = _cache[key]
	return node

func _shape(key:int) -> ArrayMesh:
	if not _finish:
		_finish = ShaderMaterial.new()
		_finish.shader = Shader.new()
		_finish.shader.code = ENAMEL
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mesh.set_material(_finish)
	_mesh.set_smooth_group(-1)
	if key&1:_ring()
	if key&2:_foot()
	if key&4:_glove(-1.)
	if key&8:_pendant(bool(key&128))
	if key&16:_mantle()
	if key&32:
		_floating = 1.
		_crown()
	if key&64:_glove(1.)
	_mesh.generate_normals()
	_mesh.index()
	return _mesh.commit()

func _tri(a:Vector3,b:Vector3,c:Vector3,tint:Color,shine:=.0) -> void:
	_mesh.set_color(tint)
	_mesh.set_uv(Vector2(shine,_floating))
	_mesh.add_vertex(a)
	_mesh.add_vertex(b)
	_mesh.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,shine:=.0) -> void:
	_tri(a,b,c,tint,shine)
	_tri(c,d,a,tint,shine)

# Keel-ridged leaves, cabochons and their chased bezels.
func _cut(a:Vector3,b:Vector3,wide:Vector3,depth:Vector3,tint:Color,shine:=.0) -> void:
	var p := a.lerp(b,.43)
	var rim := PackedVector3Array([p+wide,p+depth,p-wide,p-depth])
	for i in 4:
		_tri(a,rim[i],rim[(i+1)%4],tint.darkened(.075*i+.07),shine)
		_tri(b,rim[(i+1)%4],rim[i],tint.darkened(.055*i),shine)

func _stone(p:Vector3,axis:Vector3,wide:Vector3,out:Vector3,tint:Color) -> void:
	_cut(p-axis*1.18,p+axis*1.19,wide*1.26,out*.68,GOLD)
	var o := p+out*.59
	_cut(o-axis,o+axis,wide,out,tint,.83)
	_cut(o+out*.79-axis*.12,o+out*.56+axis*.65,wide*.22,out*.28,PEARL,.99)

func _wire(points:PackedVector3Array,width:float,tint:Color,shine:=.0) -> void:
	var previous := PackedVector3Array()
	var across := Z
	for i in points.size():
		var axis := points[maxi(i-1,0)].direction_to(points[mini(i+1,points.size()-1)])
		if absf(axis.dot(across))>.95: across = X if absf(axis.x)<.9 else Y
		across = across.slide(axis).normalized()
		var deep := axis.cross(across)
		var edge := PackedVector3Array([points[i]+across*width,points[i]+deep*width,
			points[i]-across*width,points[i]-deep*width])
		if i:
			for j in 4:
				var k := (j+1)%4
				_quad(previous[j],edge[j],edge[k],previous[k],tint,shine)
		previous = edge

func _band(p:Vector3,x:Vector3,z:Vector3,up:Vector3,tint:Color,shine:=.0,n:=14) -> void:
	var last := PackedVector3Array()
	for i in n+1:
		var a := TAU*i/n
		var ray := x*cos(a)+z*sin(a)
		var arc := PackedVector3Array([p+ray*.88-up,p+ray*1.03-up*.7,p+ray*1.03+up*.7,p+ray*.88+up])
		if i:
			for j in 3:
				_quad(last[j],last[j+1],arc[j+1],arc[j],tint if j==1 else GOLD,shine if j==1 else .0)
		last = arc

func _crown() -> void:
	# Two swept crests cross between each pair of shell finials. Clear
	# openings between ribs let the existing hat and plume show through.
	_band(Vector3.ZERO,X*.326,Z*.321,Y*.031,OXIDE,.0,32)
	var under := PackedVector3Array()
	for i in 49:
		var a := TAU*i/48.
		under.append(Vector3(sin(a)*.33,.012*cos(8.*a)-.041,cos(a)*.328))
	_wire(under,.007,GLINT,.12)
	for i in 8:
		var a := TAU*i/8.
		var radial := Vector3(sin(a),0,cos(a))
		var tangent := Y.cross(radial)
		var root := radial*.332
		var height := .215 if i==0 else (.169 if i%2==0 else .123)
		var tip := root+radial*.062+Y*height
		_cut(root-Y*.043,tip,tangent*.057,radial*.028,GOLD)
		_cut(root+radial*.019,tip-Y*.013,tangent*.034,radial*.023,SALT,.17)
		_stone(root+radial*.048+Y*.037,Y*.058,tangent*.031,radial*.018,PEARL)
		for s: float in [-1.,1.]:
			var spur := PackedVector3Array()
			for j in 6:
				var u := j*.2
				var turn := a+s*u*PI*.125
				var ray := Vector3(sin(turn),0,cos(turn))
				spur.append(ray*(.325+.055*(1.-u))+Y*(.022+height*.68*pow(1.-u,2.)))
			_wire(spur,.009,GOLD)
		var gap := Vector3(sin(a+PI*.125),0,cos(a+PI*.125))
		var seed := gap*.352+Y*.058
		_cut(seed-Y*.029,seed+Y*.049,Y.cross(gap)*.017,gap*.014,PEARL,.86)

func _mantle() -> void:
	for side: float in [-1.,1.]:
		var out := X*side
		# Three overlapping porcelain shells swept back from the clasp.
		for tier in 3:
			var previous := PackedVector3Array()
			var rim := PackedVector3Array()
			for j in 11:
				var t := j*.1
				var wave := sin(PI*t)
				var x := .282+.13*tier*.34+.21*wave
				var y := 1.575-.069*tier+.072*wave
				var z := .237-.5*t-.029*tier
				var trace := PackedVector3Array([
					out*(x-.151)+Y*(y+.017)+Z*z,
					out*(x-.031)+Y*(y+.071*wave)+Z*z,
					out*(x+.054)+Y*(y-.025)+Z*z,
					out*(x+.066)+Y*(y-.055)+Z*z])
				rim.append(trace[2])
				if j:
					for k in 3:
						var tint: Color = [STEEL,SALT,GOLD][k]
						_quad(previous[k],previous[k+1],trace[k+1],trace[k],tint.darkened(.07*tier),.14 if k<2 else .0)
				previous = trace
			_wire(rim,.008,GOLD)
		for j in 5:
			var a := (j-2.)*.57
			var root := out*(.37+.08*cos(a))+Z*(.18*sin(a))+Y*1.637
			var tip := root+out*(.08+.047*cos(a))+Z*(.057*sin(a))+Y*(.116+.066*cos(a))
			var width := Z*.053*cos(a)-out*.051*sin(a)
			var keel := (out*cos(a)+Z*sin(a))*.033
			_cut(root-Y*.015,tip,width,keel,GOLD)
			_cut(root+keel*.75,tip-Y*.016+keel*.36,width*.79,keel*.71,SALT,.15)
		var clasp := out*.393+Y*1.549+Z*.224
		_cut(clasp-Y*.103,clasp+Y*.115,out*.092,Z*.034,OXIDE)
		_stone(clasp+Z*.03,Y*.073,out*.055,Z*.032,PEARL)
		_wire(PackedVector3Array([clasp+Y*.04,out*.333+Y*1.661+Z*.193,
			out*.268+Y*1.689,out*.35+Y*1.629-Z*.246]),.013,GLINT)

func _pendant(armoured:bool) -> void:
	var center := Vector3(0.,1.436,.374) if armoured else Vector3(0.,1.363,.287)
	for s: float in [-1.,1.]:
		var side := X*s
		var chain := PackedVector3Array([side*.224+Y*1.613+Z*.19,side*.157+Y*1.56+Z*.251,
			side*.097+Y*(1.532 if armoured else 1.474)+Z*(.304 if armoured else .285),center+Y*.083])
		_wire(chain,.012,GOLD)
		for j in [1,2]:
			_cut(chain[j]-Y*.019,chain[j]+Y*.019,X*.013,Z*.015,DAWN,.47)
		_wire(PackedVector3Array([center+Y*.107,center+side*.082+Y*.041,
			center+side*.056-Y*.064,center-Y*.124]),.012,GOLD)
		_cut(center+side*.026+Y*.061,center+side*.096+Y*.024,Y*.027,Z*.029,GLINT)
	_stone(center,Y*.081,X*.049,Z*.036,AMBER)
	if not armoured:_cut(center-Y*.165,center-Y*.108,X*.017,Z*.018,DAWN,.73)

func _glove(s:float) -> void:
	var side := X*s
	var wrist := side*.043-Y*.061+Z*.184
	_band(wrist,side*.096,Y*.099,Z*.073,OXIDE)
	for j in 2:
		_band(wrist+Z*(.095*j-.045),side*.099,Y*.105,Z*.017,AMBER,.48)
	for j in 5:
		var a := (j-2.)*.6
		var radial := side*sin(a)+Y*cos(a)
		var wide := side*cos(a)-Y*sin(a)
		var start := wrist+radial*.101-Z*.061
		var tip := wrist+radial*.09+Z*.102
		_cut(start,tip,wide*.032,radial*.023,GOLD)
		_cut(start+radial*.009+Z*.009,tip+radial*.01-Z*.016,wide*.024,radial*.021,BRONZE)
	_stone(wrist+Y*.131,Z*.056,side*.041,Y*.022,AMBER)
	var hand := side*.062-Y*.005+Z*.291
	_cut(hand-Z*.052,hand+Z*.064,side*.061,Y*.024,OXIDE)
	for i in 3:
		var p := hand+side*(i-1.)*.031+Y*.014
		_cut(p-Z*.024,p+Z*.044,side*.012,Y*.014,GLINT)

func _ring() -> void:
	var finger := Vector3(-.072,-.063,.381)
	_band(finger,X*.022,Y*.029,Z*.014,GOLD,.0,12)
	_stone(finger+Y*.031,Z*.022,X*.021,Y*.012,IRIS)
	_cut(finger+Y*.046-Z*.009,finger+Y*.054+Z*.013,X*.008,Y*.006,LILAC,.75)

func _foot() -> void:
	var ankle := Vector3(0.,-.395,.006)
	_band(ankle,X*.084,Z*.093,Y*.049,OXIDE)
	_band(ankle,X*.088,Z*.097,Y*.019,IRIS,.52)
	_stone(ankle+Z*.096,Y*.047,X*.036,Z*.021,IRIS)
	for s:float in [-1.,1.]:
		var side := X*s
		var heel := ankle+side*.086
		_cut(heel-Y*.036,heel+Y*.108,Z*.043,side*.022,GOLD)
		_cut(heel+side*.009,heel+Y*.087+side*.017,Z*.028,side*.016,IRIS,.44)
		_wire(PackedVector3Array([heel,ankle+side*.076-Y*.039+Z*.091,
			ankle+side*.062-Y*.065+Z*.167,ankle-Y*.068+Z*.2]),.011,GOLD)
	_cut(ankle+Z*.084-Y*.031,ankle+Z*.204-Y*.069,X*.052,Y*.022,IRIS,.4)
