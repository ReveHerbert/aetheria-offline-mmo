extends Node3D
## A self-contained, world-space diorama. Nothing is mounted on the hub camera.
const Coast = preload("twin_beacons.gd")
const Crew = preload("twin_crew.gd")
const Dragon = preload("twin_wyvern.gd")
const Match = preload("twin_match.gd")
const Paths=preload("twin_paths.gd")
var _sky:Environment
const WATER := Plane(Vector3.UP,0.)
var camera:=Camera3D.new()
var listener:=AudioListener3D.new()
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
const BOARD_FOV:=42.
var _axes:=Basis.looking_at(-Lens.FIELD.normalized(),Vector3.UP)
var _aspect:=-1.
var _overview:=Vector3.ZERO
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
	_sky=env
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
	chart.build(shadows)
	camera.near=.23
	camera.far=138.
	camera.fov=42.
	add_child(camera)
	camera.current=true
	add_child(listener)
	listener.make_current()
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
	# Keep the party in view at the extremes, including the side lanes.
	var margin:=minf(zoom,1.)
	var lead:=1.3*(1.-smoothstep(80.,101.,p.x))*margin
	return (p+Vector2(lead,-.28*margin)).clamp(-Paths.HALF+Vector2.ONE*margin,Paths.HALF-Vector2.ONE*margin)

func adjust(steps:float)->void:
	wide=false
	zoom=clampf(zoom*pow(1.116,steps),.57,1.53)
	_follow(0.)

func toggle_overview()->void:
	wide=not wide
	_follow(0.)

func _fit_board(aspect:float)->void:
	# Fit the complete three-lane chart and beacon tips between the score and deck.
	# Both endpoints of the bracket are measured in the actual camera basis.
	_aspect=aspect
	var tangent:=tan(deg_to_rad(BOARD_FOV*.5))
	var top:=0.
	var bottom:=0.
	var width:=0.
	for dx:float in [-1.,1.]:
		for dz:float in [-1.,1.]:
			for y:float in [0.,6.]:
				var p:=_axes.transposed()*Vector3(dx*Paths.HALF.x,y,dz*Paths.HALF.y)
				top=maxf(top,p.y/tangent+.72*p.z)
				bottom=maxf(bottom,-p.y/tangent+.49*p.z)
				width=maxf(width,absf(p.x)/(.90*maxf(.01,aspect)*tangent)+p.z)
	var length:=maxf(width,(top+bottom)/1.21)
	var drop:=(top-.72*(top+bottom)/1.21)*tangent
	_overview=_axes.z*length+_axes.y*drop

func _follow(dt:float)->void:
	var aim:=_aim()
	# A respawn is a camera cut. Never fly across the entire field.
	focus=focus.lerp(aim,1.-exp(-dt*7.9)) if dt>0. and focus.distance_squared_to(aim)<121. else aim
	var back:=Lens.FIELD.normalized() if diagonal else Vector3(0.,1.,.688).normalized()
	if not _axes.z.is_equal_approx(back):
		_axes=Basis.looking_at(-back,Vector3.UP)
		_aspect=-1.
	# Pulling the tactical chart hundreds of metres away must not pull the
	# audio mix with it. Keep the listener in this match's own viewport.
	var anchor:=board.player.p if wide else focus
	var eye:=Vector3(anchor.x,.53 if diagonal else 0.,anchor.y)+_axes.z*(23.3 if diagonal else 21.1)*zoom
	listener.transform=Transform3D(_axes,eye)
	if wide:
		var vp:=get_viewport().get_visible_rect().size.max(Vector2.ONE)
		var aspect:=vp.aspect()
		if not is_equal_approx(aspect,_aspect):_fit_board(aspect)
		eye=_overview
	# Keep the distant waterline in the frustum, even on a tall display.
	# The top ray descends least for every metre of camera-space depth.
	if wide:
		var descent:=_axes.z.y-tan(deg_to_rad(BOARD_FOV*.5))*_axes.y.y
		camera.far=maxf(eye.length()+Paths.HALF.length()+24.,(eye.y+16.)/maxf(.05,descent)+20.)
	else:camera.far=174.
	camera.near=8. if wide else .23
	camera.fov=BOARD_FOV if wide or not diagonal else Lens.FOV
	camera.transform=Transform3D(_axes,eye)
	if _sky and _sky.fog_enabled==wide:_sky.fog_enabled=not wide

func screen_move(v:Vector2)->Vector2:
	if v.is_zero_approx():return v
	var back:=Vector2(_axes.z.x,_axes.z.z).normalized()
	return Vector2(back.y,-back.x)*v.x+back*v.y

func _new_body(u:Match.Unit)->Node3D:
	if u.structure:return chart.tower(u.team,u.kind=="core",u.tier==2)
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
		if u.structure:
			if u.tier==2 and obj.has_node("Seal"):obj.get_node("Seal").visible=board.locked(u)
			continue
		# Leave distant movement to the board. Painted map markers and resource
		# states still update when the underlying body is out of frame.
		if u!=board.player and (wide or focus.distance_squared_to(p)>6400.):
			last_cast[u.id]=u.cast_no
			continue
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
	if u.kind=="tower":return 3.67 if u.tier==2 else 3.
	if board.player==u and board.fighter==3:return 2.85
	if u.captain:return 2.5
	return 1.46 if u.kind=="guard" else 1.65

func enemy(at:Vector2)->int:
	var closest:=-1
	var best:=INF
	var layer:=-1
	var scale_mark:=1.
	if wide:
		var pixels:=get_viewport().get_visible_rect().size
		scale_mark=maxf(.001,minf(pixels.x/1440.,pixels.y/810.))
	for u in board.units:
		if u.team==0 or u.hp<=0.:continue
		if not wide and camera.is_position_behind(Vector3(u.p.x,head(u),u.p.y)):continue
		var a:=project(u.p)
		if wide:
			if u.chart_layer()<layer:continue
			var offset:=(at-a).abs()
			var radius:=u.chart_size(true)*scale_mark
			var covered:=offset.x+offset.y<=radius if u.structure else offset.length_squared()<=radius*radius
			if covered:
				closest=u.id
				layer=u.chart_layer()
			# Outside a symbol, keep the same forgiving hit area for
			# small targets. It must never steal a visible marker.
			if layer>=0:continue
		var b:=project(u.p,head(u))
		var hit:=Geometry2D.get_closest_point_to_segment(at,a,b)
		var d:=at.distance_to(hit)
		var r:=a.distance_to(project(u.p+Vector2.RIGHT))*(1.08 if u.structure else .51 if u.captain else .41)
		if d<=maxf(5. if wide else 12.,r) and d<best:
			best=d
			closest=u.id
	return closest
