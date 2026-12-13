extends Control
const Vesper=preload("res://code/vesper_frames.gd")
const Enamel=preload("res://code/mariner_ui.gd")
const Balance=preload("res://code/battle_scale.gd")

const PartyFrames = preload("res://code/party_frames.gd")
const Schools = preload("res://code/wizard_schools.gd")
const EncounterStrip = preload("res://code/encounter_strip.gd")
const SpellArt=preload("res://code/spell_art.gd")
const IVORY = Enamel.IVORY
const SILVER = Enamel.SILVER
const PEWTER = Color("#626d6e")
const BRASS = Enamel.BRASS
const SHADE = Enamel.INK
const REGIONS = ["party", "boss", "objective", "belt"]
const BELT_SIZE = Vector2(666,131)
const BINDINGS = ["1", "2", "3", "4", "5", "6", "H"]
const FOCUS_SLOTS = [0, 3, 2, 1]
const DESCRIPTIONS = [
	"Hit one enemy for %s damage and recover %d mana on impact. Hold %s to keep casting.",
	"Hit enemies around your target for %s damage. Freeze them briefly and mark them for 3.5 s.",
	"Call down a star for %s area damage. It consumes Frostbind marks to deal %s damage on impact.",
	"Strike your target for %s damage. Lightning then jumps to the nearest unstruck enemy, hitting up to %d targets. Each jump deals 15%% less damage.",
	"Aurel sweeps a line of frost through your selected enemy, dealing %s damage to each enemy in its path once. %s Party damage rebuilds charge.",
	"Space or 6 dashes with 0.52 s of immunity. Press Space again during cooldown to jump.",
	"Drink a tonic to restore up to 1600 health. You start each expedition with two tonics.",
]

var game
var title_font: Font
var body_font: Font
var spells = []
var party_frames = PartyFrames.new()
var belt = Control.new()
var watch_card:Dictionary={}
var barrier_notice := Label.new()
var readout:=preload("res://code/spell_readout.gd").new()
var barriers_aside:=false
var layout_positions: Dictionary = {}
var layout_preview := false
var boss = {}
var active_tell = {}
var forecast_card: Dictionary = {}
var response_card: Dictionary = {}
var mourner_card: Dictionary = {}
var encounter_panel: StringName = &""
var score_display: StringName:
	get:
		return encounter_panel if encounter_panel in [&"forecast", &"response"] else &""
var bell_card: Dictionary = {}
var rime_card: Dictionary = {}
var watchfire_card: Dictionary = {}
var starfall_card: Dictionary = {}
var burst_targets := 0
var active_bindings:Array = BINDINGS
var tooltip_focus = -1
var tooltip_school := -1
var spell_facts: Array[Dictionary] = []
var spell_costs := PackedInt32Array()
var spell_durations := PackedFloat64Array()

func default_region_rect(id: String) -> Rect2:
	match id:
		"party":
			# Both party orders and the revival channel travel with the portraits.
			return Rect2(19,15,254,383 + (PartyFrames.BANK_HEIGHT if game and game.toll else 0.))
		"boss":
			var half := boss_half_width()+35.
			return Rect2(roundf(size.x*.5)-half,8.,half*2.,120.)
		"objective":
			return Rect2(size.x-325.,10.,300.,135. if game and (game.toll or game.briar) else 82.)
		"belt":
			return Rect2(Vector2((size.x-BELT_SIZE.x)*.5,size.y-BELT_SIZE.y),BELT_SIZE)
	return Rect2()

func boss_half_width() -> float:
	return clampf((size.x-740.)*.5,163.,257.)

func region_rect(id: String) -> Rect2:
	var rect := default_region_rect(id)
	if layout_positions.has(id):
		var travel := (size-rect.size).max(Vector2.ZERO)
		rect.position = (travel * Vector2(layout_positions[id])).round().min(travel)
	return rect

static func sanitize_layout(values: Variant) -> Dictionary:
	var valid := {}
	if values is Dictionary:
		for id in REGIONS:
			var p = values.get(id)
			if p is Vector2 and p.is_finite():
				valid[id] = p.clamp(Vector2.ZERO, Vector2.ONE)
	return valid

func set_layout(values: Dictionary) -> void:
	layout_positions = sanitize_layout(values)
	arrange_regions()

func set_region_origin(id: String, origin: Vector2) -> Vector2:
	if id not in REGIONS or not origin.is_finite():
		return Vector2.ZERO
	var travel := (size-default_region_rect(id).size).max(Vector2.ZERO)
	var p := origin.clamp(Vector2.ZERO, travel)
	var normalized := Vector2(p.x/travel.x if travel.x>0. else 0., p.y/travel.y if travel.y>0. else 0.)
	layout_positions[id] = normalized
	arrange_regions()
	return normalized

func arrange_regions() -> void:
	var party := region_rect("party")
	party_frames.position = party.position
	party_frames.size = party.size
	belt.position = region_rect("belt").position
	queue_redraw()

func add_to_belt(control: Control, rect: Rect2) -> void:
	belt.add_child(control)
	control.position = rect.position + Vector2(BELT_SIZE.x*.5,BELT_SIZE.y)
	control.size = rect.size

func setup(realm, heading: Font, body: Font):
	game = realm
	title_font = heading
	body_font = body
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# hud.gd sizes this root in logical pixels for the selected combat scale.
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	party_frames.name = "PartyFrames"
	add_child(party_frames)
	party_frames.setup(game,title_font,body_font)
	belt.name = "ActionBar"
	belt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	belt.size = BELT_SIZE
	add_child(belt)
	resized.connect(arrange_regions)
	arrange_regions()
	add_to_belt(readout,Rect2(-201,-130,402,30))
	barrier_notice.name = "LegendaryAbsorb"
	barrier_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barrier_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	barrier_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	barrier_notice.add_theme_font_override("font",body_font)
	barrier_notice.add_theme_font_size_override("font_size",15)
	barrier_notice.add_theme_color_override("font_color",Color("#ffdd9b"))
	barrier_notice.add_theme_color_override("font_outline_color",SHADE)
	barrier_notice.add_theme_constant_override("outline_size",3)
	barrier_notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	barrier_notice.hide()
	add_to_belt(barrier_notice,Rect2(-201,-121,402,24))
	for i in 7:
		var cell = SpellKey.new()
		var primary = i < 5
		var rect = Rect2(-149 + 61*i, -86, 54, 75) if primary else Rect2(-200 if i == 5 else 160, -67, 40, 56)
		add_to_belt(cell, rect)
		cell.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		cell.lettering = title_font
		cell.figures = body_font
		cell.binding = BINDINGS[i]
		cell.primary = primary
		cell.focus_mode = Control.FOCUS_NONE
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.pressed.connect(game.cast.bind(i+1,true))
		spells.append(cell)
	refresh_tooltips()

func set_layout_preview(on: bool) -> void:
	layout_preview = on
	party_frames.set_layout_preview(on)
	for cell in spells:
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	refresh()

func _damage(raw:float,boss_hit:=false)->float:
	return Balance.personal_damage(raw,game.season.power(),boss_hit)

func _value(number:float)->String:
	return String.num(number,2).trim_suffix(".0")

func _hit_pair(label:String,raw:float)->String:
	return "%s   %s    ·    Boss   %s"%[label,_value(_damage(raw)),_value(_damage(raw,true))]

func _mend(raw:float)->String:
	return _value(game.schools.personal_healing(raw))

func _healing_line(slot:int)->String:
	var path:int=game.profile.healing_path
	var base:float=game.schools.paths.PVE_PULSES[slot]
	var label:="Group heal each" if slot>=3 else "Heal"
	match path:
		1:return "%s   %s + 4 × %s"%[label,_mend(base*.55),_mend(base*.149)]
		2:return "%s   %s    ·    Below half   %s"%[label,_mend(base*.925),_mend(base*1.33)]
		3:return "%s   %s    ·    Echo   %s"%[label,_mend(base*.87),_mend(base*(.64 if slot>=3 else .46))]
		4:return "%s   %s    ·    Each bud   %s"%[label,_mend(base*.81),_mend(15.)]
		5:return "%s   %s    ·    Ebb   %s"%[label,_mend(base*.72),_mend(base*.39)]
	return "" if slot==4 else label+"   "+_mend(base)

func _spell_numbers(slot:int,aspect:int)->String:
	if slot>5:return ""
	if game.profile.get("nacrewing",false):
		const Wing=preload("res://code/nacre_spells.gd")
		match slot:
			1:return _hit_pair("Breath",Wing.BREATH)+"\n"+_hit_pair("Graze",Wing.GRAZE)
			2:return _hit_pair("Impact",Wing.WIND_HIT)+"\n"+_hit_pair("4 ×",Wing.WIND_PULSE)
			3:return _hit_pair("Comet",Wing.COMET)+"\n"+_hit_pair("Shard",Wing.SHARD)
			4:return "Heal   4 × "+_mend(Wing.MEND)+"    ·    Protected for 2 s"
			5:return _hit_pair("Bind",Wing.ACCORD)+"\n"+_hit_pair("Each strike",Wing.COMPEL)
		return ""
	var kind:=tooltip_school
	var arcane:=kind==Schools.ARCANE and aspect==0
	var raw:float=[0.,31.,47.,game.FallingStar.BASE_DAMAGE,76.,game.AurelFlight.DAMAGE][slot] if arcane else Schools.base_hit(kind,aspect,slot)
	var lines:=PackedStringArray()
	if raw>0.:
		lines.append("Boss damage   "+_value(_damage(raw,true)) if arcane else _hit_pair("Damage",raw))
		if slot==1 and kind==0:lines.append(_hit_pair("Second hit",5.))
		if slot==1 and kind==1:lines.append(_hit_pair("Chilled",raw+(16. if aspect==1 else 9.)))
		if slot==3 and game.schools.uses_marks(kind):lines.append(_hit_pair("Marked",raw*game.schools.burst_multiplier()))
		if aspect==Schools.REAPER and slot==3:lines.append("Per soul   "+_mend(24. if game.profile.focus==1 else 16.)+"   ·   up to 4")
		if aspect==Schools.REAPER and slot==5:lines.append(_hit_pair("Below 35%",raw*Schools.FINISH_DAMAGE))
		if aspect==Schools.SILKBLADE and slot in [3,5]:lines.append("Afterimage    ×1.5 for 3 s")
		if slot==5 and aspect==3:lines.append(_hit_pair("Marked",raw*1.65))
		if slot==2 and aspect==2:lines.append(_hit_pair("4 pulses of",30.))
		if slot==4 and aspect==3:lines.append("%d targets    ·    10%% less per jump"%game.chain_target_limit())
	if kind==Schools.HEALER:
		var line:=_healing_line(slot)
		if not line.is_empty():lines.append(line)
	if slot==4 and kind==1:
		if aspect==1:lines.append("Heal   "+_mend(56. if game.profile.focus==1 else 38.))
		else:lines.append("%d%% less damage for 3.8 s"%roundi(100.*(1.-Schools.SOLO_WARD)))
	if slot==4 and aspect==2:lines.append("Heal each   6 × %s    ·    %d m"%[_mend(6.),8 if game.profile.focus==1 else 6])
	if slot==3 and aspect==2:lines.append("Heal   %s–%s for 1–4 roots"%[_mend(29.),_mend(56.)])
	if slot==4 and (aspect in [1,2] or kind in [4,Schools.HEALER]) or slot==5 and kind==4:
		var duration:="3.8" if aspect==1 else "6" if aspect==2 else "3"
		lines.append("%d%% less party damage for %s s"%[roundi(100.*(1.-Schools.PARTY_WARD)),duration])
	return "\n".join(lines)

func _bindings()->Array:
	var pad=game.get("harbor_pad")
	return pad.bindings() if pad and pad.using_pad and not game.town and not layout_preview else BINDINGS

# The journal previews expedition controls while the real combat belt is
# inactive. Resolve instructions for its input device without changing the belt.
func _instructions(i:int,keys:Array)->String:
	var controller:bool=keys[0]!=BINDINGS[0]
	var aspect:int=game.schools.aspect_for(tooltip_school)
	if i<5 and (tooltip_school!=Schools.ARCANE or aspect):
		if tooltip_school==Schools.HEALER and game.profile.healing_path==0:
			if i==0:return "Hold %s to mend your ally or the most wounded."%keys[0]
			if i==1:return "Use the D-pad up or down to cycle allies and Auto." if controller else "Select an ally or portrait to pin them. Select again for Auto."
		if i==2 and not game.profile.nacrewing and Schools.RESONANCE.has(tooltip_school) and aspect==0:
			var marks:String=("%s, "%keys[0] if tooltip_school==5 else "")+"%s or %s"%[keys[1],keys[3]]
			return "Use %s to mark foes for %.1f s. Consume marks for %s damage."%[marks,Schools.RESONANCE_TIME,game.schools.burst_label()]
		if aspect==Schools.SILKBLADE and i==4:
			return "Strike all foes. Dash to empower %s or %s once for 3 s."%[keys[2],keys[4]]
		return game.schools.book(tooltip_school)[i].text
	var attuned:bool=i==FOCUS_SLOTS[tooltip_focus]
	var text:String=DESCRIPTIONS[i]
	match i:
		0:return text%[_value(_damage(31.)),5 if attuned else 3,keys[0]]
		1:return text%_value(_damage(47.))
		2:return text%[_value(_damage(game.FallingStar.BASE_DAMAGE)),"2.5×" if attuned else "double"]
		3:return text%[_value(_damage(76.)),5 if attuned else 3]
		4:
			var aim:="With no target, use %s to strike the nearest enemy."%keys[4] if controller else "With no target, press 5 to aim at the cursor or click this spell to aim at the nearest enemy."
			return text%[_value(_damage(game.AurelFlight.DAMAGE)),aim]
		5:
			if controller:return "Press %s to dash with 0.52 s of immunity. Press again during cooldown to jump."%keys[5]
	return text

func journal_spell(i:int,keys:Array)->Dictionary:
	var page:=spell_facts[i].duplicate()
	if page.binding!=keys[i]:
		page.binding=keys[i]
		page.description=_instructions(i,keys)
	return page

func describe_spell(control:Control,facts:Dictionary)->void:
	var details:=PackedStringArray([facts.description])
	if not facts.effects.is_empty():details.append(facts.effects)
	details.append(facts.cost)
	if not facts.focus.is_empty():details.append(facts.focus)
	control.accessibility_name="%s  [%s]"%[facts.title,facts.binding]
	control.accessibility_description="\n".join(details)

func refresh_tooltips():
	active_bindings=_bindings()
	tooltip_focus = game.profile.focus
	tooltip_school = game.profile.get("school",Schools.ARCANE)
	party_frames.school_title = game.schools.title(tooltip_school)
	party_frames.school_color = Schools.COLORS[tooltip_school]
	party_frames.direct_heal = game.schools.book(Schools.HEALER)[1].title
	party_frames.heal_binding = active_bindings[1]
	var attuned_slot: int = FOCUS_SLOTS[tooltip_focus]
	var aspect:int=game.schools.aspect_for(tooltip_school)
	spell_facts.clear()
	spell_costs.clear()
	spell_durations.clear()
	for i in spells.size():
		var title: String = game.SPELLS[i]
		var description:=_instructions(i,active_bindings)
		var mana: int = game.SPELL_COSTS[i+1]
		var duration: float = game.SPELL_COOLDOWNS[i+1]
		var focus := ""
		var specialized:bool = i < 5 and (tooltip_school != Schools.ARCANE or game.schools.aspect_for(tooltip_school)!=0)
		if specialized:
			var spell: Dictionary = game.schools.book(tooltip_school)[i]
			title = spell.title
			if i==1 and tooltip_focus==3 and game.profile.nacrewing:
				focus="%s · Cloud Mantle recharges Mist Step on hit."%game.FOCI[3]
			if i==attuned_slot and game.schools.aspect_for(tooltip_school):
				focus="%s · %s"%[game.FOCI[tooltip_focus],game.schools.focus_text(tooltip_focus)]
			mana = spell.cost
			if i!=4:duration = spell.cd
		else:
			if i == attuned_slot:
				focus = "%s · %s" % [game.FOCI[tooltip_focus], game.FOCUS_EFFECT[tooltip_focus]]
		spell_costs.append(mana)
		spell_durations.append(duration)
		spells[i].art=SpellArt.icon(tooltip_school,i+1,game.profile.healing_path,game.schools.aspect_for(tooltip_school))
		if game.profile.nacrewing and i<5:spells[i].art=preload("res://code/nacre_icons.gd").icon(i+1)
		spells[i].region=Rect2(Vector2.ZERO,spells[i].art.get_size())
		spells[i].set_school_tint(Schools.COLORS[tooltip_school] if specialized else Color.WHITE)
		spells[i].binding=active_bindings[i]
		spells[i].queue_redraw()
		var cost := "100% charge" if i == 4 else "1 tonic" if i == 6 else "%d mana" % mana
		var recharge := str(duration).trim_suffix(".0") + " s"
		var effects:=_spell_numbers(i+1,aspect)
		spell_facts.append({
			"title":title, "binding":active_bindings[i], "description":description,
			"cost":cost, "recharge":recharge, "focus":focus,"effects":effects,
		})
		describe_spell(spells[i],spell_facts[i])
		spells[i].tooltip_text=spells[i].accessibility_name+"\n"+spells[i].accessibility_description

# Only spell 2 refuses to redirect from a healthy pin. Basic and group
# spells still help other wounded allies. A party ward needs no patient.
func _heal_hint(index:int,has_wound:bool)->String:
	if index==3 or index>4:return ""
	if index==1 and game.heal_slot>=-1 and game.mending.health_fraction(game,game.heal_slot)>=1.:
		return "Target at full health"
	return "" if has_wound else "No wounds to heal"

func spell_detail(slot: int) -> Dictionary:
	if slot < 0 or slot >= spells.size():
		return {}
	if active_bindings != _bindings() or tooltip_focus != game.profile.focus or tooltip_school != game.profile.get("school",Schools.ARCANE):
		refresh_tooltips()
	var detail := spell_facts[slot].duplicate()
	var blocker := cast_blocker(slot)
	if blocker.is_empty() and slot in [1,2,4] and tooltip_school==Schools.HEALER and not game.town and not layout_preview:
		# Hover can precede this frame's roster refresh.
		blocker=_heal_hint(slot,game.schools.patient()>=-1)
	detail.ready = blocker.is_empty()
	var state := "Ready" if blocker.is_empty() else blocker
	if slot == 4:
		state += " · %d / 100%%" % floori(game.charge)
	if slot == 6 and blocker != "No tonics left":
		state += " · %d %s left" % [game.potions, "tonic" if game.potions == 1 else "tonics"]
	if slot in [2,4] and game.schools.echo_ready():state+=" · Afterimage ×1.5"
	detail.state = state
	if slot == 3 and tooltip_school == Schools.ARCANE and not rime_card.is_empty():
		match rime_card.state:
			"breath":
				if active_tell.get("rime_eligible", false):
					detail.description += " Leaving the breath lane before impact exposes Vaelora’s Rimeheart."
			"open":
				detail.description += " Hitting Vaelora’s exposed Rimeheart deals %d extra damage and grants %d %s charge." % [_rime_bonus(), game.RIME_CHARGE, spell_facts[4].title]
	if slot == 0 and not watchfire_card.is_empty():
		if watchfire_card.state == "charged":
			if blocker.is_empty():detail.state = "Cinderbolt ready"
			detail.description += " Cast within %.1f s to empower the hit." % (ceilf(watchfire_card.seconds*10.)/10.)
			detail.effects+="\n"+_hit_pair("Bonus",game.watchfire.BONUS_DAMAGE)
		else:
			detail.description += " Shelter at the lit watchfire when Whiteout lands to empower %s."%detail.title
	if (tooltip_school != Schools.ARCANE or game.schools.aspect_for(tooltip_school)!=0):
		if slot == 2 and not game.profile.nacrewing and burst_targets > 0 and game.schools.uses_marks(tooltip_school):
			detail.state += " · %d marked in range" % burst_targets
		return detail
	if slot == 2 and not starfall_card.is_empty():
		# Quantize the card timer so the tooltip only reshapes when a displayed
		# value changes. Round a casting window down and an arrival time up.
		var tenths := maxf(0.,float(starfall_card.remaining))*10.
		detail.starfall = {"state":starfall_card.state,"eligible":starfall_card.eligible,
			"marked":starfall_card.marked,"hits":starfall_card.hits,"bonus":_damage(starfall_card.bonus),
			"descent":game.FALLING_STAR_FLIGHT, "mark_key":active_bindings[1],
			"remaining":(ceilf(tenths) if starfall_card.state == "flight" else floorf(tenths))/10.,
			"reason":starfall_card.get("reason","")}
	if slot == 3 and not game.town:
		detail.chain_limit = game.chain_target_limit()
		detail.chain_count = game.chain_target_count(game.selected_enemy)
	if boss.get("velis", false):
		if slot == 1 and active_tell.get("kind", "") == "pearl_gaze":
			if active_tell.open:
				detail.description += " Hit the open iris to interrupt Pearl Gaze."
			else:
				detail.description += " Wait for the iris to open to interrupt Pearl Gaze."
		if slot == 2 and boss.get("exposed_until", 0.) > game.clock and boss.get("mark", 0.) > 0.:
			detail.description += " Shattering the mark on the exposed iris deals 50% more damage."
	return detail

func cast_blocker(slot: int, preview_layout := false) -> String:
	return game.spell_blocker(slot+1,preview_layout)

func refresh_barriers() -> void:
	var powers=game.get("powers")
	var amounts:Dictionary=powers.active_barriers(game) if powers!=null and not game.town and not layout_preview else {}
	# Keep the selected patient and the short Reliquary clock in view.
	# There is room for a single line beside the shared action readout.
	var aside:bool=not amounts.is_empty() and (game.profile.school==Schools.HEALER or game.profile.get("nacrewing",false))
	if amounts==party_frames.absorbs and aside==barriers_aside:return
	party_frames.absorbs=amounts
	barriers_aside=aside
	barrier_notice.visible=not amounts.is_empty()
	barrier_notice.position=Vector2(540,4) if aside else Vector2(132,10)
	barrier_notice.size=Vector2(124 if aside else 402,24)
	if amounts.is_empty():
		barrier_notice.text=""
		barrier_notice.accessibility_name=""
		return
	var names:=PackedStringArray()
	for slot in amounts:
		var target:String="You" if slot<0 else game.companions[slot].tag
		names.append("%s %d"%[target,amounts[slot]])
	var summary:="Absorb     "+"   ·   ".join(names)
	barrier_notice.accessibility_name=summary
	if aside and amounts.size()==1:
		summary="Absorb %d"%amounts[-1] if amounts.has(-1) else names[0]
	if body_font.get_string_size(summary,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+6.>barrier_notice.size.x:
		summary="%d shielded"%amounts.size() if amounts.size()>1 else "Absorb %d"%amounts.values()[0]
	barrier_notice.text=summary

func refresh():
	if party_frames.size!=default_region_rect("party").size:arrange_regions()
	if active_bindings != _bindings() or tooltip_focus != game.profile.focus or tooltip_school != game.profile.get("school",Schools.ARCANE):
		refresh_tooltips()
	# Keep the existing belt position and scale. No inactive spell or
	# shortcut should capture a click while the party is on its own.
	if not layout_preview and game.crew.watching(game):
		game.crew.watch(game)
		watch_card=_watch_reading()
	elif not watch_card.is_empty():
		watch_card.clear()
		accessibility_name=""
	belt.visible=watch_card.is_empty()
	refresh_barriers()
	party_frames.refresh()
	var harbor_sample: bool = layout_preview and game.town
	for i in spells.size():
		var locked = game.mana < spell_costs[i]
		var cooldown: float = game.cooldowns[i+1]
		var charge = -1
		var count = -1
		if i == 4:
			charge = floori(game.charge)
			locked = charge < 100
		if i == 6:
			count = game.potions
			locked = count <= 0 or game.hp >= game.armour
		if tooltip_school==Schools.HEALER and not game.town and not layout_preview:
			locked = locked or not _heal_hint(i,party_frames.has_wound).is_empty()
		if harbor_sample:
			cooldown = 1.6 if i == 3 else 0.
			charge = 71 if i == 4 else -1
			count = 2 if i == 6 else -1
			locked = i == 4
		var depth:=0. if harbor_sample else SpellArt.press_depth(game.magic.press_age(i+1))
		spells[i].update_state(cooldown, spell_durations[i], locked, charge, count, depth)
	boss = game.boss_actor()
	active_tell = {}
	if not boss.is_empty() and boss.cast > 0.:
		for hazard in game.hazards:
			if hazard.e.node == boss.node and hazard.left > 0.:
				active_tell = hazard
				break
	if layout_preview and boss.is_empty():
		boss = {"tag":game.routes[1].rooms.back().name,"hp":708.*Balance.ARMOUR,"max_hp":935.*Balance.ARMOUR,"phase":0,"velis":true}
		active_tell = {"kind":"pearl_gaze","open":true,"left":1.2}
	var open_eye: bool = active_tell.get("kind","")=="pearl_gaze" and active_tell.get("open",false)
	var can_break: bool = open_eye and tooltip_school != Schools.HEALER and (harbor_sample or (game.cooldowns[2]<=0. and game.mana>=spell_costs[1]))
	bell_card = bell_cue()
	spells[1].set_opportunity(can_break or bell_card.get("spell",0)==2)
	starfall_card = game.starfall_reading() if tooltip_school == Schools.ARCANE and game.schools.aspect_for(tooltip_school)==0 else {}
	var window:Vector2=game.schools.burst_window()
	burst_targets=int(window.x)
	readout.refresh(self,window)
	var burst_ready: bool = burst_targets > 0 and game.spell_blocker(3).is_empty()
	var echo:bool=game.schools.echo_ready()
	spells[4].set_opportunity(echo and game.spell_blocker(5).is_empty())
	spells[2].set_opportunity(burst_ready or (echo and game.spell_blocker(3).is_empty()) or bell_card.get("spell",0)==3 or starfall_card.get("state","")=="ready")
	spells[2].set_starfall(starfall_card.get("state",&""),starfall_card.get("eligible",0))
	rime_card = rime_cue()
	spells[3].set_opportunity(rime_card.get("actionable", false))
	watchfire_card = watchfire_cue()
	spells[0].set_opportunity(watchfire_card.get("actionable", false))
	refresh_encounter_panel()
	queue_redraw()

func refresh_encounter_panel() -> void:
	forecast_card = {}
	response_card = {}
	mourner_card = {}
	encounter_panel = &""
	if boss.is_empty():
		return
	if boss.has("node"):
		forecast_card = game.encounter_forecast(boss)
		response_card = game.encounter_response(boss)
		mourner_card = game.mourner_cue(boss)
	if not bell_card.is_empty():
		encounter_panel = &"bell"
	elif not watchfire_card.is_empty() and (watchfire_card.state == "warning" or active_tell.is_empty() and response_card.is_empty()):
		encounter_panel = &"watchfire"
	elif not rime_card.is_empty():
		encounter_panel = &"rime"
	elif boss.get("velis", false) and (boss.get("exposed_until", 0.) > game.clock or active_tell.get("kind", "") == "pearl_gaze"):
		encounter_panel = &"pearl"
	elif not mourner_card.is_empty():
		encounter_panel = &"mourner"
	elif not response_card.is_empty():
		encounter_panel = &"response"
	elif not forecast_card.is_empty():
		encounter_panel = &"forecast"

func watchfire_cue() -> Dictionary:
	if not boss.get("harrow", false):
		return {}
	var fire = game.watchfire
	if fire.mode == "warning":
		var side := "west" if fire.active_index == 0 else "east"
		var sheltered: bool = fire.is_sheltered(game.player.position)
		return {"state":"warning", "title":"Whiteout",
				"hint":"Sheltered · %s watchfire" % side.capitalize() if sheltered else "Reach the %s watchfire" % side,
				"seconds":fire.remaining, "progress":clampf(1. - fire.remaining/fire.CAST_TIME, 0., 1.), "actionable":false}
	if fire.charge_left > 0.:
		var blocker := cast_blocker(0, layout_preview)
		return {"state":"charged", "title":"Cinderbolt", "hint":"[%s] Cast "%active_bindings[0]+spell_facts[0].title if blocker.is_empty() else blocker,
				"seconds":fire.charge_left, "progress":clampf(fire.charge_left/fire.CHARGE_TIME, 0., 1.), "actionable":blocker.is_empty()}
	return {}

func _rime_bonus() -> int:
	return roundi(_damage(game.RIME_DAMAGE,true))

func _rime_blocker(seconds: float, instant: bool) -> String:
	var reason := cast_blocker(3, layout_preview)
	if not reason.is_empty(): return reason
	# Both spells start on the regular target. Only Chain Lightning
	# waits for a physics tick between hits. Reassess as the pack moves.
	var foe: Dictionary = game.spell_target(4, game.selected_enemy)
	var seen := []
	var limit: int = game.chain_target_limit()
	var hz := float(Engine.physics_ticks_per_second)
	while not foe.is_empty():
		if is_same(foe, boss): return ""
		seen.append(foe.node)
		if seen.size() >= limit: break
		if not instant and ceilf(seen.size() * game.CHAIN_JUMP_DELAY * hz) / hz >= seconds: break
		foe = game.nearest(foe.node.position, game.enemies, game.CHAIN_REACH, seen)
	return "Target Vaelora"

func rime_cue() -> Dictionary:
	if not boss.get("vaelora", false):
		return {}
	var seconds: float = boss.get("rime_grounded_until", 0.) - game.clock
	if seconds > 0.:
		return {"state":"grounded", "title":"Rimeheart grounded", "hint":"+%d %s damage" % [_rime_bonus(), "astral" if game.schools.aspect_for(tooltip_school)==3 else "lightning"] if tooltip_school == Schools.ARCANE else "Rimeheart struck",
				"seconds":seconds, "progress":1.0, "actionable":false}
	seconds = boss.get("rime_open_until", 0.) - game.clock
	if seconds > 0.:
		if game.schools.aspect_for(tooltip_school)==3:
			var ready:=_rime_blocker(seconds,true)
			return {"state":"open","title":"Rimeheart exposed","hint":"[%s] Astral Conjunction"%active_bindings[3] if ready.is_empty() else ready,
					"seconds":seconds,"progress":clampf(seconds/game.RIME_OPEN_TIME,0.,1.),"actionable":ready.is_empty()}
		if tooltip_school != Schools.ARCANE:
			return {"state":"open", "title":"Rimeheart exposed", "hint":"Breath has passed",
					"seconds":seconds, "progress":clampf(seconds/game.RIME_OPEN_TIME, 0., 1.), "actionable":false}
		var blocker := _rime_blocker(seconds,false)
		return {"state":"open", "title":"Rimeheart exposed", "hint":"[%s] Chain Lightning"%active_bindings[3] if blocker.is_empty() else blocker,
				"seconds":seconds, "progress":clampf(seconds/game.RIME_OPEN_TIME, 0., 1.), "actionable":blocker.is_empty()}
	if active_tell.get("kind", "") == "breath":
		var inside: bool = game.inside_breath(game.player.position, active_tell.pos, active_tell.aim, active_tell.r)
		return {"state":"breath", "title":"White Breath", "hint":"Leave the lane" if inside else "Stay clear of the lane",
				"seconds":active_tell.left, "progress":clampf(1. - active_tell.left/active_tell.max, 0., 1.), "actionable":false}
	return {}

func bell_cue() -> Dictionary:
	if not boss.get("bell_diver",false): return {}
	var exposure: float = boss.shell_open_until - game.clock
	if exposure > 0.:
		var hint := "Shell exposed"
		var spell := 0
		if tooltip_school == Schools.ARCANE and game.schools.aspect_for(tooltip_school)==0 and exposure > game.FALLING_STAR_FLIGHT:
			if boss.mark > game.FALLING_STAR_FLIGHT and cast_blocker(2).is_empty():
				hint = "[%s] Shatter the exposed shell"%active_bindings[2]
				spell = 3
			elif boss.mark <= 0. and cast_blocker(1).is_empty():
				hint = "[%s] Mark the exposed shell"%active_bindings[1]
				spell = 2
		return {"state":"open", "title":"Toll reflected", "hint":hint, "seconds":exposure,
				"progress":exposure/game.EXPOSED_SHELL_TIME, "actionable":spell>0, "spell":spell}
	if active_tell.get("kind","") != "toll": return {}
	var distance_sq: float = game.player.position.distance_squared_to(active_tell.pos)
	var returning: bool = active_tell.inner > 0.
	var hint := "Leave the first circle" if distance_sq < active_tell.r*active_tell.r else "Stay outside until the strike"
	if returning:
		if active_tell.counter_ready:
			hint = "Hold inside the refuge" if distance_sq < active_tell.inner*active_tell.inner else "Step inside to reflect"
		else:
			hint = "Avoid the bronze ring"
	return {"state":"return" if returning else "first", "title":"Returning Toll" if returning else "First Toll",
			"hint":hint, "seconds":active_tell.left, "progress":1.-active_tell.left/active_tell.max, "actionable":false}

func lettering(font: Font, pos: Vector2, width: float, caption: String, height: int, color: Color, align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font, pos, caption, align, width, height, 2, Color("#070d12eb"))
	draw_string(font, pos, caption, align, width, height, color)

func rhomb(center: Vector2, half_width: float, half_height: float, tint: Color):
	draw_colored_polygon(PackedVector2Array([center+Vector2.UP*half_height, center+Vector2.RIGHT*half_width, center+Vector2.DOWN*half_height, center+Vector2.LEFT*half_width]), tint)

func _draw():
	if game == null or (game.town and not layout_preview):
		return
	draw_belt()
	draw_location()
	if not boss.is_empty():
		draw_boss()
	elif not layout_preview and game.voyage.active and game.voyage.leg<2:
		draw_voyage()

func draw_voyage():
	var path=game.voyage
	var frame:=region_rect("boss")
	draw_set_transform(frame.position+Vector2(frame.size.x*.5,0.))
	var heading:String=game.room().title
	var width:=minf(frame.size.x*.5,195.)
	var sea:=Color("#7fe2c9")
	var sub:="Defeat the patrol"
	if path.crossing:
		var next:Dictionary=game.route().rooms[path.leg+1]
		heading=next.get("title",next.name)
		var meters:=ceili(path.center()+33.43-game.player.position.x)
		sub="Follow the lanterns east    ·    %d m"%maxi(meters,1)
	Enamel.wash(self,Rect2(-width,0.,width*2.,61.),true)
	lettering(title_font,Vector2(-width,23.),width*2.,heading,19,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	lettering(body_font,Vector2(-width,44.),width*2.,sub,15,sea if path.crossing else SILVER,HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(-54,56),Vector2(54,56),BRASS,1.)
	for i in 3:
		var p:=Vector2((i-1)*54,56)
		Enamel.gem(self,p,5. if i==path.leg+int(path.crossing) else 3.5,sea if i<=path.leg else BRASS)
	draw_set_transform(Vector2.ZERO)

func _watch_reading()->Dictionary:
	var slot:int=game.crew.observed
	if slot<0:return {}
	var ally:Dictionary=game.companions[slot]
	var living:=0
	for other in game.companions:
		if other.hp>0.:living+=1
	var status:="%d allies standing"%living if living>1 else "Last ally standing"
	if game.endless.active:
		# Only the retiring wave counts for the return. When two fronts
		# overlap, new arrivals must not push the return further away.
		var wave:int=game.endless.wave
		var left:=0
		for e in game.enemies:
			if e.tide_wave==wave and e.hp>0.:left+=1
		status="Return after wave %d  ·  %d left"%[wave,left]
		if game.endless.surge>0:
			status="Rising tide %d    ·    %.1f s"%[game.endless.surge,ceilf(game.endless.surge_left*10.)*.1]
	elif game.crew.helper>=0 and game.crew.patient==-1:
		status="Rescue in progress"
	var percent:=clampi(ceili(100.*ally.hp/ally.max_hp),1,100)
	var tip:="D-pad left / right" if game.harbor_pad.using_pad else "Tab / Shift+Tab or portrait"
	var nameplate:="Watching  ·  "+str(ally.tag)
	var role:="%s   %d%%"%[ally.get("calling",ally.role),percent]
	# Health and the warning clock change constantly. Announce only a
	# change of subject or input scheme.
	if watch_card.get("title","")!=nameplate or watch_card.get("tip","")!=tip:
		accessibility_name="%s. %s to switch allies."%[nameplate,tip]
	return {"title":nameplate,"look":ally.look,"role":role,"health":ally.hp/ally.max_hp,"status":status,"tip":tip}

func _draw_watch()->void:
	var info:=watch_card
	Vesper.cornice(self,Rect2(-223,-94,446,83))
	Vesper.cameo(self,Vector2(-186,-53),62.,info.look,true,true)
	lettering(title_font,Vector2(-146,-67),212.,info.title,16,IVORY)
	lettering(body_font,Vector2(66,-67),143.,info.role,14,SILVER,HORIZONTAL_ALIGNMENT_RIGHT)
	Vesper.rail(self,Rect2(-146,-58,355,10),info.health,Vesper.VERDIGRIS)
	lettering(body_font,Vector2(-146,-26),200.,info.status,14,Color("#abe4d2"))
	lettering(body_font,Vector2(54,-26),155.,info.tip,13,BRASS,HORIZONTAL_ALIGNMENT_RIGHT)

func draw_belt():
	var center = belt.position + Vector2(BELT_SIZE.x*.5,BELT_SIZE.y)
	draw_set_transform(center)
	if not watch_card.is_empty():
		_draw_watch()
		draw_set_transform(Vector2.ZERO)
		return
	Vesper.cornice(self,Rect2(-206,-90,412,81))
	# Keep class identity at eye level with the action bindings.
	var school:=str(game.schools.title(game.profile.school))
	var caption:String=school+"  ["+game.key_label(KEY_T)+"]"
	var px:=16
	while px>11 and body_font.get_string_size(caption,0,-1,px).x>114.:px-=1
	lettering(body_font,Vector2(-353.,-43.),114.,caption,px,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	if game.auto_attack:
		var action:="Auto heal" if game.profile.school==Schools.HEALER else "Auto attack"
		lettering(body_font,Vector2(241.,-43.),111.,action,15,IVORY,HORIZONTAL_ALIGNMENT_LEFT)
	draw_set_transform(Vector2.ZERO)

func draw_location():
	var rect := region_rect("objective")
	# The seal clock pauses with combat. Keep a single description for
	# the whole call so the changing tenths don't repeat the announcement.
	var incoming := 0
	# Living allies can still be fighting while the player watches.
	if not layout_preview and not game.town and not game.run_finished and boss.has("summons") and is_same(boss, game.boss_actor()):
		incoming = boss.summons.incoming_count()
	var cue := "%d reinforcements are arriving at the seals." % incoming if incoming else ""
	if game.toll and game.toll.left>0.:
		cue+=" Drowned Toll on groups "+game.toll.names()+". Damage the boss or heal wounds."
	if game.toll and game.toll.verdict>0.:
		cue+=" Toll broken." if not game.toll.echoes else " Toll struck. The next is stronger."
	var briar=game.briar if not layout_preview and not game.run_finished else null
	if briar and briar.left>0.:
		cue+=" Blackbriar. Run past the golden thorns to protect your party."
	elif briar and briar.verdict>0.:
		cue+=" Blackbriar struck the party." if briar.rank else "Blackbriar escaped."
	if accessibility_description != cue: accessibility_description = cue
	if not game.town and game.endless.active:
		draw_endless(rect)
		return
	draw_set_transform(rect.position - Vector2(0.,10.))
	Enamel.wash(self,Rect2(0,10,rect.size.x,53),true)
	var right := rect.size.x-8.
	var harbor_sample: bool = layout_preview and game.town
	var route: Dictionary = game.routes[1] if harbor_sample else game.route()
	lettering(title_font,Vector2(right-295.,34.),295.,route.name,18,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	var count: int=4 if harbor_sample else game.enemies.reduce(func(n, foe):return n+int(foe.hp>0.),0)
	var foes := "%d %s" % [count, "enemy" if count==1 else "enemies"]
	var remaining := ("High Tide   ·   " if game.high_tide else "") + foes + " left"
	var tint := SILVER
	if not layout_preview and game.voyage.active and not game.run_finished:
		if game.hp<=0.:
			remaining="Down   ·   Party fighting"
			if game.crew.helper>=0 and game.crew.patient==-1:
				remaining="Reviving   ·   %.1f s"%game.crew.remaining
		elif not game.voyage.crossing and game.voyage.leg>0 and game.player.position.x<game.voyage.center()-19.:
			remaining="Follow the lanterns east   ·   %d m"%ceili(game.voyage.center()-game.player.position.x-8.)
	if incoming:
		var seconds := ceilf(boss.summons.remaining * 10.) / 10.
		remaining = ("High Tide · " if game.high_tide else "") + "%s · %d arrive in %.1f s" % [foes, incoming, seconds]
		tint = Color("#a7e5d6")
	lettering(body_font,Vector2(right-250.,55.),250.,remaining,15,tint,HORIZONTAL_ALIGNMENT_RIGHT)
	if game.high_tide and game.tide_wave.phase==&"warning":
		lettering(body_font,Vector2(right-250.,87.),250.,"Incoming surge   %.1f s" % game.tide_wave.remaining,17,Color("#c6e5e9"),HORIZONTAL_ALIGNMENT_RIGHT)
	if briar and briar.left>0.:
		var reach:=ceili(briar.distance_left(game.player.position)*10.)*.1
		var text:="Blackbriar    ·    %.1f s"%(ceilf(briar.left*10.)*.1)
		var hint:="Run past the thorns   ·   %.1f m"%maxf(0.,reach) if game.hp>0. else "Party in danger"
		Enamel.wash(self,Rect2(0,94,rect.size.x,50),true)
		lettering(title_font,Vector2(6,110),right-6,text,16,Color("#ffd296"),HORIZONTAL_ALIGNMENT_RIGHT)
		lettering(body_font,Vector2(6,128),right-6,hint,15,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
		Vesper.rail(self,Rect2(30,133,right-30.,8),briar.left/briar.span,Color("#ce7a41"))
	elif briar and briar.verdict>0.:
		var text:="Thorns struck    ·    +%d%% next"%roundi(briar.rank*briar.VENOM*100.) if briar.rank else "Roots torn    ·    Party safe"
		Enamel.wash(self,Rect2(0,94,rect.size.x,30),true)
		lettering(body_font,Vector2(6,115),right-6,text,16,Color("#ffd296") if briar.rank else Color("#97f4d0"),HORIZONTAL_ALIGNMENT_RIGHT)
	elif game.toll and game.toll.left>0.:
		var t=game.toll
		var toll_label:String="Toll +%d"%t.echoes if t.echoes>0 else "Toll"
		var text:="%s    %s    ·    %.1f s"%[toll_label,t.names(),ceilf(t.left*10.)*.1]
		Enamel.wash(self,Rect2(0,94,rect.size.x,50),true)
		lettering(title_font,Vector2(6,110),right-6,text,16,Color("#ffd296"),HORIZONTAL_ALIGNMENT_RIGHT)
		lettering(body_font,Vector2(6,128),right-6,"Hit boss or heal   ·   %d left"%ceili(t.shield),14,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
		Vesper.rail(self,Rect2(30,133,right-30.,8),t.shield/t.BREAK,Color("#bf763f"))
	elif game.toll and game.toll.verdict>0.:
		var missed:bool=game.toll.echoes>0
		var text:="Toll struck    ·    +%d echo%s"%[game.toll.echoes,"es" if game.toll.echoes>1 else ""] if missed else "Toll broken    ·    Echoes cleared"
		Enamel.wash(self,Rect2(0,94,rect.size.x,30),true)
		lettering(body_font,Vector2(6,115),right-6,text,16,Color("#ffd296") if missed else Color("#97f4d0"),HORIZONTAL_ALIGNMENT_RIGHT)
	draw_set_transform(Vector2.ZERO)

func endless_reading() -> Dictionary:
	var tide = game.endless
	var waiting: bool = tide.rest>0.
	var wave: int = tide.wave+int(waiting)
	var elite: bool = wave%3==0 if waiting else tide.elite
	var foes := 0
	for enemy in game.enemies:
		if enemy.hp>0.: foes+=1
	var remaining := "%d %s left" % [foes,"enemy" if foes==1 else "enemies"]
	var status := "%d XP earned" % tide.earned
	if tide.overlap:
		remaining="%d left"%foes
		status="Waves %d + %d"%[wave,wave+1]
	elif tide.warning>0.:
		status=("Elite %d" if (wave+1)%3==0 else "Wave %d")%(wave+1)+" in %.1f s"%tide.warning
	if waiting:
		remaining = "×%.2f   %.1f s" % [tide.force_at(wave),ceilf(tide.rest*10.)/10.]
	elif game.hp<=0. and watch_card.is_empty():
		status = "You revive if your allies win"
	return {
		"elite":elite,
		"wave":("Elite wave %d" if elite else "Wave %d") % wave,
		"name":tide.incoming() if waiting else tide.title(),
		"remaining":remaining,
		"status":status,
		"reward":"+%d XP" % tide.next_xp()
	}

func draw_endless(rect: Rect2) -> void:
	# Keep the entire readout in the movable objective region. On narrow
	# screens leave the central elite health bar room for its end caps.
	var width := rect.size.x
	var center := region_rect("boss")
	if not boss.is_empty() and rect.intersects(center) and rect.end.x>center.end.x:
		width = clampf(rect.end.x-center.end.x-3.,224.,width)
	draw_set_transform(Vector2(rect.end.x-width,rect.position.y))
	var card := endless_reading()
	var tint := Color("#f0c98e") if card.elite else Color("#a7e5d6")
	var right := width-9.
	var left := 10.
	Enamel.plate(self,Rect2(0,0,width,80),Color("#103139ef"),Color("#05161de8"),Enamel.ETCH,7.)
	draw_line(Vector2(0,0),Vector2(width,0),Color(tint,.52),1.)
	draw_line(Vector2(left,28),Vector2(right,28),Color(tint,.28),1.)
	rhomb(Vector2(width-2,15),2.,6.,tint)
	var sizes := [16,16,15]
	var captions := ["Endless Tide",card.name,card.status]
	var figures := [card.wave,card.remaining,card.reward]
	for row in 3:
		var number_size := 16 if row==0 else 15
		var number_width := ceilf(body_font.get_string_size(figures[row],HORIZONTAL_ALIGNMENT_LEFT,-1,number_size).x)+2.
		var available := right-left-number_width-6.
		var font := title_font if row==0 else body_font
		var px: int = sizes[row]
		while px>12 and font.get_string_size(captions[row],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>available:
			px-=1
		var y := 20.+row*25.
		lettering(font,Vector2(left,y),available,captions[row],px,IVORY if row==0 else SILVER if row==2 and game.hp>0 else tint)
		lettering(body_font,Vector2(right-number_width,y),number_width,figures[row],number_size,IVORY if row==1 else tint,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_set_transform(Vector2.ZERO)

func boss_at(screen:Vector2) -> Dictionary:
	# Only the lettering and health rail are targets. Leave the attack
	# forecast and the space around the name clear for world clicks.
	if not is_visible_in_tree() or layout_preview or game.hud.page!="" or game.rally.mode=="preview":return {}
	if boss.is_empty() or not game.current_score_boss(boss):return {}
	var rect:=region_rect("boss")
	var local:=get_global_transform_with_canvas().affine_inverse()*screen-rect.position
	var x:=absf(local.x-rect.size.x*.5)
	if local.y>=36. and local.y<54. and x<=boss_half_width():return boss
	if local.y>=4. and local.y<36.:
		var title:=title_font.get_string_size(boss.tag,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
		if x<=minf(rect.size.x*.5,title*.5+7.):return boss
	return {}

func draw_boss():
	var half = boss_half_width()
	var w = 2.*half
	var rect := region_rect("boss")
	draw_set_transform(rect.position+Vector2(rect.size.x*.5,-8.))
	var hover:=not boss_at(get_viewport().get_mouse_position()).is_empty() and get_viewport().gui_get_hovered_control()==null
	var engaged:bool=not layout_preview and game.auto_attack and is_same(boss,game.selected_enemy)
	Vesper.inscription(self,Rect2(-half-122.,8.,w+244.,37.))
	var pearl:=Color("#afe4da")
	lettering(title_font,Vector2(-half-35.,37.),w+70.,boss.tag,23,pearl if hover else IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	var rail = Rect2(-half+2.,48.,w-4.,8.)
	Enamel.plate(self,rail.grow(3.),Enamel.PETROL,SHADE,BRASS,4.)
	for side:float in [-1.,1.]:
		var end_cap:=Vector2(half*side,52.)
		var sweep:=Vector2(side,0.)
		# Two small leaves frame the rail without touching its tick marks.
		for slope:float in [-1.,1.]:
			var tip:=Vector2(0.,slope)
			var leaf:=PackedVector2Array([end_cap-sweep*3.,end_cap+sweep*9.+tip*8.,end_cap+sweep*22.+tip*9.,end_cap+sweep*10.+tip*4.])
			draw_colored_polygon(leaf,BRASS)
			draw_line(leaf[1],leaf[2],Enamel.LIGHT,.85,true)
		Enamel.gem(self,end_cap,7.,Enamel.FOAM if hover or engaged else Enamel.LIGHT)
	draw_rect(rail.grow(1.),Color("#a8bdbe94"),false,1.)
	draw_rect(rail,Color("#0c1a21"))
	var fraction = clampf(boss.hp/boss.max_hp,0.,1.)
	var fill = Rect2(rail.position,Vector2(rail.size.x*fraction,rail.size.y))
	draw_rect(fill,Color("#277d78"))
	draw_rect(Rect2(fill.position, Vector2(fill.size.x,1.5)),Color("#a8ebce"))
	draw_rect(Rect2(fill.position+Vector2(0,6), Vector2(fill.size.x,2.)),Color("#274752"))
	if hover or engaged:
		for side in [-1.,1.]:
			var tip:=Vector2((half+5.)*side,52.)
			draw_polyline(PackedVector2Array([tip+Vector2(5.*side,-4.),tip,tip+Vector2(5.*side,4.)]),pearl,1.5,true)
		if hover and encounter_panel==&"":
			lettering(body_font,Vector2(-80.,76.),160.,("Auto heal" if engaged else "RMB · Auto heal") if game.profile.school==Schools.HEALER else ("Auto attack" if engaged else "Right-click to attack"),15,pearl,HORIZONTAL_ALIGNMENT_CENTER)
	for threshold in game.boss_phase_thresholds():
		var at = rail.position.x+rail.size.x*threshold
		draw_line(Vector2(at,48.),Vector2(at,56.),Color("#211b1b"),2.)
		rhomb(Vector2(at,47.),2.3,1.7,BRASS)
	if boss.has("summons"):
		for i in range(boss.summons.wave,game.BossSummons.LEVELS.size()):
			var pip:=Vector2(rail.position.x+rail.size.x*game.BossSummons.LEVELS[i],56.)
			rhomb(pip,5.,5.,SHADE)
			rhomb(pip,3.8,3.8,game.BossSummons.EMBER)
			rhomb(pip,1.6,1.6,game.BossSummons.WICK)
	# Keep Phase III and the percentage outside the card at compact widths.
	var flank: float = maxf(half,190.) if encounter_panel != &"" else half
	lettering(body_font,Vector2(-flank+1.,76.),90.,"Phase "+["I","II","III"][boss.phase],15,SILVER)
	lettering(body_font,Vector2(flank-67.,76.),66.,"%d%%" % ceili(fraction*100.),15,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	match encounter_panel:
		&"bell": draw_bell_cast()
		&"watchfire": draw_watchfire_cast()
		&"rime": draw_rime_cast()
		&"pearl": draw_pearl_cast(boss.get("exposed_until", 0.) - game.clock)
		&"mourner": EncounterStrip.draw_mourner(self, mourner_card)
		&"forecast": EncounterStrip.draw_forecast(self, forecast_card)
		&"response": EncounterStrip.draw_response(self, response_card)
	draw_set_transform(Vector2.ZERO)

func pearl_followup(exposed_left: float) -> String:
	if boss.get("iris_shatter_until", 0.) > game.clock:
		return "Iris shattered"
	if game.schools.aspect_for(tooltip_school) and game.schools.resonance_left(boss)>0. and cast_blocker(2).is_empty():
		return "[%s] Shatter the iris"%active_bindings[2]
	if (tooltip_school != Schools.ARCANE or game.schools.aspect_for(tooltip_school)!=0):
		return "Gaze interrupted"
	for star in game.meteors:
		if star.left < minf(exposed_left,boss.mark) and boss.node.position.distance_to(star.pos) < game.FALLING_STAR_RADIUS:
			return "Star in flight"
	if minf(exposed_left,boss.mark) > game.FALLING_STAR_FLIGHT and cast_blocker(2).is_empty():
		return "[%s] Shatter the mark"%active_bindings[2]
	return "Gaze interrupted"

func draw_cast_frame(edge: Color) -> void:
	var frame := PackedVector2Array([Vector2(-122,76),Vector2(-115,69),Vector2(112,69),Vector2(122,79),Vector2(122,117),Vector2(115,124),Vector2(-114,124),Vector2(-122,116)])
	draw_colored_polygon(frame,Color("#0c151bea"))
	draw_polyline(frame+PackedVector2Array([frame[0]]),edge,1.,true)

func draw_rime_cast() -> void:
	var casting: bool = rime_card.state == "breath"
	var grounded: bool = rime_card.state == "grounded"
	var frost := Color("#bed4e0")
	var tint := Color("#d8b8a0") if casting else frost
	draw_cast_frame(Color("#79858bbd"))
	# The two plates pull away from the core when the throat opens.
	var core := Vector2(-105,85)
	var gap := 2. if casting else 5.
	for side in [-1.,1.]:
		var shoulder := core + Vector2(side*gap,0.)
		var plate := PackedVector2Array([shoulder+Vector2(side*1.,-8.), shoulder+Vector2(side*5.,-5.),
				shoulder+Vector2(side*4.,1.), shoulder+Vector2(-side,6.)])
		draw_colored_polygon(plate, Color("#374651"))
		draw_polyline(plate, tint, 1.15, true)
	if grounded:
		draw_polyline(PackedVector2Array([core+Vector2(3,-9),core+Vector2(-2,0),core+Vector2(2,0),core+Vector2(-3,9)]), IVORY, 1.7, true)
	else:
		rhomb(core, 1.5 if casting else 3.2, 4.5 if casting else 6.0, tint)
	draw_timed_callout(rime_card, tint, grounded)

func draw_bell_cast() -> void:
	var reflected: bool = bell_card.state == "open"
	var tint := Color("#b5d7df") if reflected else Color("#d2b88e")
	draw_cast_frame(Color("#807866bd"))
	var bell := PackedVector2Array([Vector2(-113,90),Vector2(-111,87),Vector2(-110,81),
			Vector2(-108,78),Vector2(-105,77),Vector2(-102,79),Vector2(-101,82),Vector2(-100,87),Vector2(-98,90)])
	draw_colored_polygon(bell, Color("#455056"))
	draw_polyline(bell,tint,1.3,true)
	draw_line(bell[0],bell[-1],tint,1.2,true)
	draw_circle(Vector2(-105.5,91.5),1.6,tint,true,-1,true)
	if reflected:
		draw_arc(Vector2(-105.5,85),10.5,-.65,.65,9,tint,1.15,true)
		draw_arc(Vector2(-105.5,85),10.5,PI-.65,PI+.65,9,tint,1.15,true)
	draw_timed_callout(bell_card,tint,false)

func draw_watchfire_cast() -> void:
	var frost := Color("#b5cedc")
	var ember := Color("#e6bc89")
	draw_cast_frame(Color("#818584bd"))
	var rim := PackedVector2Array([Vector2(-114,85),Vector2(-110,90),Vector2(-102,90),Vector2(-98,85)])
	draw_colored_polygon(rim, Color("#4b4d50"))
	draw_polyline(rim, frost, 1.3, true)
	draw_line(Vector2(-106,90),Vector2(-106,93),BRASS,1.3,true)
	draw_line(Vector2(-110,93),Vector2(-102,93),BRASS,1.3,true)
	var flame := PackedVector2Array([Vector2(-110,84),Vector2(-109,80),Vector2(-107,81),Vector2(-104,73),Vector2(-103,80),Vector2(-101,79),Vector2(-102,84)])
	draw_colored_polygon(flame, ember)
	draw_timed_callout(watchfire_card, ember if watchfire_card.state == "charged" else frost)

func draw_timed_callout(card: Dictionary, tint: Color, hide_timer := false) -> void:
	var title_size := 15 if card.state == "open" else 16
	lettering(title_font,Vector2(-89,90),200. if hide_timer else 169.,card.title,title_size,IVORY)
	if not hide_timer:
		lettering(body_font,Vector2(80,90),31.,"%.1f s" % (ceilf(card.seconds*10.)/10.),15,tint,HORIZONTAL_ALIGNMENT_RIGHT)
	var rail := Rect2(-109,98,220,4)
	draw_rect(rail.grow(1.),Color("#526069"))
	draw_rect(rail,SHADE)
	var fill := Rect2(rail.position,Vector2(rail.size.x*card.progress,rail.size.y))
	draw_rect(fill,tint.darkened(.28))
	draw_line(fill.position, Vector2(fill.end.x,fill.position.y), tint, 1.)
	var hint_size:=16
	while hint_size>13 and body_font.get_string_size(card.hint,HORIZONTAL_ALIGNMENT_LEFT,-1,hint_size).x>220.:
		hint_size-=1
	lettering(body_font,Vector2(-109,119),220.,card.hint,hint_size,IVORY if card.actionable else tint,HORIZONTAL_ALIGNMENT_CENTER)

func draw_pearl_cast(exposed_left: float):
	var exposed := exposed_left > 0.
	var opened: bool = exposed or active_tell.get("open",false)
	var metal := Color("#b09a76")
	var sea := Color("#a3cbc8")
	var tint := sea if opened else metal
	draw_cast_frame(Color("#817b68bd"))
	# This lens shares its cast state with the 3D lids and bound spell.
	var lens_center := Vector2(-103,86)
	draw_arc(lens_center,9.,0.,TAU,32,tint.darkened(.24),1.2,true)
	var height := 4.7 if opened else 1.2
	var lens := PackedVector2Array([lens_center+Vector2(-7,0),lens_center+Vector2(-3,-height),lens_center+Vector2(3,-height),lens_center+Vector2(7,0),lens_center+Vector2(3,height),lens_center+Vector2(-3,height)])
	draw_polyline(lens+PackedVector2Array([lens[0]]),tint,1.3,true)
	if opened:
		draw_circle(lens_center,1.7,tint)
	var label := "Exposed Iris" if exposed else "Pearl Gaze"
	var seconds:float = exposed_left if exposed else active_tell.left
	lettering(title_font,Vector2(-84,90),144.,label,16,IVORY)
	lettering(body_font,Vector2(62,90),49.,"%.1f s" % (ceilf(seconds*10.)/10.),16,tint,HORIZONTAL_ALIGNMENT_RIGHT)
	var rail := Rect2(-109,98,220,4)
	draw_rect(rail.grow(1.),Color("#4b5051"))
	draw_rect(rail,SHADE)
	var progress:float = seconds/game.GAZE_EXPOSED_TIME if exposed else 1.-seconds/game.GAZE_TIME
	draw_rect(Rect2(rail.position,Vector2(rail.size.x*clampf(progress,0.,1.),4)),tint.darkened(.25))
	if not exposed:
		var latch:float = rail.position.x+rail.size.x*game.GAZE_OPEN_TIME_START/game.GAZE_TIME
		draw_line(Vector2(latch,95),Vector2(latch,104),IVORY,1.)
	var hint = "Iris sealed"
	if exposed:
		hint = pearl_followup(exposed_left)
	elif opened:
		hint = "[%s] Interrupt"%active_bindings[1] if spells[1].opportunity else "Leave the circle"
	lettering(body_font,Vector2(-109,119),220.,hint,15,sea if opened else SILVER,HORIZONTAL_ALIGNMENT_CENTER)

class SpellKey extends BaseButton:
	var lettering: Font
	var figures: Font
	var art: Texture2D
	var region: Rect2
	var binding: String
	var primary = true
	var seconds = 0.
	var fraction = 0.
	var depth:=0.
	var unavailable = false
	var charge = -1
	var count = -1
	var opportunity := false
	var school_tint := Color.WHITE
	var starfall_state: StringName = &""
	var starfall_count := 0

	func _get_tooltip(_at_position: Vector2) -> String:
		# The combat overlay presents this button's live detail card.
		return ""

	func set_opportunity(on: bool):
		if opportunity != on:
			opportunity = on
			queue_redraw()

	func set_school_tint(tint: Color) -> void:
		if tint != school_tint:
			school_tint = tint
			queue_redraw()

	func set_starfall(next_state: StringName, eligible: int) -> void:
		if starfall_state == next_state and starfall_count == eligible: return
		starfall_state = next_state
		starfall_count = eligible
		queue_redraw()

	func _ready():
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func update_state(left: float, duration: float, locked: bool, energy: int, charges: int, inset:=0.):
		var next = clampf(left/duration,0.,1.) if duration > 0. else 0.
		if seconds != left or fraction != next or unavailable != locked or charge != energy or count != charges or depth != inset:
			depth = inset
			seconds = left
			fraction = next
			unavailable = locked
			charge = energy
			count = charges
			queue_redraw()

	func centered(font: Font, y: float, caption: String, font_size: int, tint: Color):
		draw_string_outline(font,Vector2(0,y),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,font_size,2,SHADE)
		draw_string(font,Vector2(0,y),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,font_size,tint)

	func starfall_badge_rect() -> Rect2:
		return Rect2(size.x-37.,size.x-17.,34.,14.)

	func draw_starfall() -> void:
		var box := starfall_badge_rect()
		var p := box.position
		var end := box.end
		var metal := Color("#b5d7dc")
		if starfall_state in [&"late",&"blocked"]: metal = Color("#99a6ae")
		elif starfall_state == &"spent": metal = Color("#c2bba4")
		var cut := PackedVector2Array([p+Vector2(5,0),Vector2(end.x,p.y),end,
			Vector2(p.x,end.y),p+Vector2(0,5)])
		draw_colored_polygon(cut,Color("#0c1a24f5"))
		draw_polyline(cut+PackedVector2Array([cut[0]]),metal.darkened(.37),1.,true)
		var s := p+Vector2(9,7)
		match starfall_state:
			&"flight":
				# The descending streak replaces the standing crystal while the star travels.
				draw_line(s+Vector2(-4,-5),s+Vector2(1,2),metal,1.5,true)
				draw_line(s+Vector2(0,-5),s+Vector2(4,1),metal,1.,true)
				draw_colored_polygon(PackedVector2Array([s+Vector2(1,-1),s+Vector2(5,2),
					s+Vector2(4,5),s+Vector2(0,3)]),metal)
			&"spent":
				draw_polyline(PackedVector2Array([s+Vector2(-2,-4),s+Vector2(-5,0),s+Vector2(-2,3)]),metal,1.5,true)
				draw_polyline(PackedVector2Array([s+Vector2(2,-3),s+Vector2(5,0),s+Vector2(2,4)]),metal,1.5,true)
			_:
				var stone := PackedVector2Array([s+Vector2(0,-5),s+Vector2(4,0),
					s+Vector2(0,5),s+Vector2(-4,0),s+Vector2(0,-5)])
				draw_polyline(stone,metal,1.45,true)
				if starfall_state == &"ready": draw_line(s+Vector2(0,-3),s+Vector2(0,3),metal,1.6,true)
				elif starfall_state == &"blocked": draw_line(s+Vector2(-5,0),s+Vector2(5,0),metal,1.5,true)
				else: draw_line(s+Vector2(-5,4),s+Vector2(5,-4),metal,1.35,true)
		draw_string(figures,p+Vector2(16,12.),str(starfall_count),HORIZONTAL_ALIGNMENT_CENTER,15.,15,IVORY)

	func _draw():
		if lettering == null or art == null:return
		var w = size.x
		var over := is_hovered() or button_pressed
		var edge := Enamel.FOAM if opportunity or over else Color("#556b68") if unavailable else BRASS
		var image_rect = Rect2(3,3,w-6,w-6)
		draw_rect(image_rect.grow(2.),Color("#071219ea"))
		draw_texture_rect_region(art,SpellArt.pressed_face(image_rect,depth),region,Color("#829198") if unavailable else Color.WHITE)
		if seconds > .01:SpellArt.recharge(self,image_rect,fraction)
		SpellArt.pearl(self,image_rect,depth)
		SpellArt.bezel(self,image_rect.grow(2.),over,unavailable or seconds>.01,opportunity)
		if seconds > .01:
			centered(figures,w*.5+7., "%.1f" % (ceilf(seconds*10.)/10.),19 if primary else 16,IVORY)
		elif charge >= 0 and charge < 100:
			draw_rect(Rect2(3,w*.5-10,w-6,20),Color("#0b1119bb"))
			centered(figures,w*.5+5.,str(charge)+"%",15,IVORY)
		if charge >= 0 and charge < 100:
			draw_rect(Rect2(3,w-5,w-6,2.),SHADE)
			draw_rect(Rect2(3,w-5,(w-6)*charge/100.,2.),Color("#afc3cf"))
		if count >= 0:
			draw_rect(Rect2(w-17,w-18,14,15),Color("#0c1016d9"))
			draw_string(figures,Vector2(w-17,w-5),str(count),HORIZONTAL_ALIGNMENT_CENTER,14.,14,IVORY)
		if not starfall_state.is_empty(): draw_starfall()
		var cap_width:=maxf(w*.52,figures.get_string_size(binding,HORIZONTAL_ALIGNMENT_CENTER,-1,16 if primary else 13).x+7.)
		Enamel.plate(self,Rect2((w-cap_width)*.5,w-2.,cap_width,19. if primary else 17.),Enamel.PETROL if not over else Enamel.JADE,SHADE,edge,4.)
		centered(figures,w+13.,binding,16 if primary else 13,edge if over or opportunity else IVORY if school_tint == Color.WHITE else school_tint)
