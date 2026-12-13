extends Node3D
const SeaRoutes=preload("res://code/sea_routes.gd")
# New play surface shared by the encounter controller, the camera and both
# input systems. The party and enemy formations stay in world coordinates.
const Form=preload("res://code/legend_form.gd")
const S=preload("res://code/sea_stone.gd")
const CHARTS:=[preload("res://code/deep_reaches.gd"),preload("res://code/lost_reaches.gd"),
	preload("res://code/abbey_reaches.gd"),preload("res://code/astral_reaches.gd")]
const PALETTE:=[
	["345457","7de2cd"],["234469","8fdcfd"],["355464","b6deee"],["2e5348","85dabb"],["394668","97baf9"],
	["583f30","efb16b"],["396663","99e2ca"],["333958","b0a7fa"],["28475a","89ceeb"],["4a524a","eac280"],
	["30535f","9ddbf7"],["313f54","c8a9e3"],["394b58","96ccd3"],["1d5451","6aceb1"],
	["36375a","bfa6ed"],["334d6b","b4defc"],["436579","b6e3ff"],["384364","c3bbfc"]]
const X:=18.4
const Z:=11.45
const CORNER:=3.85
const WALK_X:=17.65
const WALK_Z:=10.70
const BORDER:=[
	Vector3(-X+CORNER,0,-Z),Vector3(X-CORNER,0,-Z),Vector3(X,0,-Z+CORNER),
	Vector3(X,0,Z-CORNER),Vector3(X-CORNER,0,Z),Vector3(-X+CORNER,0,Z),
	Vector3(-X,0,Z-CORNER),Vector3(-X,0,-Z+CORNER)]
static var decks:={}
static var berths:={}

static func limit(p:Vector3)->Vector3:
	var x:=clampf(p.x,-WALK_X,WALK_X)
	var z:=minf(WALK_Z,WALK_X+WALK_Z-CORNER+.32-absf(x))
	return Vector3(x,0.,clampf(p.z,-z,z))

func install(g)->void:
	var id:=SeaRoutes.coast(g.site)
	var foundation:Node3D=g.world.stage
	# These batches form the small 4.0 islands. Retain the animated boss
	# mechanisms, water, sky, spotlight cues and the actual stage identity.
	for piece in foundation.get_children():
		if piece.name==&"Joint0" or piece is MultiMeshInstance3D or piece.name in [&"HarrowPavement",&"VaultPavement",&"OssuaryPaving"]:
			piece.hide()
		elif piece.name==&"DrownedPassage":
			piece.scale=Vector3(1.63,1.,2.26)
			piece.position.z=-1.05
		elif piece.name==&"LunarCourt":
			for part in piece.get_children():
				if part is Node3D and part.position.z< -4.:part.position.z-=6.68
				elif part is Node3D and part.position.z>6.:part.position.z+=4.1
				elif part.name in [&"TheDrawnTide",&"ShardsOfWinter"]:part.position.z-=7.
		elif piece.name in [&"OssuaryReliquaries",&"TidalOrgan"]:
			piece.position.z-=6.57
	name="CrownReach"
	foundation.add_child(self)
	var rock:=Color(PALETTE[id][0])
	var glow:=Color(PALETTE[id][1])
	if not decks.has(id):
		decks[id]=_mosaic(id,rock,glow)
	if not berths.has(id):
		var saved:=preload("res://code/shore_cache.gd").read(id,rock,glow)
		berths[id]=saved if saved!=null else _shore(id,rock,glow)
	for tag in ["ChartFloor","OuterHarbour"]:
		var o:=MeshInstance3D.new()
		o.name=tag
		o.mesh=decks[id] if tag=="ChartFloor" else berths[id]
		if tag=="ChartFloor" and id<10 and g.voyage.active:
			o.set_instance_shader_parameter("tracery",float(preload("res://code/gothic_apse.gd").SECTORS[id]))
		add_child(o)
	var index:=0 if id<5 else 1 if id<10 else 2 if id<14 else 3
	var silhouette:Node3D=preload("res://code/leviathan_court.gd").new() if g.site>=18 else CHARTS[index].new()
	silhouette.name="Landmark"
	add_child(silhouette)
	silhouette.call("build",g.site)
	# Behind the eastern sea, well outside every combat and camera lane.
	# Stagger the skyline and tide level for each of the eight raid sites.
	if id>=10 and not g.endless.active:
		var abbey:=MeshInstance3D.new()
		abbey.name="HorizonOfTheDrowned"
		abbey.mesh=preload("res://art/vesper_estuary.res")
		abbey.rotation.y=-PI*.5
		abbey.scale=Vector3.ONE*(.64+.052*(id%4))
		abbey.position=Vector3(26.+4.*(id%3),-2.85-1.6*(id%4),-12.-float((id*17)%30))
		abbey.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(abbey)
	# Cool bounce from the water and a warm side key, leaving the central
	# field dark enough for damage circles and player trails.
	for side in [-1,1]:
		var lamp:=OmniLight3D.new()
		lamp.light_color=Color("f8ce90") if side<0 else glow
		lamp.light_energy=2.34 if side<0 else 3.75
		lamp.light_specular=.78
		lamp.light_volumetric_fog_energy=.19
		lamp.position=Vector3(9.*side,5.64,-8.7)
		lamp.omni_range=14.75
		add_child(lamp)
	var env:Environment=g.world.environment_node.environment
	env.fog_light_color=Color("215144").lerp(glow,.075)
	env.ambient_light_color=Color("87b7a5").lerp(glow,.1)
	env.fog_density=.0093
	env.glow_intensity=.26
	env.volumetric_fog_density=.0065
	g.world.moon.light_color=g.world.moon.light_color.lerp(Color("7ed9ad"),.56)
	g.world.sky_light.light_color=Color("f9e3c3")
	if id<10 and g.voyage.active:
		# Put the break in the cloud above the northern piers. Keep the
		# floor darker than the combat tells, with pools of warm light
		# beside the locks. World.place restores the travelling rig.
		env.sky_rotation=Vector3(0,-1.62,0)
		env.fog_light_color=Color("19382e").lerp(Color("386f67"),.53)
		env.fog_density=.0105
		env.fog_sky_affect=.33
		env.ambient_light_energy=.325
		env.ambient_light_color=Color("c3b99f")
		env.ssao_intensity=2.16
		env.ssao_light_affect=.25
		env.glow_bloom=.009
		g.world.moon.light_energy=.94
		g.world.moon.light_color=Color("ffdaa2")
		g.world.moon.rotation_degrees=Vector3(-32.,-61.,0.)
		g.world.sky_light.light_energy=1.48
	preload("res://code/brine_fern.gd").new().court(self,id)

func _mosaic(id:int,rock:Color,glow:Color)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		for v:Vector3 in [Vector3.ZERO,BORDER[i],BORDER[(i+1)%8]]:
			st.set_uv(Vector2(v.x,v.z)*.4)
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(1,0,0,1))
			st.add_vertex(v)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://code/tidecourt.gdshader")
	mat.set_shader_parameter("slate",preload("res://art/slate.webp"))
	mat.set_shader_parameter("etch",preload("res://art/etching.webp"))
	mat.set_shader_parameter("rock",preload("res://art/ossuary_limestone_normal.png"))
	mat.set_shader_parameter("span",Vector2(X,Z))
	mat.set_shader_parameter("seal",float(id))
	mat.set_shader_parameter("undertone",rock)
	mat.set_shader_parameter("nacre",glow)
	st.set_material(mat)
	return st.commit()

func _shore(id:int,rock:Color,glow:Color)->ArrayMesh:
	var s:=S.new()
	var ledge:=rock.lightened(.226)
	var brass:=S.GOLD.lerp(S.PALE,(id%4)*.17)
	for edge in 8:
		var a:Vector3=BORDER[edge]
		var b:Vector3=BORDER[(edge+1)%8]
		var along:=a.direction_to(b)
		var out:=Vector3.UP.cross(along)
		var span:=a.distance_to(b)
		var bays:=maxi(2,roundi(span/2.63))
		# A complete coast even where a stair breaks the rail.
		s.face(a,b,b-Vector3.UP*2.7,a-Vector3.UP*2.7,rock.darkened(.16))
		var last:=Vector3.ZERO
		for i in bays:
			var p:=a.lerp(b,float(i)/bays)
			var q:=a.lerp(b,float(i+1)/bays)
			var center:=(p+q)*.5
			var heading:=Basis(along,Vector3.UP,-out)
			var step:bool=edge%2==0 and absf(i+.5-.5*bays)<1.02
			s.block(center+out*.071-Vector3.UP*.205,Vector3(span/bays-.016,.44,.53),ledge,0,heading)
			s.bar(p-Vector3.UP*.59,q-Vector3.UP*.59,.52,.094,brass,2)
			if step:
				for j in 8:
					var v:=center+out*(.44+j*.49)-Vector3.UP*(.24+j*.205)
					s.block(v,Vector3(span/bays-.009,.265,.563),ledge.darkened(.046*j),0,heading)
				last=Vector3.ZERO
				continue
			var rise:=.37 if edge in [3,4,5] else .95
			var post:=center+out*.32
			s.column(post-Vector3.UP*2.12,2.12+rise,.291,rock,ledge)
			if edge not in [3,4,5] and (i+id)%2==0:s.lamp(post+Vector3.UP*(rise+.49),glow,.34)
			if last!=Vector3.ZERO:
				var high:=Vector3.UP*rise*.84
				s.m.tube([last+high,(last+post)*.5+high*.5,post+high],[.049,.055,.049],brass,2,7)
			last=post
	# A returning arcade, open in the middle to frame the district landmark.
	for side in [-1,1]:
		var foot:=Vector3(-19.42,-2.,side*8.95)
		var h:=4.44+.43*(id%3)
		for j in 3:
			var arrival:=foot+Vector3(0,0,-side*2.43*j)
			s.column(arrival,h,.38,rock,ledge)
			if j:
				var crest:=arrival+Vector3.UP*(h-.17)
				s.arch(crest,crest+Vector3(0,0,side*2.43),1.29,.34,ledge)
			if j!=1:s.m.gem(arrival+Vector3.UP*h,arrival+Vector3.UP*(h+1.35),.36,brass,2)
	return s.finish()

