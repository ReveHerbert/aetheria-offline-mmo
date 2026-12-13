extends Control
const Vesper=preload("res://code/vesper_frames.gd")
const NacreTable=preload("res://code/nacre_table.gd")

const Portraits = preload("res://code/wizard_portraits.gd")
const DetailCard = preload("res://code/spell_tooltip.gd")
const FocusCommand = preload("res://code/focus_command.gd")
const OrderStamp = preload("res://code/party_order_stamp.gd")
const ARCH = [
	Vector2(0,.91), Vector2(0,0), Vector2(.91,0),
	Vector2(1,.09), Vector2(1,1), Vector2(.09,1),
]
const INK = Color("#0b1014")
const IVORY = Color("#ebe3d2")
const SILVER = Color("#acb9bf")
const METAL = Color("#798d91")
const BRASS = Color("#b6a784")
const FALLEN = Color("#e0c89d")
const AID = Color("#addbd3")
const HEALTH = Color("#78aea2")
const FIRST_ROW = 61.
const ROW_STEP = 48.
const RAID_SIZE := 40
const BANK_HEIGHT := 234.
const GROUP_SIZE := 5
const RAID_ORIGIN := Vector2(1,59)
const RAID_STEP := Vector2(64,42)
const RAID_CELL := Vector2(61,40)
const ORDER_SIZE := Vector2(103,30)
const ORDER_GAP := 2.
const ORDER_LINE := 18.
const RESCUE_GAP := 4.
const GAZE_BADGE_CENTER := Vector2(32,32)
const GAZE_RIM := Color("#e8cca0")
const GAZE_IRIS := Color("#c1ede3")
const SLEET := Color("#c3dce9")
const CURRENT := Color("#b4d7e6")
const CURRENT_SHADE := Color("#486378")
const QUEUED := Color("#d8bd8b")

var game
var heading: Font
var body: Font
var rally_button := RallyOrder.new()
var focus_button := FocusCommand.new()
var mend_tip := DetailCard.new()
const URGENT:=Color("#ffcd82")
const GROUPS=preload("res://code/grand_toll.gd").COLUMNS
var columns:=4
var _group_buttons:Array[BaseButton]=[]
var _mend_buttons: Array[MendPortrait] = []
var _editing := false
var _tip_button: Control
var _tip_since := 0
var _portrait_uvs: Array[PackedVector2Array] = []
var _last_state: Array = []
var _portrait_context:Array=[]
var _last_pin:=-2
var _last_blocker:=""
var has_wound:=false
var absorbs:Dictionary={}
var heal_binding:="2"
var _candidate: Dictionary = {}
var _sample_party: Array = []
var _gaze_slots := 0
var _whiteout_slots := 0
var _gaze_lid := PackedVector2Array()
var _order_lines := 0
var _focus_line := TextLine.new()
var _focus_text := ""
var _raid := false
var _short_names: Dictionary = {}
var school_title := "Arcane"
var school_color := SILVER
var direct_heal := ""

func setup(realm, heading_font: Font, body_font: Font):
	game = realm
	heading = heading_font
	body = body_font
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for slot in range(-1, RAID_SIZE-1):
		var hit := MendPortrait.new()
		hit.name = "MendWizard" if slot < 0 else "Mend" + (str(game.ROLES[slot]) if slot < game.ROLES.size() else str(slot))
		hit.focus_mode = Control.FOCUS_ACCESSIBILITY
		hit.pressed.connect(request_from_frame.bind(slot))
		_mend_buttons.append(hit)
		add_child(hit)
		hit.hide()
	for group in GROUPS.size():
		var header:=BaseButton.new()
		header.name="Group"+GROUPS[group]
		header.position=Vector2(1.+(group%4)*RAID_STEP.x,38.+(BANK_HEIGHT if group>=4 else 0.))
		header.size=Vector2(RAID_CELL.x,20.)
		header.focus_mode=Control.FOCUS_ACCESSIBILITY
		header.pressed.connect(pick_group.bind(group))
		header.mouse_entered.connect(queue_redraw)
		header.mouse_exited.connect(queue_redraw)
		header.focus_entered.connect(queue_redraw)
		header.focus_exited.connect(queue_redraw)
		_group_buttons.append(header)
		add_child(header)
		header.hide()
	arrange_roster(false)
	mend_tip.name = "MendDetails"
	mend_tip.z_index = 4
	add_child(mend_tip)
	mend_tip.setup(heading, body)
	mend_tip.hide()
	rally_button.name = "RallyOrder"
	rally_button.heading = heading
	rally_button.body = body
	rally_button.size = ORDER_SIZE
	rally_button.focus_mode = Control.FOCUS_ACCESSIBILITY
	rally_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	rally_button.pressed.connect(game.toggle_rally)
	add_child(rally_button)
	rally_button.hide()
	focus_button.name = "FocusOrder"
	focus_button.heading = heading
	focus_button.body = body
	focus_button.size = ORDER_SIZE
	focus_button.focus_mode = Control.FOCUS_ACCESSIBILITY
	focus_button.pressed.connect(game.toggle_focus_order)
	add_child(focus_button)
	focus_button.hide()
	_focus_line.width = 180.
	_focus_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for index in Portraits.COUNT:
		var face := Portraits.region(index)
		var coords := PackedVector2Array()
		for p in ARCH:
			coords.append((face.position+p*face.size)/Portraits.ATLAS.get_size())
		_portrait_uvs.append(coords)
	for tip in [Vector2(-10,0),Vector2(-6,-4),Vector2(-2,-6),Vector2(2,-6),
			Vector2(6,-4),Vector2(10,0),Vector2(6,3),Vector2(2,5),Vector2(-2,5),Vector2(-6,3)]:
		_gaze_lid.append(GAZE_BADGE_CENTER + tip)

func arrange_roster(raid: bool) -> void:
	_raid = raid
	_tip_button = null
	mend_tip.hide()
	_short_names.clear()
	for index in _mend_buttons.size():
		var hit := _mend_buttons[index]
		if raid:
			# One column per five-person group. Slot -1 (the player) leads group I.
			var column:=floori(index / float(GROUP_SIZE))
			hit.position = RAID_ORIGIN + RAID_STEP * Vector2(column%4,index % GROUP_SIZE)
			if column>=4:hit.position.y+=BANK_HEIGHT
			hit.size = RAID_CELL
		else:
			hit.position = Vector2.ZERO if index == 0 else Vector2(1,FIRST_ROW + (index-1)*ROW_STEP)
			hit.size = Vector2(210,54 if index == 0 else 41)

func set_layout_preview(on: bool) -> void:
	# Entering preview hides live controls immediately. A second input can
	# close it before the next refresh, leaving the same context as before.
	if on!=_editing:_portrait_context.clear()
	_editing = on
	if on:
		for hit in _mend_buttons: hit.hide()
		for header in _group_buttons:header.hide()
		mend_tip.hide()
		_tip_button = null
	rally_button.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	rally_button.focus_mode = Control.FOCUS_NONE if on else Control.FOCUS_ACCESSIBILITY
	focus_button.mouse_filter = rally_button.mouse_filter
	focus_button.focus_mode = rally_button.focus_mode
	_sample_party.clear()
	if on and game.town:
		for i in mini(GROUP_SIZE-1,game.ROLES.size()):
			_sample_party.append({
				"tag":game.NAMES[4+i], "role":"Seer" if i == 1 and game.profile.get("school",3) == 6 else game.ROLES[i], "slot":i,
				"look":(game.profile.look+i+1) % Portraits.COUNT,
				"hp":[82.,96.,63.,100.][i], "max_hp":100.
			})
	queue_redraw()

func ground_offset(ally: Dictionary) -> Vector3:
	var offset: Vector3 = ally.node.global_position-game.player.global_position
	return Vector3(offset.x,0.,offset.z)

func distance_in_tenths(offset: Vector3) -> int:
	# A companion just beyond 3.2 m should still read as out of reach.
	return ceili(offset.length() * 10.)

func screen_bearing(offset: Vector3) -> Vector2:
	if offset.length_squared()<.0025:
		return Vector2.ZERO
	var camera_axes: Basis = game.world.camera.global_transform.basis
	return Vector2(offset.dot(camera_axes.x),-offset.dot(camera_axes.y)).normalized()

func is_gaze_exposed(slot: int) -> bool:
	return slot >= 0 and (_gaze_slots & (1 << slot)) != 0

func is_whiteout_exposed(slot: int) -> bool:
	return slot >= 0 and (_whiteout_slots & (1 << slot)) != 0

func mend_button(slot: int) -> MendPortrait:
	return _mend_buttons[slot + 1]

func request_from_frame(slot: int) -> void:
	if not _editing and game.hud.page == "" and game.rally.mode != "preview":
		var hit:=mend_button(slot)
		var watching:bool=game.crew.watching(game)
		if hit.press_mode>=0 and hit.press_mode!=int(watching):return
		if watching:game.crew.follow_ally(game,slot)
		else:game.request_mend(slot)
		refresh()

func update_mend_frames(dirty:int,blocker:String) -> void:
	var live: bool = not game.town and not game.run_finished and not _editing and game.hud.page == ""
	var watching:bool=live and game.crew.watching(game)
	var healing: bool = game.profile.get("school",3) == 6
	for index in _mend_buttons.size():
		if (dirty & (1<<index))==0:continue
		var slot:=index-1
		var hit:=_mend_buttons[index]
		var present: bool = not game.town and slot < game.companions.size()
		hit.visible = live and present
		if not present:
			hit.clear_mend()
			continue
		var ally: Dictionary = {} if slot < 0 else game.companions[slot]
		var health: float = game.hp if slot < 0 else ally.hp
		var maximum: float = game.armour if slot < 0 else ally.max_hp
		var title: String = game.profile.hero_name if slot < 0 else ally.tag
		var look: int = game.profile.look if slot < 0 else ally.look
		var waiting: bool = game.mending.requested_slot == slot
		var underway: bool = game.mending.target_slot == slot
		var strength: float = game.mending.estimate(game,slot)
		var amount := minf(strength, maxf(0., maximum-health))
		var progress := -1.
		if slot == 1 and ally.role == "Mender" and game.mending.target_slot >= -1:
			progress = clampf(1.-game.mending.remaining/game.mending.DURATION,0.,1.)
		var available: bool = live and game.rally.mode != "preview"
		# A target can be chosen before the next wound or spell recharge.
		if watching:
			available = slot>=0 and health>0.
		elif healing:
			available = available and game.hp > 0. and health > 0.
		else:
			available = available and game.mending.can_request(game,slot)
		var selected: bool = healing and game.hp > 0. and health > 0. and game.heal_slot == slot
		var receiving := ""
		if progress >= 0.:
			var recipient: int = game.mending.target_slot
			receiving = game.profile.hero_name if recipient == -1 else game.companions[recipient].tag
		hit.absorb=int(absorbs.get(slot,0))
		hit.update_mend(title, look, available, health, maximum, strength, game.mending.DURATION,
			amount, waiting, underway, progress, receiving, is_whiteout_exposed(slot),
			("Mender" if healing else "Wizard") if slot < 0 else str(ally.get("calling",ally.role)),
			direct_heal if healing else "",_raid,is_gaze_exposed(slot),blocker,selected,
			("Auto-revive used this run" if game.crew.revived.has(slot) else "Auto-revive ready  ·  45% health") if live else "",
			watching,watching and slot>=0 and game.crew.observed==slot,heal_binding)

func refresh_mend_tip() -> void:
	var hovered := get_viewport().gui_get_hovered_control()
	if not (hovered is MendPortrait or hovered == focus_button):
		hovered = get_viewport().gui_get_focus_owner()
	if not (hovered is MendPortrait or hovered == focus_button) or hovered.get_parent() != self or not hovered.is_visible_in_tree() or game.rally.mode == "preview" or _editing:
		_tip_button = null
		mend_tip.hide()
		return
	if _tip_button != hovered:
		_tip_button = hovered
		_tip_since = Time.get_ticks_msec()
		mend_tip.hide()
	if Time.get_ticks_msec()-_tip_since < 250: return
	if hovered == focus_button:
		mend_tip.display(focus_button.details,FocusCommand.INSIGNIA,Rect2(Vector2.ZERO,FocusCommand.INSIGNIA.get_size()))
	elif hovered == mend_button(-1) and game.profile.get("nacrewing",false):
		mend_tip.display((hovered as MendPortrait).details,NacreTable.FACE,Rect2(1540,73,420,420))
	else:
		var portrait := hovered as MendPortrait
		mend_tip.display(portrait.details,Portraits.ATLAS,Portraits.region(portrait.look_index))
	var area := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	var corner := hovered.position + Vector2(hovered.size.x+49.,0.)
	if _raid: corner.x = size.x+8.
	if corner.x + mend_tip.size.x > area.end.x-6.:
		corner.x = (0. if _raid else hovered.position.x)-mend_tip.size.x-8.
	mend_tip.position = corner.clamp(area.position+Vector2(6,6), (area.end-mend_tip.size-Vector2(6,6)).max(area.position)).round()
	mend_tip.show()

func _key(physical: Key) -> String:
	if game is Object and game.has_method("key_label"):
		return game.key_label(physical)
	return OS.get_keycode_string(physical)

func refresh():
	_candidate = game.revive_target() if game.revive_ally.is_empty() else game.revive_ally
	var previous_gaze:=_gaze_slots
	var previous_snow:=_whiteout_slots
	_gaze_slots = 0
	for hazard in game.hazards:
		if hazard.kind != "pearl_gaze" or hazard.left <= 0. or hazard.e.hp <= 0.:
			continue
		for ally in game.companions:
			if ally.hp > 0. and game.inside_pearl_gaze(ally.node.position,hazard.pos):
				_gaze_slots |= 1 << int(ally.slot)
	_whiteout_slots = 0
	if game.watchfire.mode == "warning" and game.boss_actor().get("harrow",false):
		for ally in game.companions:
			if ally.hp > 0. and not game.watchfire.is_sheltered(ally.node.position):
				_whiteout_slots |= 1 << int(ally.slot)
	# Keep the roster and its chrome independent. A mana tick, a moving
	# rescue arrow or a boss countdown never changes forty patient cards.
	var school: int = game.profile.get("school",3)
	var blocker:String=game.spell_blocker(2) if school==6 else ""
	var members:int=game.companions.size()
	var mender:Dictionary=game.companions[1] if members>1 else {}
	var context:=[game.town,game.run_finished,game.hp>0.,game.end_clock>0.,_editing,game.hud.page,game.rally.mode,
		members,school,direct_heal,heal_binding,game.crew.revived.keys(),
		game.mending.target_slot,game.mending.requested_slot,mender.get("hp",0.)>0.,mender.get("healing_path",0),
		game.crew.observed,game.crew.watching(game)]
	# Exposure masks count allies from bit 0, while the portrait mask also
	# includes the player. Update both the old and new pin, including ties
	# for the lowest health inside either five-person group.
	var dirty:=((previous_gaze^_gaze_slots)|(previous_snow^_whiteout_slots))<<1
	var pin:int=game.heal_slot if school==6 else -2
	if pin!=_last_pin:
		for target in [_last_pin,pin]:
			if target>=-1 and target<members:dirty|=1<<(target+1)
		_last_pin=pin
	if _portrait_context!=context:
		_portrait_context=context
		dirty=-1
	var current:=[game.profile.get("nacrewing",false),school_title,_candidate.get("slot",-1),
		game.revive_ally.get("slot",-1),roundi(game.revive_elapsed*100.),roundi(game.mana),_key(KEY_T),_key(KEY_F)]
	var living:=0
	has_wound=false
	# Bits 0 to 39 map directly to the portrait buttons (self first).
	for index in members+1:
		var self_slot:=index==0
		var slot:=index-1
		var ally:Dictionary={} if self_slot else game.companions[slot]
		var health:float=game.hp if self_slot else ally.hp
		var maximum:float=game.armour if self_slot else ally.max_hp
		var snapshot:=[health,maximum,game.profile.hero_name if self_slot else ally.tag,
			game.profile.look if self_slot else ally.look,ally.get("role"),ally.get("calling")]
		if absorbs.has(slot):snapshot.append(absorbs[slot])
		if slot==1:
			snapshot.append(roundi(game.mending.remaining*60.))
		var portrait:=_mend_buttons[index]
		if snapshot!=portrait.sample:
			portrait.sample=snapshot
			dirty|=1<<index
			# The caster also displays the name of the recipient.
			if slot==game.mending.target_slot and members>1:dirty|=1<<2
		if health>0.:
			if health<maximum:has_wound=true
			if not self_slot:living+=1
		elif not self_slot:
			var offset:=ground_offset(ally)
			var bearing:=screen_bearing(offset)
			current.append(distance_in_tenths(offset))
			current.append(roundi(rad_to_deg(bearing.angle())) if bearing!=Vector2.ZERO else 360)
	var party_count: int = _sample_party.size() if game.town else game.companions.size()
	columns=8 if party_count==39 else 4
	current.append(game.toll.turn%4 if columns==8 and game.toll and game.toll.left>0. else -1)
	if _raid != (party_count >= GROUP_SIZE):
		arrange_roster(party_count >= GROUP_SIZE)
	rally_button.visible = party_count > 0 and (_editing or game.hp>0.)
	focus_button.visible = party_count > 0 and (_editing or (game.hud.page == "" and not game.run_finished and game.hp > 0))
	if rally_button.visible:
		rally_button.position = Vector2(2., RAID_ORIGIN.y + RAID_STEP.y * GROUP_SIZE + 4. + (BANK_HEIGHT if columns==8 else 0.) if _raid else FIRST_ROW + ROW_STEP * party_count)
		var mode: String = "" if game.town else game.rally.mode
		var arrived: int = game.rally.arrived_count(game) if mode == "held" else 0
		rally_button.update_order(mode, arrived, party_count if game.town else living, _key(KEY_G))
		focus_button.position = rally_button.position + Vector2(ORDER_SIZE.x+ORDER_GAP,0)
		if focus_button.visible: focus_button.update_command(game,_editing)
		var target := focus_button.active_target if focus_button.visible else ""
		if target != _focus_text:
			_focus_text = target
			_focus_line.clear()
			_focus_line.add_string(target,body,14)
		_order_lines = int(mode != "") + int(not target.is_empty())
		current.append_array([mode,arrived,living,target,focus_button.visible])
	if dirty!=0:
		update_mend_frames(dirty,blocker)
		if dirty==-1 or _raid:_update_groups(dirty)
	# The shared healing timer is only displayed on each portrait's tooltip.
	# Avoid rebuilding the raid, its targeting and each portrait on every tenth.
	if blocker!=_last_blocker:
		_last_blocker=blocker
		if school==6 and not game.town:
			for index in members+1:_mend_buttons[index].show_delay(blocker)
	if dirty!=0 or current!=_last_state:
		_last_state=current
		queue_redraw()
	refresh_mend_tip()

func inscription(font: Font, at: Vector2, width: float, words: String, height: int, tint: Color, align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font,at,words,align,width,height,2,Color("#090e13eb"))
	draw_string(font,at,words,align,width,height,tint)

func draw_portrait(box: Rect2, look: int, tint: Color, rim: Color):
	var border := PackedVector2Array()
	var inset := PackedVector2Array()
	var inside := box.grow(-1.25)
	for point in ARCH:
		border.append(box.position+box.size*point)
		inset.append(inside.position+inside.size*point)
	draw_colored_polygon(border,INK)
	draw_polygon(inset,PackedColorArray([tint]),_portrait_uvs[look],Portraits.ATLAS)
	draw_polyline(border+PackedVector2Array([border[0]]),rim,1.,true)

func _draw():
	if game == null or (game.town and _sample_party.is_empty()) or _last_state.is_empty():
		return
	var any_fallen := false
	var party = _sample_party if not _sample_party.is_empty() else game.companions
	if _raid:
		Vesper.rail(self,Rect2(2,2,146,15),game.hp/game.armour,Vesper.VERDIGRIS)
		Vesper.rail(self,Rect2(154,2,98,15),game.mana*.01,Vesper.MANA)
		inscription(body,Vector2(3,14),144.,"%d / %d"%[ceili(game.hp),ceili(game.armour)],14,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
		inscription(body,Vector2(154,14),98.,"%d mana"%roundi(game.mana),14,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
		draw_set_transform(Vector2(0,20))
		draw_raid_header(party)
		draw_set_transform(Vector2.ZERO)
		draw_raid_cell(-1,game.profile.hero_name,game.hp,game.armour,game.profile.get("school",3) == 6)
	else:
		draw_wizard()
	for ally in party:
		if _raid:
			draw_raid_cell(ally.slot,ally.tag,ally.hp,ally.max_hp,ally.role == "Mender")
		else:
			draw_set_transform(Vector2(0,FIRST_ROW+ROW_STEP*ally.slot))
			draw_companion(ally)
		any_fallen = any_fallen or ally.hp<=0.
	draw_set_transform(Vector2.ZERO)
	if rally_button.visible:
		draw_set_transform(rally_button.position)
		draw_order_footer()
		draw_set_transform(Vector2.ZERO)
	if any_fallen and (_editing or game.hp>0.):
		draw_set_transform(Vector2(0,rally_button.position.y + ORDER_SIZE.y + ORDER_LINE*_order_lines + RESCUE_GAP))
		draw_rescue()
		draw_set_transform(Vector2.ZERO)

func draw_wizard() -> void:
	var wizard := mend_button(-1)
	var health:float=game.armour*.8 if _editing and game.town else game.hp
	var mana:float=74. if _editing and game.town else game.mana
	var nameplate:=str(game.profile.hero_name)
	while nameplate.length()>1 and heading.get_string_size(nameplate,0,-1,16).x>137.:nameplate=nameplate.left(-1)
	if nameplate!=game.profile.hero_name:nameplate+="…"
	Vesper.wash(self,Rect2(26.,0.,192.,54.),Color("#080e0cda"),Color("#0d191669"))
	inscription(heading,Vector2(55,16),158.,nameplate,16,IVORY)
	draw_health_rail(Rect2(44,21,169,16),health,game.armour,wizard.incoming_amount,wizard.absorb)
	inscription(body,Vector2(57,34),153.,"%d / %d"%[ceili(health),ceili(game.armour)],15,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	Vesper.rail(self,Rect2(44,41,169,11),mana*.01,Vesper.MANA)
	inscription(body,Vector2(55,52),156.,str(roundi(mana)),14,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	if game.profile.get("nacrewing",false):
		NacreTable.crest(self,Vector2(25,27),29.,health<=0.)
	else:
		Vesper.cameo(self,Vector2(25,27),65.,game.profile.look,health>0.,true)
	draw_circle(Vector2(43,48),10.,BRASS)
	draw_circle(Vector2(43,48),9.,INK)
	inscription(body,Vector2(33,53),20.,"80",13,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	draw_mend_seal(Vector2(217,16),wizard)

# Group I starts with the player in slot -1. Never sort or move a
# portrait while a healer is aiming. A steady selection wins exact ties.
func group_patient(group:int)->int:
	if group<0 or group>=columns:return -2
	var lowest:=1.
	var result:=-2
	for row in GROUP_SIZE:
		var slot:=group*GROUP_SIZE+row-1
		var hp:float=game.mending.health_fraction(game,slot)
		if hp<=0. or hp>=1.:continue
		if hp<lowest or (hp==lowest and game.heal_slot==slot):
			lowest=hp
			result=slot
	return result

func _can_triage()->bool:
	return _raid and not _editing and game.profile.school==6 and game.hp>0. and not game.town and not game.run_finished and game.hud.page=="" and game.end_clock<=0. and game.rally.mode!="preview"

func pick_group(group:int)->bool:
	if not _can_triage():return false
	var slot:=group_patient(group)
	if slot< -1:return false
	if slot!=game.heal_slot and not game.request_mend(slot):return false
	refresh()
	return true

func cycle_group(forward:bool)->void:
	if not _can_triage():return
	var step:=1 if forward else -1
	var current:int=floori((game.heal_slot+1)/float(GROUP_SIZE)) if game.heal_slot>=-1 else (-1 if forward else 0)
	for i in range(1,columns+1):
		if pick_group(posmod(current+step*i,columns)):return

func _update_groups(dirty:int)->void:
	var live:=_can_triage()
	const BANK_MASK:=(1<<GROUP_SIZE)-1
	for group in _group_buttons.size():
		if (dirty & (BANK_MASK<<(group*GROUP_SIZE)))==0:continue
		var hit:=_group_buttons[group]
		hit.visible=live and group<columns
		if not hit.visible:continue
		var slot:=group_patient(group)
		hit.disabled=slot< -1
		hit.mouse_default_cursor_shape=Control.CURSOR_ARROW if hit.disabled else Control.CURSOR_POINTING_HAND
		var note:="No wounded survivors" if hit.disabled else "Select "+str(game.profile.hero_name if slot==-1 else game.companions[slot].tag)+" for healing"
		hit.accessibility_name="Group "+GROUPS[group]+"   ·   "+note
		hit.tooltip_text=hit.accessibility_name

func draw_raid_header(party: Array) -> void:
	var alive := int(game.hp > 0.)
	var healers := int(game.hp>0. and game.profile.get("school",3)==6)
	for ally in party:
		alive+=int(ally.hp>0.)
		healers+=int(ally.hp>0. and ally.role=="Mender")
	inscription(body,Vector2(1,14),78.,"Raid  %d/%d" % [alive,party.size()+1],14,IVORY)
	inscription(body,Vector2(83,14),63.,"%d healer%s" % [healers,"" if healers==1 else "s"],14,AID)
	inscription(body,Vector2(148,14),105.,school_title+"  [%s]" % _key(KEY_T),14,school_color,HORIZONTAL_ALIGNMENT_RIGHT)
	for group in columns:
		if group==4:draw_set_transform(Vector2(0,20+BANK_HEIGHT))
		var x:=1.+RAID_STEP.x*(group%4)
		var hit:=_group_buttons[group]
		var patient:=group_patient(group)
		var hp:=health_percentage(game.mending.health_fraction(game,patient))
		var pinned:bool=game.profile.school==6 and game.heal_slot>=-1 and floori((game.heal_slot+1)/float(GROUP_SIZE))==group and game.mending.health_fraction(game,game.heal_slot)>0.
		var help:bool=hit.visible and not hit.disabled and (hit.is_hovered() or hit.has_focus())
		var ink:=URGENT if hp>0 and hp<=25 else FALLEN if hp>0 and hp<=50 else SILVER
		var marked:bool=columns==8 and game.toll and game.toll.marked(group)
		var color:=Color("#fff0bd") if marked else AID if pinned or help else ink
		draw_rect(Rect2(x,19,61,18),Color("#753818") if marked else Color("#235051") if help else Color("#102e32") if pinned else Color("#412d20") if hp>0 and hp<=25 else Color("#101d22ef"))
		draw_line(Vector2(x,37),Vector2(x+61,37),color if pinned or help else color.darkened(.5),1.)
		if marked:draw_line(Vector2(x,19),Vector2(x+61,19),URGENT,1.5)
		if patient< -1:
			inscription(heading,Vector2(x,33),61.,GROUPS[group],13,color,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			# Leave room for VIII at fractional viewport scales. A wound displays at most 99%.
			inscription(heading,Vector2(x+1,33),29.,GROUPS[group],13,color,HORIZONTAL_ALIGNMENT_CENTER)
			inscription(body,Vector2(x+30,33),27.,"%d%%"%hp,13,ink,HORIZONTAL_ALIGNMENT_RIGHT)

func short_name(title: String) -> String:
	if not _short_names.has(title):
		var text := title
		while text.length() > 1 and body.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x > 55.:
			text = text.left(-1)
		_short_names[title] = text
	return _short_names[title]

func draw_raid_cell(slot: int,title: String,health: float,maximum: float,healer: bool) -> void:
	var hit:=mend_button(slot)
	draw_set_transform(hit.position)
	var percent:=health_percentage(health/maximum)
	var down:=percent==0
	var danger:=not down and percent<=25
	var low:=not down and percent<=50
	var revive:bool=down and slot>=0 and _candidate.get("slot",-1)==slot
	var edge:=AID if revive else URGENT if danger else FALLEN if low else IVORY if slot==-1 else SILVER
	var fill:=Color("#164236d9") if hit.selected_for_heal or revive else Color("#101317ee") if down else Color("#351e11dd") if danger else Color("#231c14d8") if low else Color("#03120fc9")
	draw_rect(Rect2(Vector2.ZERO,RAID_CELL),fill)
	if low or slot==-1 or revive:
		draw_line(Vector2(1,1),Vector2(60,1),edge,2. if danger else 1.)
	if hit.incoming or hit.requested:
		draw_line(Vector2(1,2),Vector2(1,39),CURRENT if hit.incoming else QUEUED,2.)
	inscription(body,Vector2(3,14),55.,short_name(title),13,IVORY if hit.selected_for_heal or slot==-1 else FALLEN.darkened(.18) if down else edge)
	draw_health_rail(Rect2(4,18,53,6),health,maximum,hit.incoming_amount,hit.absorb)
	if down:
		if slot<0:inscription(body,Vector2(3,37),55.,"Fallen",12,FALLEN)
		else:
			var offset:=ground_offset(game.companions[slot])
			draw_needle(Vector2(51,32),screen_bearing(offset),AID if revive else FALLEN)
			inscription(body,Vector2(3,37),40.,"%.1f m"%(distance_in_tenths(offset)*.1),12,FALLEN)
		return
	# Keep this line quiet on healthy members. Never shift a name when
	# health changes. Incoming aid stays visible even with a request queued.
	var status:="%d%%"%percent if percent<100 else "You" if slot==-1 else ""
	if hit.requested:
		status="Next"
		edge=QUEUED
	elif hit.incoming:
		status="+%d"%ceili(hit.incoming_amount)
		edge=CURRENT
	if not status.is_empty():inscription(body,Vector2(3,36),34.,status,13 if low else 12,edge)
	if healer:
		draw_line(Vector2(38,28),Vector2(38,36),AID,2.)
		draw_line(Vector2(34,32),Vector2(42,32),AID,2.)
	if hit.casting_progress>=0.:
		draw_line(Vector2(3,25),Vector2(3.+55.*hit.casting_progress,25),CURRENT,1.)
	if is_gaze_exposed(slot) or is_whiteout_exposed(slot):
		draw_set_transform(hit.position+Vector2(52,32)-GAZE_BADGE_CENTER*.78,0.,Vector2(.78,.78))
		if is_gaze_exposed(slot):draw_gaze_badge()
		else:draw_whiteout_badge()
	elif danger:
		draw_colored_polygon(PackedVector2Array([Vector2(51,25),Vector2(57,31),Vector2(51,37),Vector2(45,31)]),URGENT)
		draw_line(Vector2(51,27.5),Vector2(51,32),INK,2.)
		draw_circle(Vector2(51,34),1.,INK)
	elif low:
		draw_polyline(PackedVector2Array([Vector2(48,31),Vector2(51,34),Vector2(54,31)]),FALLEN,1.4,true)

static func health_percentage(fraction: float) -> int:
	if fraction <= 0.: return 0
	if fraction >= 1.: return 100
	# Subtract only the numeric residue at a whole percentage before rounding a wound up.
	return clampi(ceili(100.*fraction - .00001),1,99)

func draw_companion(ally: Dictionary):
	var fallen: bool = ally.hp <= 0.
	var fraction := clampf(float(ally.hp) / float(ally.max_hp),0.,1.)
	var percent := health_percentage(fraction)
	var wounded := percent > 0 and percent < 100
	var critical := wounded and percent <= 50
	var selected: bool = _candidate.get("slot",-1) == ally.slot
	var rim := AID if selected else FALLEN if fallen or critical else METAL
	# Keep the edge quiet until it carries a rescue or low-health warning.
	var ink := Color("#12282bea") if selected else Color("#222326e8") if critical else Color("#061914d0")
	var end := Color(ink, .5)
	var plate := PackedVector2Array([Vector2(22,1),Vector2(210,1),Vector2(210,40),Vector2(22,40)])
	draw_polygon(plate,PackedColorArray([ink,end,end,ink]))
	if selected or critical:
		draw_line(Vector2(41,2),Vector2(208,2),Color(rim,.66),1.)
	Vesper.cameo(self,Vector2(20,20),48.,ally.look,not fallen,selected or game.heal_slot==ally.slot)
	inscription(body,Vector2(46,20),66. if wounded else 89.,ally.tag,16,IVORY)
	var role_x := 199.-body.get_string_size(ally.role,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	draw_role_mark(game.ROLES.find(ally.role),Vector2(role_x-9.,15.),SILVER)
	inscription(body,Vector2(152,19),47.,ally.role,13,SILVER,HORIZONTAL_ALIGNMENT_RIGHT)
	if fallen:
		var offset := ground_offset(ally)
		inscription(body,Vector2(46,36),93.,"Fallen",14,FALLEN)
		draw_needle(Vector2(143,30),screen_bearing(offset),rim)
		inscription(body,Vector2(154,36),47.,"%.1f m" % (distance_in_tenths(offset)*.1),14,rim,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	var hit := mend_button(ally.slot)
	draw_health_rail(Rect2(46,25,153,10),ally.hp,ally.max_hp,hit.incoming_amount,hit.absorb)
	if wounded:
		inscription(body,Vector2(104,20),33.,"%d%%" % percent,14,
				FALLEN if critical else SILVER,HORIZONTAL_ALIGNMENT_RIGHT)
	if critical:
		# A broken chevron remains recognizable without its warning color.
		draw_polyline(PackedVector2Array([Vector2(201,26),Vector2(205,30),Vector2(201,34)]),FALLEN,1.7,true)
	if hit.casting_progress >= 0.:
		var start := Vector2(44,38)
		draw_line(start,start+Vector2(157,0),CURRENT_SHADE,2.)
		draw_line(start,start+Vector2(157.*hit.casting_progress,0),CURRENT,2.)
	draw_mend_seal(Vector2(210,14),hit)
	if is_gaze_exposed(ally.slot):
		draw_gaze_badge()
	elif is_whiteout_exposed(ally.slot):
		draw_whiteout_badge()

func draw_role_mark(slot: int, center: Vector2, tint: Color) -> void:
	var mark: PackedVector2Array
	match slot:
		0: mark = PackedVector2Array([Vector2(-4,-4),Vector2(4,-4),Vector2(3,1),Vector2(0,4),Vector2(-3,1),Vector2(-4,-4)])
		1: mark = PackedVector2Array([Vector2(0,-5),Vector2(3,0),Vector2(3,2),Vector2(0,4),Vector2(-3,2),Vector2(-3,0),Vector2(0,-5)])
		2: mark = PackedVector2Array([Vector2(-4,3),Vector2(-2,-2),Vector2(0,0),Vector2(2,-5),Vector2(4,1),Vector2(2,3)])
		_: mark = PackedVector2Array([Vector2(0,-4),Vector2(1,-1),Vector2(4,0),Vector2(1,1),Vector2(0,4),Vector2(-1,1),Vector2(-4,0),Vector2(-1,-1),Vector2(0,-4)])
	draw_polyline(Transform2D(0.,center)*mark,tint.darkened(.13),1.2,true)

func draw_order_footer() -> void:
	var width := ORDER_SIZE.x*2.+ORDER_GAP
	var height := ORDER_SIZE.y+ORDER_LINE*_order_lines
	draw_rect(Rect2(0,0,width,height),Color("#04140fb6"))
	draw_line(Vector2(4,1),Vector2(width-4.,1),Color("#89979b50"),1.)
	draw_line(Vector2(ORDER_SIZE.x+1.,4),Vector2(ORDER_SIZE.x+1.,ORDER_SIZE.y-4.),Color("#465457"),1.)
	if _order_lines == 0: return
	draw_line(Vector2(5,ORDER_SIZE.y),Vector2(width-5.,ORDER_SIZE.y),Color("#3a484f"),1.)
	var y := ORDER_SIZE.y
	if rally_button.mode != "":
		draw_line(Vector2(8,y+5),Vector2(8,y+13),AID,2.)
		inscription(body,Vector2(15,y+14),185.,rally_button.detail,14,AID)
		y += ORDER_LINE
	if not _focus_text.is_empty():
		draw_texture_rect(FocusCommand.INSIGNIA,Rect2(3,y+1,16,16),false,SILVER)
		_focus_line.draw(get_canvas_item(),Vector2(21,y+1),SILVER)

# A small brass escutcheon sits on the rim, independent of the silver
# incoming-heal hatching. The portrait card names the remaining capacity.
func draw_ward(rail:Rect2):
	var anchor:=Vector2(rail.end.x-4.,rail.position.y)
	var rim:=PackedVector2Array([anchor+Vector2(-5,-2),anchor+Vector2(5,-2),anchor+Vector2(4,3),anchor+Vector2(0,6),anchor+Vector2(-4,3)])
	draw_colored_polygon(rim,INK)
	draw_colored_polygon(PackedVector2Array([anchor+Vector2(-3.5,-1),anchor+Vector2(3.5,-1),anchor+Vector2(3,2),anchor+Vector2(0,4.5),anchor+Vector2(-3,2)]),Color("#f5d490"))
	draw_colored_polygon(PackedVector2Array([anchor,anchor+Vector2(2.4,0),anchor+Vector2(1.9,1.8),anchor+Vector2(0,3.3)]),Color("#925a27"))

func draw_health_rail(rail: Rect2, health: float, maximum: float, incoming: float, absorb:=0) -> void:
	var fraction := clampf(health/maximum,0.,1.)
	var fill := Rect2(rail.position,Vector2(rail.size.x*fraction,rail.size.y))
	var color := Vesper.VERDIGRIS if health_percentage(fraction)>50 else Color("#996c33")
	Vesper.rail(self,rail,fraction,color)
	draw_line(Vector2(rail.position.x+rail.size.x*.5,rail.end.y-2.),Vector2(rail.position.x+rail.size.x*.5,rail.end.y),INK,1.)
	if incoming>0.:draw_incoming(rail,fill,maximum,incoming)
	if absorb>0 and health>0.:draw_ward(rail)

func draw_incoming(rail:Rect2,fill:Rect2,maximum:float,incoming:float):
	var pending := Rect2(fill.end.x,rail.position.y,minf(rail.end.x-fill.end.x,rail.size.x*incoming/maximum),rail.size.y)
	draw_rect(pending,CURRENT_SHADE)
	# Clip each silver hatch to the amount that will actually fit in this bar.
	for i in range(-ceili(pending.size.y),ceili(pending.size.x),4):
		var first := maxf(0.,-i)
		var last := minf(pending.size.y,pending.size.x-i)
		if last <= first: continue
		var origin := Vector2(pending.position.x+i,pending.end.y)
		draw_line(origin+Vector2(first,-first),origin+Vector2(last,-last),CURRENT,1.)
	draw_line(Vector2(pending.end.x,pending.position.y),pending.end,CURRENT,1.)

func draw_mend_seal(origin: Vector2, hit: MendPortrait) -> void:
	if not hit.incoming and not hit.requested and hit.casting_progress < 0.:return
	var dual := hit.requested and hit.incoming
	var y := origin.y-10. if dual else origin.y
	var height := 35. if dual else 21.
	var at := Vector2(origin.x,y)
	var tab := PackedVector2Array([at,at+Vector2(35,0),at+Vector2(40,5),at+Vector2(40,height),at+Vector2(0,height)])
	var rim := QUEUED if hit.requested and not hit.incoming else CURRENT
	draw_colored_polygon(tab,Color("#101a21f5"))
	draw_polyline(tab+PackedVector2Array([at]),rim.darkened(.46),1.,true)
	if hit.requested:
		inscription(body,at+Vector2(1,15),37.,"Next",14,QUEUED,HORIZONTAL_ALIGNMENT_CENTER)
	if hit.incoming or not hit.requested:
		var caption := "+" + MendPortrait.points(hit.incoming_amount) if hit.incoming else "Cast"
		inscription(body,at+Vector2(1,30 if dual else 15),37.,caption,14,CURRENT,HORIZONTAL_ALIGNMENT_CENTER)

func draw_gaze_badge() -> void:
	draw_colored_polygon(_gaze_lid,INK)
	draw_polyline(_gaze_lid + PackedVector2Array([_gaze_lid[0]]),GAZE_RIM,1.5,true)
	draw_circle(GAZE_BADGE_CENTER,3.8,GAZE_IRIS,true,-1.,true)
	draw_circle(GAZE_BADGE_CENTER,1.8,INK,true,-1.,true)
	draw_circle(GAZE_BADGE_CENTER+Vector2(-1.3,-1.7),.9,Color.WHITE,true,-1.,true)

func draw_whiteout_badge() -> void:
	var center := GAZE_BADGE_CENTER
	draw_circle(center,8.,INK,true,-1.,true)
	draw_arc(center,8.,0.,TAU,24,SLEET.darkened(.48),1.,true)
	# A curling gust crosses two slanted sleet strokes beneath it.
	var gust := PackedVector2Array([center+Vector2(-6,-1),center+Vector2(2,-1),
			center+Vector2(4,-3),center+Vector2(3,-5),center+Vector2(1,-5)])
	draw_polyline(gust,SLEET,1.5,true)
	draw_line(center+Vector2(-1,1),center+Vector2(-4,5),SLEET,1.4,true)
	draw_line(center+Vector2(4,1),center+Vector2(1,5),SLEET,1.4,true)

func draw_needle(center: Vector2, bearing: Vector2, rim: Color):
	if bearing==Vector2.ZERO:
		return
	var crossbar := bearing.orthogonal()*2.9
	var tip := center+bearing*7.
	var tail := center-bearing*5.
	draw_arc(center,6.,0.,TAU,20,rim.darkened(.65),1.,true)
	draw_colored_polygon(PackedVector2Array([tip,center+crossbar,tail,center-crossbar]),rim.darkened(.48))
	draw_colored_polygon(PackedVector2Array([tip,center-crossbar,center+crossbar]),rim)

func draw_rescue():
	var rescuing: bool = not game.revive_ally.is_empty()
	var panel := Rect2(2,1,208,37 if rescuing else 29)
	draw_rect(panel,Color("#111b20eb"))
	draw_line(panel.position,Vector2(panel.position.x,panel.end.y),AID if rescuing else BRASS,2.)
	if _candidate.is_empty():
		inscription(body,Vector2(10,21),197.,"Approach a fallen companion",15,IVORY)
	elif not rescuing:
		draw_rect(Rect2(10,6,20,19),Color("#2b3333"))
		draw_rect(Rect2(10,6,20,19),BRASS,false,1.)
		inscription(heading,Vector2(10,21),20.,_key(KEY_F),15,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
		inscription(body,Vector2(38,21),169.,"Hold to revive "+str(_candidate.tag),15,IVORY)
	else:
		var left := maxf(0.,game.REVIVE_TIME-game.revive_elapsed)
		var progress := clampf(game.revive_elapsed/game.REVIVE_TIME,0.,1.)
		inscription(body,Vector2(10,20),148.,"Reviving "+str(_candidate.tag),16,IVORY)
		inscription(body,Vector2(158,20),43.,"%.1f s" % (ceilf(left*10.)/10.),15,AID,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(Rect2(10,27,191,4),INK)
		draw_rect(Rect2(10,27,191.*progress,4),AID.darkened(.22))
		if progress>0.:
			draw_line(Vector2(10,27),Vector2(10+191.*progress,27),AID,1.)

class MendPortrait extends BaseButton:
	var selected_for_heal := false
	var following:=false
	var _watching:=false
	var press_mode:=-1
	var incoming := false
	var requested := false
	var incoming_amount := 0.
	var absorb:=0
	var casting_progress := -1.
	var look_index := 0
	var details := {}
	var _reading: Array = []
	var sample:Array=[]
	var _spell_line:=""
	var _notes:=""
	var _health_line:=""
	var _delay:=""

	static func points(amount: float) -> String:
		if is_equal_approx(amount,roundf(amount)):return str(roundi(amount))
		return String.num(amount,2).rstrip("0").trim_suffix(".")

	func _ready() -> void:
		# Do not convert a camera click held across revival into a heal.
		button_down.connect(func():press_mode=int(_watching))
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _get_tooltip(_at: Vector2) -> String:
		# The live card uses the same rendering and fonts as the spell bar.
		return ""

	func clear_mend() -> void:
		following=false
		_watching=false
		press_mode=-1
		selected_for_heal = false
		incoming = false
		requested = false
		incoming_amount = 0.
		absorb=0
		casting_progress = -1.
		_reading.clear()

	func update_mend(who: String, look: int, available: bool, health: float, maximum: float,
			strength: float, duration: float, amount: float, waiting: bool, underway: bool, progress: float, casting_to: String,
			whiteout_exposed := false, role: String = "", direct_spell := "", raid := false, gaze := false, blocker := "",
			selected := false, revive_hint := "",watching:=false,followed:=false,key:="2") -> void:
		_watching=watching
		following=followed
		selected_for_heal = selected
		incoming = underway
		incoming_amount = amount if underway else 0.
		requested = waiting
		casting_progress = progress
		look_index = look
		var reading := [who,look,available,health,maximum,strength,waiting,underway,casting_to,whiteout_exposed,role,direct_spell,raid,gaze,selected,revive_hint,watching,followed,key,absorb]
		if reading == _reading:return
		_reading = reading
		_spell_line=""
		_delay=""
		disabled = not available
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available else Control.CURSOR_ARROW
		if watching:
			var state:="Watching" if followed else "Follow ally" if available else "Fallen"
			var description:="%s  ·  %s / %s health" % [role,points(health),points(maximum)]
			if absorb>0:description+="\nAbsorbs %d damage"%absorb
			if available:description+="\nClick a living portrait to follow that ally."
			details={"title":who,"binding":"LMB" if available else "","ready":available,"state":state,"description":description}
			accessibility_name=state+"   ·   "+who
			accessibility_description=description
			tooltip_text=accessibility_name+"\n"+accessibility_description
			queue_redraw()
			return
		var state := "Request available"
		var instruction := "Click to request the next heal for " + who + "."
		if waiting:
			state = "Next heal requested"
			instruction = "Click again to withdraw the request for " + who + "."
		elif not available:
			state = "Fallen" if health <= 0. else "Full health" if health >= maximum else "Mender unavailable"
			instruction = ""
		if underway:
			state = "+" + points(amount) + " health incoming"
		var description := "Silver Current restores up to %s health to %s in %s seconds." % [points(strength),who,points(duration)]
		if not direct_spell.is_empty():
			state = "Healing target" if selected else "Select healing target" if available else "Fallen" if health <= 0. else "Unavailable"
			description = direct_spell + "  ["+key+"]"
			instruction = ""
			if available:
				if health>=maximum:
					instruction="Full health. Click again for Auto." if selected else "Full health. Click to pin for the next wound."
				elif selected:instruction="Press %s to heal. Click again for Auto."%key
				else:instruction="Select the ally or portrait, then press %s to heal."%key
		if raid or not direct_spell.is_empty():
			description = "%s  ·  %s / %s health\n%s" % [role,points(health),points(maximum),description]
		if not direct_spell.is_empty() and health>0.:
			_spell_line=description
			description=""
		if not casting_to.is_empty(): description += " Casting on " + casting_to + "."
		if not instruction.is_empty(): description += (" " if direct_spell.is_empty() else "\n") + instruction
		if whiteout_exposed: description += "\nWhiteout · Outside shelter"
		if gaze: description += "\nPearl Gaze · Exposed"
		details = {"title":who, "binding":"LMB", "ready":available or underway, "state":state, "description":description}
		accessibility_name = "Silver Current for " + who if direct_spell.is_empty() else state + "   ·   " + who + "   ·   " + direct_spell
		_health_line = role + ". " + points(health) + " of " + points(maximum) + " health. " + state + ". "
		if absorb>0:
			details.effects="Absorbs %d damage"%absorb
			if not revive_hint.is_empty():details.effects+="\n"+revive_hint
		elif not revive_hint.is_empty():details.effects=revive_hint
		if raid and health>0. and health<=maximum*.25:_health_line="Critical. "+_health_line
		_notes=description
		_write_card(blocker if not _spell_line.is_empty() else "")
		queue_redraw()

	func show_delay(blocker:String)->void:
		if _spell_line.is_empty() or blocker==_delay:return
		_write_card(blocker)

	func _write_card(blocker:String)->void:
		_delay=blocker
		var extra:="" if blocker.is_empty() else "  ·  "+blocker
		details.description=_spell_line+extra+_notes
		accessibility_description=_health_line+details.description
		if details.has("effects"):accessibility_description+=" "+details.effects
		tooltip_text=accessibility_name+"\n"+accessibility_description

	func _draw() -> void:
		if following:
			var rim:=Rect2(Vector2(1.5,1.5),size-Vector2(3,3))
			draw_rect(rim,Color("#031310"),false,3.)
			draw_rect(rim,Color("#91e7cf"),false,1.7,true)
			draw_polyline(PackedVector2Array([Vector2(2,7),Vector2(7,3),Vector2(12,7)]),Color("#fee3af"),1.8,true)
		if selected_for_heal:
			# Keep the edge and its small crest inside the frame, including
			# the two-pixel gutters in a twenty-person raid.
			var edge := Rect2(Vector2(1.5,1.5),size-Vector2(3,3))
			var tint := Color("#c6ae76")
			draw_rect(edge,Color("#051a20"),false,3.)
			draw_rect(edge,tint,false,1.8,true)
			if size.x<100.:return
			var x := size.x*.5
			draw_colored_polygon(PackedVector2Array([Vector2(x-6,1),Vector2(x+6,1),Vector2(x,6)]),Color("#09252b"))
			draw_colored_polygon(PackedVector2Array([Vector2(x-4,1),Vector2(x+4,1),Vector2(x,4.5)]),Color("#fff0b8"))
		if disabled or not (is_hovered() or has_focus()): return
		var ink := Color("#c4d2d3")
		# Two cut corners mark the full clickable frame without obscuring its bars.
		draw_polyline(PackedVector2Array([Vector2(1,9),Vector2(1,1),Vector2(9,1)]),ink,1.3,true)
		draw_polyline(PackedVector2Array([size-Vector2(9,1),size-Vector2(1,1),size-Vector2(1,9)]),ink,1.3,true)

class RallyOrder extends BaseButton:
	var heading: Font
	var body: Font
	var binding := "G"
	var mode := ""
	var arrived := 0
	var living := -1
	var caption := ""
	var detail := ""

	func _ready() -> void:
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func update_order(new_mode: String, in_position: int, alive: int, key: String = "G") -> void:
		if mode == new_mode and arrived == in_position and living == alive and binding == key:
			return
		binding = key
		mode = new_mode
		arrived = in_position
		living = alive
		disabled = living == 0 and mode.is_empty()
		mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
		match mode:
			"preview":
				caption = "Cancel order"
				detail = "Click ground to place"
				accessibility_description = "Left-click the ground to place the rally beacon. Right-click, press Escape, or press %s to cancel." % binding
			"held":
				caption = "Recall party"
				detail = "%d/%d in position" % [arrived,living]
				accessibility_description = "%s. Click or press %s to release your companions from the rally point." % [detail,binding]
			_:
				caption = "Rally party"
				detail = "Hold at a rally point" if not disabled else "No companions standing"
				accessibility_description = "Click or press %s, then left-click the ground. Your companions will move to the beacon and hold there." % binding if not disabled else "Revive a companion to give a rally order."
		accessibility_name = caption + " [%s]" % binding
		tooltip_text = accessibility_name + "\n" + accessibility_description
		queue_redraw()

	func _draw() -> void:
		if caption.is_empty():
			return
		var active := not mode.is_empty()
		var edge := AID if active else BRASS
		var verb := "Cancel" if mode == "preview" else "Recall" if mode == "held" else "Rally"
		OrderStamp.draw(self,heading,body,binding,verb,edge,active)
		draw_set_transform(Vector2(19.,2.),0.,Vector2(.67,.67))
		draw_beacon(edge)
		draw_set_transform(Vector2.ZERO)

	func draw_beacon(edge: Color) -> void:
		var center := Vector2(22,20)
		for i in 3:
			var start := TAU*i/3.-.83
			draw_arc(center,11.,start,start+1.53,12,edge,2.,true)
			draw_arc(center,8.,start+.28,start+1.29,10,SILVER,1.3,true)
		draw_circle(center,4.2,Color("#439a9f"),true,-1,true)
		draw_circle(center,2.4,IVORY,true,-1,true)
