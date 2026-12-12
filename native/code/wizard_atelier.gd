extends VBoxContainer

const Portraits = preload("res://code/wizard_portraits.gd")
const Transmog = preload("res://code/transmog.gd")
const WEAVES = [
	"Ash-gray wool and weathered felt",
	"Silver filigree and midnight velvet",
	"Indigo robes and engraved brass",
	"Ivory vestments and a veiled gaze",
	"Reed-green cloth and a pilgrim's mantle",
	"Blackened metal and a gilded mask",
]
const BRASS := Color("#bca77f")
const SILVER := Color("#adbcc1")

var view := SubViewport.new()
var turntable := Node3D.new()
var camera := Camera3D.new()
var figure: Node3D
var selected := -1
var portrait_mode := false
var _hud
var _game
var _preview := TextureRect.new()
var _looks := ItemList.new()
var _heading: Label
var _weave: Label
var _framing: Button
var _renderer: Node3D
var _dragging := false
var draft := {}
var slot := -1
var _slots: Array[Button] = []
var _styles: Array[Button] = []
var _apply: Button
var _revert: Button
var _cast: Button
var _status: Label

func setup(hud,mode:="wizard") -> void:
	_hud=hud
	_game=hud.game
	if mode!="wizard":
		slot=2 if mode=="mount_style" else 0
		draft=_game.profile.transmog.duplicate()
	name="WizardAtelier"
	size_flags_horizontal=SIZE_EXPAND_FILL
	size_flags_vertical=SIZE_EXPAND_FILL
	add_theme_constant_override("separation",10)
	var heading := HBoxContainer.new()
	heading.add_child(hud.label("Wizard Atelier" if slot<0 else "Transmogrification",32,true))
	var location: Label=hud.label("Lysmer",17,false,BRASS)
	location.size_flags_horizontal=SIZE_EXPAND_FILL
	heading.add_child(location)
	heading.add_theme_constant_override("separation",16)
	add_child(heading)
	if slot<0:
		heading.add_child(command("OpenTransmog","Transmog",hud.open.bind("transmog")))
	else:
		heading.add_child(command("OpenWizard","Wizard",hud.open.bind("wizard")))
		heading.add_child(command("OpenStable","Stables",hud.open.bind("stable")))
	heading.add_child(command("CloseAtelier","Close   Esc",hud.close))
	var body := HBoxContainer.new()
	body.size_flags_vertical=SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",18)
	add_child(body)
	var choices := VBoxContainer.new()
	choices.custom_minimum_size.x=238.
	choices.add_theme_constant_override("separation",7)
	body.add_child(choices)
	if slot<0:_wizard_choices(choices,hud)
	else:_style_choices(choices,hud)
	_gallery(body,hud)

func _wizard_choices(choices:VBoxContainer,hud) -> void:
	choices.add_child(hud.label("Wizard name",17,false,SILVER))
	var field := LineEdit.new()
	field.name="WizardName"
	field.text=_game.profile.hero_name
	field.max_length=16
	field.add_theme_font_override("font",hud.words)
	field.add_theme_font_size_override("font_size",19)
	field.add_theme_stylebox_override("normal",hud.style(Color("#101a20"),Color("#53616a")))
	choices.add_child(field)
	field.text_changed.connect(_change_name)
	field.text_submitted.connect(func(value):_change_name(value);field.release_focus())
	field.focus_exited.connect(func():_change_name(field.text);field.text=_game.profile.hero_name)
	choices.add_child(hud.label("Appearance",19,true))
	_looks.name="AppearanceList"
	_looks.size_flags_vertical=SIZE_EXPAND_FILL
	_looks.fixed_icon_size=Vector2i(43,48)
	_looks.add_theme_font_override("font",hud.words)
	_looks.add_theme_font_size_override("font_size",18)
	_looks.add_theme_constant_override("v_separation",7)
	_looks.add_theme_constant_override("icon_margin",9)
	_looks.add_theme_stylebox_override("panel",hud.style(Color("#10191de8"),Color("#47545a")))
	var highlight: StyleBoxFlat=hud.style(Color("#273940"),BRASS)
	highlight.border_width_left=3
	_looks.add_theme_stylebox_override("selected",highlight)
	_looks.add_theme_stylebox_override("selected_focus",highlight)
	_looks.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for id in _game.LOOKS.size():
		var portrait := AtlasTexture.new()
		portrait.atlas=Portraits.ATLAS
		portrait.region=Portraits.region(id)
		portrait.filter_clip=true
		_looks.add_item(_game.LOOKS[id],portrait)
	choices.add_child(_looks)
	_looks.item_selected.connect(load_look)

func _style_choices(choices:VBoxContainer,hud) -> void:
	choices.custom_minimum_size.x=293.
	choices.add_child(hud.label("Appearance",20,true))
	for i in Transmog.SLOTS.size():
		var tab := command("Slot"+str(i),"",_select_slot.bind(i))
		tab.alignment=HORIZONTAL_ALIGNMENT_LEFT
		choices.add_child(tab)
		_slots.append(tab)
	choices.add_child(hud.label("Collection",20,true))
	for style in Transmog.STYLES.size():
		var item := command("Style"+str(style),Transmog.STYLES[style],_select_style.bind(style))
		choices.add_child(item)
		_styles.append(item)
	_status=hud.label("",16,false,SILVER)
	_status.size_flags_vertical=SIZE_EXPAND_FILL
	_status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	choices.add_child(_status)
	var actions:=HBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	choices.add_child(actions)
	_revert=command("RevertStyles","Revert",_revert_styles,"Discard unapplied changes")
	_apply=command("ApplyStyles","Apply",_apply_styles,"Apply for this session only" if _game.get("free_flight")==true else "Save all three appearances")
	for action in [_revert,_apply]:
		action.size_flags_horizontal=SIZE_EXPAND_FILL
		actions.add_child(action)
	_apply.add_theme_stylebox_override("normal",hud.style(Color("#163942"),Color("#7dbeb4")))

func _select_slot(id:int) -> void:
	var switching:bool=(slot==2)!=(id==2)
	slot=id
	if switching:
		turntable.rotation.y=.96 if slot==2 else .35
		portrait_mode=false
		_framing.text="Portrait"
	_preview_style()

func _select_style(style:int) -> void:
	draft[Transmog.SLOTS[slot]]=style
	_preview_style()

func _revert_styles() -> void:
	draft=_game.profile.transmog.duplicate()
	_preview_style()

func _apply_styles() -> void:
	if not _game.town or draft==_game.profile.transmog:return
	_game.profile.transmog=Transmog.sanitize(draft)
	_game.rebuild_player()
	_game.save()
	_update_choices()
	_status.text="Applied for this session only." if _game.get("free_flight")==true else "Appearance saved. Stats unchanged."

func _highlight(item:Button,active:bool) -> void:
	if active:item.add_theme_stylebox_override("normal",_hud.style(Color("#223c49"),Color("#87c8c0")))
	else:item.add_theme_stylebox_override("normal",_hud.style(Color("#101924eb"),Color("#42515c")))

func _update_choices() -> void:
	for i in _slots.size():
		var key:String=Transmog.SLOTS[i]
		_slots[i].text=key.capitalize()+"    /    "+Transmog.STYLES[draft[key]]
		_highlight(_slots[i],i==slot)
	for i in _styles.size():
		_styles[i].accessibility_description=Transmog.THREADS[i][slot]
		_highlight(_styles[i],i==draft[Transmog.SLOTS[slot]])
	_apply.disabled=draft==_game.profile.transmog
	_revert.disabled=_apply.disabled
	_status.text="Appearance only. Stats unchanged." if _apply.disabled else "Preview only. Apply to save all changes."
	if _game.get("free_flight")==true:_status.text="Free Flight. Changes are temporary." if _apply.disabled else "Preview only. Apply for this session."

func _preview_style() -> void:
	_update_choices()
	if is_instance_valid(figure):figure.free()
	_cast.visible=slot!=2
	_framing.visible=slot!=2
	if slot==2:
		var id:int=_game.profile.mount
		figure=_game.world.instance("mount%d"%id)
		Transmog.dress_mount(figure,id,draft)
		preload("res://code/mount_stature.gd").apply(figure,_game.profile,id)
		turntable.add_child(figure)
		_game.animate(figure,"idle")
		_heading.text=_game.MOUNTS[id]
	else:
		selected=-1
		load_look(_game.profile.look)
	var style:int=draft[Transmog.SLOTS[slot]]
	_weave.text=Transmog.THREADS[style][slot]
	_preview.tooltip_text="Drag to turn the mount." if slot==2 else "Drag to turn the Wizard. Scroll to change framing."
	_aim_camera()

func _gallery(body:HBoxContainer,hud) -> void:
	var gallery := VBoxContainer.new()
	gallery.size_flags_horizontal=SIZE_EXPAND_FILL
	gallery.add_theme_constant_override("separation",6)
	body.add_child(gallery)
	var frame := PanelContainer.new()
	var bezel: StyleBoxFlat=hud.style(Color("#11191e"),Color("#77756a"))
	bezel.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel",bezel)
	frame.size_flags_vertical=SIZE_EXPAND_FILL
	gallery.add_child(frame)
	var chamber:=TextureRect.new()
	chamber.texture=load("res://art/atelier_chamber.webp")
	chamber.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	chamber.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	chamber.mouse_filter=MOUSE_FILTER_IGNORE
	frame.add_child(chamber)
	_preview.name="LiveFigure"
	_preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode=TextureRect.STRETCH_SCALE
	_preview.mouse_default_cursor_shape=CURSOR_HSIZE
	_preview.mouse_filter=MOUSE_FILTER_STOP
	_preview.tooltip_text="Drag to turn the Wizard. Scroll to change framing."
	frame.add_child(_preview)
	var caption := HBoxContainer.new()
	gallery.add_child(caption)
	_heading=hud.label("",23,true)
	_heading.size_flags_horizontal=SIZE_EXPAND_FILL
	caption.add_child(_heading)
	_weave=hud.label("",15,false,SILVER)
	gallery.add_child(_weave)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation",7)
	caption.add_child(controls)
	controls.add_child(command("TurnLeft","‹",rotate_by.bind(-PI/8.),"Turn left"))
	controls.add_child(command("TurnRight","›",rotate_by.bind(PI/8.),"Turn right"))
	_framing=command("PortraitView","Portrait",set_framing)
	controls.add_child(_framing)
	_cast=command("PreviewCast","Cast",preview_cast,"Preview the casting motion")
	controls.add_child(_cast)
	build_studio()
	_preview.gui_input.connect(_gesture)
	_preview.resized.connect(_resize_preview)
	get_viewport().size_changed.connect(_resize_preview,CONNECT_DEFERRED)
	_resize_preview()
	if slot<0:
		load_look(_game.profile.look)
	else:
		_looks.free()
		if slot==2:turntable.rotation.y=.96
		_preview_style()

func command(id:String, title:String, action:Callable, tip:="") -> Button:
	var button: Button=_hud.button(title,action)
	button.name=id
	button.tooltip_text=tip
	button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	button.alignment=HORIZONTAL_ALIGNMENT_CENTER
	return button

func _change_name(value:String) -> void:
	var cleaned:=value.strip_edges()
	if cleaned.is_empty():cleaned="Aster"
	if _game.profile.hero_name==cleaned:return
	_game.profile.hero_name=cleaned
	_game.save()

func load_look(id:int) -> void:
	if id<0 or id>=_game.LOOKS.size() or id==selected:return
	selected=id
	if id!=_game.profile.look:_game.equip("wizard",id)
	if is_instance_valid(figure):figure.free()
	figure=load("res://assets/wizard%d.scn"%id).instantiate()
	preload("res://code/churchwarden.gd").fit(figure,id,true)
	Transmog.dress_wizard(figure,id,_game.profile.transmog if slot<0 else draft)
	turntable.add_child(figure)
	var animator: AnimationPlayer=figure.get_node("Animator")
	animator.animation_finished.connect(_finish_preview)
	animator.play("idle")
	_heading.text=_game.LOOKS[id]
	_weave.text=WEAVES[id]
	if slot<0:_looks.select(id)

func _finish_preview(clip:StringName) -> void:
	if clip==&"cast" and is_instance_valid(figure):
		figure.get_node("Animator").play("idle",.12)

func rotate_by(angle:float) -> void:
	turntable.rotation.y=wrapf(turntable.rotation.y+angle,-PI,PI)

func set_framing() -> void:
	if slot==2:return
	portrait_mode=not portrait_mode
	_framing.text="Full figure" if portrait_mode else "Portrait"
	_aim_camera()

func preview_cast() -> void:
	if is_instance_valid(figure):
		var animator: AnimationPlayer=figure.get_node("Animator")
		animator.play("cast",.055)
		animator.seek(0.,true)

func _gesture(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			_dragging=event.pressed
		elif event.pressed and ((event.button_index==MOUSE_BUTTON_WHEEL_UP and not portrait_mode) or (event.button_index==MOUSE_BUTTON_WHEEL_DOWN and portrait_mode)):
			set_framing()
	elif event is InputEventMouseMotion and _dragging:
		_dragging=(event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0
		if _dragging:rotate_by(event.relative.x*.012)
	_preview.accept_event()

func _resize_preview() -> void:
	var pixels:=_preview.size*_preview.get_screen_transform().get_scale().abs()
	if pixels.x<2 or pixels.y<2:return
	var pixel_scale:=minf(1.35,minf(1536./pixels.x,1200./pixels.y))
	view.size=Vector2i((pixels*pixel_scale).round()).max(Vector2i(2,2))
	if slot==2 and camera.is_inside_tree():_aim_camera()

func _aim_camera() -> void:
	if slot==2:
		preload("res://code/mount_preview.gd").place(camera,view.size,_game.profile.mount,1.,preload("res://code/mount_stature.gd").scale_for(_game.profile,_game.profile.mount))
		return
	camera.far=20.
	var aim:=Vector3(0,1.72,.03) if portrait_mode else Vector3(0,1.19,0)
	camera.position=aim+(Vector3(0,.041,1.29) if portrait_mode else Vector3(0,.49,5.06))
	if not portrait_mode and slot>=0:camera.position.z+=.32
	camera.look_at(aim)

func build_studio() -> void:
	view.name="AtelierWorld"
	view.world_3d=World3D.new()
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_4X
	view.anisotropic_filtering_level=Viewport.ANISOTROPY_16X
	view.size=Vector2i(640,480)
	add_child(view)
	_preview.texture=view.get_texture()
	_renderer=Node3D.new()
	view.add_child(_renderer)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#18252e")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#a1b7c8")
	env.ambient_light_energy=.43
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.ssao_enabled=_game.graphics.forward_plus and _game.profile.ambient_occlusion
	env.ssao_radius=.14
	env.ssao_intensity=1.
	var room:=WorldEnvironment.new()
	room.environment=env
	_renderer.add_child(room)
	studio_light(Vector3(-2.7,3.1,3.7),Color("#f1dfca"),1.04,false)
	studio_light(Vector3(2.4,2.4,2.),Color("#a4c2d6"),.37,false)
	studio_light(Vector3(1.,3.,-2.6),Color("#b3cee0"),.89,true)
	plinth(.98,.075,-.071,Color("#202729"),.14)
	plinth(.96,.012,-.031,Color("#615846"),.5)
	plinth(.94,.029,-.0145,Color("#262f35"),.09)
	_renderer.add_child(turntable)
	turntable.rotation.y=.35
	camera.fov=30.
	camera.near=.04
	camera.far=20.
	_renderer.add_child(camera)
	camera.current=true
	_aim_camera()

func studio_light(at:Vector3,tint:Color,energy:float,casts_shadow:bool) -> void:
	var lamp:=DirectionalLight3D.new()
	_renderer.add_child(lamp)
	lamp.position=at
	lamp.look_at(Vector3(0,1.55,0))
	lamp.light_color=tint
	lamp.light_energy=energy
	lamp.shadow_enabled=casts_shadow
	lamp.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	lamp.directional_shadow_max_distance=5.
	lamp.light_angular_distance=.7 if casts_shadow else 0.

func plinth(radius:float,height:float,y:float,tint:Color,metal:float) -> void:
	var stage:=MeshInstance3D.new()
	var disc:=CylinderMesh.new()
	disc.top_radius=radius
	disc.bottom_radius=radius
	disc.height=height
	disc.radial_segments=72
	stage.mesh=disc
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.albedo_texture=preload("res://art/slate.webp")
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness=.83
	mat.metallic=metal
	stage.material_override=mat
	stage.position.y=y
	_renderer.add_child(stage)
