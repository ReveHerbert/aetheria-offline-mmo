extends RefCounted

# A dark bronze reliquary, fluted buttresses and a double crown of
# hammered bay leaves. Metal and glass have independent light responses.
const BRONZE:=Color("9e7040")
const LIGHT:=Color("ddb879")
const SHADE:=Color("436663")
const UP:=Vector3.UP
var tool:=SurfaceTool.new()

func _triangle(a:Vector3,b:Vector3,c:Vector3,ink:Color)->void:
	var normal:=(b-a).cross(c-a).normalized()
	for p in [a,b,c]:
		tool.set_color(ink)
		tool.set_normal(normal)
		tool.add_vertex(p)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,ink:Color)->void:
	_triangle(a,b,c,ink)
	_triangle(c,d,a,ink)

func _ray(angle:float)->Vector3:
	return Vector3(cos(angle),0,sin(angle))

func _turned(rows:Array,facets:int,ink:Color)->void:
	for i in facets:
		var ray:=_ray(TAU*i/facets)
		var adjacent:=_ray(TAU*(i+1)/facets)
		var hue:=ink.lerp(LIGHT,.23 if i%2 else .0)
		for j in range(1,rows.size()):
			var r:Vector2=rows[j-1]
			var s:Vector2=rows[j]
			_quad(r.y*ray+r.x*UP,s.y*ray+s.x*UP,s.y*adjacent+s.x*UP,r.y*adjacent+r.x*UP,hue)

func _frond(root:Vector3,tip:Vector3,out:Vector3,wide:float,ink:Color)->void:
	var axis:=root.direction_to(tip)
	var crossbar:=axis.cross(out).normalized()
	var mid:=root.lerp(tip,.39)
	var crest:=mid+out*wide*.54
	for side in [-1.,1.]:
		var edge:Vector3=mid+crossbar*wide*side
		_triangle(root,edge,crest,ink)
		_triangle(crest,edge,tip,ink.lightened(.11))
		_triangle(root,tip,edge,SHADE)

func carve(radius:float)->ArrayMesh:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_turned([Vector2(.016,.41),Vector2(.09,.38),Vector2(.12,.29),Vector2(.18,.31),
		Vector2(.24,.18),Vector2(.38,.13),Vector2(.47,.265),Vector2(.49,.26)],28,BRONZE)
	_turned([Vector2(.12,.325),Vector2(.135,.335),Vector2(.167,.319)],28,LIGHT)
	for i in 7:
		var a:=TAU*i/7.
		var dir:=_ray(a)
		var lateral:=_ray(a+PI*.5)
		_frond(UP*.16+dir*.16,UP*.72+dir*.254,dir,.108,BRONZE)
		_frond(UP*.20+dir*.30,UP*.61+dir*.41,dir,.068,LIGHT)
		var prev:=UP*.33+dir*.19
		for j in range(1,19):
			var t:=j/18.
			var draw:=_ray(a+.47*sin(PI*t))
			var next:=UP*(.33+t*1.16)+draw*(.172+.275*sin(t*PI)-.135*t)
			var spread:=.021+.019*pow(cos(PI*t),2.)
			_quad(prev-lateral*spread,prev+dir*.041,next+dir*.041,next-lateral*spread,BRONZE)
			_quad(prev+dir*.041,prev+lateral*spread,next+lateral*spread,next+dir*.041,LIGHT)
			if j in [7,10,13]:_frond(next,next+UP*.19+draw*.12,draw,.042,SHADE)
			prev=next
		_frond(prev,UP*1.88+dir*.135,dir,.051,LIGHT)
	# Foliage curls in from the true boundary. The outer edge remains
	# readable even at full zoom without a screen-space overlay.
	for i in 42:
		var a:=TAU*i/42.
		var ray:=_ray(a)
		var root:=ray*(radius-.028)+UP*.065
		var deep:=i%3==0
		_frond(root,root-ray*(.53 if deep else .19),UP,.063 if deep else .039,LIGHT)
		for side in [-1.,1.]:
			var end:=_ray(a+side*.046)*(radius-(.26 if deep else .138))+UP*.055
			_frond(root,end,UP,.065 if deep else .041,BRONZE)
	return tool.commit()

func glass()->ArrayMesh:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_turned([Vector2(.5,.015),Vector2(.863,.202),Vector2(1.034,.159),Vector2(1.39,.008)],7,Color.WHITE)
	_turned([Vector2(1.43,.055),Vector2(1.52,.087),Vector2(1.61,.012)],7,Color.WHITE)
	return tool.commit()

func raise_lamp(lamp:MeshInstance3D,metal:ArrayMesh,metalwork:Material,radius:float,colours:Array)->void:
	var cage:=MeshInstance3D.new()
	cage.mesh=metal
	cage.name="Reliquary"
	cage.material_override=metalwork
	cage.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(cage)
	var basin:=MeshInstance3D.new()
	basin.name="Tidepool"
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*radius*2.
	basin.mesh=plane
	basin.position.y=.044
	basin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://code/abbey_pool.gdshader")
	mat.set_shader_parameter("tide",Color(colours[0]))
	mat.set_shader_parameter("ember",Color(colours[1]))
	mat.set_shader_parameter("stone",preload("res://art/slate.webp"))
	mat.set_shader_parameter("foil",preload("res://art/etching.webp"))
	basin.material_override=mat
	lamp.add_child(basin)
