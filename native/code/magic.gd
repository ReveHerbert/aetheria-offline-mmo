extends Node3D
const MendingThread = preload("res://code/mending_thread.gd")
const AurelBreath = preload("res://code/aurel_breath.gd")
const Litany = preload("res://code/spell_litany.gd")
const Contact = preload("res://code/spell_contact.gd")
var contacts := Contact.new()
# Follow the game clock so opening a menu also pauses the key response.
var _pressed := PackedFloat64Array([1.,1.,1.,1.,1.,1.,1.,1.])
var soothing := true:
	set(value):
		soothing = value
		if not value:_pressed.fill(1.)

func press(slot:int) -> void:
	if soothing and slot > 0 and slot < _pressed.size():_pressed[slot]=0.

func press_age(slot:int) -> float:
	return _pressed[slot] if slot > 0 and slot < _pressed.size() else 1.

var flashes=[]
var palette={"ice":Color("#92d4e5"),"star":Color("#80cbec"),"arc":Color("#b2cbfd"),"breath":Color("#c1e3ec")}
var materials={}
var toll_surface: PlaneMesh
var toll_material: ShaderMaterial
var star_surface: PlaneMesh
var bolt_surface: ArrayMesh
var lane_surface: PlaneMesh
var whiteout_surface: PlaneMesh
var mend_thread: MendingThread
var aurel: AurelBreath

func begin_aurel(origin: Vector3, finish: Vector3, radius: float) -> AurelBreath:
	cancel_aurel()
	aurel = AurelBreath.new()
	add_child(aurel)
	aurel.setup(origin,finish,radius)
	flashes.append({"node":aurel,"left":INF,"aurel_breath":true})
	return aurel

func release_aurel() -> void:
	if is_instance_valid(aurel): aurel.release()
	aurel = null

func cancel_aurel() -> void:
	for i in range(flashes.size()-1,-1,-1):
		var effect: Dictionary = flashes[i]
		if effect.has("aurel_breath"):
			if is_instance_valid(effect.node): effect.node.free()
			flashes.remove_at(i)
	aurel = null

func mend_draw(caster: Node3D, recipient: Node3D) -> void:
	mend_cancel()
	mend_thread = MendingThread.new()
	add_child(mend_thread)
	mend_thread.setup(caster,recipient,false,get_parent().mending.DURATION)
	flashes.append({"node":mend_thread,"left":INF,"mending":true})

func mend_cancel() -> void:
	if is_instance_valid(mend_thread):
		mend_thread.free()
	mend_thread = null

func mend_land(recipient: Node3D) -> void:
	mend_cancel()
	var crest = MendingThread.new()
	add_child(crest)
	crest.setup(recipient,recipient,true,0.)
	flashes.append({"node":crest,"left":INF,"mending":true})

func ground_rime(start: Vector3, finish: Vector3, camera: Camera3D) -> void:
	contacts.strike(self,finish,finish-start,Contact.FROST,1.34,.04)
	var filament = preload("res://code/rime_filament.gd").new()
	add_child(filament)
	filament.setup(start,finish,camera)
	flashes.append({"node":filament,"left":INF,"rime_filament":true})

func rime_lane(origin: Vector3, aim: Vector3, radius: float, back: float, reach: float, duration: float) -> Node3D:
	if lane_surface == null:
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://code/rime_lane.gdshader")
		lane_surface = PlaneMesh.new()
		lane_surface.size = Vector2(2.,2.)
		lane_surface.material = finish
	var lane := MeshInstance3D.new()
	lane.mesh = lane_surface
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lane.position = origin + aim * ((back+reach)*.5) + Vector3.UP*.075
	lane.rotation.y = atan2(aim.x,aim.z)
	lane.scale = Vector3(radius,1.,(reach-back)*.5)
	add_child(lane)
	flashes.append({"node":lane,"left":duration,"max":duration,"rime_lane":true})
	return lane

func star_impact(pos: Vector3, radius: float) -> void:
	# Smaller calls belong to resonance and already have a school contact.
	if radius > 1.2:
		contacts.strike(self,pos+Vector3.UP*.25,Vector3.DOWN,Contact.STAR,1.46)
	if star_surface == null:
		var surface_shader := ShaderMaterial.new()
		surface_shader.shader = preload("res://code/star_impact.gdshader")
		star_surface = PlaneMesh.new()
		star_surface.size = Vector2(2.,2.)
		star_surface.material = surface_shader
	var imprint := MeshInstance3D.new()
	imprint.mesh = star_surface
	imprint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	imprint.position = pos + Vector3.UP * .09
	imprint.scale = Vector3(radius,1.,radius)
	add_child(imprint)
	flashes.append({"node":imprint,"left":.59,"max":.59,"star_impact":true})

func pearl_gaze(pos: Vector3, radius: float) -> Node3D:
	var sigil = preload("res://code/pearl_gaze.gd").new()
	add_child(sigil)
	sigil.setup(pos,radius)
	flashes.append({"node":sigil,"left":INF,"pearl":true})
	return sigil

func whiteout_pulse(center:Vector3) -> void:
	if not whiteout_surface:
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://code/whiteout_ground.gdshader")
		whiteout_surface = PlaneMesh.new()
		whiteout_surface.size = Vector2(44.,44.)
		whiteout_surface.material = finish
	var drift := MeshInstance3D.new()
	drift.mesh = whiteout_surface
	drift.position = center+Vector3.UP*.085
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drift)
	flashes.append({"node":drift,"left":.78,"max":.78,"floor_flash":true})

func starbolt_projectile(charged := false) -> Node3D:
	if bolt_surface == null:
		var beam := SurfaceTool.new()
		var glow := ShaderMaterial.new()
		glow.shader = preload("res://code/starbolt.gdshader")
		beam.begin(Mesh.PRIMITIVE_TRIANGLES)
		beam.set_material(glow)
		for strand in 4:
			beam.set_uv2(Vector2(strand,0.))
			var steps := 1 if strand<2 else 24
			for i in steps:
				for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
					var u := (i+corner.x)/steps
					beam.set_uv(Vector2(u,corner.y))
					beam.add_vertex(Vector3(u-.5,corner.y-.5,0.) if strand==0 else Vector3(0.,0.,u*1.82))
		bolt_surface = beam.commit()
		bolt_surface.custom_aabb = AABB(Vector3(-1.,-1.,-.1),Vector3(2.,2.,3.55))
	var spark := MeshInstance3D.new()
	spark.mesh = bolt_surface
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spark.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	spark.set_instance_shader_parameter("charged",1. if charged else 0.)
	add_child(spark)
	flashes.append({"node":spark,"left":1.7,"max":1.7,"starbolt":true})
	return spark

func cinder_projectile() -> Node3D:
	return starbolt_projectile(true)

func cinder_impact(pos:Vector3) -> void:
	bolt_impact(pos,null,true)

func bolt_impact(pos:Vector3, projectile, charged:bool) -> void:
	var travel:Vector3 = -projectile.basis.z if is_instance_valid(projectile) else Vector3.DOWN
	preload("res://code/tidecall.gd").impact(self,pos,travel,charged)
	contacts.strike(self,pos,travel,Contact.CINDER if charged else Contact.STAR,1.39 if charged else 1.04)

func _toll_mark(pos: Vector3, radius: float, inner: float, life: float, impact: bool) -> MeshInstance3D:
	if toll_surface == null:
		toll_surface = PlaneMesh.new()
		toll_surface.size = Vector2(2.,2.)
		toll_material = ShaderMaterial.new()
		toll_material.shader = preload("res://code/toll.gdshader")
		toll_material.render_priority = 1
	var mark = MeshInstance3D.new()
	mark.mesh = toll_surface
	mark.material_override = toll_material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position = pos + Vector3.UP * (.080 if impact else .068)
	mark.scale = Vector3(radius,1.,radius)
	var state = Vector4(radius,inner,0.,1. if impact else 0.)
	mark.set_instance_shader_parameter("toll",state)
	add_child(mark)
	flashes.append({"node":mark, "left":life, "max":life, "toll_state":state})
	return mark

func create_toll(pos: Vector3, radius: float, inner: float, life: float) -> Node3D:
	return _toll_mark(pos,radius,inner,life,false)

func toll_impact(pos: Vector3, radius: float, inner: float) -> void:
	_toll_mark(pos,radius,inner,.28,true)

func return_resonance(origin: Vector3, shell: Vector3) -> void:
	var echo := preload("res://code/bell_recoil.gd").new()
	add_child(echo)
	echo.setup(origin, shell)
	flashes.append({"node":echo, "left":INF, "recoil":true})

func material(color:Color,alpha:float=.93):
	var key=str(color)+str(alpha)
	if materials.has(key):return materials[key]
	var m=StandardMaterial3D.new();m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color(color,alpha);m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=.72;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	materials[key]=m;return m
func mesh(parent,geometry,mat,pos):
	var o=MeshInstance3D.new();o.mesh=geometry;o.material_override=mat;o.position=pos;o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(o);return o
func rod(parent,a:Vector3,b:Vector3,width:float,color:Color):
	var delta=b-a
	if delta.length_squared()<.0001:return
	var cylinder=CylinderMesh.new();cylinder.radial_segments=5;cylinder.rings=0;cylinder.top_radius=width*.69;cylinder.bottom_radius=width;cylinder.height=delta.length()
	var o=mesh(parent,cylinder,material(color),a+delta*.5);o.quaternion=Quaternion(Vector3.UP,delta.normalized())
func group(life:float):
	var o=Node3D.new();add_child(o);flashes.append({"node":o,"left":life,"max":life});return o
func chain_strike(start: Vector3, finish: Vector3, hop_index: int) -> void:
	contacts.strike(self,finish,finish-start,Contact.STORM,1.20 if hop_index == 0 else .70)
	var stroke := preload("res://code/chain_stroke.gd").new()
	add_child(stroke)
	stroke.setup(start, finish, hop_index, get_parent().world.camera)
	flashes.append({"node":stroke,"left":INF,"chain_stroke":true})

# All the links of a strike share one unlit, tapered prism. Only the poses
# belong to the cast. Batch a whole raid bell in one flash on its own clock.
var _link:CylinderMesh
var _rings:Dictionary={}

static func _link_pose(poses:Array[Transform3D],a:Vector3,b:Vector3,width:float)->void:
	var delta:=b-a
	if delta.length_squared()<.0001:return
	var axis:=Basis(Quaternion(Vector3.UP,delta.normalized()))
	poses.append(Transform3D(axis*Basis.from_scale(Vector3(width,delta.length(),width)),a+delta*.5))

static func _trace_arc(poses:Array[Transform3D],a:Vector3,b:Vector3,width:float,companion:bool)->void:
	var prev:=a
	var span:=b-a
	var lateral:=Vector3(span.z,0,-span.x).normalized()
	for i in range(1,11):
		var u:=i*.1
		var spread:=sin(u*PI)
		var point:=a.lerp(b,u)+Vector3.UP*spread*(.1+.25*sin(47*u))+lateral*sin(89*u)*spread*.22
		_link_pose(poses,prev,point,width)
		if not companion and (i==3 or i==6):
			_link_pose(poses,point,point+span*.07+Vector3.UP*.15+lateral*.28,width*.46)
		prev=point

func _strike(poses:Array[Transform3D],ink:Color,companion:bool)->void:
	if poses.is_empty():return
	if not _link:
		_link=CylinderMesh.new()
		_link.radial_segments=5
		_link.rings=0
		_link.top_radius=.69
		_link.bottom_radius=1.
		_link.height=1.
	var links:=MultiMesh.new()
	links.transform_format=MultiMesh.TRANSFORM_3D
	links.mesh=_link
	links.instance_count=poses.size()
	for i in poses.size():links.set_instance_transform(i,poses[i])
	var trace:=MultiMeshInstance3D.new()
	trace.multimesh=links
	trace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trace.material_override=material(ink)
	add_child(trace)
	var life:=.12 if companion else .19
	var flash:={"node":trace,"left":life,"max":life}
	if companion:flash.companion_arc=true
	flashes.append(flash)

func volley(a:Vector3,ends:Array[Vector3],ink:Color,width:float)->void:
	var poses:Array[Transform3D]=[]
	for b in ends:_trace_arc(poses,a,b,width,false)
	_strike(poses,ink,false)

func arc(a:Vector3,b:Vector3,color:Color,width=.033):
	var companion:bool=width<.02
	if companion:
		var count:=0
		for f in flashes:
			if f.has("companion_arc"):count+=1
		if count>=3:return
		color=color.darkened(.24)
	var poses:Array[Transform3D]=[]
	_trace_arc(poses,a,b,width,companion)
	_strike(poses,color,companion)

func ring(p:Vector3,radius:float,color:Color,life:float):
	var o=group(life);o.position=p
	# Keep exact radii and independent clocks, even when two waves overlap.
	if not _rings.has(radius):
		var torus:=TorusMesh.new()
		torus.rings=56
		torus.ring_segments=5
		torus.inner_radius=radius-.035
		torus.outer_radius=radius+.035
		if _rings.size()>=24:_rings.erase(_rings.keys()[0])
		_rings[radius]=torus
	mesh(o,_rings[radius],material(color,.85),Vector3.UP*.047)
	return o
func shard(parent,where:Vector3,height:float,radius:float,color:Color,tilt:float):
	var geo=CylinderMesh.new();geo.top_radius=0;geo.bottom_radius=radius;geo.height=height;geo.radial_segments=5;geo.rings=0
	var obj=mesh(parent,geo,material(color,.78),where+Vector3.UP*height*.42);obj.rotation.z=tilt;return obj
func frost(p:Vector3):
	contacts.strike(self,p+Vector3.UP*.38,Vector3.DOWN,Contact.FROST,1.43,.05)
	var ice := preload("res://code/frostbind_ice.gd").new()
	ice.position = p
	ice.rotation.y = fposmod(p.x*.81+p.z*.47+get_parent().clock*.37, TAU)
	add_child(ice)
	flashes.append({"node":ice, "left":.65, "max":.65, "floor_flash":true})
func warning(p:Vector3,aim:Vector3,kind:String,radius:float,life:float):
	var color=Color("#b87861");var o=group(life);o.position=p
	if kind=="breath":
		var side=Vector3(aim.z,0,-aim.x)
		for s in [-1,1]:rod(o,side*radius*s+Vector3.UP*.065,side*radius*s+aim*24+Vector3.UP*.065,.029,color)
		var floor=PlaneMesh.new();floor.size=Vector2(radius*2,24)
		var mark=mesh(o,floor,material(color,.13),aim*12+Vector3.UP*.044);mark.rotation.y=atan2(aim.x,aim.z)
	elif kind=="tide":
		for s in [-1,1]:
			var floor=PlaneMesh.new();floor.size=Vector2(12,1.18)
			mesh(o,floor,material(color,.30),Vector3(s*(radius+6),.075,0))
	else:
		ring(p,radius,color,life)
		if kind=="bell":ring(p,radius*.48,Color("#d9c596"),life)
	return o

func boss_warning(p: Vector3, aim: Vector3, kind: String, radius: float, duration: float, back: float, reach: float, island:=0.) -> Node3D:
	var seal := preload("res://code/encounter_seal.gd").new()
	add_child(seal)
	seal.setup(p, aim, kind, radius, duration, back, reach, island)
	var life := duration + (preload("res://code/encounter_score.gd").TIDE_CROSSING if kind == "tide" else 0.) + .27
	flashes.append({"node":seal, "left":life, "max":life,"shore":true})
	return seal

func exhale(a:Vector3,aim:Vector3):
	var o=group(.60);var color=palette.breath;var side=Vector3(aim.z,0,-aim.x)
	var vapor=ShaderMaterial.new();vapor.shader=preload("res://code/white_breath.gdshader")
	vapor.set_shader_parameter("mouth_height",a.y)
	var box=BoxMesh.new();box.size=Vector3(4.8,4.2,20)
	var volume=mesh(o,box,vapor,a+aim*10.-Vector3.UP*1.8)
	volume.rotation.y=atan2(aim.x,aim.z);o.set_meta("vapor",vapor)
	for i in 29:
		var u=(i+.5)/29.;var pos=a+aim*(1+u*18)+side*sin(i*9.41)*1.59;pos.y=.04
		shard(o,pos,.2+absf(sin(i*3.82))*.7,.075,color,sin(i)*.56)
func clear():
	contacts.clear()
	_pressed.fill(1.)
	aurel = null
	for v in flashes:
		if is_instance_valid(v.node):v.node.free()
	flashes.clear()
func advance(dt:float):
	if soothing:
		for slot in range(1,_pressed.size()):
			if _pressed[slot]<1.:_pressed[slot]=minf(1.,_pressed[slot]+dt)
	contacts.advance(dt)
	for i in range(flashes.size()-1,-1,-1):
		var f=flashes[i];f.left-=dt
		if not is_instance_valid(f.node):
			flashes.remove_at(i)
			continue
		if f.has("shore"):f.node.retreat(f.left)
		if f.has("litany"):f.node.advance(clampf(1.-f.left/f.max,0.,1.))
		if f.has("pearl") and f.node.advance(dt):
			f.left = 0.
		if f.has("aurel_breath") and f.node.advance(dt):
			f.left = 0.
		if f.has("shatter") and f.node.advance_burst(dt):
			f.left = 0.
		if f.has("rime_filament") and f.node.advance(dt):
			f.left = 0.
		if f.has("chain_stroke") and f.node.advance(dt):
			f.left = 0.
		if f.has("mending") and f.node.advance(dt):
			f.left = 0.
		if f.has("recoil") and f.node.advance(dt):
			f.left = 0.
		if f.has("star_impact") or f.has("floor_flash") or f.has("starbolt") or f.has("tidecall"):
			f.node.set_instance_shader_parameter("elapsed",clampf(1.-f.left/f.max,0.,1.))
		if f.has("rime_lane"):
			f.node.set_instance_shader_parameter("inhale",clampf(1.-f.left/f.max,0.,1.))
		if f.has("toll_state"):
			var state: Vector4 = f.toll_state
			state.z = clampf(1.-f.left/f.max,0.,1.)
			f.node.set_instance_shader_parameter("toll",state)
		if f.node.has_meta("vapor"):f.node.get_meta("vapor").set_shader_parameter("elapsed",f.max-f.left)
		if f.left<=0:
			if is_instance_valid(f.node):f.node.queue_free()
			flashes.remove_at(i)
