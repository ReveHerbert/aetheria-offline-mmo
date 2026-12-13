extends Control

# This instrument lives inside the edited action bar. It never accepts a
# click and never changes the target, consumes a mark or advances a timer.
const Enamel=preload("res://code/mariner_ui.gd")
const Schools=preload("res://code/wizard_schools.gd")
const PAPER=Enamel.IVORY
const RIM=Enamel.BRASS
const GOLD=Enamel.LIGHT
var words:Font
var binding:=""
var caption:=""
var duration:=""
var charge:=0
var fraction:=0.
var tint:=Color.WHITE
var type_size:=17

func _init():
	name="SpellReadout"
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()

func refresh(hud,window:Vector2):
	var g=hud.game
	visible=not (hud.layout_preview or (hud.barrier_notice.visible and not hud.barriers_aside) or g.town or g.hp<=0. or g.end_clock>0. or g.run_finished or g.hud.page!="")
	if not visible:return
	words=hud.body_font
	var school:int=g.profile.school
	var aspect:int=g.schools.aspect_for(school)
	tint=Schools.aspect_color(school,aspect)
	charge=clampi(floori(g.charge),0,100)
	var old:=caption
	var space:=available()
	caption=""
	binding=""
	duration=""
	fraction=0.
	if g.profile.get("nacrewing",false):
		var active:Dictionary=g.nacre_spells.readout()
		if not active.is_empty():
			caption=active.label
			_timer(active.left,active.span)
	elif school==Schools.HEALER:
		_healer(hud)
	elif school==Schools.ARCANE and aspect==0 and not hud.starfall_card.is_empty():
		_star(hud)
	elif window.x>0. or (g.schools.echo_ready() and g.enemies.any(func(e):return e.hp>0.)):
		_burst(hud,window,aspect)
	elif g.schools.ward>g.clock:
		_ward(g,aspect)
	elif aspect==Schools.REAPER and charge==100:
		var low:=0
		for enemy in g.enemies:
			if enemy.hp>0. and enemy.hp<enemy.max_hp*.35:low+=1
		if low>0:
			caption="Last Crossing   ·   %d below 35%%"%low
			_show_key(hud,5)
	if caption.is_empty() and school==2 and aspect==0:
		# Forked Sky hits a disc. It is not Arcane's sequential chain.
		var target:Dictionary=g.spell_target(4,g.selected_enemy)
		if not target.is_empty() and g.spell_blocker(4).is_empty():
			var hits:=0
			for enemy in g.enemies:
				if enemy.hp>0. and enemy.node.position.distance_to(target.node.position)<=Schools.FORK_REACH:hits+=1
			caption="Forked Sky   ·   %d in reach"%hits
			_show_key(hud,4)
	if caption.is_empty():
		caption=hud.spell_facts[4].title
		if charge==100 and (school!=Schools.ARCANE or aspect!=0 or g.dragon_pass.is_empty()) and g.enemies.any(func(e):return e.hp>0.):
			_show_key(hud,5)
			if not binding.is_empty():caption+="   ·   Ready"
	# Only measure when the phrase changes. Timers have a separate column.
	if caption!=old or space!=available():
		type_size=17
		while type_size>14 and width_at(type_size)>available():type_size-=1
	var summary:="%s   %s   %s   ·   Charge %d%%"%[binding,caption,duration,charge]
	if accessibility_name!=summary:accessibility_name=summary
	queue_redraw()

func available()->float:
	if duration.begins_with("Ward"):return 174.
	return 205. if not duration.is_empty() else 253.

func width_at(px:int)->float:
	return words.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func _show_key(hud,slot:int):
	if hud.game.spell_blocker(slot).is_empty():binding=hud.active_bindings[slot-1]

func _timer(left:float,span:float,flight:=false):
	# A safe cast window rounds down. A time until impact rounds up.
	var tenths:=ceili(left*10.) if flight else floori(left*10.)
	duration="%.1f s"%(tenths*.1) if tenths>0 else "<0.1 s"
	fraction=clampf(left/span,0.,1.)

func _ward(g,aspect:int):
	var left:float=g.schools.ward-g.clock
	caption="Party ward" if g.schools.shield_group else "Ice ward"
	var reduction:=Schools.PARTY_WARD if g.schools.shield_group else Schools.SOLO_WARD
	caption+="   ·   −%d%%"%roundi(100.*(1.-reduction))
	_timer(left,6. if aspect==2 else 3.8 if g.profile.school==1 else 3.)

func _healer(hud):
	var g=hud.game
	var patient:int=g.heal_slot
	var auto:bool=patient< -1 or g.mending.health_fraction(g,patient)<=0.
	if auto:patient=g.schools.patient()
	if patient< -1:
		if g.schools.ward>g.clock:_ward(g,0)
		else:caption="Party at full health"
		return
	var tag:String="Self" if patient==-1 else g.companions[patient].tag
	var ratio:float=g.mending.health_fraction(g,patient)
	var path:int=g.profile.healing_path
	caption=("Auto   " if auto else "")+tag
	if ratio>=1.:
		caption+="   ·   Full"
		if g.schools.ward>g.clock:_ward_clock(g)
		return
	caption+="   %d%%"%hud.PartyFrames.health_percentage(ratio)
	_show_key(hud,2)
	match path:
		1,5:
			var pulses:int=g.schools.paths.pulses_left(patient)
			if pulses:caption+="   ·   +%d pulses"%pulses if pulses>1 else "   ·   +1 pulse"
		2:
			if ratio<.5:caption+="   ·   +33%"
		3:caption+="   ·   Echo"
		4:caption+="   ·   %d/3 buds"%g.schools.paths.buds(patient)
	if g.schools.ward>g.clock:_ward_clock(g)

func _ward_clock(g):
	_timer(g.schools.ward-g.clock,3.)
	# Keep the selected patient visible even when the last heal topped them off.
	caption=caption.replace("   "," ").replace(" buds","").replace(" pulses","").replace(" pulse","")
	duration="Ward "+duration

func _star(hud):
	var card:Dictionary=hud.starfall_card
	var g=hud.game
	match card.state:
		"flight":
			caption="Falling Star   ·   %d marked"%card.eligible
			_timer(card.remaining,g.FALLING_STAR_FLIGHT,true)
		"spent":caption="Shattered   ·   %d"%card.marked
		"late":caption="Marks fade before impact"
		_:
			caption="Shatter   ·   %d marked"%card.eligible
			if card.state=="ready":_show_key(hud,3)
			_timer(card.remaining,g.FROSTBIND_MARK_TIME-g.FALLING_STAR_FLIGHT)

func _burst(hud,window:Vector2,aspect:int):
	var g=hud.game
	var count:=int(window.x)
	var echo:bool=g.schools.echo_ready()
	var power:float=g.schools.burst_multiplier() if count else 1.
	var left:=window.y
	var span:=Schools.RESONANCE_TIME
	_show_key(hud,3)
	if echo:
		var seconds:float=g.schools.echo_until-g.clock
		if not count or seconds<=left:
			left=seconds
			span=Schools.ECHO_DURATION
		power*=Schools.ECHO_DAMAGE
		if binding.is_empty():
			_show_key(hud,5)
			if not binding.is_empty():
				# Night Parade consumes only the echo, never the seals.
				count=0
				power=Schools.ECHO_DAMAGE
				left=seconds
				span=Schools.ECHO_DURATION
		caption="Afterimage" if not count else "Echo + %d sealed"%count
	else:
		caption="%s   %d"%[g.schools.mark_label(g.profile.school),count]
	_timer(left,span)
	caption+="   ·   %s×"%str(power).trim_suffix(".0")
	if aspect==Schools.REAPER and g.hp<g.armour and not binding.is_empty():
		var amount:float=g.schools.personal_healing(g.schools.soul_restore(count))
		caption+="   +%d HP"%floori(minf(g.armour-g.hp,amount))

func _draw():
	if not words:return
	var ink:=Color("#031411ed")
	var shade:=Color(ink,.03)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(43,0),Vector2(43,30),Vector2(0,30)]),PackedColorArray([shade,ink,ink,shade]))
	draw_rect(Rect2(43,0,320,30),ink)
	draw_polygon(PackedVector2Array([Vector2(363,0),Vector2(402,0),Vector2(402,30),Vector2(363,30)]),PackedColorArray([ink,shade,shade,ink]))
	draw_line(Vector2(24,29),Vector2(378,29),Color("#aa925b91"),1.)
	var pen:=tint.lerp(PAPER,.17)
	if binding.is_empty():Enamel.rose(self,Vector2(26.,15.),10.)
	else:
		draw_line(Vector2(46,8),Vector2(46,22),Color(GOLD,.62),1.)
		draw_string(words,Vector2(8,20),binding,HORIZONTAL_ALIGNMENT_CENTER,39.,15,PAPER)
	draw_string(words,Vector2(54,20),caption,HORIZONTAL_ALIGNMENT_LEFT,available(),type_size,PAPER)
	if not duration.is_empty():
		draw_string(words,Vector2(225,20),duration,HORIZONTAL_ALIGNMENT_RIGHT,85.,14 if duration.begins_with("Ward") else 15,pen)
		draw_line(Vector2(54,26),Vector2(310,26),Color("#465151"),1.)
		draw_line(Vector2(54,26),Vector2(54.+256.*fraction,26),pen,2.)
	var vessel:=Vector2(320,15)
	Enamel.gem(self,vessel,5.,GOLD if charge==100 else tint)
	draw_string(words,Vector2(329,20),"%d%%"%charge,HORIZONTAL_ALIGNMENT_CENTER,61.,16,GOLD)
	draw_line(Vector2(331,25),Vector2(387,25),Color("#554631"),1.)
	if charge:draw_line(Vector2(331,25),Vector2(331.+.56*charge,25),GOLD,2.)
