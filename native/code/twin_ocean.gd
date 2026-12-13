extends Node3D
## A self-contained, world-space diorama. Nothing is mounted on the hub camera.
const Coast = preload("twin_beacons.gd")
const Crew = preload("twin_crew.gd")
const Dragon = preload("twin_wyvern.gd")
const Match = preload("twin_match.gd")
const WATER := Plane(Vector3.UP,0.)
var camera:=Camera3D.new()
var chart:=Coast.new()
var crew:=Crew.new()
var drake:=Dragon.new()
var skin_id:=0
var bodies:={}
var last_cast:={}
var pool:={}
var zoom:=1.
var wide:=false
const Lens=preload("res://code/meridian_lens.gd")
var diagonal:=true
var focus:=Vector2.ZERO
var board:Match
var effects
var sound
var _feet:Array[MeshInstance3D]=[]
var hovered:=-1

func build(b:Match,shadows:bool=true)->void:
	board=b
	var sky:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#354d5e")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#9dbbd2")
	env.ambient_light_energy=.64
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.89
	env.tonemap_white=5.1
	env.glow_enabled=true
	env.glow_intensity=.39
	env.glow_bloom=.037
	env.glow_strength=.98
	env.glow_hdr_threshold=1.35
	env.ssao_enabled=shadows
	env.ssao_radius=.86
	env.ssao_intensity=1.8
	env.fog_enabled=true
	env.fog_light_color=Color("7196ab")
	env.fog_density=.00225
	env.fog_sky_affect=.1
	sky.environment=env
	add_child(sky)
	var key:=DirectionalLight3D.new()
	key.light_color=Color("#f1eada")
	key.light_energy=1.59
	key.rotation_degrees=Vector3(-41,-38,0)
	key.shadow_enabled=shadows
	key.directional_shadow_max_distance=62.
	key.shadow_blur=1.25
	key.shadow_normal_bias=.78
	add_child(key)
	var rim:=DirectionalLight3D.new()
	rim.light_color=Color("#a1d6ed")
	rim.light_energy=.78
	rim.rotation_degrees=Vector3(-23,150,0)
	add_child(rim)
	add_child(chart)
	chart.build()
	camera.near=.23
	camera.far=138.
	camera.fov=42.
	add_child(camera)
	camera.current=true
	preload("res://code/gloaming.gd").install(camera)
	_setup_fx()
	_engrave()
	restart(b)

# These glints sit on the paving, so feet, cloaks and wings occlude them.
func _engrave()->void:
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 glint : source_color;
void fragment() {
	vec2 p=UV*2.0-1.0;
	float r=length(p);
	float w=max(0.012, fwidth(r)*0.82);
	float bearing=atan(p.y,p.x+0.00001);
	float trim=smoothstep(0.66,0.87,cos(bearing*4.0));
	float coast=exp(-19.0*abs(r-0.8));
	float bead=1.0-smoothstep(0.008,0.017+w,abs(r-0.81));
	float compass=trim*(1.0-smoothstep(0.008,0.012+w,abs(r-0.907)));
	float gold=clamp(bead+compass,0.0,1.0);
	ALBEDO=glint*(0.6+0.77*gold);
	EMISSION=glint*(0.45*coast+0.54*gold);
	ALPHA=clamp(coast*0.57+gold*0.88,0.0,1.0);
}"""
	var disc:=PlaneMesh.new()
	disc.size=Vector2(2.42,2.42)
	for ink in [Color("c2fffa"),Color("ffbb58"),Color("efce8c")]:
		var pen:=ShaderMaterial.new()
		pen.shader=shader
		pen.set_shader_parameter("glint",ink)
		var cursor:=MeshInstance3D.new()
		cursor.mesh=disc
		cursor.material_override=pen
		cursor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cursor.visible=false
		add_child(cursor)
		_feet.append(cursor)

func _place_glint(i:int,id:int)->void:
	var obj:=_feet[i]
	obj.visible=board.alive(id) and bodies.has(id)
	if not obj.visible:return
	var u:=board.unit(id)
	var actor:Node3D=bodies[id]
	obj.position=actor.position+Vector3.UP*.052
	obj.scale=Vector3.ONE*(1.45 if u.structure else 1.21 if i==0 and board.fighter==3 else .96 if u.captain else .73)

func _setup_fx()->void:
	effects=preload("twin_impact.gd").new()
	add_child(effects)
	sound=preload("twin_sound.gd").new()
	add_child(sound)

func restart(b:Match)->void:
	for obj in bodies.values():obj.queue_free()
	last_cast.clear()
	bodies.clear()
	if effects:effects.clear()
	if sound:sound.halt()
	board=b
	focus=_aim()
	update_view(.0,1.)

func _aim()->Vector2:
	if wide:return Vector2.ZERO
	var p:=board.player.p
	if diagonal:
		var lead:=1.52*(1.-smoothstep(11.,20.,p.x))*minf(zoom,1.)
		return Vector2(clampf(p.x+lead,-20.,20.),p.y*.96)
	var look_ahead:=3.6 if p.x<12. else .95
	return Vector2(clampf(p.x+look_ahead,-15.8,16.3),p.y*.71+.82)

func adjust(steps:float)->void:
	wide=false
	zoom=clampf(zoom*pow(1.116,steps),.57,1.53)

func _follow(dt:float)->void:
	if wide:focus=Vector2.ZERO
	focus=focus.lerp(_aim(),1.-exp(-dt*7.9)) if dt>0. else _aim()
	var aim:=Vector3(focus.x,0.,focus.y)
	var vp:=get_viewport().get_visible_rect().size
	var ratio:=vp.x/maxf(1.,vp.y)
	var height:=maxf(36.,72./maxf(1.,ratio)) if wide else 17.4*zoom
	var eye:=Vector3(0.,height,height*(.34 if wide else .688))
	camera.fov=Lens.FOV if diagonal and not wide else 42.
	if diagonal and not wide:
		eye=Lens.FIELD.normalized()*23.3*zoom
		aim.y=.53
	camera.position=aim+eye
	camera.look_at(aim)

func screen_move(v:Vector2)->Vector2:
	if not diagonal or wide or v.is_zero_approx():return v
	var dir:=Lens.steering(Vector3(v.x,0.,v.y),camera)
	return Vector2(dir.x,dir.z)

func _new_body(u:Match.Unit)->Node3D:
	if u.structure:return chart.tower(u.team,u.kind=="core")
	if board.player==u and board.fighter==3:return drake.make(0,skin_id)
	var key:=u.kind+str(u.team)
	if not u.captain and pool.has(key) and not pool[key].is_empty():
		var recycled:Node3D=pool[key].pop_back()
		recycled.scale=Vector3.ONE
		recycled.visible=true
		return recycled
	var obj:=crew.make(u.team,u.kind,u.look,u.school)
	if u==board.player and board.fighter in [1,2]:crew.mantle(obj,board.fighter,0)
	return obj

func update_view(dt:float,portion:float)->void:
	_follow(dt)
	for id in bodies.keys():
		if board.index.has(id):continue
		var old:Node3D=bodies[id]
		var key:String=old.get_meta("rank")
		if not pool.has(key):pool[key]=[]
		if pool[key].size()>=9:old.queue_free()
		else:
			old.visible=false
			pool[key].append(old)
		bodies.erase(id)
		last_cast.erase(id)
	for u in board.units:
		var obj:Node3D=bodies.get(u.id)
		if not obj:
			obj=_new_body(u)
			if u==board.player:preload("res://code/gloaming.gd").dress(obj)
			if not obj.get_parent():add_child(obj)
			bodies[u.id]=obj
			last_cast[u.id]=0
			obj.set_meta("rank",u.kind+str(u.team))
			obj.rotation.y=atan2(u.face.x,u.face.y)
		var p:=u.prior.lerp(u.p,clampf(portion,0.,1.))
		obj.position=Vector3(p.x,.02,p.y)
		if u.hp<=0.:
			if not u.structure and not u.captain:
				obj.position.y-=1.45*(1.-maxf(u.down,0.)/.42)
			elif u.structure:
				var fall:=minf(1.,float(obj.get_meta("fall",0.))+dt*1.65)
				obj.set_meta("fall",fall)
				obj.position.y-=fall*fall*6.
				obj.visible=fall<.99
			else:obj.visible=false
			continue
		obj.visible=true
		if u.structure:continue
		var action:bool=u.cast_no!=last_cast[u.id]
		last_cast[u.id]=u.cast_no
		if not u.face.is_zero_approx():
			obj.rotation.y=lerp_angle(obj.rotation.y,atan2(u.face.x,u.face.y),1.-exp(-dt*(30. if action else 16.)))
		if u==board.player and board.fighter==3:drake.pose(obj,u.walking,action,dt)
		else:crew.pose(obj,u.kind,u.walking,action,dt)
	_place_glint(0,board.player.id)
	_place_glint(1,board.selected)
	_place_glint(2,hovered if hovered!=board.selected else -1)
	if sound:sound.advance(dt)
	if effects:effects.advance(dt)

func cue(e:Array)->void:
	if sound:sound.cue(e,board)
	if effects:
		var source:=Vector3.INF
		if board.fighter==3 and bodies.has(board.player.id) and (e[0]=="spell" or (e[0]=="attack" and e[4]=="hero")):
			source=drake.muzzle(bodies[board.player.id])
		effects.cue(e,board,source)

func project(p:Vector2,h:=0.)->Vector2:
	return camera.unproject_position(Vector3(p.x,h,p.y))

func ground(at:Vector2)->Vector2:
	var point=WATER.intersects_ray(camera.project_ray_origin(at),camera.project_ray_normal(at))
	if point==null:return Vector2.INF
	return Vector2(point.x,point.z)

func head(u:Match.Unit)->float:
	if u.kind=="core":return 5.2
	if u.kind=="tower":return 3.
	if board.player==u and board.fighter==3:return 2.85
	if u.captain:return 2.5
	return 1.46 if u.kind=="guard" else 1.65

func enemy(at:Vector2)->int:
	var closest:=-1
	var best:=INF
	for u in board.units:
		if u.team==0 or u.hp<=0.:continue
		var a:=project(u.p)
		var b:=project(u.p,head(u))
		var hit:=Geometry2D.get_closest_point_to_segment(at,a,b)
		var d:=at.distance_to(hit)
		var r:=a.distance_to(project(u.p+Vector2.RIGHT))*(1.08 if u.structure else .51 if u.captain else .41)
		if d<=maxf(12.,r) and d<best:
			best=d
			closest=u.id
	return closest
