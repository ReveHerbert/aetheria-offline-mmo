extends Node3D

# Seaworn basalt with a singular walkable plane. The outer colonnade is
# made from the same section as the outcrops breaking the water.
const RIM := Vector2(11.71,7.)
const UP := Vector3.UP
const AXIS := Vector3.RIGHT
const SEA := Vector3.BACK
static var _shelf: ArrayMesh
static var _reefs: ArrayMesh
static var _drift: ArrayMesh
static var _stone: ShaderMaterial
static var _cover := {}
var _random := RandomNumberGenerator.new()
var _batch: SurfaceTool
var _camera: Camera3D
var _wizard: Node3D
var _columns: Array[MeshInstance3D] = []
var _radius := .91

func build(game, pillars: Array, radius: float, map_id:=0, stretch:=1., breadth:=1.) -> void:
	_camera=game.world.camera
	_wizard=game.player
	_radius=radius
	if _stone==null:
		_stone=ShaderMaterial.new()
		_stone.shader=preload("res://code/arena_basalt.gdshader")
		_stone.set_shader_parameter("slate",preload("res://art/slate.webp"))
		_stone.set_shader_parameter("erosion",preload("res://art/ossuary_limestone.webp"))
		_stone.set_shader_parameter("relief",preload("res://art/ossuary_limestone_normal.png"))
	if _shelf==null:
		_begin(70421)
		_jointed_bed()
		_shelf=_finish()
		_begin(18942)
		_margin()
		_reefs=_finish()
		_drift=_wind()
	var scale_xz:=Vector3(breadth,1.,stretch)
	_place("Shore",_shelf).scale=scale_xz
	_place("DrownedRibs",_reefs).scale=scale_xz
	# Only the fixed shoreline should retract the camera. The outcrops
	# already fade at eye level, leaving their collision footprint in view.
	game.world.frame_stage(self)
	preload("res://code/brine_fern.gd").new().isle(self,pillars,radius,breadth,stretch)
	if map_id>0:preload("res://code/arena_horizon.gd").build(self,map_id)
	var air:=_place("Spindrift",_drift)
	air.scale=scale_xz
	air.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.extra_cull_margin=.32
	for i in pillars.size():
		var key:=Vector3i(map_id,i,roundi(radius*1000.))
		if not _cover.has(key):
			_begin(33811+i*181)
			preload("res://code/arena_spires.gd").build(self,map_id,i,radius)
			_cover[key]=_finish()
		var rock:=_place("Oathstone%d"%i,_cover[key])
		rock.position=pillars[i]
		_columns.append(rock)
	# Pools of glacial light are kept outside the traversable area.
	for pt in [Vector3(-6.,.12,-7.8),Vector3(8.7,.3,-6.8),Vector3(-10.,.15,4.2)]:
		var lamp:=OmniLight3D.new()
		lamp.position=pt*scale_xz
		lamp.light_color=Color("#67cdbc")
		lamp.light_energy=2.18
		lamp.omni_range=5.1
		lamp.omni_attenuation=1.65
		lamp.light_volumetric_fog_energy=.52
		add_child(lamp)

func _process(_delta: float) -> void:
	if not is_instance_valid(_wizard) or not is_instance_valid(_camera):return
	for stone in _columns:
		stone.set_instance_shader_parameter("sight",_sight(stone.global_position,_wizard.global_position,_camera.global_position))

func _sight(rock:Vector3,foot:Vector3,eye:Vector3) -> float:
	# Measure the finite shoulder-to-lens segment. A rock beyond the
	# camera or between the wizard and an opponent must stay solid.
	var offset:=(rock-foot).slide(UP)
	var back:=_camera.global_basis.z.slide(UP).normalized()
	var behind:=back.dot(offset)
	if behind<=0.:return 1.
	var ray:=(eye-foot).slide(UP)
	var t:=clampf(offset.dot(ray)/maxf(.001,ray.length_squared()),0.,1.)
	var width:=offset.distance_to(ray*t)
	var cover:=smoothstep(.0,.35,behind)*(1.-smoothstep(_radius+.10,_radius+.47,width))
	var low:=lerpf(foot.y+1.,eye.y,t)
	low-=absf(eye.y-foot.y-1.)*_radius/maxf(.1,ray.length())
	cover*=1.-smoothstep(2.6,2.98,low)
	return 1.-.92*cover

func _place(title: String, geometry: ArrayMesh) -> MeshInstance3D:
	var scene:=MeshInstance3D.new()
	scene.name=title
	scene.mesh=geometry
	add_child(scene)
	return scene

func _begin(seed_value: int) -> void:
	_random.seed=seed_value
	_batch=SurfaceTool.new()
	_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	_batch.set_material(_stone)
	_batch.set_smooth_group(-1)

func _finish() -> ArrayMesh:
	_batch.generate_normals()
	_batch.index()
	var geometry:=_batch.commit()
	_batch=null
	return geometry

func _range(a: float,b: float) -> float:
	return _random.randf_range(a,b)

func _dye(variation: float, shade: float, pearl := 0., glint := 0.) -> void:
	_batch.set_uv(Vector2(variation,shade))
	_batch.set_uv2(Vector2(pearl,glint))

func _face(a: Vector3,b: Vector3,c: Vector3) -> void:
	_batch.add_vertex(a)
	_batch.add_vertex(b)
	_batch.add_vertex(c)

func _join(first: PackedVector3Array,second: PackedVector3Array) -> void:
	for i in first.size():
		var j:=(i+1)%first.size()
		_face(first[i],first[j],second[i])
		_face(second[i],first[j],second[j])

func _cap(ring: PackedVector3Array, point: Vector3) -> void:
	for i in ring.size():
		_face(point,ring[i],ring[(i+1)%ring.size()])

# Intersect the perimeter with each perpendicular bisector, never moving
# the seed. Worn bevels of adjacent columns meet at a hairline seam.
func _cut(poly: PackedVector2Array, axis: Vector2, distance: float) -> PackedVector2Array:
	var out:=PackedVector2Array()
	var a:=poly[poly.size()-1]
	var sa:=a.dot(axis)-distance
	for b in poly:
		var sb:=b.dot(axis)-distance
		if (sa>0.)!=(sb>0.):out.append(a.lerp(b,sa/(sa-sb)))
		if sb<=0.:out.append(b)
		sa=sb
		a=b
	return out

func _jointed_bed() -> void:
	var perimeter:=PackedVector2Array()
	var foundation:=PackedVector3Array()
	var foot:=PackedVector3Array()
	for i in 102:
		var angle:=TAU*i/102.
		var axis:=Vector2.from_angle(angle)
		var p:=axis*(RIM+Vector2.ONE*_range(-.10,.10))
		perimeter.append(p)
		foundation.append(Vector3(p.x,-.083,p.y))
		foot.append(Vector3(p.x,-1.92,p.y)*.965)
	_dye(.15,.16)
	_cap(foundation,UP*-.083)
	_join(foot,foundation)
	var seeds:=PackedVector2Array()
	for i in 740:
		var angle:=_range(0.,TAU)
		var r:=sqrt(_random.randf())
		var p:=Vector2.from_angle(angle)*(RIM-Vector2(.16,.16))*r
		var gap:=lerpf(1.16,.60,smoothstep(.54,.975,r))
		var clear:=true
		for other in seeds:
			if p.distance_squared_to(other)<gap*gap:
				clear=false
				break
		if clear:seeds.append(p)
	for point in seeds:
		var poly:=perimeter
		for other in seeds:
			if point==other or point.distance_squared_to(other)>19.:continue
			var axis:=other-point
			poly=_cut(poly,axis,(point+other).dot(axis)*.5)
			if poly.size()<3:break
		if poly.size()<3:continue
		var grain:=_random.randf()
		var top:=_range(-.011,.008)
		var prior:=PackedVector3Array()
		for section:Vector3 in [Vector3(.992,-.40,.26),Vector3(.993,-.042,.49),
				Vector3(.979,-.014,.73),Vector3(.943,0.,.92)]:
			var row:=PackedVector3Array()
			for vertex in poly:
				var p:=point.lerp(vertex,section.x)
				row.append(Vector3(p.x,top+section.y,p.y))
			_dye(grain,section.z)
			if not prior.is_empty():_join(prior,row)
			prior=row
		_dye(grain,1.)
		_cap(prior,Vector3(point.x,top+.001,point.y))

# A rock is an eroded six-sided prism. Its horizontal bedding and sloped
# upper break continue round all six faces, even on the smallest shards.
func _rock(base: Vector3, width: float, height: float, slope: Vector3, nacre:=.0) -> void:
	var cuts:=PackedVector3Array()
	var offset:=_range(0.,TAU)
	var seed_value:=_random.randf()
	var rake:=_range(.19,.62)
	for i in 6:
		var a:=offset+i*TAU/6.+_range(-.105,.105)
		cuts.append(Vector3(cos(a),rake*sin(a+.5)+_range(-.12,.12),sin(a))*_range(.82,1.)*width)
	var last:=PackedVector3Array()
	for lift:float in [0.,.48,.85,.96,1.]:
		var radius:=1.-.12*lift-.17*smoothstep(.93,1.,lift)
		var row:=PackedVector3Array()
		for point in cuts:
			var p:=point*radius
			p.y=clampf(point.y,-height*.20,height*.17)*lift
			row.append(base+slope*lift+p+UP*(height*lift))
		if not last.is_empty():
			var rim:float=smoothstep(.91,1.,lift)
			_dye(seed_value,.68+.28*rim,nacre+.055*rim,.0)
			_join(last,row)
		last=row
	_dye(seed_value,.98,nacre+.08)
	_cap(last,base+slope+UP*height)

func _scree(radius: float, side: float) -> void:
	var lean:=AXIS*(side*.13)
	_rock(-UP*.18,radius*.80,2.39,lean)
	for i in 8:
		var a:=i*TAU/8.+.26
		var vector:=Vector3(cos(a),0.,sin(a))
		var height:=1.52+.64*cos(a+side*1.17)+_range(-.17,.17)
		_rock(vector*(radius*.58)-UP*.12,radius*.44,height+.12,lean*.71-vector*.09)
		if i%2==0:
			_rock(vector*radius*.80-UP*.08,radius*.25,height*.31,lean*.13)
	# Salt has grown into thin seams between the slabs. Only these veins
	# glint through the basalt, preserving the silhouette from a distance.
	for i in 4:
		var angle:=.32+i*1.54
		var vein:=PackedVector3Array()
		for j in 17:
			var t:=j/16.
			var a:=angle+.27*sin(t*4.6)+t*.19
			var r:=radius*(.86-.33*t)
			vein.append(Vector3(cos(a)*r,.23+1.93*t,sin(a)*r)+lean*t)
		_filament(vein,.023,.82,1.)

func _filament(line: PackedVector3Array, width: float, silver: float, glow: float) -> void:
	var axis:=SEA
	var prior:=PackedVector3Array()
	var n:=line.size()
	for i in n:
		var tangent:=line[maxi(0,i-1)].direction_to(line[mini(i+1,n-1)])
		if absf(axis.dot(tangent))>.97:axis=AXIS if absf(tangent.x)<.8 else UP
		axis=axis.slide(tangent).normalized()
		var second:=tangent.cross(axis)
		var row:=PackedVector3Array()
		for j in 5:
			var a:=TAU*j/5.
			row.append(line[i]+width*(cos(a)*axis+sin(a)*second))
		_dye(.45,.91,silver,glow)
		if i>0:_join(prior,row)
		prior=row

# Fossil ribs bend out of the distant reef. Their eroded nacre is exposed
# in alternating ridges, one end split open high above the tide.
func _rib(heel: Vector3, swing: Vector3, lean: float, height: float, width: float) -> void:
	var outward:=swing.normalized()
	var front:=UP.cross(outward)
	var last:=PackedVector3Array()
	var line:=PackedVector3Array()
	var seed_value:=_random.randf()
	var split:=_range(0.,TAU)
	var crown:=heel
	for i in 23:
		var t:=i/22.
		var center:=heel+UP*(height*sin(t*1.52))+swing*(t*t*1.58-.58*t)+front*lean*sin(2.6*t)
		var along:=(UP*(1.52*height*cos(t*1.52))+swing*(3.16*t-.58)+front*(lean*2.6*cos(2.6*t))).normalized()
		var normal:=front.cross(along).normalized()
		var wide:=along.cross(normal).normalized()
		var size:=width*(1.02-.57*t-.27*t*t)*(1.+.037*cos(51.*t))
		var row:=PackedVector3Array()
		for j in 12:
			var angle:=j*TAU/12.
			var ridge:=1.+.16*cos(angle*4.)+.032*sin(angle*3.+t*9.)
			var offset:=normal*(size*cos(angle))+wide*(.72*size*sin(angle))
			row.append(center+offset*ridge+along*(height*.023*sin(angle*3.+split)*pow(t,9.)))
		if i>0:
			_dye(seed_value,.88,.17+.28*t)
			_join(last,row)
		last=row
		line.append(center+normal*size*1.15)
		crown=center
	_dye(seed_value,.98,.79,.72)
	_cap(last,crown)
	_filament(line,width*.042,.92,.78)
	# Pieces of the tip still hang along the old sweep.
	for j in 3:
		var at:=crown+outward*(.42+.44*j)+front*_range(-.34,.34)+UP*_range(-.09,.27)
		_rock(at,width*_range(.12,.22),width*.27,outward*width*.36,.51)

func _margin() -> void:
	# Leave the near lip low enough that no fighter is hidden at the rim.
	for i in 160:
		var angle:=TAU*i/160.+_range(-.01,.01)
		var v:=Vector3(cos(angle),0,sin(angle))
		var shore:=Vector3(v.x*RIM.x,0.,v.z*RIM.y)
		var broken:=_range(.10,.56)
		var heel:=shore+v*broken-UP*1.86
		var amount:=.21*sin(angle*8.)+.16*sin(angle*19.)
		var h:=1.52+amount+_range(-.26,.34)-.36*maxf(0.,v.z)
		_rock(heel,_range(.23,.48),h,v*.12)
		if i%2==0:
			_rock(heel+v*_range(.53,1.59),_range(.25,.68),h*_range(.27,.79),v*.29)
	# A broken horizon, clustered round the exposed roots of the ribs.
	for i in 48:
		var px:=_range(-21.,21.)
		var at:=Vector3(px,-2.36,_range(-17.,-11.9))
		var heel:=.45+.84*pow(sin(.54*px),2.)
		for j in 5:
			var low:=at+Vector3(_range(-1.1,1.15),0.,_range(-.67,.67))
			_rock(low,_range(.36,1.02),_range(1.3,4.7)*heel,Vector3(_range(-.47,.38),0.,-.59))
	for side:float in [-1.,1.]:
		for i in 6:
			var t:=i/5.
			var foot:=Vector3(side*(4.7+9.2*t),-1.95,-10.65+3.7*t*t+_range(-.44,.22))
			var span:=Vector3(-side*_range(1.25,2.4),0.,_range(-.37,.68))
			var length:=3.74+3.34*sin(t*2.46)+_range(-.46,1.17)
			_rib(foot,span,_range(-.44,.28),length,_range(.45,.79))
		for j in 19:
			var heel:=Vector3(side*_range(13.9,17.1),-2.14,_range(-10.,5.))
			var rise:=_range(2.,5.7)-maxf(0.,heel.z)*.43
			_rock(heel,_range(.38,1.),rise,Vector3(-side*.65,.0,-.8))

func _wind() -> ArrayMesh:
	var field:=FastNoiseLite.new()
	field.seed=913
	field.frequency=.036
	field.fractal_octaves=4
	var texture:=field.get_seamless_image(192,192)
	texture.generate_mipmaps()
	var mist:=ShaderMaterial.new()
	mist.shader=preload("res://code/arena_drift.gdshader")
	mist.set_shader_parameter("currents",ImageTexture.create_from_image(texture))
	var strips:=SurfaceTool.new()
	strips.begin(Mesh.PRIMITIVE_TRIANGLES)
	strips.set_material(mist)
	var point:=0
	for i in 32:
		var center:=Vector3(_range(-17.,17.),_range(-1.12,2.42),_range(-16.,-8.8))
		var size:=_range(1.8,5.7)
		var reach:=_range(8.,23.)
		if i<8:
			center=Vector3(_range(-12.,12.),_range(-1.,-.66),_range(7.5,10.))
			size*=.55
		for j in 27:
			var t:=j/26.
			var p:=center+Vector3(reach*(t-.5),.23*sin(t*7.+i),1.41*t+.45*cos(t*5.7+i))
			for edge:float in [.0,1.]:
				strips.set_uv(Vector2(t,edge))
				strips.add_vertex(p+Vector3(.0,.72,-.68)*size*(edge-.5))
			if j>0:
				for k in [point-2,point-1,point,point,point-1,point+1]:strips.add_index(k)
			point+=2
	return strips.commit()
