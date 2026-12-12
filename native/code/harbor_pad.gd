extends RefCounted

# Exploration input only. Read raw events so changes of device, focus or
# scene cannot make a joystick carry an old walk order into another map.
const ZONES:=[12,18,24,30]
const DEFAULT:=18
var _deck:Control
var _device:=-1
var _left:=Vector2.ZERO
var _right:=Vector2.ZERO
var _dead:=DEFAULT*.01
var _block_left:=false
var _block_right:=false
var _focused:=true
var _held:Dictionary={}

static func zone(value:Variant)->int:
	return int(value) if value is int and value in ZONES else DEFAULT

static func radial(raw:Vector2,dead:float)->Vector2:
	var radius:=raw.length()
	if radius<=dead:return Vector2.ZERO
	var scaled:float=(minf(radius,1.)-dead)/(1.-dead)
	return raw*(scaled/radius)

func recalibrate(value:int)->void:
	_dead=zone(value)*.01
	suspend()

func suspend()->void:
	_block_left=_left.length()>_dead
	_block_right=_right.length()>_dead

func focus(active:bool)->void:
	_focused=active
	if not active:
		if is_instance_valid(_deck):_deck.finish_pad()
		suspend()
		_held.clear()

func connection(device:int,connected:bool,leap=null)->void:
	if not connected and device==_device:
		if is_instance_valid(_deck):_deck.finish_pad()
		if leap!=null and _held.has(JOY_BUTTON_X):leap.release(true)
		_device=-1
		_held.clear()
		_left=Vector2.ZERO
		_right=Vector2.ZERO
		suspend()

func active(g)->bool:
	return _focused and g.town and g.hud.page=="" and g.gates.pending<0 and not g.ending_session and g.arena.state=="" and not g.arena.choosing

func _motion(g,event:InputEventJoypadMotion)->bool:
	if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]:return false
	var value:=clampf(event.axis_value,-1.,1.)
	_dead=g.profile.stick_zone*.01
	if _device!=event.device:
		if not _held.is_empty() or _left.length()>_dead or _right.length()>_dead:
			return g.hud.page=="finder" or g.hud.harbor_dock.pad_item!=null
		_left=Vector2.ZERO
		_right=Vector2.ZERO
		_device=event.device
		_block_left=false
		_block_right=false
	match event.axis:
		JOY_AXIS_LEFT_X:_left.x=value
		JOY_AXIS_LEFT_Y:_left.y=value
		JOY_AXIS_RIGHT_X:_right.x=value
		JOY_AXIS_RIGHT_Y:_right.y=value
	if not active(g) or g.hud.harbor_dock.pad_item:
		suspend()
		return g.hud.page=="finder" or g.hud.harbor_dock.pad_item!=null
	if _left.length()<=_dead:_block_left=false
	if _right.length()<=_dead:_block_right=false
	return true

func handle(g,event:InputEvent)->bool:
	if event is InputEventJoypadMotion:return _motion(g,event)
	if not event is InputEventJoypadButton:return false
	var button:int=event.button_index
	if not event.pressed:
		if event.device!=_device or not _held.erase(button):return false
		if button==JOY_BUTTON_X:g.leap.release(not active(g))
		return true
	if not _focused or (not g.town and g.hud.page!="finder") or g.arena.state!="" or g.arena.choosing or g.ending_session:return false
	if event.device!=_device:
		var dead:float=g.profile.stick_zone*.01
		if not _held.is_empty() or _left.length()>dead or _right.length()>dead:
			return g.hud.page=="finder" or g.hud.harbor_dock.pad_item!=null
		connection(_device,false)
		_device=event.device
	if _held.has(button):return true
	if button==JOY_BUTTON_START and g.hud.page=="pause":
		_held[button]=true
		g.hud.close()
		return true
	if g.hud.page=="finder":
		var book=g.hud.modal.find_child("ExpeditionJournal",true,false)
		if book and book.pad_button(button):
			_held[button]=true
			return true
		return false
	if g.town and button==JOY_BUTTON_B and g.hud.page in ["stable","wizard","equipment","portals"]:
		g.hud.close()
		g.hud.refresh(0.)
		_held[button]=true
		return true
	if not active(g):return false
	_deck=g.hud.harbor_dock
	if _deck.pad_item and button!=JOY_BUTTON_START:
		_held[button]=true
		_deck.pad_button(button)
		return true
	match button:
		JOY_BUTTON_BACK,JOY_BUTTON_DPAD_UP:
			if not _deck.visible:g.hud.refresh(0.)
			_deck.begin_pad()
		JOY_BUTTON_A:
			if g.gates.action(g).is_empty():return false
			suspend()
			g.gates.interact(g)
		JOY_BUTTON_X:
			if g.riding:return false
			g.leap.hub.press(g.leap)
		JOY_BUTTON_Y:g.toggle_mount()
		JOY_BUTTON_RIGHT_STICK:
			if g.world.mmo:g.world.view.recenter_pad(g)
			else:g.world.distance=20.
		JOY_BUTTON_START:
			suspend()
			g.hud.open("pause")
		_:return false
	_held[button]=true
	return true

func steer(g,dt:float)->Vector2:
	if not active(g) or g.hud.harbor_dock.pad_item:
		suspend()
		return Vector2.ZERO
	_dead=g.profile.stick_zone*.01
	var look:=Vector2.ZERO if _block_right else radial(_right,_dead)
	if not look.is_zero_approx():
		# Gentle centre for fine aim, maximum turn rate at full deflection.
		look*=.36+.64*look.length_squared()
		if g.world.mmo:g.world.view.orbit_pad(look,dt)
		else:g.world.distance=clampf(g.world.distance+look.y*11.*dt,5.,25.)
	return Vector2.ZERO if _block_left else radial(_left,_dead)
