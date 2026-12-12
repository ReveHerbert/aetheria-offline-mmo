extends RefCounted

# Every attachment is local to the same animated joint as the skin it
# dresses. The cold silver and the drowned bronze each use one batch per
# wrist, plus one for the brow and the scales clasped around the saddle.
enum { IVORY, MANTA, OBSIDIAN }
enum { ORIGINAL, MOONWAKE, DEEP_CURRENT }
enum { SCALES, HORN, ALLOY, NACRE, STAR }
const LACQUER := Color(.27,.39,.45)
const RAISED := Color(.95,.97,1.)
const BURNISHED := Color(.62,.73,.77)
const INLAY := Color(.16,.27,.39)
static var kits := {}

var species: int
var deep: bool
var metal := SurfaceTool.new()
var wisps := SurfaceTool.new()
var has_wisps := false
var surfaces := {}

static func apply(figure: Node3D, mount: int, style: int) -> void:
	if style not in [MOONWAKE, DEEP_CURRENT] or mount not in [IVORY,MANTA,OBSIDIAN]:
		return
	var body := figure.get_node_or_null("Joint0/Joint1") as Node3D
	if not body or body.has_node("BrowAndMantle"):
		return
	var key := Vector2i(mount,style)
	if not kits.has(key):
		var maker := new()
		kits[key] = maker._forge(mount,style)
	var kit: Dictionary = kits[key]
	var materials: Dictionary = kit.materials
	for part: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		if part.has_meta(&"portrait_tack"):
			part.hide()
			continue
		if not part.visible or not part.mesh:
			continue
		# The Ivory Drake has a whole-material override on its four feet.
		# Override the instance only. Its leg meshes and textures are shared.
		if part.material_override:
			part.material_override = materials.ivory
		else:
			for i in part.mesh.get_surface_count():
				var source := part.mesh.surface_get_material(i)
				if mount == IVORY or mount == OBSIDIAN:
					part.set_surface_override_material(i, materials.ivory if i == 0 else materials.membrane)
				elif source is StandardMaterial3D and source.albedo_texture:
					var cloth: String = source.albedo_texture.resource_path.get_file()
					if cloth == "membrane.webp":
						part.set_surface_override_material(i,materials.membrane)
					elif cloth == "etching.webp":
						part.set_surface_override_material(i,materials.metal)
					elif cloth == "scales.webp":
						part.set_surface_override_material(i,materials.skin)
				elif source is StandardMaterial3D and source.emission_enabled:
					part.set_surface_override_material(i,materials.eye)
		# Only the two fins have a wide span and their own animated root.
		var socket := part.get_parent() as Node3D
		if socket != body and part.mesh.get_aabb().size.x > 1.:
			_pin(part,"FinFiligree",kit.left if socket.position.x < 0. else kit.right)
	_pin(body,"BrowAndMantle",kit.brow)

static func _pin(parent: Node3D, title: String, mesh: ArrayMesh) -> void:
	var item := MeshInstance3D.new()
	item.name = title
	item.mesh = mesh
	item.extra_cull_margin = .22
	parent.add_child(item)

func _enamel(finish: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://code/mount_enamel.gdshader")
	mat.set_shader_parameter("ivory",finish == -1)
	mat.set_shader_parameter("deep",deep)
	mat.set_shader_parameter("finish",finish)
	mat.set_shader_parameter("hide",preload("res://art/scales.webp"))
	mat.set_shader_parameter("relief",preload("res://art/scales_normal.png"))
	mat.set_shader_parameter("graving",preload("res://art/etching.webp"))
	return mat

func _veil(stream: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://code/mount_filaments.gdshader")
	mat.set_shader_parameter("ivory",species == IVORY)
	mat.set_shader_parameter("deep",deep)
	mat.set_shader_parameter("pennant",stream)
	mat.set_shader_parameter("silk",preload("res://art/membrane.webp"))
	return mat

func _forge(mount: int, style: int) -> Dictionary:
	species = mount
	deep = style == DEEP_CURRENT
	surfaces = {"ivory":_enamel(-1), "skin":_enamel(SCALES), "eye":_enamel(STAR),
			"metal":_enamel(ALLOY), "chased":_enamel(-2), "membrane":_veil(false), "wisps":_veil(true)}
	var kit := {"materials":surfaces}
	for piece in ["brow","left","right"]:
		metal.clear()
		metal.begin(Mesh.PRIMITIVE_TRIANGLES)
		metal.set_material(surfaces.chased)
		wisps.clear()
		wisps.begin(Mesh.PRIMITIVE_TRIANGLES)
		wisps.set_material(surfaces.wisps)
		has_wisps = false
		if piece == "brow":
			_brow()
		else:
			_fin(-1. if piece == "left" else 1.)
		metal.generate_normals()
		metal.index()
		var mesh := metal.commit()
		if has_wisps:
			wisps.generate_normals()
			wisps.index()
			wisps.commit(mesh)
		kit[piece] = mesh
	return kit

func _face(a: Vector3, b: Vector3, c: Vector3, dye: Color, finish := ALLOY) -> void:
	metal.set_uv2(Vector2(finish,0.))
	metal.set_color(dye)
	for corner in [a,b,c]:
		metal.add_vertex(corner)

# Individual ridged facets in the silverwork split the glint into a bright
# lip, a dusky hollow, and a raised central line.
func _facet(a: Vector3, b: Vector3, across: Vector3, rise: Vector3, dye: Color, finish := ALLOY) -> void:
	var peak := a.lerp(b,.39)
	var left := peak - across
	var right := peak + across
	_face(a,left,peak+rise,dye,finish)
	_face(left,b,peak+rise,dye.lightened(.14),finish)
	_face(b,right,peak+rise,dye.darkened(.21),finish)
	_face(right,a,peak+rise,dye.darkened(.33),finish)
	_face(a,right,left,LACQUER,finish)
	_face(left,right,b,LACQUER,finish)

func _wire(points: PackedVector3Array, radius: float, tint: Color, finish := ALLOY) -> void:
	var last := PackedVector3Array()
	var across := Vector3.RIGHT
	for i in points.size():
		var tangent := points[maxi(i-1,0)].direction_to(points[mini(i+1,points.size()-1)])
		if absf(across.dot(tangent))>.97:
			across = Vector3.UP if absf(tangent.y) < .92 else Vector3.BACK
		across = across.slide(tangent).normalized()
		var up := tangent.cross(across)
		var row := PackedVector3Array()
		for j in 6:
			var a := j * TAU / 6.
			row.append(points[i]+(across*cos(a)+up*sin(a))*radius)
		if i>0:
			for j in 6:
				var k := (j+1)%6
				_face(last[j],row[j],row[k],tint,finish)
				_face(last[j],row[k],last[k],tint,finish)
		last = row

func _arc(origin: Vector3, x: Vector3, y: Vector3, width: float, tint: Color, extent := TAU, start := .0) -> void:
	var path := PackedVector3Array()
	for i in 29:
		var theta := start + extent*float(i)/28.
		path.append(origin + x*cos(theta) + y*sin(theta))
	_wire(path,width,tint)

func _rose(center: Vector3, up: Vector3, across: Vector3, radius: float) -> void:
	var axis := across.cross(up).normalized()
	var p := center + axis*radius*.13
	var x := across*radius
	var y := up*radius
	_arc(center,x*.83,y*.83,radius*.14,INLAY)
	_arc(p,x*.78,y*.78,radius*.072,RAISED)
	_arc(p,x*.52,y*.52,radius*.048,BURNISHED)
	for i in 8:
		var a := i*TAU/8.
		var spoke := x*cos(a)+y*sin(a)
		var side := spoke.cross(axis)
		var reach := 1.27 if i%2==0 else .76
		_facet(p+spoke*.15,p+spoke*reach,side*.116,axis*radius*.14,RAISED)
		_facet(p+axis*radius*.4,p+spoke*.36,side*.092,axis*radius*.09,RAISED,STAR)

func _stream(root: Vector3, side: float, reach: float, rise: float) -> void:
	has_wisps = true
	var seed := side*rise*4.
	wisps.set_uv2(Vector2(seed,0.))
	for i in 22:
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			var t := (float(i)+corner.y)/22.
			var drift := Vector3(side*t*(.24+.16*sin(5.*t)),rise*t+.11*sin(5.*t),-reach*t)
			var width := .085*(.33 + sin(PI*t))*(1.-t*.78)
			var twist := Vector3(side*cos(t*4.3),sin(t*4.3),0.)
			wisps.set_uv(Vector2(corner.x,t))
			wisps.add_vertex(root + drift + (corner.x-.5)*twist*width)

func _brow() -> void:
	# The crest nestles into the sloping plane between eye and crown.
	var center: Vector3 = [Vector3(0,2.38,1.66),Vector3(0,1.162,.625),Vector3(0,2.05,1.235)][species]
	var pitch := Vector3(0,.51,-.86).normalized()
	var normal := Vector3.RIGHT.cross(pitch)
	var width := .31 if species == MANTA else .24
	if deep:
		# Overlapping, veined plates trace the cephalic ridge of the ray
		# or the nasal bridge of the two drakes.
		for i in 4:
			var p := center + pitch*(.14-.093*i) - normal*(.032*i)
			var half := width*(.74-.13*i)
			_facet(p+pitch*.134,p-pitch*.19,Vector3.RIGHT*half,normal*.075,LACQUER)
			_facet(p+normal*.075,p+normal*.017-pitch*.14,Vector3.RIGHT*half*.23,normal*.03,RAISED,NACRE)
	else:
		_rose(center,pitch,Vector3.RIGHT,width*.76)
		# The thin setting holds a crescent of silver above the forehead.
		var high := center + pitch*.192 + normal*.028
		_arc(high,Vector3.RIGHT*width,pitch*width,.024,RAISED,PI*1.25,PI*.875)
		_arc(high+pitch*.071,Vector3.RIGHT*width*.96,pitch*width,.011,BURNISHED,PI,PI)
	for side: float in [-1.,1.]:
		var shoulder: Vector3 = [Vector3(side*.472,1.27,.62),Vector3(side*.435,1.125,.242),Vector3(side*.52,1.18,.46)][species]
		var radial := Vector3(side*.86,.40,.32).normalized()
		var broad := Vector3.UP.cross(radial).normalized()
		var up := radial.cross(broad)
		_rose(shoulder,up,broad,.16 if species == MANTA else .213)
		var pin := center + Vector3.RIGHT*side*width*.65
		var fillet := PackedVector3Array()
		for i in 19:
			var t := float(i)/18.
			var bridge := pin.lerp(shoulder,t)
			bridge.x += side*.103*sin(PI*t)
			bridge.y -= .107*sin(PI*t)
			fillet.append(bridge)
		_wire(fillet,.022,BURNISHED)
		var horn := pin+Vector3(side*.25,.24,-.24)
		_facet(pin,horn,Vector3(.028*side,-.052,.008),normal*.033,RAISED)
		if deep:
			_stream(horn,side,1.13,-.27)
			_stream(shoulder,side,1.57,-.44)
		else:
			_facet(horn-Vector3.UP*.062,horn+Vector3.UP*.054,Vector3.RIGHT*.029,Vector3.BACK*.035,RAISED,STAR)

func _fin(side: float) -> void:
	# Working in each wing mesh's local space also follows the Drake's
	# folded wing offset and the two independent beats of the Veil Manta.
	var pin: Vector3 = [Vector3(side*1.04,1.42,.09),Vector3(side*.647,.036,.646), Vector3(side*.55,.08,.28)][species]
	var tip: Vector3 = [Vector3(side*3.12,1.69,-1.07),Vector3(side*1.944,.409,-.404),Vector3(side*1.17,.145,-.31)][species]
	var radius: float = [.237,.194,.155][species]
	var reach: float = [1.01,.70,.48][species]
	var mount := pin + Vector3.UP*.075
	var up := Vector3(0,.41,-.912).normalized()
	_rose(mount,up,Vector3.RIGHT,radius)
	var edge := PackedVector3Array()
	var ribs := 6 if deep else 8
	for i in ribs+1:
		var t := float(i)/ribs
		var p := pin.lerp(tip,t)
		var arch := .16 if species == IVORY else .025
		if species==IVORY:
			var bend:=Vector3(.30*side,.48,.41)
			p=pin.bezier_interpolate(pin.lerp(tip,.28)+bend,pin.lerp(tip,.79)+bend*.70,tip,t)
			arch=0.
		elif species==MANTA:
			# Lay both ceremonial clasps on the ray's actual leading cartilage.
			p=preload("res://code/veil_manta.gd").span(side,lerpf(.32,.88,t),0.)
			arch=0.
		p.y += .028 + arch*sin(t*PI)
		edge.append(p)
		if i == 0: continue
		var length := reach*(.47+.48*sin(t*PI))
		var root := p+Vector3.UP*.013
		if deep:
			var point := root + Vector3(side*.24,length*.42,-length)
			_facet(root,point,Vector3(side*.103,.034,.013),Vector3.UP*.095,LACQUER)
			_facet(root+Vector3.UP*.035,point+Vector3.UP*.01,Vector3.RIGHT*.033,Vector3.UP*.091,RAISED,NACRE)
			if i%2==0:
				_stream(point,side,.75+length*.54,-.22+.25*t)
		else:
			var point := root + Vector3(side*.09,length*.163,-length)
			_facet(root,point,Vector3(side*.092,.016,.018),Vector3.UP*.074,BURNISHED)
			_facet(root+Vector3.UP*.017,point+Vector3.UP*.008,Vector3.RIGHT*.031,Vector3.UP*.071,RAISED)
			_facet(point+Vector3.BACK*.106,point,Vector3.RIGHT*.020,Vector3.UP*.027,RAISED,STAR)
	_wire(edge,.026,BURNISHED)
	if species==MANTA:
		var line:=PackedVector3Array()
		for i in 41:
			var t:=i*.025
			var q:=preload("res://code/veil_manta.gd").span(side,lerpf(.32,.88,t),0.)
			var crest:=q+Vector3(.008*side,.059,.009+.019*sin(t*TAU*ribs))
			line.append(crest)
			if i%5==2:
				_facet(crest-Vector3.RIGHT*.041,crest+Vector3.RIGHT*.041,Vector3.BACK*.024,Vector3.UP*.021,RAISED,NACRE)
		_wire(line,.008,RAISED)
	if not deep:
		var halo := mount + Vector3.UP*.02
		_arc(halo,Vector3.RIGHT*radius*1.4,up*radius*1.4,.016,RAISED,1.62*PI,.2*PI)
