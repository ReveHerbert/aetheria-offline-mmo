extends CanvasLayer

# One table per open instance. The host owns XP, save files and menu navigation.
signal finished(won: bool)
signal closed()
signal checkpoint(data: Dictionary)

const Rules = preload("res://code/arcana_duel.gd")
const Nacre = preload("res://code/nacre_table.gd")
const CANVAS := Vector2(1440,810)
const VERSION := 1
static var _session: Dictionary = {}
var season_xp:=-1
var nacrewing:=false
var receipt:=""
var duel := Rules.new()
var deck: Array = []
var draft: Array = []
var seed_value := 0
var page := "play"
var selected := 0
var history_index := 0
var inspected := 0
var cursor := ""
var hovered := ""
var note := ""
var pad := false
var clock := 0.
var age := 2.
var ledger_age := 2.
var targets: Dictionary = {}
var panel: Control
var _ready_state := false
var _ended := false
var _closing := false
var _draw_wait := 0.
var _axis := Vector2.ZERO
var _voice: AudioStreamPlayer
var _sounds: Array = []

func _ready() -> void:
	layer = 48
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = Board.new()
	panel.name = "TideTable"
	panel.table = self
	panel.size = CANVAS
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	get_viewport().size_changed.connect(_resize)
	_resize()
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = -16.
	add_child(_voice)
	if DisplayServer.get_name() != "headless":
		for f in [385.,578.,770.,257.]:
			_sounds.append(_chime(f))
	if not _ready_state:
		restore(_session)
	# The journal may restore before it passes the selected form. Only an
	# untouched hand can switch rules without rewriting historical turns.
	if duel.history.is_empty():duel.nacrewing=nacrewing
	_layout()
	_commit()

func _resize() -> void:
	var size := get_viewport().get_visible_rect().size
	var s := minf(size.x / CANVAS.x, size.y / CANVAS.y)
	transform = Transform2D(0., Vector2.ONE*s, 0., ((size-CANVAS*s)*.5).round())

func _chime(freq:float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var d := PackedByteArray()
	d.resize(2*9250)
	for i in 9250:
		var t := float(i)/wav.mix_rate
		var phi := TAU*freq*t
		var wave := sin(phi)+.44*sin(phi*1.5)+.19*sin(phi*2.013)
		d.encode_s16(2*i,roundi(wave*exp(-12.*t)*minf(1.,t*200.)*9500.))
	wav.data = d
	return wav

func _sound(i:int) -> void:
	if _sounds.is_empty() or not is_instance_valid(_voice):return
	_voice.stream = _sounds[i]
	_voice.play()

# Only replayable player choices are persisted. Never trust a stored outcome.
func snapshot() -> Dictionary:
	var choices: Array = []
	for row in duel.history:
		choices.append(row.you)
	var data:={"v":VERSION,"seed":seed_value,"deck":deck.duplicate(),"moves":choices}
	if duel.nacrewing:data.nacrewing=true
	return data

func _ints(values:Variant,limit:int) -> Array:
	if not values is Array or values.size()>limit:return []
	var out: Array = []
	for v in values:
		if not (v is int or v is float) or not is_finite(float(v)) or v<0 or v>15 or int(v)!=v:
			return []
		out.append(int(v))
	return out

func restore(data:Dictionary) -> bool:
	var candidate := Rules.new()
	var ids := _ints(data.get("deck"),10)
	var plays:Variant = data.get("moves")
	var moves := _ints(plays,10)
	var code:Variant = data.get("seed")
	var version:Variant=data.get("v")
	var valid:bool = (version is int or version is float) and version==VERSION and candidate.valid_deck(ids) and plays is Array and plays.size()==moves.size()
	valid = valid and (code is int or code is float) and is_finite(float(code)) and code>0 and code<=2147483647 and int(code)==code
	if valid:
		var frost:bool=data.get("nacrewing",false) is bool and data.get("nacrewing",false)
		candidate.start(ids,int(code),nacrewing if moves.is_empty() else frost)
		for id in moves:
			if not candidate.play(id):
				valid=false
				break
	if valid:
		duel=candidate
		seed_value=int(code)
		deck=ids
	else:
		deck=duel.starter()
		_begin()
	_ready_state=true
	_ended=duel.result!=-1
	selected=0
	history_index=maxi(0,duel.history.size()-1)
	page="play"
	cursor=""
	note=""
	age=2.
	if is_instance_valid(panel):
		_layout()
	return valid

func _commit() -> void:
	_session=snapshot()
	checkpoint.emit(_session.duplicate(true))

func _begin() -> void:
	receipt=""
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	seed_value=rng.randi_range(1,2147483647)
	duel.start(deck,seed_value,nacrewing)
	_ended=false
	selected=0
	history_index=0
	age=2.
	page="play"
	note=""
	cursor=""

func _deal() -> void:
	if not duel.valid_deck(draft):return
	deck=draft.duplicate()
	_begin()
	_layout()
	_commit()
	_sound(0)

func _play(id:int) -> void:
	if page!="play" or _ended or _closing or age<.42:return
	if not duel.play(id):return
	age=0.
	history_index=duel.history.size()-1
	_ended=duel.result!=-1
	selected=clampi(selected,0,maxi(0,duel.hand.size()-1))
	hovered=""
	cursor=""
	_layout()
	_sound((2 if duel.result==1 else 3) if _ended else 1)
	# Commit the terminal replay first. Reopening or reviewing never pays again.
	_commit()
	if _ended:finished.emit(duel.result==1)

func _page(next:String) -> void:
	if next=="deck":
		draft=deck.duplicate()
		inspected=deck[0]
	if next=="log":
		history_index=maxi(0,duel.history.size()-1)
	page=next
	note=""
	cursor=""
	hovered=""
	_layout()
	_sound(0)

func _back() -> void:
	if page=="confirm":
		page="deck"
		cursor="apply"
		_layout()
	elif page!="play":
		_page("play")
	else:
		_close()

func _close() -> void:
	if _closing:return
	_closing=true
	hide()
	set_process(false)
	set_process_input(false)
	closed.emit()
	if is_inside_tree() and not is_queued_for_deletion():queue_free()

func _process(dt:float) -> void:
	if _closing or not visible:return
	clock+=dt
	age+=dt
	ledger_age+=dt
	_draw_wait-=dt
	if _draw_wait<=0.:
		panel.queue_redraw()
		_draw_wait=1./(36. if age<.6 else 20.)

func _layout() -> void:
	if not is_instance_valid(panel):return
	targets.clear()
	panel.build_targets()
	if not targets.has(cursor):
		match page:
			"play":cursor="again" if _ended else "card%d"%selected
			"deck":cursor="tile%d"%inspected
			"log":cursor="prev" if duel.history.size()>1 else "back"
			"confirm":cursor="cancel"
			_:cursor="back"
	panel.queue_redraw()

func _focus(key:String) -> void:
	if key.is_empty() or not targets.has(key):return
	cursor=key
	if key.begins_with("card"):selected=int(key.substr(4))
	if key.begins_with("tile"):
		inspected=int(key.substr(4))
		note=""
	panel.queue_redraw()

func _navigate(dir:Vector2) -> void:
	hovered=""
	if not targets.has(cursor):return
	var p:Vector2=targets[cursor].get_center()
	var next:=""
	var best:=INF
	for key in targets:
		var diff:Vector2=targets[key].get_center()-p
		var ahead:=diff.dot(dir)
		if ahead<1.:continue
		var cost:=ahead+absf(diff.cross(dir))*2.35
		if cost<best:
			best=cost
			next=key
	_focus(next)

func _turn(offset:int) -> void:
	if page!="log" or duel.history.is_empty():return
	history_index=posmod(history_index+offset,duel.history.size())
	ledger_age=0.
	_sound(0)

func _toggle(id:int) -> void:
	inspected=id
	note=""
	if id in draft:
		draft.erase(id)
	elif draft.size()<10:
		draft.append(id)
	else:
		note="Remove a card before adding another."
	_sound(0)
	panel.queue_redraw()

func _activate(key:String) -> void:
	if _closing or not targets.has(key):return
	_focus(key)
	if key.begins_with("card"):
		_play(duel.hand[selected])
		return
	if key.begins_with("tile"):
		_toggle(inspected)
		return
	match key:
		"close","back","cancel":_back()
		"deck","log","rules":_page(key)
		"prev":_turn(-1)
		"next":_turn(1)
		"play":_play(duel.hand[selected])
		"again":
			if age<.55:return
			_begin()
			_layout()
			_commit()
			_sound(0)
		"reset":
			draft=duel.starter()
			note=""
		"apply":
			if draft.size()!=10:note="Choose exactly ten cards."
			elif duel.history.is_empty() or _ended:_deal()
			else:_page("confirm")
		"replace":_deal()
		"inspect":_toggle(inspected)
	if not _closing:panel.queue_redraw()

func _at(point:Vector2) -> String:
	for key in targets:
		if targets[key].has_point(point):return key
	return ""

func _input(event:InputEvent) -> void:
	if not visible or _closing:return
	if event is InputEventKey or event is InputEventMouse or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
	else:return
	if event is InputEventMouse or event is InputEventScreenTouch:
		var local:Vector2=transform.affine_inverse()*event.position
		var hit:=_at(local)
		if event is InputEventMouseMotion:
			if event.relative.is_zero_approx():return
			pad=false
			hovered=hit
			if page=="deck" and hit.begins_with("tile"):_focus(hit)
			panel.queue_redraw()
			return
		if not event.pressed:return
		pad=false
		if event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_RIGHT:_back()
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:_turn(-1)
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:_turn(1)
			if event.button_index!=MOUSE_BUTTON_LEFT or event.double_click:return
		if hit.begins_with("card"):
			_focus(hit)
		else:_activate(hit)
		return
	if event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:return
		var horizontal:bool=event.axis==JOY_AXIS_LEFT_X
		var old:=_axis.x if horizontal else _axis.y
		var value:float=event.axis_value
		if horizontal:_axis.x=value
		else:_axis.y=value
		if absf(value)>.55 and absf(old)<=.55:
			pad=true
			_navigate((Vector2.RIGHT if horizontal else Vector2.DOWN)*signf(value))
		return
	if not event.pressed:return
	if event is InputEventJoypadButton:
		pad=true
		hovered=""
		match event.button_index:
			JOY_BUTTON_A:_activate(cursor)
			JOY_BUTTON_B:_back()
			JOY_BUTTON_DPAD_LEFT:_navigate(Vector2.LEFT)
			JOY_BUTTON_DPAD_RIGHT:_navigate(Vector2.RIGHT)
			JOY_BUTTON_DPAD_UP:_navigate(Vector2.UP)
			JOY_BUTTON_DPAD_DOWN:_navigate(Vector2.DOWN)
			JOY_BUTTON_X:
				if page=="play":_page("deck")
			JOY_BUTTON_Y:
				if page=="play":_page("rules")
			JOY_BUTTON_LEFT_SHOULDER:_turn(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				if page=="play":_page("log")
				else:_turn(1)
		return
	if event.echo:return
	hovered=""
	pad=false
	match event.keycode:
		KEY_ESCAPE,KEY_BACKSPACE:_back()
		KEY_LEFT:_navigate(Vector2.LEFT)
		KEY_RIGHT:_navigate(Vector2.RIGHT)
		KEY_UP:_navigate(Vector2.UP)
		KEY_DOWN:_navigate(Vector2.DOWN)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:_activate(cursor)
		KEY_TAB:
			var keys:=targets.keys()
			_focus(keys[posmod(keys.find(cursor)+(-1 if event.shift_pressed else 1),keys.size())])
		KEY_D:
			if page=="play":_page("deck")
		KEY_R:
			if page=="play":_page("rules")
		KEY_L:
			if page=="play":_page("log")
		KEY_PAGEUP:_turn(-1)
		KEY_PAGEDOWN:_turn(1)
		KEY_1,KEY_2,KEY_3,KEY_4:
			if page=="play":_focus("card%d"%(event.keycode-KEY_1))

class Board extends "res://code/arcana_board.gd":
	func _meter(x:float,name_:String,hp:int,ally:bool)->void:
		if not ally or not table.duel.nacrewing:
			super._meter(x,name_,hp,ally)
			return
		super._meter(x,"",hp,ally)
		Nacre.crest(self,Vector2(x+10,140),23.,hp<=0)
		_title("Nacrewing",x+115,143,20,Nacre.FROST,150.)

	func _backplate(r:Rect2,blue:bool)->void:
		super._backplate(r,blue)
		if blue and table.duel.nacrewing:Nacre.crest(self,r.get_center(),63.)

	func _play()->void:
		super._play()
		if not table.duel.nacrewing:
			if table.nacrewing:_label("Nacrewing joins your next duel.",532,207,17,Nacre.FROST,458.)
			return
		var text:="Off-tide grants 2 block. Match next for 2 extra attack."
		if table.duel.frost_ready():text="Frostbite ready   ·   Match the tide for 4 total bonus attack."
		if table._ended:text="Nacrewing   ·   Frost wyvern"
		_label(text,532,207,18,Nacre.FROST,461.)

	func _side(id:int,vals:Dictionary,tag:String,action:String,label:String)->void:
		if table.duel.nacrewing and table.page=="play":
			if D.CARDS[id].tide!=table.duel.tide:tag="Rimeguard   ·   +2 block"
			elif table.duel.frost_ready():tag="Frostbite   ·   +4 attack"
		super._side(id,vals,tag,action,label)
