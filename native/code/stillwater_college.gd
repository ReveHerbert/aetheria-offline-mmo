extends Node3D
# Entirely local to the harbor. Each end of the crossing overlaps its bank.
const Bridge=preload("res://code/college_bridge.gd")
const Commons=preload("res://code/college_commons.gd")
const Plan=preload("res://code/college_plan.gd")
const WEST:=14.4
const EAST:=29.4
const COURT:=Plan.COURT
const QUAY:=Vector3(12.1,0.,2.8)
const RADIUS:=Plan.RADIUS
const SHELL:=Color("#a69d87")
const SILVER:=Color("#d4ddd9")
const FOLD:=Color("#685f52")
const NIGHT:=Color("#1d2626")
const SILL:=Color("#47463e")
const LAMP:=Color("#ffeaca")
const GLASS:=Color("#8fd8cf")
const PEARL:=Vector3(-5.79,4.24,-6.97)
static var campus:ArrayMesh
static var paving:ArrayMesh
var tool:SurfaceTool
var ocean:MeshInstance3D
var clock:=.0

static func reader(id:int) -> Vector3:
	return COURT+(Commons.WEST if id==4 else Commons.EAST)+Vector3.BACK*1.9

static func shore(p:Vector3) -> Vector3:
	var z:=Bridge.center(p.x)
	if p.x<EAST:
		return Vector3(p.x,0,clampf(p.z,z-2.45,z+2.45))
	var d:=Vector3(p.x-COURT.x,0.,p.z-COURT.z)
	var edge:=COURT+d.limit_length(RADIUS)
	# Points beyond the western edge of the disc meet the bridge mouth.
	if edge.x<EAST:return Vector3(EAST,0.,clampf(p.z,.55,5.45))
	return edge

static func steer(at:Vector3,target:Vector3) -> Vector3:
	# Aim across the bank before steering for the final click. The bridge
	# curve is shallow enough to cross in a single chord along its middle.
	if absf(target.x-at.x)<3.1 and minf(target.z,at.z)>=.58 and maxf(target.z,at.z)<=5.45:
		return target
	if target.x>WEST and at.x<WEST-.18:
		if absf(at.z-3.)>1.21:return Vector3(WEST-.08,0.,3.)
	if target.x<EAST and at.x>EAST+.18:
		if absf(at.z-3.)>1.21:return Vector3(EAST+.08,0.,3.)
	if target.x>EAST and at.x<EAST-.18 and absf(target.z-3.)>1.12:
		return Vector3(EAST+.14,0.,3.)
	if target.x<WEST and at.x>WEST+.18 and absf(target.z-3.)>1.12:
		return Vector3(WEST-.14,0.,3.)
	return target

func _ready() -> void:
	name="StillwaterCollege"
	position=COURT
	if not paving:paving=_court()
	var floor_mesh:=MeshInstance3D.new()
	floor_mesh.name="MoonstoneCourt"
	floor_mesh.mesh=paving
	add_child(floor_mesh)
	var archive:=Node3D.new()
	archive.name="HighArchive"
	archive.position=Plan.ARCHIVE
	archive.scale=Plan.SCALE
	add_child(archive)
	if not campus:campus=_carve()
	var place:=MeshInstance3D.new()
	place.name="SevenGalleries"
	place.mesh=campus
	archive.add_child(place)
	var bridge:=Bridge.new()
	bridge.position=-COURT
	bridge.name="Crossing"
	add_child(bridge)
	add_child(preload("res://code/college_horizon.gd").new())
	# The portal and distant arcade are outside the college's walkable disc.
	for label in ["vesper_horizon","vesper_portal"]:
		var stone:=MeshInstance3D.new()
		stone.name="LanternDrums" if label=="vesper_horizon" else "ScallopFront"
		stone.mesh=load("res://art/"+label+".res")
		if label=="vesper_horizon":stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stone)
	for hand:float in [-1.,1.]:
		var oil:=OmniLight3D.new()
		oil.position=Vector3(hand*6.37,3.04,-15.99)
		oil.light_color=Color("#ffb96b")
		oil.light_energy=4.3
		oil.omni_range=7.6
		oil.light_specular=.7
		oil.light_volumetric_fog_energy=.19
		add_child(oil)
	archive.add_child(preload("res://code/stillwater_spires.gd").new())
	add_child(preload("res://code/college_lake.gd").new())
	archive.add_child(preload("res://code/college_gardens.gd").new())
	add_child(preload("res://code/college_grove.gd").new())
	add_child(Commons.new())
	ocean=MeshInstance3D.new()
	ocean.name="TheSeaAbove"
	var lens:=SphereMesh.new()
	lens.radius=1.28
	lens.height=2.56
	lens.radial_segments=56
	lens.rings=30
	ocean.mesh=lens
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://code/stillwater_pearl.gdshader")
	glass.set_shader_parameter("sea",preload("res://art/membrane.webp"))
	glass.set_shader_parameter("mist",preload("res://art/ossuary_limestone.webp"))
	ocean.material_override=glass
	ocean.position=PEARL
	archive.add_child(ocean)
	for at:Vector3 in [Plan.ARCHIVE+PEARL*Plan.SCALE,Plan.ARCHIVE+Vector3(0.,2.17,-7.5)*Plan.SCALE,Commons.WEST+Vector3.UP*1.51,Commons.EAST+Vector3.UP*1.51]:
		var light:=OmniLight3D.new()
		light.position=at
		light.light_color=LAMP if is_zero_approx(at.x) or is_equal_approx(at.x,Commons.WEST.x) else GLASS
		light.light_energy=2.2 if at.y>3. else .71
		light.omni_range=11.5 if at.y>3. else 3.8
		light.light_volumetric_fog_energy=.22
		add_child(light)

func _process(dt:float) -> void:
	clock+=dt
	ocean.position.y=PEARL.y+.082*sin(clock*.78)

# A single indexed mesh carries masonry, blades, inlay and illuminated windows.
func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,glaze:=.0,lit:=.0,terrace:=false) -> void:
	tool.set_color(tint.srgb_to_linear())
	tool.set_uv2(Vector2(float(terrace),0.))
	tool.set_uv(Vector2(glaze,lit))
	for p:Vector3 in [a,b,c,a,c,d]:tool.add_vertex(p)

func _curve(path:PackedVector3Array,widths:PackedFloat32Array,depth:float,tint:Color,glaze:=.84,sides:=10,axis:=Vector3.BACK,lit:=.0) -> void:
	var last:=PackedVector3Array()
	var back:=axis
	for i in path.size():
		var tangent:=path[maxi(i-1,0)].direction_to(path[mini(i+1,path.size()-1)])
		back=back.slide(tangent).normalized()
		var lateral:=back.cross(tangent)
		var ring:=PackedVector3Array()
		for j in sides:
			var a:=j*TAU/sides
			ring.append(path[i]+(lateral*cos(a)+back*depth*sin(a))*widths[i])
		if i:
			for j in sides:
				var k:=(j+1)%sides
				_quad(last[j],last[k],ring[k],ring[j],tint.lightened(.047*cos(TAU*j/sides)),glaze,lit)
		last=ring

func _arc(origin:Vector3,wide:float,high:float,gauge:float,tint:Color,lit:=.0,legs:=.0) -> void:
	var trace:=PackedVector3Array()
	var radii:=PackedFloat32Array()
	if legs>.0:
		trace.append(origin+Vector3(wide,-legs,0.))
		radii.append(gauge*1.28)
	for i in 17:
		var a:=i*PI/16.
		trace.append(origin+Vector3(wide*cos(a),high*sin(a),0.))
		radii.append(gauge*(1.+.33*cos(2.*a)))
	if legs>.0:
		trace.append(origin+Vector3(-wide,-legs,0.))
		radii.append(gauge*1.28)
	_curve(trace,radii,1.34,tint,.78,7,Vector3.BACK,lit)

func _court() -> ArrayMesh:
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new()
	rng.seed=562
	# Staggered courses have unequal facet counts. Give their hairline
	# gaps a continuous dark mortar bed instead of a view into the sea.
	var bed:=Vector3.DOWN*.008
	for i in 189:
		var a:=i*TAU/189.
		var b:=(i+1)*TAU/189.
		var u:=bed+Vector3(cos(a),0.,sin(a))*18.62
		var v:=bed+Vector3(cos(b),0.,sin(b))*18.62
		tool.set_color(NIGHT.srgb_to_linear())
		tool.set_uv2(Vector2.ZERO)
		tool.set_uv(Vector2(.17,0.))
		for p:Vector3 in [bed,v,u]:tool.add_vertex(p)
	for ring in 21:
		var inner:=ring*(Plan.TERRACE/21.)
		var outer:=inner+Plan.TERRACE/21.
		var n:=maxi(20,(ring+1)*9)
		for j in n:
			var a:=(j+.37*(ring%2))*TAU/n
			var b:=a+TAU/n
			var u:=Vector3(cos(a),0.,sin(a))
			var v:=Vector3(cos(b),0.,sin(b))
			var shade:=SILL.lightened(rng.randf_range(-.076,.063))
			_quad(u*inner,v*inner,v*outer,u*outer,shade,.44,.0,true)
			if ring in [0,4,8,10,14,17,20] and rng.randf()>.065:
				var line:=Color("#7f9b99") if ring in [0,8,14,20] else Color("#ac9c7d")
				var rim:=.026+rng.randf()*.034
				var rise:=Vector3.UP*.008
				_quad(u*outer+rise,v*outer+rise,v*(outer-rim)+rise,u*(outer-rim)+rise,line,.73)
			if ring==20:
				for band in 4:
					var height:=PackedFloat32Array([0.,-.25,-.53,-1.13,-3.3])
					var radii:=PackedFloat32Array([outer,outer+.11,outer-.16,outer-.21,outer-1.6])
					var y:=Vector3.UP*height[band]
					var z:=Vector3.UP*height[band+1]
					_quad(u*radii[band]+y,v*radii[band]+y,v*radii[band+1]+z,u*radii[band+1]+z,SHELL if band==0 else NIGHT,.42)
	# Tidal arcs radiate through the reading court. Leave the path open.
	for ray in 7:
		var a:=ray*TAU/7.
		var before:=Vector3.ZERO
		var edge:=Vector3.ZERO
		for j in 31:
			var t:=j/30.
			var angle:=a+1.14*t-.16*sin(PI*t)
			var u:=Vector3(cos(angle),0,sin(angle))
			var r:=2.17+2.93*t
			var y:=Vector3.UP*.013
			var p:=u*r+y
			var q:=u*(r+.041+.032*sin(PI*t))+y
			if j and j%13!=0:_quad(before,p,q,edge,Color("#867c63"),.63)
			before=p
			edge=q
	# Seven long inlaid sails lead out from the old compass. The lanterns
	# sit on the projecting stone lip, clear of the landing and both roads.
	for i in 7:
		var bearing:=(i+.25)*TAU/7.
		for side:float in [-1.,1.]:
			var trace:=PackedVector3Array()
			var widths:=PackedFloat32Array()
			for j in 35:
				var t:=j/34.
				var angle:=bearing+.37*t+side*.095*sin(PI*t)
				trace.append(Vector3(cos(angle),0.,sin(angle))*(9.22+6.85*t)+Vector3.UP*.009)
				widths.append(.012+.043*sin(PI*t))
			_curve(trace,widths,.105,GLASS if side>0. else Color("#c1a577"),.72,5,Vector3.UP,.085)
	for i in 36:
		var a:=i*TAU/36.
		var p:=Vector3(cos(a),0,sin(a))*18.76
		if absf(p.z)<3.8 or p.z< -13. or (p.x>13. and absf(p.z)<11.):continue
		_mass(p,[[0.,-1.6,0.,.26,.26],[0.,-.45,0.,.46,.46],[0.,-.1,0.,.46,.46],[0.,.05,0.,.32,.32],[0.,.3,0.,.26,.26],[0.,.36,0.,.32,.32],[0.,.41,0.,.12,.12]],FOLD,8)
		_curve(PackedVector3Array([p+Vector3.UP*.38,p+Vector3.UP*.58,p+Vector3.UP*.84]),PackedFloat32Array([.11,.18,.011]),1.,LAMP,.76,8,Vector3.RIGHT,.87)
	tool.index()
	tool.generate_normals()
	tool.set_material(Bridge.weathered_stone(false))
	return tool.commit()

# Solid tapered stone volumes behind the openings. Horizontal strata
# interrupt the vertical galleries and give each shelf a different depth.
func _mass(origin:Vector3,rows:Array,tint:Color,n:=32) -> void:
	var last:=PackedVector3Array()
	for row in rows:
		var ring:=PackedVector3Array()
		for i in n:
			var angle:=TAU*i/n
			ring.append(origin+Vector3(row[0]+row[3]*cos(angle),row[1],row[2]+row[4]*sin(angle)))
		if not last.is_empty():
			for j in n:
				var k:=(j+1)%n
				_quad(last[j],ring[j],ring[k],last[k],tint.lightened(.043*cos(.7*j)),.43)
		last=ring

func _gallery(x:float,z:float,height:float,w:float) -> void:
	var c:=Vector3(x,0.,z-2.37)
	_mass(c,[[0.,-3.,0.,w*.69,3.8],[-.7,.1,0.,w*.65,2.52],
		[-.48,1.,0.,w*.61,2.36],[.74,height*.41,-.04,w*.59,2.34],
		[1.34,height*.64,-.17,w*.47,2.39],[1.3,height*.77,.23,w*.36,2.11],
		[.47,height*.838,.23,w*.27,1.9],[-.34,height*.9,1.47,w*.136,1.29],
		[-w*.57,height*.996,4.08,.015,.013]],SILL)
	for floor_id in int(height*.411):
		var y:=floor_id*1.77
		var t:=y/height
		var dx:=sin(PI*t)*w*.36
		var width:=w*(1.17-.52*t*t)
		var mid:=c+Vector3(dx-.53,y,.36)
		_mass(mid,[[0.,-.48,0.,width*.39,2.26],[0.,-.18,0.,width*.52,2.95],
			[0.,-.097,0.,width*.543,3.04],[0.,.019,0.,width*.53,3.],
			[0.,.03,0.,.001,.001]],FOLD,24)
		if floor_id==int(height*.411)-1:
			_mass(mid,[[0.,1.61,.0,width*.56,3.09],[.04,1.86,.0,width*.584,3.14],
				[.31,2.25,.0,width*.437,2.92],[.43,2.61,.0,width*.33,2.46],[-.75,3.48,.06,.02,.02]],FOLD,24)

func _basin() -> void:
	# Bedrock and galleries share the same waterline. The harbor remains
	# visible through the gaps between the arms of the reading court.
	_mass(Vector3(.0,0.,-17.8),[[0.,-3.,0.,20.,6.2],[0.,-1.42,0.,22.3,9.3],
		[0.,-.55,0.,21.44,9.83],[0.,-.29,0.,22.25,10.25],
		[0.,-.03,0.,21.9,10.03],[0.,-.02,0.,.001,.001]],SILL,58)
	for i in 2:
		var s:=1. if i else -1.
		var p:=Vector3(s*10.4,.0,-10.71)
		_mass(p,[[0.,-2.,.0,6.83,2.6],[0.,-.49,0.,7.14,3.4],
			[0.,-.06,0.,7.33,3.98],[0.,-.055,0.,.001,.001]],NIGHT)
		_mass(p,[[0.,1.6,-1.7,6.,2.47],[0.,2.29,-1.13,7.02,3.01],
			[0.,2.52,-1.1,7.36,3.41],[0.,2.63,-1.11,7.21,3.43],
			[0.,2.66,-1.11,.001,.001]],FOLD)
		for j in 7:
			var foot:=Vector3(s*(4.15+j*1.67),.0,-9.0-j*.48)
			_mass(foot,[[0.,-.21,0.,.44,.44],[0.,.21,0.,.45,.38],
					[0.,.36,0.,.29,.34],[0.,.9,0.,.2,.26],[0.,2.4,-.23,.32,.49]],SHELL,10)

func _blade(x:float,z:float,height:float,w:float) -> void:
	_gallery(x,z,height,w)
	var path:=PackedVector3Array()
	var ribs:=PackedFloat32Array()
	for i in 37:
		var t:=i/36.
		var p:=Vector3(x-1.2,-1.8,z).bezier_interpolate(
			Vector3(x-.18*w,height*.43,z+1.2),Vector3(x+1.62*w,height*.62,z+1.73),Vector3(x-.58*w,height,z+1.78),t)
		var radius:=.035+1.3*pow(1.-t,.75)*(.74+1.47*pow(sin(PI*t),3.))+.52*pow(sin(t*PI),.64)
		path.append(p)
		ribs.append(radius)
	_curve(path,ribs,1.32,SHELL,.88,16)
	for side:float in [-.73,.27,.87]:
		var lace:=PackedVector3Array()
		var size:=PackedFloat32Array()
		for i in path.size():
			var tangent:=path[maxi(0,i-1)].direction_to(path[mini(i+1,path.size()-1)])
			var p:=path[i]+ribs[i]*(Vector3.BACK.cross(tangent)*side+Vector3.BACK*(1.32*sqrt(1.-side*side)))
			lace.append(p)
			size.append(.013+.038*ribs[i])
		_curve(lace,size,1.,SILVER if side<.0 else GLASS,.97,5,Vector3.BACK,.2)
	# Recess the open galleries behind the wave's lip. Narrow the upper
	# levels with the arc of the shell. One luminous niche per stone bay.
	for floor_id in int(height*.411):
		var y:=floor_id*1.77
		var t:=y/height
		var dx:=sin(PI*t)*w*.36
		var c:=Vector3(x+dx-.53,y,z+.064)
		var count:=4 if t<.58 else 3
		var span:float=w*(1.14-.52*t*t)/(count*2.)
		for bay in count:
			var at:=c+Vector3((2.*bay+1.-count)*span,0.,.42-.198*absf(bay-(count-1.)*.5))
			var end:=Vector3.RIGHT*span
			var sill:=at-Vector3.UP*.1
			var top:=at+Vector3.UP*1.77
			_quad(sill-end,sill+end,top+end,top-end,FOLD,.23)
			var bright:=((floor_id*3+bay*2+int(height))%7 in [1,2,5])
			var color:Color=Color("#b2a497") if bright else GLASS
			var jamb:=at+Vector3(0.,.79,.075)
			for k in 9:
				var a:=k*PI/9.
				var b:=(k+1)*PI/9.
				var right:=jamb+Vector3(span*.84*cos(a),.77*sin(a),0)
				var left:=jamb+Vector3(span*.84*cos(b),.77*sin(b),0)
				_quad(right,left,Vector3(left.x,at.y,left.z),Vector3(right.x,at.y,right.z),NIGHT,.07,.06)
			var foot:=at+Vector3(.0,.08,.102)
			var beam:=Vector3.RIGHT*span*.61
			var topglow:=Vector3.UP*(.88 if bright else .54)
			_quad(foot-beam,foot+beam,foot+beam+topglow,foot-beam+topglow,color.darkened(.32 if bright else .76),.09,.92)
			for j in 3:
				var post:=foot+beam*(j-1.)*.71+Vector3.BACK*.015
				var cap:=post+Vector3.UP*(.57 if j==1 else .42)
				_quad(post,post+Vector3.RIGHT*.105,cap+Vector3.RIGHT*.105,cap,NIGHT,.13)
			_arc(jamb+Vector3.BACK*.12,span*.64,.49,.032,LAMP if bright else SILL,.24,.68)
			_arc(jamb+Vector3.BACK*.06,span*.94,.83,.063,SILVER,.0,.82)
			var rim:=at+Vector3.BACK*.25
			_quad(rim-end,rim+end,rim+end+Vector3.UP*.16,rim-end+Vector3.UP*.16,SHELL,.59)
			var bar:=rim+Vector3.UP*.42
			_quad(bar-end,bar+end,bar+end+Vector3.UP*.045,bar-end+Vector3.UP*.045,SILVER,.71)
			var base:=rim-Vector3.UP*.14
			_quad(rim-end,rim+end,base+end-Vector3.BACK*.34,base-end-Vector3.BACK*.34,NIGHT,.23)

func _carve() -> ArrayMesh:
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_basin()
	var heights:=[12.1,16.9,19.5,23.2,25.9,21.5,16.4]
	for i in 7:_blade(-16.5+5.52*i,-16.2-absf(i-3.)*1.19,heights[i],5.86)
	# A hollow crescent balances the miniature ocean above the library.
	var curve:=PackedVector3Array()
	var radii:=PackedFloat32Array()
	for i in 46:
		var t:=i/45.
		var a:=lerpf(1.38*PI,.498*PI,t)
		var p:=PEARL+Vector3(cos(a)*2.34,sin(a)*2.31,.43*sin(PI*t))
		p.y-=2.38*pow(1.-t,6.)
		p.x+=.85*pow(1.-t,5.)
		curve.append(p)
		radii.append(.019+(.34+.42*sin(t*PI))*pow(1.-t,.48))
	_curve(curve,radii,1.16,SHELL,.95,18)
	_curve(PackedVector3Array([curve[-1],PEARL+Vector3.UP*1.19]),PackedFloat32Array([.023,.015]),1.,SILVER,.9,6)
	# The main lecture hall is visible between the two reading tables.
	for i in 6:
		var at:=Vector3(.0,1.25,-8.93-i*1.11)
		_arc(at,3.54-i*.245,4.96-.19*i,.23-.016*i,SHELL if i%2==0 else FOLD,.0,1.61)
		_arc(at+Vector3.BACK*.24,3.4-i*.245,4.9-.19*i,.033,LAMP,.56,1.4)
		_quad(at+Vector3(-3.6,-1.28,0),at+Vector3(3.6,-1.28,0),at+Vector3(3.6,-1.28,-1.14),at+Vector3(-3.6,-1.28,-1.14),SILL,.52)
		for s:float in [-1.,1.]:
			var p:=Vector3(s*(5.+i*1.63),.64,-8.96-.52*i)
			_arc(p,.82,1.98,.135,FOLD if i%2 else SHELL,.0,1.8)
			_arc(p+Vector3.BACK*.13,.73,1.88,.028,GLASS,.37,.71)
	var material:=Bridge.weathered_stone(false)
	tool.index()
	tool.generate_normals()
	tool.set_material(material)
	return tool.commit()
