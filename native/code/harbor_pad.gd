extends RefCounted

# Read raw events so changes of device, focus or
# scene cannot make a joystick carry an old walk order into another map.
const ZONES:=[12,18,24,30]
const DEFAULT:=18
var _deck:Control
var _device:=-1
var _left:=Vector2.ZERO
var _right:=Vector2.ZERO
const TRIGGER_REST:=.10
# Use a fresh press after changing context. Flight stores curved pressure.
const GROUP_PRESS:=.55
const GROUP_THRESHOLD:=GROUP_PRESS*(.5+.5*GROUP_PRESS)
const AXIS_EPSILON:=.00001
var _triggers:=Vector2.ZERO
var _block_flight:=false
var _triage:=false
var _dead:=DEFAULT*.01
var _block_left:=false
var _block_right:=false
var _focused:=true
var _held:Dictionary={}
var repeating:=false
var _revive_owner:Node
var using_pad:=false
var _sony:=false
const SLOTS:=[JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_Y,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_X,JOY_BUTTON_LEFT_STICK]
const XBOX:=["A","B","Y","LB","RB","X","LS"]
const SONY:=["Cross","O","Tri","L1","R1","Sq","L3"]

func bindings()->Array:
	return SONY if _sony else XBOX

const MENU_SONY:=["Cross","Circle","Triangle","Square","Options"]
const MENU_XBOX:=["A","B","Y","X","Start"]

func menu_keys()->Array:
	return MENU_SONY if _sony else MENU_XBOX

func flight_keys()->Array:
	return ["R2","L2","Tri"] if _sony else ["RT","LT","Y"]

# Release both triggers before resuming after menus, a landing order or a
# change of input method. Do not disturb walking or the camera sticks.
func hold_flight()->void:
	_block_flight=_triggers!=Vector2.ZERO

func lift()->float:
	return 0. if _block_flight else _triggers.y-_triggers.x

func _use_device(device:int)->void:
	_device=device
	var model:=Input.get_joy_name(device).to_lower() if Input.get_connected_joypads().has(device) else ""
	_sony="playstation" in model or "dualsense" in model or "dualshock" in model or "ps4" in model or "ps5" in model

func _end_revive()->void:
	if is_instance_valid(_revive_owner):_revive_owner.set_revive_held(false)
	_revive_owner=null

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
	_triage=false
	hold_flight()
	repeating=false
	_end_revive()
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
		using_pad=false
		_device=-1
		_held.clear()
		_left=Vector2.ZERO
		_right=Vector2.ZERO
		_triggers=Vector2.ZERO
		_block_flight=false
		suspend()

func active(g)->bool:
	return _focused and g.town and g.hud.page=="" and g.gates.pending<0 and not g.ending_session and g.arena.state=="" and not g.arena.choosing

func fighting(g)->bool:
	if not _focused or g.town or g.ending_session or g.arena.choosing:return false
	if g.arena.state!="":
		return g.arena.state=="battle" and not g.arena.units.is_empty() and g.arena.units[0].hp>0.
	return g.hud.page=="" and g.hp>0. and not g.run_finished

func _motion(g,event:InputEventJoypadMotion)->bool:
	var trigger:=event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]
	if not trigger and event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]:return false
	var value:=clampf(event.axis_value,-1.,1.)
	_dead=g.profile.stick_zone*.01
	if _device!=event.device:
		if trigger and value<=TRIGGER_REST+AXIS_EPSILON:return false
		if not _held.is_empty() or (_triggers!=Vector2.ZERO and not _block_flight) or _left.length()>_dead or _right.length()>_dead:
			return g.hud.page in ["finder","pause","layout"] or g.hud.harbor_dock.pad_item!=null
		_left=Vector2.ZERO
		_right=Vector2.ZERO
		_triggers=Vector2.ZERO
		_block_flight=false
		_use_device(event.device)
		_block_left=false
		_block_right=false
	if trigger:
		var travel:=clampf((value-TRIGGER_REST)/(1.-TRIGGER_REST),0.,1.)
		var pressure:=travel*(.5+.5*travel) if travel>AXIS_EPSILON else 0.
		if event.axis==JOY_AXIS_TRIGGER_LEFT:
			var ready:bool=fighting(g) and g.arena.state=="" and g.profile.school==6 and g.companions.size()>=19
			if not ready or travel<.25:_triage=false
			elif travel>GROUP_PRESS and _triggers.x<=GROUP_THRESHOLD:_triage=true
			_triggers.x=pressure
			if _triage:
				hold_flight()
				using_pad=true
				return true
		else:_triggers.y=pressure
		if _triggers==Vector2.ZERO:_block_flight=false
		if not active(g) or not g.riding or g.hud.harbor_dock.pad_item or g.mount_motion.key_held():
			hold_flight()
			return false
		if pressure>0. and not _block_flight:
			using_pad=true
			g.world.view.cancel_dive()
		return true
	match event.axis:
		JOY_AXIS_LEFT_X:_left.x=value
		JOY_AXIS_LEFT_Y:_left.y=value
		JOY_AXIS_RIGHT_X:_right.x=value
		JOY_AXIS_RIGHT_Y:_right.y=value
	if (not active(g) and not fighting(g)) or g.hud.harbor_dock.pad_item:
		suspend()
		if g.hud.page in ["pause","layout"]:
			if _focused and absf(value)>.5:using_pad=true
			return true
		return g.hud.page in ["finder","stable","equipment"] or g.hud.harbor_dock.pad_item!=null
	if absf(value)>_dead:using_pad=true
	if _left.length()<=_dead:_block_left=false
	if _right.length()<=_dead:_block_right=false
	return true

func handle(g,event:InputEvent)->bool:
	if event is InputEventJoypadMotion:return _motion(g,event)
	if not event is InputEventJoypadButton:return false
	var button:int=event.button_index
	if not event.pressed:
		if event.device!=_device or not _held.erase(button):return false
		if button==JOY_BUTTON_A:repeating=false
		if button==JOY_BUTTON_BACK:_end_revive()
		if button==JOY_BUTTON_X:g.leap.release(not active(g) and not fighting(g))
		return true
	if not _focused or g.ending_session:return false
	if event.device!=_device:
		var dead:float=g.profile.stick_zone*.01
		if not _held.is_empty() or (_triggers!=Vector2.ZERO and not _block_flight) or _left.length()>dead or _right.length()>dead:
			return g.hud.page in ["finder","pause","layout"] or g.hud.harbor_dock.pad_item!=null
		connection(_device,false)
		_use_device(event.device)
	if _held.has(button):return true
	using_pad=true
	if g.arena.choosing or g.arena.state!="":
		_held[button]=true
		g.arena.pad_button(button)
		return true
	if g.hud.page=="pause":
		_held[button]=true
		var menu=g.hud.modal.find_child("PauseMenu",true,false)
		if menu:menu.pad_button_pressed(button)
		return true
	if g.hud.page=="layout":
		_held[button]=true
		g.hud.layout_editor.pad_button(button,_held.has(JOY_BUTTON_X))
		return true
	if g.hud.page=="settings" and button==JOY_BUTTON_B:
		_held[button]=true
		g.hud.open("pause")
		g.hud.modal.find_child("GraphicsSettings",true,false).grab_focus()
		return true
	if g.hud.page=="equipment":
		var sheet=g.hud.modal.find_child("Moonwake",true,false)
		if sheet and sheet.pad_button(button):
			_held[button]=true
			return true
	if g.hud.page=="stable":
		var stable=g.hud.modal.find_child("TideStables",true,false)
		if stable and stable.pad_button(button):
			_held[button]=true
			return true
	if g.hud.page=="finder":
		var book=g.hud.modal.find_child("ExpeditionJournal",true,false)
		if book and book.pad_button(button):
			# The table pauses town input and handles the matching releases.
			# Leaving these latched costs the first press back in the journal.
			if g.has_node("TableMatch"):_held.clear()
			else:_held[button]=true
			return true
		return false
	if not g.town and g.hp<=0. and g.crew.watching(g):
		_held[button]=true
		if button==JOY_BUTTON_START:g.hud.open("pause")
		elif button in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_LEFT]:
			g.crew.cycle_watch(g,1 if button==JOY_BUTTON_DPAD_RIGHT else -1)
		return true
	if fighting(g):
		_held[button]=true
		_battle_button(g,button)
		return true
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
			suspend()
			_deck.begin_pad()
		JOY_BUTTON_DPAD_LEFT:
			g.hud.open("portals")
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

# Shared dash and attack layout. Only the expedition has tonics and rescues.
func _battle_button(g,button:int)->void:
	match button:
		JOY_BUTTON_START:
			g.hud.open("pause")
		JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:
			g.cycle_target(1 if button==JOY_BUTTON_DPAD_RIGHT else -1)
		JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN:
			if g.profile.school==g.schools.HEALER:
				if _triage and g.companions.size()>=19:
					g.hud.fight_hud.party_frames.cycle_group(button==JOY_BUTTON_DPAD_DOWN)
					return
				var next:=ally_index(g.companions,g.companions.size(),g.heal_slot,button==JOY_BUTTON_DPAD_DOWN,true)
				g.request_mend(g.heal_slot if next==-2 else next)
			elif button==JOY_BUTTON_DPAD_DOWN:
				g.request_mend(-1)
			else:g.toggle_focus_order()
		JOY_BUTTON_RIGHT_STICK:
			if g.world.mmo:g.world.view.recenter_pad(g)
			else:g.world.distance=20.
		JOY_BUTTON_BACK:
			_revive_owner=g
			g.set_revive_held(true)
		_:
			var slot:=SLOTS.find(button)+1
			if slot==0:return
			if slot==6:
				if g.cooldowns[6]>0.:
					g.leap.press(g.cooldowns[6])
					return
				var stick:=movement()
				if not stick.is_zero_approx():
					g.aim_last=g.world.view_direction(Vector3(stick.x,0.,stick.y).normalized())
					g.walk_target=null
					g.step_mark.clear()
			if slot==1:repeating=true
			if slot<=5 and not g.valid_lock():
				g.selected_enemy=g.nearest(g.player.position,g.enemies)
			g.cast(slot,true)

# Expedition portraits start at -1 (self), arena portraits start at 0.
# Auto is a real stop, one position before self. Never select a fallen ally.
static func ally_index(roster:Array,count:int,current:int,forward:bool,expedition:=false)->int:
	var first:=-2 if expedition else -1
	var total:=count-first
	for i in range(1,total+1):
		var id:=first+posmod(current-first+(i if forward else -i),total)
		if id<0 or roster[id].hp>0.:return id
	return first

# The stable reads the same curved dead zone without releasing the
# camera lock. Leave the stick neutral before steering in town again.
func inspect_preview()->Vector2:
	return radial(_right,_dead) if _focused and _device>=0 else Vector2.ZERO

func movement()->Vector2:
	return Vector2.ZERO if _block_left else radial(_left,_dead)

func steer(g,dt:float)->Vector2:
	if (not active(g) and not fighting(g)) or g.hud.harbor_dock.pad_item:
		suspend()
		return Vector2.ZERO
	_dead=g.profile.stick_zone*.01
	var look:=Vector2.ZERO if _block_right else radial(_right,_dead)
	if not look.is_zero_approx():
		# Gentle centre for fine aim, maximum turn rate at full deflection.
		look*=.36+.64*look.length_squared()
		if g.world.mmo:g.world.view.orbit_pad(look,dt)
		elif g.arena.state=="battle":g.arena.zoom_pad(look.y*11.*dt)
		else:g.world.distance=clampf(g.world.distance+look.y*11.*dt,5. if g.town else 12.8,25.)
	return movement()
