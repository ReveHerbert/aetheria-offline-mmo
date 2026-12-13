extends CanvasLayer
## One-shot entry from the town menu. Gameplay costs and awards stay local
## to this instance. Closing the layer restores the existing city in place.
signal finished(won:bool)
signal closed
const Match=preload("twin_match.gd")
const Ocean=preload("twin_ocean.gd")
const Ink=preload("twin_marks.gd")
var game
var board:Match
var ocean:Ocean
var screen:SubViewport
var frame:SubViewportContainer
var marks:Ink
var page:="choose"
var school:=3
var look:=0
var choice:=0
var inspect_slot:=0
var using_pad:=false
var toast:=""
var toast_time:=0.
var bonus:=0
var earned:=0
var save_error:=false
var pointer:=Vector2(-1,-1)
var _held:={}
var _stick:=Vector2.ZERO
var _carry:=0.
var _load:=0
var _old_pause:=false
var _old_world:=true
var _old_hud:=true
var _old_mouse:=Input.MOUSE_MODE_VISIBLE
var _attached:=false
var _paid:=false
var _solo_xp:=0
var _local_only:=false

static func open(g):
	if not is_instance_valid(g) or not g.town or g.arena.state!="" or g.has_node("TableMatch") or g.arena.choosing or g.gates.pending>=0 or g.hud.page not in ["","finder"]:return null
	var node=new()
	node.name="TableMatch"
	node.game=g
	if g.profile.get("nacrewing",false):node.choice=3
	node.school=clampi(int(g.profile.get("school",3)),0,6)
	node.look=clampi(int(g.profile.get("look",0)),0,5)
	g.world.view.release()
	g.mount_motion.release_controls()
	g.leap.release(true)
	g.add_child(node)
	return node

func _ready()->void:
	layer=70
	process_mode=Node.PROCESS_MODE_ALWAYS
	_old_pause=get_tree().paused
	_old_mouse=Input.mouse_mode
	if game:
		_old_world=game.visible
		_old_hud=game.hud.visible
		game.visible=false
		game.hud.visible=false
	else:_local_only=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	get_tree().paused=true
	_attached=true
	frame=SubViewportContainer.new()
	frame.stretch=true
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.hide()
	screen=SubViewport.new()
	screen.own_world_3d=true
	screen.audio_listener_enable_3d=true
	screen.gui_disable_input=true
	screen.handle_input_locally=false
	if RenderingServer.get_rendering_device():
		screen.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	frame.add_child(screen)
	marks=Ink.new()
	marks.host=self
	add_child(marks)
	pointer=get_viewport().get_mouse_position()

func xp()->int:
	if game:return int(game.season.xp)
	return _solo_xp

func _reward(n:int,kill:bool)->void:
	if n<=0:return
	if _local_only:_solo_xp+=n
	elif kill and game.season.has_method("defeated"):game.season.defeated(n/10)
	else:game.season.award(n)
	if game:save_error=not game.season.saved

func _collect()->void:
	var pending:=0
	for event in board.events:
		match event[0]:
			"kill":pending+=10
			"hint":say(event[1])
			"breach":
				var defending:bool=event[1]==1
				var lane:String=Match.ROAD[event[2]+1]
				if board.exposed(1-event[1]):
					say("Defend the jade lighthouse!" if defending else "Attack the amber lighthouse!")
				else:
					say(lane+" road   ·   "+("Defend the inner tower" if defending else "Push to the inner tower"))
			"promote":say("Your crew has earned an upgrade")
			"choice":say("Siege damage increased" if event[1]==0 else "Maximum health increased")
		if event[0] not in ["kill","hint","wave","move"]:ocean.cue(event)
	board.events.clear()
	earned+=pending
	_reward(pending,true)
	if board.result!="" and not _paid:
		_paid=true
		bonus=150 if board.result=="win" else 30
		if game:bonus=game.season.VICTORY_XP if board.result=="win" else game.season.FINISH_XP
		_reward(bonus,false)
		_free_keys()
		page="result"
		finished.emit(board.result=="win")

func say(text:String)->void:
	toast=text
	toast_time=2.15

func _begin()->void:
	if page not in ["choose","result"]:return
	page="loading"
	_load=2
	marks.queue_redraw()

func modifiers()->Dictionary:
	var options:={}
	if game:
		options={"power":game.season.power(),"heal":game.season.mending(),
			"stride":1.05 if game.season.wearing(1) else 1.,
			"guard":1.+game.season.armour_bonus()/3200.}
	return options

func _launch()->void:
	board=Match.new()
	board.start(school,look,choice,modifiers())
	_free_keys()
	_carry=0.
	toast_time=0.
	earned=0
	bonus=0
	_paid=false
	save_error=false
	frame.show()
	var skin_id:int=int(game.profile.get("nacre_skin",0)) if game else 0
	if not ocean:
		ocean=Ocean.new()
		ocean.skin_id=skin_id
		ocean.diagonal=not game or game.profile.get("three_quarter",true)
		screen.add_child(ocean)
		ocean.build(board,not game or game.profile.get("graphics_mode","auto")!="low")
	else:
		ocean.skin_id=skin_id
		ocean.restart(board)
	if game:ocean.effects._magic.soothing=game.profile.get("soothing",true)
	page="battle"
	_collect()
	marks.queue_redraw()

func _free_keys()->void:
	_held.clear()
	_stick=Vector2.ZERO
	if board:
		board.firing=false
		board.moving=Vector2.ZERO

func _halt_audio()->void:
	if not ocean:return
	if ocean.sound:ocean.sound.halt()
	if ocean.effects:ocean.effects._magic.contacts.resonance.clear()

func exit_mode()->void:
	if not _attached:return
	# A final on-press hit can precede the next fixed simulation step.
	if board and not board.events.is_empty():_collect()
	_halt_audio()
	_restore()
	page="closed"
	hide()
	set_process_input(false)
	set_process(false)
	closed.emit()
	queue_free()

func _restore()->void:
	if not _attached:return
	_attached=false
	if is_instance_valid(game):
		game.visible=_old_world
		if is_instance_valid(game.hud):game.hud.visible=_old_hud
	Input.mouse_mode=_old_mouse
	get_tree().paused=_old_pause

func _exit_tree()->void:
	_restore()

func _pause()->void:
	if not page in ["battle","pause"]:return
	if page=="battle":
		_collect()
		if page!="battle":return
		_free_keys()
		_halt_audio()
		page="pause"
	else:page="battle"
	marks.queue_redraw()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and _attached and page=="battle":_pause()

func _process(dt:float)->void:
	if page=="loading":
		_load-=1
		if _load<=0:_launch()
	if page=="battle":
		# Do not convert a window drag or shader compilation stall into lost health.
		dt=clampf(dt,0.,.16)
		toast_time=maxf(0.,toast_time-dt)
		var heading:=Vector2(float(_held.has(KEY_D) or _held.has(KEY_RIGHT))-float(_held.has(KEY_A) or _held.has(KEY_LEFT)),
				float(_held.has(KEY_S) or _held.has(KEY_DOWN))-float(_held.has(KEY_W) or _held.has(KEY_UP)))
		board.moving=ocean.screen_move(heading if not heading.is_zero_approx() else _stick)
		board.pointer=ocean.ground(_view_point())
		var area:=marks.zone(pointer)
		ocean.hovered=int(area.substr(3)) if area.begins_with("foe") else ocean.enemy(_view_point()) if area.is_empty() else -1
		_carry+=dt
		while _carry>=Match.STEP and board.result=="":
			board.advance()
			_carry-=Match.STEP
		ocean.update_view(dt,_carry/Match.STEP)
		_collect()
		marks.queue_redraw()

func _view_point()->Vector2:
	return pointer*Vector2(screen.size)/marks.size.max(Vector2.ONE)

func _action(id:String)->void:
	match id:
		"close":exit_mode()
		"start","replay":_begin()
		"change":
			frame.hide()
			page="choose"
			_halt_audio()
		"pause","resume":_pause()
		"zoom":
			ocean.toggle_overview()
			board.pointer=ocean.ground(_view_point())
		"heart","siege":board.promote(int(id=="heart"))
		"map":board.move_to(marks.chart_order(pointer))
		_:
			if id.begins_with("choose"):choice=int(id.right(1))
			if id.begins_with("inspect"):inspect_slot=int(id.right(1))
			if id.begins_with("skill"):board.cast(int(id.right(1)))
			if id.begins_with("foe"):board.pick(int(id.substr(3)))
	marks.queue_redraw()

func _key(k:int,pressed:bool)->void:
	if not pressed:
		_held.erase(k)
		if k==KEY_1 and board:board.firing=false
		return
	if k==KEY_ESCAPE:
		if page in ["battle","pause"]:_pause()
		else:exit_mode()
		return
	if page=="choose":
		if k in [KEY_LEFT,KEY_A]:choice=posmod(choice-1,4)
		elif k in [KEY_RIGHT,KEY_D]:choice=posmod(choice+1,4)
		elif k>=KEY_1 and k<=KEY_4:choice=k-KEY_1
		elif k==KEY_UP:inspect_slot=posmod(inspect_slot-1,6)
		elif k==KEY_DOWN:inspect_slot=posmod(inspect_slot+1,6)
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:_begin()
		marks.queue_redraw()
	elif page=="pause" and k==KEY_BACKSPACE:exit_mode()
	elif page=="pause" and k in [KEY_ENTER,KEY_KP_ENTER]:_pause()
	elif page=="result" and k in [KEY_R,KEY_ENTER,KEY_KP_ENTER]:_begin()
	elif page=="result" and k==KEY_C:_action("change")
	elif page=="battle":
		_held[k]=true
		if k>=KEY_1 and k<=KEY_5:
			if k==KEY_1:board.firing=true
			board.cast(k-KEY_1)
		elif k==KEY_SPACE:
			board.pointer=ocean.ground(_view_point())
			board.cast(5)
		elif k==KEY_TAB:board.cycle()
		elif k==KEY_V:_action("zoom")
		elif k in [KEY_F1,KEY_F2]:board.promote(k-KEY_F1)
		elif k==KEY_X:board.clear_orders()

func _input(e:InputEvent)->void:
	if not _attached:return
	get_viewport().set_input_as_handled()
	if e is InputEventKey:
		if e.echo or (e.pressed and (e.ctrl_pressed or e.alt_pressed or e.meta_pressed)):return
		using_pad=false
		_key(e.physical_keycode if e.physical_keycode else e.keycode,e.pressed)
	elif e is InputEventScreenTouch:
		if page=="battle" and e.pressed and marks.zone(e.position)=="map":
			pointer=e.position
			_action("map")
	elif e is InputEventMouse:
		pointer=e.position
		using_pad=false
		if page=="choose" and e is InputEventMouseMotion:
			var hover:=marks.zone(pointer)
			if hover.begins_with("inspect"):inspect_slot=int(hover.right(1))
		marks.queue_redraw()
		if not e is InputEventMouseButton or not e.pressed or page=="loading":return
		var act:=marks.zone(pointer)
		if e.button_index==MOUSE_BUTTON_LEFT and act!="" and not act.begins_with("foe"):
			_action(act)
			return
		if page=="choose" and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_key(KEY_UP if e.button_index==MOUSE_BUTTON_WHEEL_UP else KEY_DOWN,true)
			return
		if page!="battle":return
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			ocean.adjust(-1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.)
			return
		if act!="" and not act.begins_with("foe"):return
		if e.button_index==MOUSE_BUTTON_LEFT:
			var goal:=ocean.ground(_view_point())
			if ocean.wide:
				var well:=marks.well_at(pointer/marks.ratio,true)
				if well>=0:goal=Match.WELLS[well]
			if goal.is_finite():board.move_to(goal)
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			if act.begins_with("foe"):_action(act)
			else:
				var target:=ocean.enemy(_view_point())
				if target>=0:board.pick(target)
				else:board.clear_orders()
	elif e is InputEventJoypadMotion and page=="battle":
		var v:float=e.axis_value if absf(e.axis_value)>.22 else 0.
		if v!=0. and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:using_pad=true
		if e.axis==JOY_AXIS_LEFT_X:_stick.x=v
		if e.axis==JOY_AXIS_LEFT_Y:_stick.y=v
	elif e is InputEventJoypadButton:
		var buttons:={JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_BACK:KEY_ESCAPE,JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}
		if e.pressed:using_pad=true
		if page=="choose":
			buttons.merge({JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN})
		if page=="battle":
			buttons.merge({JOY_BUTTON_A:KEY_1,JOY_BUTTON_X:KEY_2,JOY_BUTTON_Y:KEY_3,JOY_BUTTON_LEFT_SHOULDER:KEY_4,JOY_BUTTON_RIGHT_SHOULDER:KEY_5,JOY_BUTTON_B:KEY_SPACE,JOY_BUTTON_DPAD_LEFT:KEY_F1,JOY_BUTTON_DPAD_RIGHT:KEY_F2,JOY_BUTTON_DPAD_UP:KEY_TAB,JOY_BUTTON_DPAD_DOWN:KEY_V},true)
		elif page=="pause":buttons[JOY_BUTTON_BACK]=KEY_BACKSPACE
		elif page=="result":buttons[JOY_BUTTON_Y]=KEY_C
		if buttons.has(e.button_index):_key(buttons[e.button_index],e.pressed)
