extends VBoxContainer

const Registry=preload("res://code/stable_registry.gd")
const Transmog=preload("res://code/transmog.gd")
const Enamel=preload("res://code/mariner_ui.gd")
const PALE:=Enamel.IVORY
const SILT:=Enamel.SILVER
const FOAM:=Enamel.FOAM
const PAGE_SIZE:=5
const Stature=preload("res://code/mount_stature.gd")
var size_button:Button
var page_label:Label
var previous_page:Button
var next_page:Button
var hud
var g
var preview:=SubViewport.new()
var turntable:=Node3D.new()
var camera:=Camera3D.new()
var picture:=TextureRect.new()
var choices:Array[Button]=[]
var nameplate:Label
var verse:Label
var balance:Label
var status:Label
var action:Button
var back:Button
var selected:=-1
var zoom:=1.
var figure:Node3D
var dragging:=false


func setup(ui) -> void:
	hud=ui
	g=hud.game
	name="TideStables"
	size_flags_vertical=SIZE_EXPAND_FILL
	add_theme_constant_override("separation",10)
	var header:=HBoxContainer.new()
	add_child(header)
	var title:Label=hud.label("The Stables",29,true,Enamel.LIGHT)
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	header.add_child(title)
	if g.town:
		var flight:Label=hud.label("College flight    ·    Space to rise    /    Ctrl to descend\nTo dive, double-click and drag down on the second click.",16,false,FOAM)
		if g.get("harbor_pad")!=null and g.harbor_pad.using_pad:
			var keys:Array=g.harbor_pad.flight_keys()
			flight.text="%s to climb    /    %s to descend    /    %s to land\nSqueeze gently to trim altitude. Release to hover."%keys
		flight.name="StableFlightHelp"
		flight.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		flight.size_flags_horizontal=SIZE_EXPAND_FILL
		header.add_child(flight)
	balance=hud.label("",21,false,hud.gold)
	balance.name="StableBalance"
	header.add_child(balance)
	var row:=HBoxContainer.new()
	row.size_flags_vertical=SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",24)
	add_child(row)
	var menu:=VBoxContainer.new()
	menu.custom_minimum_size.x=293.
	menu.add_theme_constant_override("separation",6)
	row.add_child(menu)
	var pager:=HBoxContainer.new()
	pager.visible=Registry.NAMES.size()>PAGE_SIZE
	menu.add_child(pager)
	previous_page=hud.button("Prev",change_page.bind(-1))
	previous_page.name="StablePrev"
	previous_page.tooltip_text="Previous page (Page Up)"
	next_page=hud.button("Next",change_page.bind(1))
	next_page.name="StableNext"
	next_page.tooltip_text="Next page (Page Down)"
	page_label=hud.label("",17,false,PALE)
	page_label.name="StablePage"
	page_label.size_flags_horizontal=SIZE_EXPAND_FILL
	page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	pager.add_child(previous_page)
	pager.add_child(page_label)
	pager.add_child(next_page)
	for nav in [previous_page,next_page]:
		nav.custom_minimum_size.x=72
		nav.alignment=HORIZONTAL_ALIGNMENT_CENTER
		nav.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		nav.focus_mode=FOCUS_NONE
	for i in Registry.NAMES.size():
		if not pager.visible and i in [0,3]:
			var section:=hud.label("Harbor companions" if i==0 else "From the far tides",16,true,SILT) as Label
			section.custom_minimum_size.y=34.
			section.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
			menu.add_child(section)
		var btn:Button=hud.button("",show_mount.bind(i))
		btn.name="StableEntry%d"%i
		btn.draw.connect(_mount_seal.bind(btn,i))
		for state in ["hover","pressed"]:
			btn.get_theme_stylebox(state).content_margin_left=32.
		btn.clip_text=true
		btn.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.focus_mode=FOCUS_NONE
		btn.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		choices.append(btn)
		menu.add_child(btn)
	if pager.visible:
		var hint:Label=hud.label("↑ ↓  Select     PgUp / PgDn  Page",16,false,SILT)
		hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		menu.add_child(hint)
	var gap:=Control.new()
	gap.size_flags_vertical=SIZE_EXPAND_FILL
	menu.add_child(gap)
	var style:Button=hud.button("Mount appearance",func():hud.open("mount_style"))
	style.name="MountAppearance"
	style.alignment=HORIZONTAL_ALIGNMENT_CENTER
	style.tooltip_text="Customize your equipped mount."
	size_button=hud.button("",cycle_size)
	size_button.name="MountSize"
	size_button.alignment=HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(size_button)
	menu.add_child(style)
	var pane:=VBoxContainer.new()
	pane.size_flags_horizontal=SIZE_EXPAND_FILL
	row.add_child(pane)
	nameplate=hud.label("",24,true,Enamel.IVORY)
	nameplate.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	nameplate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	pane.add_child(nameplate)
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.size_flags_vertical=SIZE_EXPAND_FILL
	picture.mouse_filter=MOUSE_FILTER_STOP
	picture.mouse_default_cursor_shape=CURSOR_DRAG
	picture.draw.connect(Enamel.filigree.bind(picture,9.))
	picture.accessibility_name="Mount preview"
	picture.accessibility_description="Drag to turn. Scroll to zoom."
	picture.gui_input.connect(gesture)
	picture.resized.connect(resize_preview)
	get_viewport().size_changed.connect(resize_preview,CONNECT_DEFERRED)
	pane.add_child(picture)
	verse=hud.label("",18,false,SILT)
	verse.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	verse.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	verse.custom_minimum_size.y=48.
	pane.add_child(verse)
	var bottom:=HBoxContainer.new()
	bottom.add_theme_constant_override("separation",14)
	add_child(bottom)
	status=hud.label("",18,false,FOAM)
	status.size_flags_horizontal=SIZE_EXPAND_FILL
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.name="StableStatus"
	bottom.add_child(status)
	back=hud.button("Close    Esc",leave)
	back.name="StableBack"
	bottom.add_child(back)
	action=hud.button("",choose)
	action.custom_minimum_size.x=230.
	action.alignment=HORIZONTAL_ALIGNMENT_CENTER
	action.name="StableAction"
	Enamel.skin(action,true)
	bottom.add_child(action)
	studio()
	show_mount(g.profile.mount)

func studio() -> void:
	preview.world_3d=World3D.new()
	preview.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	preview.size=Vector2i(1260,690)
	preview.msaa_3d=Viewport.MSAA_4X
	preview.anisotropic_filtering_level=Viewport.ANISOTROPY_16X
	add_child(preview)
	picture.texture=preview.get_texture()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#0c131d")
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#97b8cf")
	env.ambient_light_energy=.39
	env.glow_enabled=true
	env.glow_intensity=.21
	env.ssao_enabled=g.graphics.forward_plus and g.profile.ambient_occlusion
	camera.environment=env
	camera.fov=30.
	preview.add_child(camera)
	for light in [[Vector3(-33,-39,0),"#ffe3bc",1.72],[Vector3(-24,141,0),"#98bbc9",1.82],[Vector3(-74,43,0),"#b1ceff",.45]]:
		var key:=DirectionalLight3D.new()
		key.rotation_degrees=light[0]
		key.light_color=Color(light[1])
		key.light_energy=light[2]
		key.shadow_enabled=light[2]==1.72
		preview.add_child(key)
	var pool:=MeshInstance3D.new()
	var disc:=PlaneMesh.new()
	disc.size=Vector2(86.,86.)
	pool.mesh=disc
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://code/stable_pool.gdshader")
	ink.set_shader_parameter("tide",preload("res://art/slate.webp"))
	ink.set_shader_parameter("valley",preload("res://art/blue_hour.png"))
	var horizon:=MeshInstance3D.new()
	var canvas:=QuadMesh.new()
	canvas.size=Vector2(2.,2.)
	horizon.mesh=canvas
	horizon.position=Vector3(0,0,-1.)
	horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var distance:ShaderMaterial=ink.duplicate()
	distance.set_shader_parameter("horizon",true)
	horizon.material_override=distance
	camera.add_child(horizon)
	pool.material_override=ink
	pool.position.y=-.012
	preview.add_child(pool)
	preview.add_child(turntable)

func resize_preview() -> void:
	var size_px:=picture.size*picture.get_screen_transform().get_scale().abs()
	if size_px.x>2 and size_px.y>2:
		preview.size=Vector2i((size_px*minf(1.48,1800./size_px.x)).round())
		if selected>=0 and camera.is_inside_tree():frame()

func gesture(event:InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:dragging=event.pressed
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom+(-.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .1),.6,1.35)
			frame()
	elif event is InputEventMouseMotion and dragging:
		dragging=(event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0
		if dragging:turntable.rotation.y+=event.relative.x*.012
	picture.accept_event()

func change_page(step:int) -> void:
	var target:=floori(float(selected)/PAGE_SIZE)+step
	if target<0 or target*PAGE_SIZE>=choices.size():return
	show_mount(mini(target*PAGE_SIZE+selected%PAGE_SIZE,choices.size()-1))

func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or not hud or hud.page!="stable" or is_queued_for_deletion():return
	if not (event is InputEventKey and event.pressed):return
	var key:int=event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
	if key not in [KEY_PAGEUP,KEY_PAGEDOWN,KEY_UP,KEY_DOWN,KEY_HOME,KEY_END,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:return
	if key in [KEY_ENTER,KEY_KP_ENTER]:
		# Block modified shortcuts before a focused button sees ui_accept.
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
			get_viewport().set_input_as_handled()
			return
		if get_viewport().gui_get_focus_owner()!=null:return
	get_viewport().set_input_as_handled()
	if event.echo:return
	match key:
		KEY_ESCAPE:leave()
		KEY_PAGEUP:change_page(-1)
		KEY_PAGEDOWN:change_page(1)
		KEY_UP,KEY_DOWN,KEY_HOME,KEY_END:
			var target:=selected+(-1 if key==KEY_UP else 1)
			if key==KEY_HOME:target=0
			if key==KEY_END:target=choices.size()-1
			if target!=selected and target>=0 and target<choices.size():show_mount(target)
		KEY_ENTER,KEY_KP_ENTER:
			if not action.disabled:choose()

func frame() -> void:
	var factor:=Stature.scale_for(g.profile,selected)
	var ref_size:=maxf(Stature.NATIVE[selected],factor)
	preload("res://code/mount_preview.gd").place(camera,preview.size,selected,zoom,ref_size)
	var level:=Stature.choice(g.profile,selected)
	size_button.text="Size    ·    %s    %d%%"%[Stature.LABELS[level],roundi(factor*100.)]
	size_button.accessibility_name=Registry.NAMES[selected]+"    ·    "+size_button.text
	var info:="Next size   ·   %s. Travel speed stays the same."%Stature.LABELS[(level+1)%3]
	if selected in Stature.DRAGONS:info+="\nGrand and Titan unfold at full size in the hub. Portals use a compact form."
	if g.free_flight:info+=" Session only."
	size_button.tooltip_text=info
	size_button.accessibility_description=info

func cycle_size()->void:
	if selected<0 or not is_instance_valid(figure):return
	var previous:Dictionary=g.profile.get("mount_sizes",{})
	var options:=previous.duplicate()
	options[str(selected)]=(Stature.choice(g.profile,selected)+1)%3
	g.profile.mount_sizes=options
	if g.save()!=OK:
		g.profile.mount_sizes=previous
		status.text="Size unchanged. Save failed. Try again."
		return
	Stature.apply(figure,g.profile,selected)
	if g.town and g.riding and g.profile.mount==selected:
		g.rebuild_player()
		g.world.follow(g.player.position,1.,true)
	frame()
	update_book()

func show_mount(id:int) -> void:
	if id<0 or id>=choices.size():return
	# After changing rows, Enter should act on the new selection, not a stale Close button.
	if selected>=0 and id!=selected and is_inside_tree():
		var focused:=get_viewport().gui_get_focus_owner()
		if focused and is_instance_valid(hud.modal) and hud.modal.is_ancestor_of(focused):
			focused.release_focus()
	if is_instance_valid(figure):figure.free()
	selected=id

	dragging=false
	zoom=1.
	nameplate.text=Registry.NAMES[id]
	nameplate.tooltip_text=nameplate.text
	verse.text=Registry.PORTRAIT[id]
	turntable.rotation.y=.96 if id!=3 else .77
	figure=g.world.instance("mount%d"%id)
	Transmog.dress_mount(figure,id,g.profile.transmog)
	Stature.apply(figure,g.profile,id)
	turntable.add_child(figure)
	g.animate(figure,"idle")
	frame()
	update_book()

func _mount_seal(btn:Button,id:int)->void:
	var at:=Vector2(16,roundf(btn.size.y*.5))
	var equipped:bool=id==g.profile.mount
	var current:=id==selected
	var tint:=FOAM if equipped else Enamel.LIGHT if current else Enamel.ETCH
	if equipped:
		btn.draw_arc(at,9.,0.,TAU,24,Enamel.BRASS,1.,true)
	if current or equipped:
		Enamel.gem(btn,at,6.,tint)
	else:
		btn.draw_arc(at,3.8,0.,TAU,16,tint,1.,true)
	if current:
		btn.draw_line(Vector2(1,6),Vector2(1,btn.size.y-6.),FOAM,2.)
		btn.draw_line(Vector2(7,2),Vector2(btn.size.x-7.,2),Color("#b9f1d734"),1.)

func update_book() -> void:
	balance.text="%d seasonal XP"%g.season.xp
	back.text="Close    Esc"
	var first:=selected-selected%PAGE_SIZE
	var last:=mini(first+PAGE_SIZE,choices.size())
	page_label.text="%d – %d   /   %d"%[first+1,last,choices.size()]
	previous_page.disabled=first==0
	next_page.disabled=last==choices.size()
	for i in choices.size():
		choices[i].visible=i>=first and i<last
		if not choices[i].visible:continue
		var own:bool=g.owns("stable",i)
		var price:="   ·   %d"%Registry.UNLOCK_XP[i] if not own else ""
		choices[i].text=Registry.NAMES[i]+price
		choices[i].tooltip_text=choices[i].text
		choices[i].add_theme_color_override("font_color",FOAM if i==g.profile.mount else PALE)
		var accent:=i==selected
		choices[i].accessibility_name=choices[i].text
		choices[i].accessibility_description=("Equipped. " if i==g.profile.mount else "")+("Selected." if accent else "Select to preview.")
		var enamel:=Enamel.style(Color("#174648") if accent else Color("#0a2026ca"),Color("#8cc4af") if accent else Color("#365256"))
		enamel.content_margin_left=32.
		choices[i].add_theme_stylebox_override("normal",enamel)
		choices[i].queue_redraw()
	action.disabled=false
	if g.owns("stable",selected):
		status.text="Equipped   ·   Drag to turn. Scroll to zoom." if selected==g.profile.mount else "In your stable   ·   Drag to turn. Scroll to zoom."
		if g.free_flight:status.text+="   ·   Session only"
		action.text="Dismount" if g.riding and g.profile.mount==selected else "Ride"
	else:
		var threshold:int=Registry.UNLOCK_XP[selected]
		status.text="%d seasonal XP to go. Riding never spends XP."%(threshold-g.season.xp)
		if selected in [30,31,32]:status.text="Clear %s or earn %d more XP."%[g.routes[selected-12].name,threshold-g.season.xp]
		action.text="Unlock at %d XP"%threshold
		action.disabled=true

func leave() -> void:
	hud.close()

func choose() -> void:
	if not is_inside_tree() or hud.page!="stable" or not g.town:return
	if not g.owns("stable",selected):return
	if selected==g.profile.mount and g.riding:g.toggle_mount()
	else:g.equip("stable",selected)
	hud.close()
