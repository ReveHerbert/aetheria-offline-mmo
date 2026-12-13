extends CanvasLayer

# Only the preview wears the selected finish until the player confirms.
const Forge=preload("res://code/mariner_ui.gd")
const Frames=preload("res://code/vesper_frames.gd")
const Wyrm=preload("res://code/twin_wyvern.gd")
const Title=preload("res://art/cinzel.ttf")
const NAMES:=["Stormglass","Sunken Crown","Night Orchid","Wizard"]
const NOTES:=["Sea glass and frost","Gilt scales and amber","Violet and moonstone","Return to your wizard"]
const COLORS:=[Color("#83e4e6"),Color("#f4bd6f"),Color("#d0aff6"),Color("#c1d9c5")]
const PLATE:=Vector2(902,550)
const STAGE:=Rect2(34,99,534,356)
const APPLY:=Rect2(595,465,272,50)
const CANCEL:=Rect2(749,33,118,39)
const BREATH:=Rect2(401,471,167,37)
var game
var active:=false
var _hint:=Button.new()
var _veil:=ColorRect.new()
var _menu:=Control.new()
var _glass:=TextureRect.new()
var _screen:SubViewport
var _artist=Wyrm.new()
var _body:Node3D
var _pick:=0
var _worn:=3
var _skin:=0
var _over:=-1
var _angle:=-.26
var _drag:=false
var _rest:=0.
var _cast:=false
var _failed:=false
var _pad:=false

func setup(g)->void:
	game=g
	name="NacreChoice"
	layer=37
	add_child(_hint)
	_hint.name="WyvernForms"
	_hint.text="Nacrewing    ·    F9"
	_hint.tooltip_text="Preview wyvern skins or return to your wizard."
	_hint.focus_mode=Control.FOCUS_NONE
	_hint.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	_hint.add_theme_font_override("font",ThemeDB.fallback_font)
	_hint.add_theme_font_size_override("font_size",17)
	Forge.skin(_hint,false,4.)
	_hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hint.offset_left=-193.
	_hint.offset_right=-24.
	_hint.offset_top=102.
	_hint.offset_bottom=136.
	_hint.pressed.connect(open)
	_hint.hide()
	_veil.name="Wardrobe"
	_veil.color=Color("#030b13c9")
	_veil.mouse_filter=Control.MOUSE_FILTER_STOP
	_veil.hide()
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.add_child(_menu)
	_menu.size=PLATE
	_menu.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_menu.draw.connect(_paint)
	_veil.resized.connect(_fit)
	_menu.add_child(_glass)
	_glass.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_glass.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_glass.position=STAGE.position
	_glass.size=STAGE.size
	_fit()

func _fit()->void:
	var fit:=clampf(minf((_veil.size.x-28.)/PLATE.x,(_veil.size.y-28.)/PLATE.y),.1,1.08)
	_menu.scale=Vector2.ONE*fit
	_menu.position=((_veil.size-PLATE*fit)*.5).round()

func _available()->bool:
	return is_instance_valid(game) and game.town and not game.ending_session and game.gates.pending<0 and game.hud.visible and game.hud.page=="" and game.arena.state=="" and not game.arena.choosing and not game.has_node("TableMatch")

func open()->bool:
	if active or not _available():return false
	game.world.view.release()
	game.mount_motion.release_controls()
	game.leap.release(true)
	game.walk_target=null
	game.primary_keys.clear()
	game.held_basic=false
	game.auto_attack=false
	game.hud.harbor_dock.finish_pad()
	game.harbor_pad.suspend()
	game.hud.clear_spell_tip()
	game.hud.page="nacre"
	game.hud.refresh(0.)
	_pad=game.harbor_pad.using_pad
	_skin=clampi(int(game.profile.get("nacre_skin",0)),0,2)
	_worn=_skin if game.profile.get("nacrewing",false) else 3
	_pick=_skin
	active=true
	_failed=false
	_over=-1
	_drag=false
	_cast=false
	_angle=-.11
	_rest=.7
	_hint.hide()
	_veil.show()
	_fit()
	_make_stage()
	_menu.queue_redraw()
	return true

func close()->void:
	if not active:return
	active=false
	_drag=false
	_veil.hide()
	_glass.texture=null
	if is_instance_valid(_screen):
		_screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_screen.queue_free()
	_screen=null
	_body=null
	if is_instance_valid(game) and game.hud.page=="nacre":
		game.hud.page=""
		game.harbor_pad.suspend()
		game.hud.refresh(0.)

func _make_stage()->void:
	_screen=SubViewport.new()
	_screen.name="FrostGallery"
	_screen.size=Vector2i(900,600)
	_screen.own_world_3d=true
	_screen.transparent_bg=true
	_screen.gui_disable_input=true
	_screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(_screen)
	_glass.texture=_screen.get_texture()
	_glass.show()
	var camera:=Camera3D.new()
	_screen.add_child(camera)
	camera.fov=29.
	camera.current=true
	camera.look_at_from_position(Vector3(4.8,5.9,7.2),Vector3(0,1.34,-.81),Vector3.UP)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#b4cae5")
	env.ambient_light_energy=.62
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	camera.environment=env
	_light(Vector3(-48.,-32.,0.),Color("#ffeacf"),1.74)
	_light(Vector3(-22.,147.,0.),Color("#9bcaff"),1.85)
	_body=_artist.make(0,_skin)
	_screen.add_child(_body)
	_body.rotation.y=_angle

func _light(angles:Vector3,tint:Color,power:float)->void:
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=angles
	sun.light_color=tint
	sun.light_energy=power
	_screen.add_child(sun)

func _process(dt:float)->void:
	if not active:
		_hint.visible=_available() and game.hud.harbor_dock.modulate.a>.5
		return
	if not game.town or game.hud.page!="nacre" or game.ending_session:
		close()
		return
	if _pick==3 or not is_instance_valid(_body):return
	_rest=maxf(0.,_rest-dt)
	if not _drag and _rest<=0.:_angle=wrapf(_angle+minf(dt,.05)*.33,-PI,PI)
	_body.rotation.y=_angle
	_artist.pose(_body,false,_cast,minf(dt,.05))
	_cast=false

func _slot(i:int)->Rect2:
	return Rect2(595,99+i*88,272,76)

func _hit(p:Vector2)->int:
	for i in 4:
		if _slot(i).has_point(p):return i
	if APPLY.has_point(p):return 4
	if CANCEL.has_point(p):return 5
	if _pick!=3 and BREATH.has_point(p):return 6
	return -1

func _choose(i:int)->void:
	_pick=posmod(i,4)
	_drag=false
	_cast=false
	_glass.visible=_pick!=3
	_screen.render_target_update_mode=SubViewport.UPDATE_DISABLED if _pick==3 else SubViewport.UPDATE_ALWAYS
	if _pick!=3:
		_skin=_pick
		_artist.dress(_body,_skin)
	_menu.queue_redraw()

func _action(i:int)->void:
	if i>=0 and i<4:_choose(i)
	elif i==4:
		var enabled:=_pick!=3
		_failed=not game.set_nacrewing(enabled,_skin)
		if _failed:_menu.queue_redraw()
		else:close()
	elif i==5:close()
	elif i==6 and _pick!=3:_cast=true

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:_drag=false

func _input(e:InputEvent)->void:
	if not active:return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo:
		_pad=false
		var key:Key=e.physical_keycode if e.physical_keycode else e.keycode
		match key:
			KEY_ESCAPE,KEY_F9:close()
			KEY_ENTER,KEY_KP_ENTER:_action(4)
			KEY_SPACE:_action(6)
			KEY_UP,KEY_LEFT:_choose(_pick-1)
			KEY_DOWN,KEY_RIGHT:_choose(_pick+1)
			KEY_1,KEY_2,KEY_3:_choose(key-KEY_1)
			KEY_0:_choose(3)
		_menu.queue_redraw()
	elif e is InputEventJoypadButton and e.pressed:
		_pad=true
		match e.button_index:
			JOY_BUTTON_A:_action(4)
			JOY_BUTTON_B,JOY_BUTTON_BACK:close()
			JOY_BUTTON_X:_action(6)
			JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_LEFT:_choose(_pick-1)
			JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_RIGHT:_choose(_pick+1)
		_menu.queue_redraw()
	elif e is InputEventMouse:
		var p:Vector2=_menu.get_global_transform_with_canvas().affine_inverse()*e.position
		var hit:=_hit(p)
		if hit!=_over or _pad:
			_over=hit
			_pad=false
			_menu.queue_redraw()
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			_drag=e.pressed and STAGE.has_point(p) and _pick!=3
			if e.pressed:_action(hit)
		elif e is InputEventMouseMotion and _drag:
			_angle=wrapf(_angle+e.relative.x*.012,-PI,PI)
			_rest=3.

func _line(s:String,x:float,y:float,w:float,pt:int,tint:Color,serif:=false,center:=false)->void:
	var f:Font=Title if serif else ThemeDB.fallback_font
	var align:=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	_menu.draw_string_outline(f,Vector2(x,y),s,align,w,pt,2,Color("#04090be8"))
	_menu.draw_string(f,Vector2(x,y),s,align,w,pt,tint)

func _control(r:Rect2,s:String,id:int,main:=false)->void:
	var lit:=_over==id
	Forge.plate(_menu,r,Color("#45625c") if lit else Forge.JADE if main else Forge.PETROL,Color("#112220") if main else Forge.INK,Forge.LIGHT if lit or main else Forge.ETCH,8.)
	_line(s,r.position.x+4,r.get_center().y+6,r.size.x-8,20 if main else 17,Forge.IVORY if lit or main else Forge.SILVER,false,true)

func _paint()->void:
	if not active:return
	Forge.frame(_menu)
	var hue:Color=COLORS[_pick]
	Forge.rose(_menu,Vector2(62,55),23.)
	_line("Nacrewing",100,68,335,36,Forge.IVORY,true)
	_line("Save failed · Retry" if _failed else "FROST WYVERN",386,62,185,16,Color("ffc678") if _failed else hue)
	_control(CANCEL,"Back   "+("B" if _pad else "Esc"),5)
	var center:=STAGE.get_center()
	Forge.plate(_menu,STAGE.grow(3.),Color("#162229"),Color("#080d11"),Forge.BRASS,16.)
	_menu.draw_texture_rect(Forge.SLATE,STAGE.grow(-5.),false,Color(hue,.085))
	# A softly engraved astronomical dial behind the live model.
	for i in 12:
		_menu.draw_circle(center,157.-i*11.,Color(hue,.012),true,-1.,true)
	for radius in [132.,145.,149.]:
		_menu.draw_arc(center,radius,0.,TAU,128,Color(Forge.BRASS,.39),1.,true)
	for i in 72:
		var v:=Vector2.from_angle(i*TAU/72.)
		_menu.draw_line(center+v*134.,center+v*(149. if i%6==0 else 139.),Color(Forge.LIGHT,.41),1.,true)
		if i%18==0:Forge.gem(_menu,center+v*149.,5.,hue)
	if _pick==3:
		Frames.cameo(_menu,center,244.,int(game.profile.look),true,true)
		_line(str(game.profile.hero_name),52,494,505,24,Forge.LIGHT,true,true)
	else:
		_line("D-pad to choose a form" if _pad else "Drag to rotate   ·   1–3 skins   ·   0 wizard",42,494,354,17,Forge.SILVER)
		_control(BREATH,"Breath   "+("X" if _pad else "Space"),6)
	for i in 4:
		var r:=_slot(i)
		var p:=r.position
		var selected:=i==_pick
		var tone:Color=COLORS[i]
		Forge.plate(_menu,r,Color("#304145") if selected else Forge.PETROL if _over==i else Forge.NIGHT,Color("#0c1719"),tone if selected else Forge.LIGHT if _over==i else Forge.ETCH,9.)
		if selected:Forge.socket(_menu,r.grow(-4.),Color(tone,.53))
		if i==3:Frames.cameo(_menu,p+Vector2(36,38),48.,int(game.profile.look))
		else:
			_menu.draw_circle(p+Vector2(36,38),22.,Forge.INK,true,-1.,true)
			_menu.draw_arc(p+Vector2(36,38),22.,0.,TAU,44,Forge.ETCH,1.,true)
			for j in [-1,1]:Forge.gem(_menu,p+Vector2(36+j*10,41),7.,tone.darkened(.36))
			Forge.gem(_menu,p+Vector2(36,36),15.,tone)
		_line(NAMES[i],p.x+69,p.y+32,188,19,tone if selected else Forge.IVORY,true)
		_line("Equipped" if _worn==i else NOTES[i],p.x+69,p.y+56,188,16,Forge.LIGHT if _worn==i else Forge.SILVER)
	_control(APPLY,("Use wizard" if _pick==3 else "Use wyvern")+"     "+("A" if _pad else "Enter"),4,true)
