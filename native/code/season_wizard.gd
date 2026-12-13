extends Control

# A separate instance of the same dressed rig as Realm.rebuild_player().
# The sheet never equips an item, seeks the live Animator or borrows a rider.
const Dye=preload("res://code/transmog.gd")
const Insignia=preload("res://code/school_regalia.gd")
const PANEL:=Vector2(270.,365.)
const INITIAL:=.29
const EYE:=.068
const AIM:=Vector3(0.,1.285,0.)
var _game
var _view:SubViewport
var _image:TextureRect
var _lens:Camera3D
var _pivot:Node3D
var _figure:Node3D
var _wardrobe:=Vector4i(-1,-1,-1,-1)
var _worn:=-1
var preview_set:=false
var _angle:=INITIAL
var _pitch:=EYE
var _spin:=.0
var _held:=false
var _zoom:=1.
var _centre:=Vector2.ZERO
var _last_move:=0

func setup(g)->void:
	_game=g
	if not _view:
		if size.x<2. or size.y<2.:size=PANEL
		mouse_filter=MOUSE_FILTER_STOP
		mouse_default_cursor_shape=CURSOR_DRAG
		clip_contents=true
		focus_mode=FOCUS_NONE
		_studio()
		resized.connect(_frame)
		visibility_changed.connect(_visibility)
	_frame()
	refresh()
	_visibility()

func refresh()->void:
	if not is_instance_valid(_game) or not _view:return
	var profile:Dictionary=_game.profile
	var choices:=Dye.sanitize(profile.get("transmog",{}))
	var look:=clampi(int(profile.get("look",0)),0,5)
	var school:=clampi(int(profile.get("school",0)),0,6)
	var next:=Vector4i(look,choices.outfit,choices.staff,school)
	var gear:int=511 if preview_set else _game.season.equipped
	if next==_wardrobe and gear==_worn and is_instance_valid(_figure):return
	var previous:=_wardrobe
	if not is_instance_valid(_figure) or look!=previous.x or next.y!=previous.y or next.z!=previous.z:
		var carry:=.0
		if is_instance_valid(_figure):
			var old:=_figure.get_node("Animator") as AnimationPlayer
			carry=old.current_animation_position/maxf(.001,old.current_animation_length)
			_figure.free()
		_figure=_game.world.instance("wizard%d"%look)
		_figure.name="Figure"
		_pivot.add_child(_figure)
		Dye.dress_wizard(_figure,look,choices)
		var animator:=_figure.get_node("Animator") as AnimationPlayer
		animator.play(&"idle",0.)
		animator.seek(carry*animator.current_animation_length,true)
	Insignia.dress(_pivot,school)
	_game.season.dress(_figure,gear)
	_worn=gear
	_wardrobe=next

func _studio()->void:
	_view=SubViewport.new()
	_view.name="DressingRoom"
	_view.world_3d=World3D.new()
	_view.transparent_bg=true
	_view.gui_disable_input=true
	_view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	_view.msaa_3d=Viewport.MSAA_2X
	_view.anisotropic_filtering_level=Viewport.ANISOTROPY_8X
	_view.size=Vector2i(PANEL)
	add_child(_view)
	_image=TextureRect.new()
	_image.name="Portrait"
	_image.texture=_view.get_texture()
	_image.mouse_filter=MOUSE_FILTER_IGNORE
	_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode=TextureRect.STRETCH_SCALE
	_image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_image)
	_image.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pivot=Node3D.new()
	_pivot.name="Turntable"
	_pivot.rotation.y=INITIAL
	_view.add_child(_pivot)
	_lens=Camera3D.new()
	_lens.fov=24.
	_lens.near=.1
	_lens.far=14.
	_lens.current=true
	var studio:=Environment.new()
	studio.background_mode=Environment.BG_COLOR
	studio.background_color=Color("#101e26")
	studio.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	studio.ambient_light_color=Color("#acc5d4")
	studio.ambient_light_energy=.39
	studio.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	studio.tonemap_mode=Environment.TONE_MAPPER_ACES
	_lens.environment=studio
	_view.add_child(_lens)
	_light("GoldLeaf",Vector3(-2.87,4.14,3.8),Color("#ffe0ac"),1.23)
	_light("SilverFill",Vector3(2.4,1.92,2.1),Color("#bdd8ee"),.34)
	_light("TideLight",Vector3(1.7,3.1,-2.61),Color("#7be1d8"),1.42)
	_contact()

func _light(id:String,at:Vector3,tint:Color,energy:float)->void:
	var lamp:=DirectionalLight3D.new()
	lamp.name=id
	_view.add_child(lamp)
	lamp.position=at
	lamp.look_at(Vector3(0.,1.4,0.))
	lamp.light_color=tint
	lamp.light_energy=energy
	lamp.shadow_enabled=false

func _contact()->void:
	# Two soft pools of contact shade. The rest of the sheet remains
	# entirely transparent, including the space below the staff.
	var shade:=StandardMaterial3D.new()
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.vertex_color_use_as_albedo=true
	shade.cull_mode=BaseMaterial3D.CULL_DISABLED
	shade.render_priority=-2
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(shade)
	for side in [-1.,1.]:
		var center:=Vector3(.126*side,-.004,.04)
		for i in 28:
			for n in [-1,i,i+1]:
				var angle:=TAU*float(n)/28.
				var p:=center if n<0 else center+Vector3(.38*cos(angle),.0,.37*sin(angle))
				tool.set_color(Color(.006,.011,.014,.61 if n<0 else .0))
				tool.add_vertex(p)
	var shadow:=MeshInstance3D.new()
	shadow.name="Contact"
	shadow.mesh=tool.commit()
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_pivot.add_child(shadow)

func _frame()->void:
	if not _view or not is_inside_tree() or size.x<2. or size.y<2.:return
	var pixels:=size*get_screen_transform().get_scale().abs()
	var sampling:=minf(1.32, minf(540./maxf(2.,pixels.x),730./maxf(2.,pixels.y)))
	_view.size=Vector2i((pixels*sampling).round()).max(Vector2i(2,2))
	_aim()

func _aim()->void:
	var aspect:=float(_view.size.x)/_view.size.y
	var distance:=6.98*maxf(1.,.72/maxf(.4,aspect))
	_lens.position=AIM+Vector3(.0,sin(_pitch),cos(_pitch))*distance
	_lens.look_at(AIM)
	# Keep the point under the cursor on the same ray through the plane of
	# the robe. Shift the lens in its own plane, respecting portrait aspect.
	var half_height:=distance*tan(deg_to_rad(12.))
	_lens.fov=rad_to_deg(2.*atan(tan(deg_to_rad(12.))/_zoom))
	_lens.position+=_lens.basis*Vector3(_centre.x*aspect,_centre.y,0.)*half_height

func magnify(factor:float,anchor:Vector2)->void:
	var next:=clampf(_zoom*factor,1.,3.5)
	if is_equal_approx(next,_zoom):return
	var screen:=(anchor/size*2.-Vector2.ONE)*Vector2(1.,-1.)
	var limit:=Vector2.ONE*(1.-1./next)
	_centre=(_centre+screen*(1./_zoom-1./next)).clamp(-limit,limit)
	_zoom=next
	_aim()

func reset_view()->void:
	_end_drag()
	_angle=INITIAL
	_pitch=EYE
	_zoom=1.
	_centre=Vector2.ZERO
	_spin=0.
	set_process(false)
	_pivot.rotation.y=_angle
	_aim()

func turn_stick(look:Vector2,dt:float)->void:
	if _held:return
	_spin=0.
	set_process(false)
	var step:=look*minf(dt,.06)*(.45+.55*look.length_squared())
	_angle=wrapf(_angle+step.x*2.65,-PI,PI)
	_pivot.rotation.y=_angle
	magnify(exp(step.y*1.35),size*.5)

func _visibility()->void:
	if not _view:return
	var shown:=is_visible_in_tree()
	_view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE if shown else SubViewport.UPDATE_DISABLED
	_view.process_mode=Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
	_end_drag()
	_spin=.0
	set_process(false)

func _end_drag()->void:
	_held=false
	mouse_default_cursor_shape=CURSOR_DRAG

func _gui_input(event:InputEvent)->void:
	if not _pivot:return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			magnify(1.20 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.20,event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			_spin=.0
			set_process(false)
			if event.double_click:
				reset_view()
			else:
				_held=true
				mouse_default_cursor_shape=CURSOR_MOVE
				_last_move=Time.get_ticks_msec()
		else:
			_end_drag()
			if Time.get_ticks_msec()-_last_move>85:_spin=.0
			set_process(absf(_spin)>.025)
		accept_event()
	elif _held and event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT)==0:
			_end_drag()
			return
		var now:=Time.get_ticks_msec()
		var dx:float=event.relative.x*.012
		_angle=wrapf(_angle+dx,-PI,PI)
		_pitch=clampf(_pitch+event.relative.y*.0011,-.032,.165)
		_spin=clampf(dx*1000./maxf(8.,float(now-_last_move)),-1.55,1.55)
		_last_move=now
		_pivot.rotation.y=_angle
		_aim()
		accept_event()

func _process(dt:float)->void:
	if not _pivot or _held:return
	var decay:=exp(-9.8*dt)
	_angle=wrapf(_angle+_spin*(1.-decay)/9.8,-PI,PI)
	_pivot.rotation.y=_angle
	_spin*=decay
	if absf(_spin)<.025:set_process(false)


