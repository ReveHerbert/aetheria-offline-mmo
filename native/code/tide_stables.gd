extends VBoxContainer

const Registry=preload("res://code/stable_registry.gd")
const Transmog=preload("res://code/transmog.gd")
const Enamel=preload("res://code/mariner_ui.gd")
const PALE:=Enamel.IVORY
const SILT:=Enamel.SILVER
const FOAM:=Enamel.FOAM
const PAGE_SIZE:=5
const Folio=preload("res://art/stable_folio.png")
const SeaRoutes=preload("res://code/sea_routes.gd")
const SECTIONS:=["All","Mine","To unlock","Dragons","Wilds","Skies","Seas"]
# Persistent mount indices stay fixed. Only the displayed order changes.
const WILD:=[4,5,6,7,8,9,10,11,26,27,32,34,36]
const SKY:=[1,3,17,18,28,31,33,35]
const SEA:=[19,20,21,22,23,24,25,29,30]
var section:=0
var catalog:Array[int]=[]
var tabs:Array[Button]=[]
var _hint:Label
var _flight:Label
var _style:Button
var _pad:=false
var _water:MeshInstance3D
var _families:Array=[]
var _mouse_help:=""
var _neutral:=false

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
var _retry_mount:=false

func _draw()->void:
	var area:=Rect2(Vector2(-10,-10),size+Vector2(20,20))
	Enamel.plate(self,area,Color("#10262c"),Color("#070f15"),Color("#b09d724d"),6.)
	draw_texture_rect(Enamel.SLATE,area.grow(-1),false,Color("#91bec113"))

func _flourish()->void:
	var span:=nameplate.get_theme_font("font").get_string_size(nameplate.text,HORIZONTAL_ALIGNMENT_CENTER,-1,nameplate.get_theme_font_size("font_size")).x
	var centre:=nameplate.size*.5
	if centre.x-span*.5<45.:return
	for side in [-1,1]:
		var origin:=centre+Vector2(side*(span*.5+17.),0.)
		var edge:=Vector2(centre.x+side*(centre.x-9.),centre.y)
		nameplate.draw_line(origin,edge,Color("#77664c"),1.)
		Enamel.gem(nameplate,origin,4.,Enamel.LIGHT)

func _reset_view()->void:
	dragging=false
	zoom=1.
	turntable.rotation.y=.96 if selected!=3 else .77
	frame()

func _process(dt:float)->void:
	if not is_visible_in_tree() or hud.page!="stable" or selected<0:return
	var look:Vector2=g.harbor_pad.inspect_preview()
	if look.is_zero_approx():
		_neutral=true
		return
	if not _neutral:return
	if not _pad:_controls(true)
	look*=.45+.55*look.length_squared()
	turntable.rotation.y+=look.x*minf(dt,.06)*2.65
	var next:=clampf(zoom+look.y*minf(dt,.06)*.63,.6,1.35)
	if not is_equal_approx(next,zoom):
		zoom=next
		frame()

func setup(ui) -> void:
	hud=ui
	g=hud.game
	name="TideStables"
	size_flags_vertical=SIZE_EXPAND_FILL
	add_theme_constant_override("separation",8)
	hud.base.resized.connect(_fit)
	_fit()
	var header:=HBoxContainer.new()
	add_child(header)
	var title:Label=hud.label("The Stables",29,true,Enamel.LIGHT)
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	header.add_child(title)
	if g.town:
		var flight:Label=hud.label("College flight    ·    Space to rise    /    Ctrl to descend\nTo dive, double-click and drag down on the second click.",16,false,FOAM)
		_flight=flight
		_mouse_help=flight.text
		flight.name="StableFlightHelp"
		flight.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		flight.size_flags_horizontal=SIZE_EXPAND_FILL
		header.add_child(flight)
	balance=hud.label("",21,false,hud.gold)
	balance.name="StableBalance"
	header.add_child(balance)
	_families=[[],[],[],Stature.DRAGONS,WILD,SKY,SEA]
	for id in Registry.NAMES.size():
		_families[0].append(id)
		_families[1 if g.owns("stable",id) else 2].append(id)
	_families[2].sort_custom(func(a:int,b:int)->bool:
		var price:int=Registry.UNLOCK_XP[a]-Registry.UNLOCK_XP[b]
		return a<b if price==0 else price<0)
	var ledger:=HBoxContainer.new()
	ledger.name="StableFamilies"
	ledger.add_theme_constant_override("separation",4)
	add_child(ledger)
	for i in SECTIONS.size():
		var tab:Button=hud.button("%s   %d"%[SECTIONS[i],_families[i].size()],filter_by.bind(i))
		tab.name="Family%d"%i
		tab.focus_mode=FOCUS_NONE
		tab.alignment=HORIZONTAL_ALIGNMENT_CENTER
		tab.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		tab.size_flags_horizontal=SIZE_EXPAND_FILL
		tab.visible=not _families[i].is_empty()
		tab.tooltip_text="Closest seasonal milestones first" if i==2 else "Available mounts" if i==1 else SECTIONS[i]
		tab.accessibility_name=tab.text
		Enamel.skin(tab,false,6.)
		ledger.add_child(tab)
		tabs.append(tab)
	catalog.assign(_families[0])
	var row:=HBoxContainer.new()
	row.size_flags_vertical=SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",24)
	add_child(row)
	var menu:=VBoxContainer.new()
	menu.custom_minimum_size.x=313.
	menu.add_theme_constant_override("separation",4)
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
		Enamel.skin(nav,false,6.)
		nav.custom_minimum_size.x=72
		nav.alignment=HORIZONTAL_ALIGNMENT_CENTER
		nav.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		nav.focus_mode=FOCUS_NONE
	for i in Registry.NAMES.size():
		var btn:Button=hud.button("",show_mount.bind(i))
		btn.name="StableEntry%d"%i
		btn.draw.connect(_mount_seal.bind(btn,i))
		btn.custom_minimum_size=Vector2(0,61)
		# The label and seal share a baseline independent of button state.
		# Keep the real caption for assistive readers and GUI navigation.
		btn.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for state in ["","_hover","_pressed","_focus","_hover_pressed"]:
			btn.add_theme_color_override("font"+state+"_color",Color.TRANSPARENT)
		btn.clip_text=true
		btn.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.focus_mode=FOCUS_NONE
		btn.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		choices.append(btn)
		menu.add_child(btn)
	if pager.visible:
		_hint=hud.label("",15,false,SILT)
		_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		menu.add_child(_hint)
	var gap:=Control.new()
	gap.size_flags_vertical=SIZE_EXPAND_FILL
	menu.add_child(gap)
	var style:Button=hud.button("Mount appearance",func():hud.open("mount_style"))
	_style=style
	Enamel.skin(style,false,6.)
	style.name="MountAppearance"
	style.alignment=HORIZONTAL_ALIGNMENT_CENTER
	style.tooltip_text="Customize your equipped mount."
	size_button=hud.button("",cycle_size)
	Enamel.skin(size_button,false,6.)
	size_button.name="MountSize"
	size_button.alignment=HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(size_button)
	menu.add_child(style)
	var pane:=VBoxContainer.new()
	pane.size_flags_horizontal=SIZE_EXPAND_FILL
	row.add_child(pane)
	nameplate=hud.label("",25,true,Enamel.LIGHT)
	nameplate.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	nameplate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	nameplate.draw.connect(_flourish)
	pane.add_child(nameplate)
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.size_flags_vertical=SIZE_EXPAND_FILL
	picture.mouse_filter=MOUSE_FILTER_STOP
	picture.mouse_default_cursor_shape=CURSOR_DRAG
	picture.draw.connect(Enamel.filigree.bind(picture,9.))
	picture.accessibility_name="Mount preview"
	picture.accessibility_description="Drag to turn. Scroll to zoom. Double-click to reset."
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
	_controls(g.get("harbor_pad")!=null and g.harbor_pad.using_pad)
	show_mount(g.profile.mount)

func _fit()->void:
	if not is_inside_tree() or not is_instance_valid(hud.modal) or not hud.modal.is_ancestor_of(self):return
	var extent:=Vector2(minf(hud.base.size.x-48.,1210.),minf(hud.base.size.y-50.,725.))
	hud.modal.offset_left=-extent.x*.5
	hud.modal.offset_right=extent.x*.5
	hud.modal.offset_top=-extent.y*.5
	hud.modal.offset_bottom=extent.y*.5

func _controls(pad:bool)->void:
	_pad=pad
	if not pad:_neutral=false
	var keys:Array=g.harbor_pad.menu_keys()
	var labels:Array=g.harbor_pad.bindings()
	_hint.text=("↑ ↓   Select     ← →   Filter     %s / %s   Page"%[labels[3],labels[4]]) if pad else "↑ ↓   Select     ← →   Filter     PgUp / PgDn"
	_style.text=("%s    Appearance"%keys[2]) if pad else "Mount appearance"
	back.text=("%s    Close"%keys[1]) if pad else "Close    Esc"
	if is_instance_valid(_flight):
		_flight.text=("%s to climb    /    %s to descend    /    %s to land\nSqueeze gently to trim altitude. Release to hover."%g.harbor_pad.flight_keys()) if pad else _mouse_help
	if selected>=0:
		_size_text()
		_actions()

func filter_by(index:int)->void:
	if index<0 or index>=tabs.size() or _families[index].is_empty():return
	section=index
	catalog.assign(_families[index])
	show_mount(selected if selected in catalog and index!=2 else catalog[0])

func _change_section(step:int)->void:
	var index:=posmod(section+step,tabs.size())
	while not tabs[index].visible:index=posmod(index+step,tabs.size())
	filter_by(index)

func _browse(step:int)->void:
	var target:=catalog.find(selected)+step
	if target>=0 and target<catalog.size():show_mount(catalog[target])

func pad_button(key:int)->bool:
	if not is_visible_in_tree() or hud.page!="stable":return false
	if not _pad:_controls(true)
	match key:
		JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN:_browse(-1 if key==JOY_BUTTON_DPAD_UP else 1)
		JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:_change_section(-1 if key==JOY_BUTTON_DPAD_LEFT else 1)
		JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER:change_page(-1 if key==JOY_BUTTON_LEFT_SHOULDER else 1)
		JOY_BUTTON_RIGHT_STICK:_reset_view()
		JOY_BUTTON_A:
			if not action.disabled:choose()
		JOY_BUTTON_X:cycle_size()
		JOY_BUTTON_Y:_style.pressed.emit()
		JOY_BUTTON_B,JOY_BUTTON_BACK:leave()
		_:return false
	return true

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
	_water=pool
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
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging=event.pressed
			if event.pressed and event.double_click:
				_reset_view()
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom+(-.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .1),.6,1.35)
			frame()
	elif event is InputEventMouseMotion and dragging:
		dragging=(event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0
		if dragging:turntable.rotation.y+=event.relative.x*.012
	picture.accept_event()

func change_page(step:int) -> void:
	var where:=catalog.find(selected)
	var target:=floori(float(where)/PAGE_SIZE)+step
	if target<0 or target*PAGE_SIZE>=catalog.size():return
	show_mount(catalog[mini(target*PAGE_SIZE+where%PAGE_SIZE,catalog.size()-1)])

func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or not hud or hud.page!="stable" or is_queued_for_deletion():return
	if _pad and ((event is InputEventKey or event is InputEventMouseButton) and event.pressed or event is InputEventMouseMotion and event.relative.length_squared()>4.):_controls(false)
	if not (event is InputEventKey and event.pressed):return
	var key:int=event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
	if key not in [KEY_PAGEUP,KEY_PAGEDOWN,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_HOME,KEY_END,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:return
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
		KEY_LEFT,KEY_RIGHT:_change_section(-1 if key==KEY_LEFT else 1)
		KEY_UP,KEY_DOWN:_browse(-1 if key==KEY_UP else 1)
		KEY_HOME:show_mount(catalog.front())
		KEY_END:show_mount(catalog.back())
		KEY_ENTER,KEY_KP_ENTER:
			if not action.disabled:choose()

func frame() -> void:
	var factor:=Stature.scale_for(g.profile,selected)
	var ref_size:=maxf(Stature.NATIVE[selected],factor)
	preload("res://code/mount_preview.gd").place(camera,preview.size,selected,zoom,ref_size)
	# Keep the dais under the feet of full-size dragons, including Titan.
	_water.scale=Vector3.ONE*(factor/1.35 if factor>4. else 1.)
	_size_text()

func _size_text()->void:
	var factor:=Stature.scale_for(g.profile,selected)
	var level:=Stature.choice(g.profile,selected)
	size_button.text=(("%s    Size    ·    "%g.harbor_pad.menu_keys()[3]) if _pad else "Size    ·    ")+"%s    %d%%"%[Stature.LABELS[level],roundi(factor*100.)]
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
	_retry_mount=false
	if id not in catalog:
		section=0
		catalog.assign(_families[0])
	if selected==id and is_instance_valid(figure):
		update_book()
		return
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
	var portrait:=Rect2(Vector2(6.,roundf((btn.size.y-50.)*.5)),Vector2(50.,50.))
	var rect:=Rect2(Vector2((id%7)*144,floori(id/7.)*144),Vector2.ONE*144.)
	var equipped:bool=id==g.profile.mount
	var current:=id==selected
	var bonded:bool=id in _families[1]
	var ink:=Enamel.LIGHT if current else PALE
	var color:=Color("#a3dbc8") if bonded else Color("#dbc399")
	btn.draw_texture_rect_region(Folio,portrait,rect,Color.WHITE if current or bonded else Color("#b7cace"))
	btn.draw_rect(portrait.grow(1.),Enamel.BRASS if current or equipped else Color("#4b6668"),false,1.)
	if current:
		btn.draw_line(Vector2(1,6),Vector2(1,btn.size.y-6.),FOAM,2.)
		btn.draw_line(Vector2(7,2),Vector2(btn.size.x-7.,2),Color("#b9f1d734"),1.)
	if equipped:Enamel.gem(btn,Vector2(56.,portrait.end.y-3.),6.)
	var width:=btn.size.x-77.
	var x:=69.
	var middle:=roundf(btn.size.y*.5)
	var desc:=_short_status(id)
	btn.draw_string(hud.words,Vector2(x,middle-1.),Registry.NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,width,18,ink)
	btn.draw_string(hud.words,Vector2(x,middle+19.),desc,HORIZONTAL_ALIGNMENT_LEFT,width,15,color)

func _short_status(id:int)->String:
	if id==g.profile.mount:return "Equipped"
	if id in _families[1]:return "Available"
	var route:="   ·   or a dungeon" if id==1 else "   ·   or a raid" if id==2 else "   ·   or a victory" if id in SeaRoutes.COMPANIONS.values() else ""
	return "%d XP"%Registry.UNLOCK_XP[id]+route

func update_book() -> void:
	balance.text="%d seasonal XP"%g.season.xp
	for i in tabs.size():
		var tab:=tabs[i]
		var current:=i==section
		tab.add_theme_color_override("font_color",Enamel.LIGHT if current else Color("#c0d7d2"))
		tab.add_theme_stylebox_override("normal",Enamel.style(Color("#1e4040") if current else Color("#0d2429"),Enamel.BRASS if current else Color("#28484a"),6.))
		tab.accessibility_description="Selected" if current else "Show "+tab.text
	var index:=catalog.find(selected)
	var first:=index-index%PAGE_SIZE
	var last:=mini(first+PAGE_SIZE,catalog.size())
	page_label.text="%d – %d   /   %d"%[first+1,last,catalog.size()]
	previous_page.disabled=first==0
	next_page.disabled=last==catalog.size()
	for btn in choices:btn.visible=false
	# Keep stable IDs independent of sorting, even when locked prices tie.
	for pos in range(first,last):
		var id:=catalog[pos]
		var btn:=choices[id]
		btn.get_parent().move_child(btn,pos-first+1)
		btn.visible=true
		var accent:=id==selected
		btn.text=Registry.NAMES[id]
		btn.tooltip_text=btn.text+"   ·   "+_short_status(id)
		btn.accessibility_name=btn.text
		btn.accessibility_description=_short_status(id)+(". Selected." if accent else ". Select to preview.")
		var enamel:=Enamel.style(Color("#174648") if accent else Color("#0b2228"),Color("#8cc4af") if accent else Color("#294649"))
		btn.add_theme_stylebox_override("normal",enamel)
		btn.queue_redraw()
	_actions()

func _actions()->void:
	action.disabled=false
	if _retry_mount:
		status.text="Could not save your mount. Your previous choice is safe."
		action.text="Try again"
		return
	if g.owns("stable",selected):
		status.text=("Equipped" if selected==g.profile.mount else "Available")+"   ·   "+("Right stick to turn or zoom. Press to reset." if _pad else "Drag to turn. Scroll to zoom. Double-click to reset.")
		if g.free_flight:status.text+="   ·   Session only"
		var riding:bool=g.riding and g.profile.mount==selected
		action.text=(("%s    "%g.harbor_pad.menu_keys()[0]) if _pad else "")+("Dismount" if riding else "Ride")
	else:
		var threshold:int=Registry.UNLOCK_XP[selected]
		var remaining:int=threshold-g.season.xp
		status.text="%d more seasonal XP needed. Riding never spends XP."%remaining
		if selected==1:status.text="Win any dungeon or earn %d more XP."%remaining
		if selected==2:status.text="Win any raid or earn %d more XP."%remaining
		if selected in SeaRoutes.COMPANIONS.values():
			var site:int=SeaRoutes.COMPANIONS.find_key(selected)
			status.text="Clear %s or earn %d more XP."%[g.routes[site].name,remaining]
		action.text="Unlock at %d XP"%threshold
		action.disabled=true

func leave()->void:
	hud.close()

func choose()->void:
	if not is_inside_tree() or hud.page!="stable" or not g.town:return
	if not g.owns("stable",selected):return
	if selected==g.profile.mount and g.riding:g.toggle_mount()
	elif g.equip("stable",selected)!=OK:
		_retry_mount=true
		_actions()
		action.grab_focus()
		return
	hud.close()
