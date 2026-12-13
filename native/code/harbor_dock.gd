extends Control

const Enamel=preload("res://code/mariner_ui.gd")
const INK = Enamel.INK
const EDGE = Enamel.BRASS
const HIGHLIGHT = Enamel.LIGHT
const PAPER = Enamel.IVORY
const MUTED = Enamel.SILVER
const FLIGHT_KEYS := "Space  ·  Climb     /     Ctrl  ·  Descend"
const DIVE_HINT := "Dive   ·   Double-click and drag down"
const MMO_HINT = "A / E   Strafe     ·     Drag LMB   Rotate camera     ·     Double RMB   Recenter"

var game
var heading: Font
var body: Font
var items = []
var dock_width := 0.0
var wizard_look = -1
var mount_type = -1
var spell_keys:Array[BaseButton]=[]
var _recharge:=-1
var _flight_hint:=""
var displayed_mmo := -1
var displayed_path:=-1
var displayed_xp:=-1
var focus_id = -1
var hero_name = ""
var school_id := -1
var displayed_aspect := -1
var displayed_wyrm:=false
var district:=-1
var _last_wing:=-1
var _place_size:=22
var _place:=PackedStringArray(["",""])
var portals:=Button.new()
var station:=Button.new()
var commands:=Button.new()
var pinned:=false
var pad_item:BaseButton
var _return_item:BaseButton
var opening_from_pad:=false
var _pad_hint:=false
var _face:=""

var _travel_pad:=false
var _back:=""
var _dash:=""
var _hold:=0.
var _fade:=0.
var _practice:=0.
var _last_alpha:=-1.
var _over_edge:=false
var _pointer:=Vector2.INF
var _dragging:=false

func setup(realm, heading_font: Font, body_font: Font, select_page: Callable):
	game = realm
	heading = heading_font
	body = body_font
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var x := 0.0
	for spec in [
		["Instances",game.key_label(KEY_I),"finder",164.,"Play offline. Choose a dungeon or raid, face AI teams, or try a table game."],
		["Wizard",game.key_label(KEY_C),"wizard",136.,"Choose your Wizard's name and appearance."],
		["Equipment",game.key_label(KEY_J),"equipment",168.,"Open season chests and equip your gear."],
		["Stables",game.key_label(KEY_B),"stable",144.,"Choose a mount and ride through Lysmer."],
	]:
		var item = DockAction.new()
		item.title = spec[0]
		item.accessibility_name = spec[0]
		item.accessibility_description = spec[4]
		item.binding = spec[1]
		item.heading = heading
		item.body = body
		item.tooltip_text = "%s  [%s]\n%s" % [spec[0],spec[1],spec[4]]
		item.focus_mode = Control.FOCUS_NONE
		item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		item.pressed.connect(select_page.bind(spec[2]))
		add_child(item)
		item.anchor_left=.5
		item.anchor_right=.5
		item.anchor_top=1.
		item.anchor_bottom=1.
		var title_width := ceilf(heading.get_string_size(item.title,HORIZONTAL_ALIGNMENT_LEFT,-1,DockAction.TITLE_SIZE).x)
		var width := maxf(spec[3],title_width+DockAction.TITLE_INSETS)
		item.offset_left=x
		item.offset_right=x+width
		item.offset_top=-69.
		item.offset_bottom=-23.
		items.append(item)
		x+=width
	dock_width=x
	for item in items:
		item.offset_left-=dock_width*.5
		item.offset_right-=dock_width*.5
	add_child(commands)
	commands.name="Commands"
	commands.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	commands.offset_left=26.
	commands.offset_right=194.
	commands.offset_top=-69.
	commands.offset_bottom=-23.
	commands.tooltip_text="Tab   ·   Show spells, waves, dungeons and equipment"
	commands.pressed.connect(toggle_commands)
	_lettering(commands,HORIZONTAL_ALIGNMENT_LEFT)
	commands.text="Tab    ·    Commands"
	for button:Button in [portals,station]:
		add_child(button)
		button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		button.offset_left=-256.
		button.offset_right=-24.
		button.offset_top=24. if button==portals else 60.
		button.offset_bottom=button.offset_top+34.
		_lettering(button,HORIZONTAL_ALIGNMENT_RIGHT)
	portals.name="Portals"
	portals.text="Portals    ·    "+game.key_label(KEY_P)
	portals.pressed.connect(select_page.bind("portals"))
	station.name="Interact"
	station.pressed.connect(func():game.gates.interact(game))
	_shortcuts()
	for i in 5:
		var key:=HubKey.new()
		key.name="HubSpell%d"%(i+1)
		key.number=i+1
		key.font=body
		key.focus_mode=Control.FOCUS_NONE
		key.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		key.position=Vector2(24+i*48,116)
		key.size=Vector2(43,43)
		key.pressed.connect(game.cast.bind(i+1,true))
		add_child(key)
		spell_keys.append(key)

func _lettering(button:Button,align:HorizontalAlignment)->void:
	button.focus_mode=Control.FOCUS_NONE
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.alignment=align
	button.add_theme_font_override("font",body)
	button.add_theme_font_size_override("font_size",18)
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_color_override("font_hover_color",HIGHLIGHT)
	button.add_theme_color_override("font_pressed_color",Enamel.FOAM)
	button.add_theme_color_override("font_outline_color",Color("#030912df"))
	button.add_theme_constant_override("outline_size",4)
	for state in ["normal","hover","pressed","disabled"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())

func _command_hint()->void:
	if pad_item:commands.text=_back+"    ·    Back"
	elif pinned and not _pad_hint:commands.text="Tab    ·    Close"
	else:commands.text="D-pad up    ·    Menu" if _pad_hint else "Tab    ·    Commands"

func toggle_commands()->void:
	if pad_item:finish_pad(false)
	pinned=not pinned
	_hold=0.
	_command_hint()
	# Mouse users can pin the shelf, move to any command, then release
	# it without affecting their camera or the selection in the journal.
	queue_redraw()

# The shelf has no keyboard stops during normal exploration. Temporarily
# focus only the selected button so the controller and pointer share actions.
func _focus_pad(item:BaseButton)->void:
	if pad_item and pad_item!=item:pad_item.focus_mode=Control.FOCUS_NONE
	pad_item=item
	if not item.has_theme_stylebox_override("focus"):
		var frame:=StyleBoxFlat.new()
		frame.draw_center=false
		frame.border_color=Enamel.LIGHT
		frame.set_border_width_all(2)
		frame.set_corner_radius_all(4)
		item.add_theme_stylebox_override("focus",frame)
	item.focus_mode=Control.FOCUS_ALL
	item.grab_focus()
	queue_redraw()

func begin_pad(item:BaseButton=null)->void:
	_pad_hint=true
	if not pinned:toggle_commands()
	game.harbor_pad.suspend()
	game.leap.release(true)
	game.walk_target=null
	game.step_mark.clear()
	_fade=1.
	_practice=1.
	_present(1.)
	refresh(0.)
	modulate.a=1.
	_focus_pad(item if item and item.is_visible_in_tree() and not item.disabled else items[0])
	_command_hint()

func finish_pad(fold:=true)->void:
	_return_item=null
	if not pad_item:return
	pad_item.focus_mode=Control.FOCUS_NONE
	pad_item=null
	commands.text="Tab    ·    Close"
	if fold and pinned:toggle_commands()
	queue_redraw()

func pad_button(key:int)->void:
	if key in [JOY_BUTTON_B,JOY_BUTTON_BACK]:
		finish_pad()
		return
	if key==JOY_BUTTON_A:
		var selected:=pad_item
		if not selected.is_visible_in_tree() or selected.disabled:
			_focus_pad(items[0])
			return
		if selected in spell_keys:
			selected.pressed.emit()
			return
		finish_pad()
		opening_from_pad=true
		selected.pressed.emit()
		opening_from_pad=false
		if game.town and game.hud.page in ["finder","equipment","stable","wizard","portals"]:
			_return_item=selected
		return
	var actions:Array=[portals]
	if station.visible:actions.append(station)
	var rows:Array=[items,$QuickPlay.get_children()]
	if not game.gates.timeless():rows.append(spell_keys)
	rows.append(actions)
	for i in rows.size():
		var column:int=rows[i].find(pad_item)
		if column<0:continue
		if key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			var step:=1 if key==JOY_BUTTON_DPAD_RIGHT else -1
			_focus_pad(rows[i][posmod(column+step,rows[i].size())])
		elif key in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
			var step:=1 if key==JOY_BUTTON_DPAD_UP else -1
			var next:Array=rows[posmod(i+step,rows.size())]
			_focus_pad(next[mini(column,next.size()-1)])
		return
	_focus_pad(items[0])

func _present(amount:float)->void:
	if is_equal_approx(_last_alpha,amount):return
	_last_alpha=amount
	var row:HBoxContainer=$QuickPlay
	row.visible=amount>0.
	row.modulate.a=amount
	for item in items:
		item.visible=amount>0.
		item.modulate.a=amount
	queue_redraw()

# Follow the actual viewport event. Desktop coordinates differ from the
# canvas with letterboxing or display scaling. Never consume a world drag.
func _input(event:InputEvent)->void:
	if is_visible_in_tree() and pad_item and (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		finish_pad(false)
	if not event is InputEventMouse:return
	_dragging=(event.button_mask&(MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_RIGHT))!=0
	if not is_visible_in_tree() or Input.mouse_mode!=Input.MOUSE_MODE_VISIBLE:
		_pointer=Vector2.INF
		return
	_pointer=get_global_transform_with_canvas().affine_inverse()*event.position

func _explore(dt:float)->void:
	var cursor:=_pointer if _pointer.is_finite() else get_local_mouse_position()
	var free:=Input.mouse_mode==Input.MOUSE_MODE_VISIBLE
	var at_foot:bool=free and cursor.y>=size.y-119. and cursor.y<=size.y and absf(cursor.x-size.x*.5)<$QuickPlay.size.x*.5+14.
	var at_corner:=free and not _dragging and Rect2(7,12,292,222).has_point(cursor)
	# The lowest clear strip unfolds the shelf on approach. A camera
	# drag across the screen never pulls a menu into the shot.
	var edge:bool=at_foot and cursor.y>=size.y-22. and not _dragging
	if edge and not _over_edge:_hold=1.25
	_over_edge=edge
	if at_foot and _hold>0.:_hold=1.25
	else:_hold=maxf(0.,_hold-dt)
	var reveal:=pinned or _hold>0.
	_fade=move_toward(_fade,1. if reveal else 0.,dt*(6. if reveal else 4.5))
	_present(smoothstep(0.,1.,_fade))
	var spellbook:=at_corner or reveal
	for key in spell_keys:
		if game.social_magic.ready[key.number]>game.clock:spellbook=true
	var next:=move_toward(_practice,1. if spellbook else 0.,dt*6.)
	if next!=_practice:
		_practice=next
		queue_redraw()
	var portrait:bool=game.world.distance<(3. if game.world.mmo else 10.)
	var hot:=at_corner or (free and cursor.x>size.x-275. and cursor.y<112.) or commands.is_hovered()
	modulate.a=move_toward(modulate.a,0. if portrait and not hot and not reveal else 1.,dt*5.)

class HubKey extends BaseButton:
	const Art=preload("res://code/spell_art.gd")
	var duration:=1.
	var art:Texture2D
	var font:Font
	var number:int
	var remaining:=0
	var depth:=0.
	var controller:=false

	func _ready()->void:
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw()->void:
		if not art:return
		var face:=Rect2(Vector2(1,1),size-Vector2(2,2))
		draw_rect(face.grow(1.),INK)
		draw_texture_rect(art,Art.pressed_face(face,depth),false)
		if remaining>0:Art.recharge(self,face,remaining*.1/duration)
		Art.pearl(self,face,depth)
		Art.bezel(self,face.grow(1.),is_hovered() or button_pressed,remaining>0)
		if remaining>0:
			draw_string_outline(font,Vector2(0,25),"%.1f"%(remaining*.1),HORIZONTAL_ALIGNMENT_CENTER,43.,16,3,INK)
			draw_string(font,Vector2(0,25),"%.1f"%(remaining*.1),HORIZONTAL_ALIGNMENT_CENTER,43.,16,PAPER)
		if not controller:draw_string_outline(font,Vector2(4,39),str(number),HORIZONTAL_ALIGNMENT_LEFT,15.,14,4,INK)
		if not controller:draw_string(font,Vector2(4,39),str(number),HORIZONTAL_ALIGNMENT_LEFT,15.,14,PAPER)
		if has_focus():draw_style_box(get_theme_stylebox("focus"),Rect2(Vector2.ZERO,size))

func _shortcuts() -> void:
	# One quiet line above the dock, with no confirmation or queue modal.
	var row := HBoxContainer.new()
	row.name="QuickPlay"
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_fit_links()
	resized.connect(_fit_links)
	row.offset_top=-108.
	row.offset_bottom=-75.
	row.add_theme_constant_override("separation",0)
	for entry in [
		["QuickDungeon","Dungeon    "+game.key_label(KEY_Q),"Five Wizards, one healer",game.quick_instance.bind(false)],
		["QuickRaid","Raid    "+game.key_label(KEY_E),"Twenty Wizards, four healers",game.quick_instance.bind(true)],
		["WavesFive","Waves 5    "+game.key_label(KEY_Y),"Endless Tide  ·  Five wizards. Survive the waves for seasonal XP.",game.endless.start.bind(game,5)],
		["WavesTwenty","Waves 20    Shift+"+game.key_label(KEY_Y),"Endless Tide  ·  Twenty wizards. An elite rises every third wave.",game.endless.start.bind(game,20)],
		["ArenaLobby","Arena    "+game.key_label(KEY_O),"Arena lobby and local leaderboard",game.arena_lobby],
		["QuickDuo","2v2    "+game.key_label(KEY_K),"Enter the offline Arena with one ally",game.quick_arena.bind(2)],
		["QuickTrio","3v3    Shift+"+game.key_label(KEY_K),"Enter the offline Arena with two allies",game.quick_arena.bind(3)],
		["QuickTriad","2v2v2    Shift+"+game.key_label(KEY_O),"Three rival pairs. Last duo standing wins.",game.quick_arena.bind(222)],
		["College","College    "+game.key_label(KEY_L),"Cross the bridge. Shift+%s for the forest lake. Steer at any time."%game.key_label(KEY_L),game.visit_college]
	]:
		var link:=Button.new()
		link.name=entry[0]
		link.text=entry[1]
		link.set_meta("shortcut",entry[1])
		link.tooltip_text=entry[2]
		link.add_theme_font_override("font",body)
		link.add_theme_font_size_override("font_size",16)
		link.add_theme_color_override("font_color",Color("#9befd8") if link.name.begins_with("Waves") else Color("#d4e4dc"))
		link.add_theme_color_override("font_hover_color",Color("#eafcef"))
		link.add_theme_color_override("font_outline_color",Color("#071220"))
		link.add_theme_constant_override("outline_size",4)
		link.focus_mode=Control.FOCUS_NONE
		link.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		link.pressed.connect(entry[3])
		for state in ["normal","hover","pressed"]:
			var rule:=StyleBoxFlat.new()
			rule.bg_color=Color.TRANSPARENT if state=="normal" else Color("#235556eb")
			rule.border_color=Color("#8ec9bf")
			rule.border_width_bottom=0 if state=="normal" else 1
			link.add_theme_stylebox_override(state,rule)
		row.add_child(link)
	_sync_quick_keys()

func _fit_links()->void:
	var links_width:=clampf(size.x*.89,1010.,1280.)
	$QuickPlay.offset_left=-links_width*.5
	$QuickPlay.offset_right=links_width*.5

func _sync_quick_keys() -> void:
	var shoulder:bool=game.world.mmo
	var pad=game.get("harbor_pad")
	var face:String=pad.menu_keys()[0] if pad and pad.using_pad else ""
	if displayed_mmo==int(shoulder) and face==_face:return
	_face=face
	_pad_hint=not face.is_empty()

	_back=pad.menu_keys()[1] if _pad_hint else ""
	_dash=pad.menu_keys()[3] if _pad_hint else "Space"
	_command_hint()
	for item in items:
		item.controller=_pad_hint
		item.queue_redraw()
	for key in spell_keys:
		key.controller=_pad_hint
		key.queue_redraw()
	for link in $QuickPlay.get_children():
		var caption:String=link.get_meta("shortcut")
		link.text=caption.get_slice("    ",0) if _pad_hint else caption
		link.add_theme_font_size_override("font_size",18 if _pad_hint else 16)
	portals.text="Portals" if pad_item else "Portals    ·    "+("D-pad left" if _pad_hint else game.key_label(KEY_P))
	displayed_mmo=int(shoulder)
	if _pad_hint:
		queue_redraw()
		return
	var prefix:="Shift+" if shoulder else ""
	$QuickPlay/QuickDungeon.text="Dungeon    "+prefix+game.key_label(KEY_Q)
	$QuickPlay/QuickRaid.text="Raid    "+prefix+game.key_label(KEY_E)
	queue_redraw()

func refresh(dt:=0.):
	if not game.town or game.gates.pending>=0:
		if pad_item or _return_item:finish_pad()
	if not game.town or not visible:
		if pinned:toggle_commands()
		_pointer=Vector2.INF
		_over_edge=false
		_hold=0.
		_fade=0.
		_practice=0.
		_present(0.)
		return
	_sync_quick_keys()
	var location:int=game.gates.where(game)
	if district!=location or _last_wing!=game.gates.wing:
		_last_wing=game.gates.wing
		_place=Enamel.location_text(game.gates,location)
		_place_size=20 if heading.get_string_size(_place[0],HORIZONTAL_ALIGNMENT_LEFT,-1,22).x>327. else 22
		district=location
		queue_redraw()
	var action:String=game.gates.action(game)
	if _travel_pad!=(pad_item!=null):
		_travel_pad=pad_item!=null
		portals.text="Portals" if _travel_pad else "Portals    ·    "+("D-pad left" if _pad_hint else game.key_label(KEY_P))
	station.visible=not action.is_empty()
	if station.visible:station.text=action if pad_item else action+"    ·    "+(_face if _pad_hint else game.key_label(KEY_F))
	if _return_item:
		var previous:=_return_item
		_return_item=null
		begin_pad(previous)
		return
	if pad_item and not pad_item.is_visible_in_tree():_focus_pad(items[0])
	portals.disabled=game.gates.pending>=0
	var link:Button=$QuickPlay/College
	link.text=("Quay" if location in [0,2] else "College")+("" if _pad_hint else "    "+game.key_label(KEY_L))
	_explore(dt)
	var look = int(game.profile.look)
	var mount = int(game.profile.mount)
	var remaining:int=-1 if game.riding else ceili(game.leap.hub.cooldown*10.)
	var flight:=""
	if game.riding and game.get("harbor_pad")!=null and game.harbor_pad.using_pad:
		var triggers:Array=game.harbor_pad.flight_keys()
		flight="%s  ·  Climb     /     %s  ·  Descend"%[triggers[0],triggers[1]]
	if remaining!=_recharge or flight!=_flight_hint:
		_flight_hint=flight
		_recharge=remaining
		queue_redraw()
	var aspect:int=game.profile.get("aspect",0)
	var icons_changed:bool=school_id!=game.profile.school or displayed_aspect!=aspect or displayed_path!=game.profile.healing_path or displayed_wyrm!=game.profile.nacrewing
	displayed_wyrm=game.profile.nacrewing
	for key in spell_keys:
		key.visible=_practice>0. and not game.gates.timeless()
		key.modulate.a=_practice
		if icons_changed:
			var spell:Dictionary=game.schools.book(game.profile.school)[key.number-1]
			key.duration=game.social_magic.period(game.profile.school,key.number)
			key.art=preload("res://code/nacre_icons.gd").icon(key.number) if displayed_wyrm else preload("res://code/spell_art.gd").icon(game.profile.school,key.number,game.profile.healing_path,aspect)
			key.tooltip_text="%s  [%d]\n%s\nPractice cast   ·   Click to aim forward"%[spell.title,key.number,spell.text]
			key.accessibility_name=spell.title
			key.queue_redraw()
		var left:int=ceili(maxf(0.,game.social_magic.ready[key.number]-game.clock)*10.)
		var depth:=preload("res://code/spell_art.gd").press_depth(game.magic.press_age(key.number))
		if key.remaining!=left or key.depth!=depth:
			key.depth=depth
			key.remaining=left
			key.queue_redraw()
	var focus = int(game.profile.focus)
	var name_now = str(game.profile.hero_name)
	if not icons_changed and look==wizard_look and mount==mount_type and focus==focus_id and name_now==hero_name and game.profile.school==school_id and displayed_path==game.profile.healing_path and displayed_xp==game.season.xp:return
	displayed_path=game.profile.healing_path
	displayed_xp=game.season.xp
	items[3].tooltip_text="Stables  [%s]\n%s   ·   %d seasonal XP"%[items[3].binding,game.MOUNTS[mount],displayed_xp]
	school_id=game.profile.school
	displayed_aspect=aspect
	wizard_look=look
	mount_type=mount
	focus_id=focus
	hero_name=name_now
	items[2].tooltip_text="Equipment  [%s]\nMoonwake   ·   %d seasonal XP\nArcane focus   ·   %s"%[items[2].binding,game.season.xp,game.FOCI[focus]]
	for item in items:item.queue_redraw()
	queue_redraw()

func inscription(font:Font,at:Vector2,width:float,caption:String,height:int,tint:Color,align:=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font,at,caption,align,width,height,4,Color("#030b13da"))
	draw_string(font,at,caption,align,width,height,tint)

func _falloff(y:float,edge:float,ink:Color):
	var clear:=Color(ink,0.)
	draw_polygon(PackedVector2Array([Vector2(0,y),Vector2(size.x,y),Vector2(size.x,edge),Vector2(0,edge)]),PackedColorArray([ink,ink,clear,clear]))

func _draw():
	if wizard_look<0:return
	# Let the coast run through the interface. Anchor only navigation,
	# context actions and the command key to the edges of the frame.
	_falloff(0.,131.,Color("#030b14ab"))
	_falloff(size.y,size.y-lerpf(92.,200.,_last_alpha),Color(INK,lerpf(.5,.96,_last_alpha)))
	var center:=roundf(size.x*.5)
	var location:=_place[0]
	var span:=minf(338.,heading.get_string_size(location,HORIZONTAL_ALIGNMENT_LEFT,-1,_place_size).x)
	Enamel.rose(self,Vector2(47.,48.),20.)
	inscription(heading,Vector2(80.,47.),338.,location,_place_size,PAPER)
	var length:=clampf(span,100.,300.)
	draw_line(Vector2(81.,55.),Vector2(81.+length,55.),Color("#dcc298ab"),1.,true)
	Enamel.gem(self,Vector2(86.+length,55.),3.8,HIGHLIGHT)
	if _practice>0.:
		var tint:=smoothstep(0.,1.,_practice)
		draw_set_transform(Vector2(0,roundf(-7.*(1.-tint))))
		Enamel.wash(self,Rect2(16,65,338,169))
		var oath:int=game.orders.active(game.profile)
		var title:String=hero_name+"    ·    "+(game.orders.rows[oath].name if oath>=0 else game.schools.title(school_id))
		var room:=minf(387.,size.x*.5-194.)
		var px:=16
		while px>12 and body.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>room:px-=1
		inscription(body,Vector2(25.,88.),room,title,px,PAPER)
		inscription(body,Vector2(25.,108.),room,"Level 80    ·    %d seasonal XP"%displayed_xp+("" if _pad_hint else "    ·    %s Schools   %s Orders"%[game.key_label(KEY_T),game.key_label(KEY_U)]),15,HIGHLIGHT)
		var line:=128. if game.gates.timeless() else 182.
		var move:=_flight_hint if not _flight_hint.is_empty() else FLIGHT_KEYS if _recharge<0 else _dash+"  ·  Dash" if _recharge==0 else "%s  ·  Jump    /    Dash in %.1f s"%[_dash,_recharge*.1]
		inscription(body,Vector2(25,line),287.,move,15,PAPER)
		if _recharge<0:inscription(body,Vector2(25,line+20.),287.,"Squeeze gently to trim altitude" if not _flight_hint.is_empty() else DIVE_HINT,15,PAPER)
		inscription(body,Vector2(25,line+(42. if _recharge<0 else 21.)),330.,_place[1],15,MUTED)
		draw_set_transform(Vector2.ZERO)
	if _last_alpha>0.:
		var w:float=$QuickPlay.size.x*.5
		var rc:=Color(EDGE,_last_alpha)
		var y:=size.y-72.
		draw_line(Vector2(center-w,y),Vector2(center+w,y),rc,1.,true)
		draw_line(Vector2(center-w+18.,y+3.),Vector2(center+w-18.,y+3.),Color(EDGE,.26*_last_alpha),1.,true)
		for p in [center-w,center+w]:Enamel.gem(self,Vector2(p,y),4.5,HIGHLIGHT)
		if pad_item:
			var verb:="Cast "+pad_item.accessibility_name if pad_item in spell_keys else "Choose"
			inscription(body,Vector2(center-dock_width*.5,size.y-116.),dock_width,"D-pad    Navigate       ·       %s    %s       ·       %s    Back"%[_face,verb,_back],18,HIGHLIGHT,HORIZONTAL_ALIGNMENT_CENTER)
		elif not _pad_hint and displayed_mmo==1 and _last_alpha>.2:
			inscription(body,Vector2(center-dock_width*.5,size.y-116.),dock_width,MMO_HINT,16,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var p:=Vector2(center,size.y-17.)
		for side in [-1.,1.]:
			draw_line(p,p+Vector2(8*side,5),HIGHLIGHT,1.5,true)
			draw_line(p+Vector2(14*side,5),p+Vector2(60*side,5),Color("#ecc9909e"),1.,true)

class DockAction extends BaseButton:
	const TITLE_SIZE = 16
	const TITLE_INSETS = 44.
	var title: String
	var binding: String
	var controller:=false
	var heading: Font
	var body: Font

	func _ready():
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw():
		var active:=has_focus() or is_hovered() or button_pressed
		var w:=size.x
		if has_focus():
			var rim:=get_theme_stylebox("focus")
			draw_style_box(rim,Rect2(Vector2.ZERO,size))
		var span:=heading.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,TITLE_SIZE).x
		var space:=0. if controller else 31.
		var x:=roundf((w-span-space)*.5)
		var pen:=Enamel.FOAM if active else HIGHLIGHT
		if active:
			draw_line(Vector2(6,43),Vector2(w-6,43),pen,1.4,true)
		draw_string_outline(heading,Vector2(x+space,29),title,HORIZONTAL_ALIGNMENT_LEFT,w-space,TITLE_SIZE,3,INK)
		draw_string(heading,Vector2(x+space,29),title,HORIZONTAL_ALIGNMENT_LEFT,w-space,TITLE_SIZE,pen if active else PAPER)
		if controller:return
		var key:=Rect2(x,12,21,21)
		draw_rect(key,Color("#090f15b9"))
		draw_rect(key,pen,false,1.,true)
		draw_string(body,key.position+Vector2(0,16),binding,HORIZONTAL_ALIGNMENT_CENTER,key.size.x,16,pen)
