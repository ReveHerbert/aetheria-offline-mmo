extends "res://code/mount_styles.gd"

# Built in the bind spaces from ivory_drake.gd and tools/models/figures3d.js.
# The ornament has its own surface, so it never rewrites the shared hide.
const OPAL := Color("#d1e8f4")
const SILVER := Color("#bcbccc")
const GOLD := Color("#b6a074")
const DARK := Color("#25364b")
const SAPPHIRE := Color("#1765b1")
const FIREFLY := Color("#69d9ff")
const VELVET := Color("#192e4e")
static var patterns := {}
static var chased_metal: ShaderMaterial

static func fit(figure: Node3D, mount: int) -> void:
	if mount not in [IVORY,MANTA]:return
	var body := figure.get_node_or_null("Joint0/Joint1") as Node3D
	if body==null or body.has_node("PortraitTack"):return
	if not patterns.has(mount):
		var maker := new()
		patterns[mount] = maker._make_portrait(mount)
	var kit: Dictionary = patterns[mount]
	if mount==MANTA:
		preload("res://code/veil_manta.gd").install(body)
	else:
		_attach_detail(body,"PortraitAnatomy",kit.form,false)
	_attach_detail(body,"PortraitTack",kit.tack,true)

static func _attach_detail(parent: Node3D, label: String, mesh: ArrayMesh, removable: bool) -> void:
	var detail := MeshInstance3D.new()
	detail.name=label
	detail.mesh=mesh
	if removable:detail.set_meta(&"portrait_tack",true)
	parent.add_child(detail)

func _make_portrait(mount: int) -> Dictionary:
	if not chased_metal:
		var shader := Shader.new()
		shader.code="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tooling : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hide : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 rest;
void vertex() { rest=VERTEX; }
void fragment() {
	vec2 p=vec2(abs(rest.x)+.43*rest.z,rest.y-.74*rest.z);
	vec3 dye=pow(max(COLOR.rgb,vec3(0.)),vec3(2.2));
	float wear=texture(tooling,p*4.2).g;
	if (OUTPUT_IS_SRGB) wear=pow(wear,2.2);
	float polished=smoothstep(.04,.31,wear);
	float edge=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float steel=1.-step(.4,abs(UV2.x-2.));
	float jewel=step(2.5,UV2.x);
	float cloth=1.-step(.5,UV2.x);
	vec3 surface=dye*(.69+.51*polished);
	surface=mix(surface,dye*(.82+.25*edge),jewel);
	float fleck=texture(hide,p*1.68).g;
	float grain=texture(hide,p*vec2(4.3,1.1)).r;
	float oxide=smoothstep(.15,.43,fleck+.48*grain-.057);
	surface*=.36+.76*fleck+.37*polished+.14*grain;
	surface=mix(surface,vec3(.039,.075,.069),.48*oxide*steel);
	surface+=vec3(.024,.038,.041)*oxide*cloth;
	ALBEDO=OUTPUT_IS_SRGB ? pow(surface,vec3(1./2.2)) : surface;
	METALLIC=.62*steel+.09*jewel;
	ROUGHNESS=.52+.26*cloth-.13*polished-.18*jewel;
	SPECULAR=.38+.11*jewel;
	EMISSION=dye*(.008*steel+.039*edge*edge+.089*jewel+.22*step(3.5,UV2.x));
}
"""
		chased_metal=ShaderMaterial.new()
		chased_metal.shader=shader
		chased_metal.set_shader_parameter("hide",preload("res://art/ossuary_limestone.webp"))
		chased_metal.set_shader_parameter("tooling",preload("res://art/etching.webp"))
	var batch := {}
	var groups := ["form","tack"] if mount==IVORY else ["tack"]
	for piece in groups:
		metal.clear()
		metal.begin(Mesh.PRIMITIVE_TRIANGLES)
		metal.set_material(chased_metal)
		if piece=="form":
			_drake_crest()
		elif piece=="tack":
			if mount==IVORY:_breastpiece()
			else:
				_faceplate()
				_saddle()
		metal.generate_normals()
		metal.index()
		batch[piece]=metal.commit()
	return batch

# Draw a taper with a crisp central arris and darker lower facets.
func _spire(a: Vector3, b: Vector3, c: Vector3, d: Vector3, width: float, tint: Color, finish: int) -> void:
	var previous := PackedVector3Array()
	var across := Vector3.RIGHT if absf(a.direction_to(b).x)<.94 else Vector3.UP
	for i in 13:
		var t:=i/12.
		var at:=a.bezier_interpolate(b,c,d,t)
		var axis:=a.bezier_derivative(b,c,d,t).normalized()
		across=across.slide(axis).normalized()
		var up:=axis.cross(across)
		var radius:=width*(.022+.978*pow(1.-t,.75))
		var row:=PackedVector3Array()
		for j in 8:
			var angle:=j*TAU/8.
			row.append(at+radius*(across*cos(angle)+up*sin(angle)*.81))
		if i:
			for j in 8:
				var k:=(j+1)%8
				var shade:=tint.lerp(OPAL,t*.63).darkened(.24 if j>3 else .04)
				_face(previous[j],previous[k],row[j],shade,finish)
				_face(row[j],previous[k],row[k],shade,finish)
		previous=row

func _star(at: Vector3, r: float) -> void:
	# Two opposed pyramids retain the point from both sides of the fin.
	for i in 4:
		var step_angle:=PI*.5
		var b:=at+Vector3(cos(i*step_angle),0,sin(i*step_angle))*r
		var c:=at+Vector3(cos((i+1)*step_angle),0,sin((i+1)*step_angle))*r
		_face(at+Vector3.UP*r,b,c,FIREFLY,STAR)
		_face(at-Vector3.UP*r,c,b,OPAL,STAR)

func _drake_crest() -> void:
	for s: float in [-1.,1.]:
		# The long outer blade extends the existing fork above the ear.
		_spire(Vector3(.357*s,2.493,1.22),Vector3(.51*s,2.6,.98),
			Vector3(.57*s,2.62,.49),Vector3(.59*s,2.93,.245),.095,OPAL,HORN)
		for j in 4:
			var foot:=Vector3(s*(.19+.017*j),2.27-.127*j,1.48-.058*j)
			var tip:=foot+Vector3(.29*s,.26-.055*j,-.58-.068*j)
			_spire(foot,foot+Vector3(.14*s,.10,-.18),tip+Vector3(-.03*s,-.074,.12),tip,.087,SILVER,HORN)
		# The sweeping white ridge traces the eye socket without crossing the iris.
		_spire(Vector3(.191*s,2.095,1.90),Vector3(.318*s,2.31,1.79),
			Vector3(.349*s,2.27,1.46),Vector3(.471*s,2.48,1.27),.062,OPAL,HORN)

func _breastpiece() -> void:
	var jewel:=Vector3(0,1.091,1.246)
	var up:=Vector3(0,.866,.5)
	var along:=Vector3.RIGHT
	var normal:=along.cross(up)
	# The angled rails sit against the rising ventral surface of the neck.
	var foot:=jewel-up*.27
	var cap:=jewel+up*.22
	_wire(PackedVector3Array([cap,jewel+along*.192,foot,jewel-along*.192,cap]),.018,SILVER)
	_facet(foot,cap,along*.182,normal*.048,DARK)
	_facet(foot+normal*.033,cap+normal*.033,along*.138,normal*.057,SILVER)
	_facet(jewel-up*.150+normal*.07,jewel+up*.134+normal*.07,along*.091,normal*.066,SAPPHIRE,NACRE)
	_star(jewel+normal*.136+up*.034,.017)
	_arc(foot-up*.026,along*.032,up*.036,.008,GOLD)
	var pendant:=foot-up*.062
	_facet(pendant-Vector3.UP*.172,pendant,along*.054,normal*.046,SILVER)
	_facet(pendant-Vector3.UP*.144+normal*.036,pendant-Vector3.UP*.023+normal*.036,along*.031,normal*.032,SAPPHIRE,NACRE)
	for s: float in [-1.,1.]:
		var start:=jewel+along*.163*s
		var end:=Vector3(.352*s,1.308,-.12)
		var shoulder:=Vector3(.561*s,1.12,.628)
		var top:=PackedVector3Array()
		var bottom:=PackedVector3Array()
		var spine:=PackedVector3Array()
		for i in 25:
			var t:=i/24.
			var p:Vector3
			if t<=.5:
				p=start.bezier_interpolate(Vector3(.49*s,1.16,1.177),Vector3(.55*s,1.104,.88),shoulder,t*2.)
			else:
				p=shoulder.bezier_interpolate(Vector3(.58*s,1.162,.41),Vector3(.533*s,1.33,.183),end,t*2.-1.)
			var height:=.076+.037*pow(sin(PI*t*4.),2.)
			var outward:=Vector3.RIGHT*s*minf(1.,t*3.)
			var a:=p+Vector3.UP*height-outward*.027
			var b:=p-Vector3.UP*height+outward*.013
			top.append(a)
			bottom.append(b)
			spine.append(p)
			if i:
				_face(a,b,top[i-1],DARK)
				_face(b,bottom[i-1],top[i-1],DARK)
		_wire(top,.017,SILVER)
		_wire(bottom,.016,GOLD)
		for i in range(0,24,4):
			var middle:=spine[i+2]
			var out:=Vector3(sin(PI*(i+2)/28.)*s,0,maxf(0.,1.-(i+2)/13.)).normalized()
			var ridge:=middle+out*.047
			var width:=spine[i].direction_to(spine[i+4])
			var fillet:=PackedVector3Array([spine[i],top[i+2],spine[i+4],bottom[i+2],spine[i]])
			_wire(fillet,.0115,OPAL)
			_facet(middle+out*.015,top[i+2],width*.041,out*.05,SILVER)
			_facet(middle+out*.015,bottom[i+2],width*.041,out*.05,SILVER)
			_facet(ridge-Vector3.UP*.038,ridge+Vector3.UP*.038,width*.027,out*.032,SAPPHIRE,NACRE)
		# A split midnight caparison drops behind the wing root.
		var rear:=Vector3(.457*s,1.22,-.92)
		var peak:=Vector3(.52*s,.49,-.41)
		var front:=Vector3(.494*s,1.19,.079)
		var fold:=Vector3(.595*s,.995,-.432)
		_face(rear,peak,fold,VELVET,SCALES)
		_face(fold,peak,front,VELVET.lightened(.044),SCALES)
		_face(rear,fold,front,VELVET,SCALES)
		_wire(PackedVector3Array([rear,peak,front,end]),.014,GOLD)
		_rose(fold+Vector3(.015*s,-.032,0),Vector3.UP,Vector3.FORWARD*s,.133)

# The blanket follows the ellipsoid of the back before it drops over the
# shoulders. Stitching is sampled on that same surface, including its folds.
func _blanket(x: float, v: float) -> Vector3:
	var hem:=absf(x)
	var z:=lerpf(.434-.22*hem,-.928+.192*hem,v)
	var radius:=sqrt(maxf(.02,1.-(z*z)/(1.02*1.02)))
	var spread:=.93-.29*cos(PI*v*2.)+.071*cos(4.*PI*v)
	var angle:=x*spread
	var pleat:=.012*sin(6.*v*PI+hem*4.)*hem
	return Vector3((.665+pleat)*radius*sin(angle),.984+(.269+pleat)*radius*cos(angle),z)

func _saddle() -> void:
	var previous:=PackedVector3Array()
	for i in 23:
		var v:=i/22.
		var row:=PackedVector3Array()
		for j in 21:
			var x:=j/10.-1.
			var p:=_blanket(x,v)
			row.append(p)
			if i and j:
				var tone:=VELVET.lightened(.064 if absf(x)>.57 else .018)
				_face(previous[j-1],row[j-1],p,tone,SCALES)
				_face(previous[j-1],p,previous[j],tone,SCALES)
		previous=row
	var lift:=Vector3.UP*.009
	for s: float in [-1.,1.]:
		for border in [1.,.927,.54]:
			var path:=PackedVector3Array()
			for i in 25:path.append(_blanket(s*border,i/24.)+lift)
			_wire(path,.009 if border==1. else .0045,GOLD)
		for i in 7:
			var t:=.071+i*.14
			var pin:=_blanket(s*.742,t)+lift
			var arc:=PackedVector3Array()
			for j in 17:
				var a:=TAU*j/16.
				arc.append(_blanket(s*(.744+.132*sin(a)),t+.062*cos(a))+lift)
			_wire(arc,.005,GOLD)
			_star(pin,.014 if i%2==0 else .009)
		for v in [0.,1.]:
			var edge:=PackedVector3Array()
			for j in 14:edge.append(_blanket(s*j/13.,v)+lift)
			_wire(edge,.009,GOLD)
	# Inlaid compass rose over the croup, behind the mounted Wizard.
	var center:=_blanket(0,.785)+lift
	var u:=Vector3.RIGHT
	var v:=Vector3(0,.264,.965).normalized()
	_arc(center,u*.161,v*.161,.007,GOLD)
	_arc(center,u*.116,v*.116,.004,OPAL)
	for i in 12:
		var a:=TAU*i/12.
		var along:=u*cos(a)+v*sin(a)
		var side:=u*sin(a)-v*cos(a)
		_facet(center,center+along*(.202 if i%3==0 else .124),side*.021,Vector3.UP*.023,GOLD)
	_star(center+lift*3.,.026)


func _faceplate() -> void:
	# Hand-worked silver surrounds a small piece of smoky glass between
	# the nasal ridges. Both brow rails stop before the rolled feeding fins.
	var brow:=Vector3(.0,1.122,.747)
	var along:=Vector3(.0,.281,-.953).normalized()
	var normal:=Vector3.RIGHT.cross(along)
	var side:=Vector3.RIGHT
	var a:=brow-along*.198
	var b:=brow+along*.193
	_facet(a,b,side*.107,normal*.048,DARK)
	_facet(a+normal*.037,b+normal*.029,side*.088,normal*.024,GOLD)
	_facet(brow-along*.138+normal*.061,brow+along*.14+normal*.051,side*.068,normal*.036,SAPPHIRE,NACRE)
	_arc(brow+normal*.029,side*.139,along*.157,.009,GOLD)
	_arc(brow+normal*.036,side*.12,along*.142,.006,OPAL,PI*1.22,PI*.71)
	for s:float in [-1.,1.]:
		var start:=brow+side*s*.101+normal*.024
		var end:=_blanket(s*.931,.074)+Vector3.UP*.016
		var strap:=PackedVector3Array()
		var rim:=PackedVector3Array()
		var inner:=PackedVector3Array()
		for i in 23:
			var t:=i/22.
			var p:=start.bezier_interpolate(Vector3(s*.254,1.155,.651),Vector3(s*.416,1.142,.403),end,t)
			strap.append(p)
			rim.append(p+Vector3(s*.014,.022,.013))
			inner.append(p+Vector3(-s*.024,.017,-.011))
		_wire(strap,.028,DARK)
		_wire(rim,.007,GOLD)
		_wire(inner,.004,OPAL)
		for j in [5,16]:
			var pin:=strap[j]+normal*.028
			_arc(pin,side*.031,along*.055,.006,SILVER)
			_facet(pin-along*.047,pin+along*.047,side*.024,normal*.021,SAPPHIRE,NACRE)
