extends SceneTree
# A local combat screen test with no writes to the normal player profile.
var g
var hud
var frames
var failures:=[]
var checks:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func restore():
	g.hp=g.armour
	g.mana=100.
	g.charge=100.
	g.cooldowns.fill(0.)
	g.heal_slot=-2
	g.schools.paths.reset()
	for ally in g.companions:ally.hp=ally.max_hp

# Only measure updating controls on the CPU, not fight simulation or frames per second.
func sample(kind:String,phase:int):
	restore()
	frames.refresh()
	var us:Array[int]=[]
	for i in 220:
		var actor:Dictionary=g.companions[(i/8)%g.companions.size()]
		match kind:
			"idle":pass
			"mana":g.mana=91+i%9
			"single":actor.hp=actor.max_hp*(.72+.003*(i%8))
			"raid":
				g.mana=81+i%19
				g.heal_slot=-1+(i/15)%40
				g.cooldowns[2]=float(i%90)/60.
				for j in 3:
					var a:Dictionary=g.companions[(j*11+i/4)%39]
					a.hp=a.max_hp*(.39+.015*(i%32))
		var t:=Time.get_ticks_usec()
		frames.refresh()
		if i>=20:us.append(Time.get_ticks_usec()-t)
	us.sort()
	print("RAID_UI ",phase," ",kind," median_us=",us[100]," p90_us=",us[180])

func readings():
	var last:Dictionary=g.companions.back()
	for path in 6:
		g.schools.select_path(path)
		restore()
		hud.refresh_tooltips()
		hud.refresh()
		for i in [0,1,2,4]:
			var detail:Dictionary=hud.spell_detail(i)
			expect(not detail.ready and "No wounds" in detail.state,"no patient "+str(i+1))
			expect(hud.spells[i].unavailable,"no patient tint "+str(i+1))
		expect(hud.spell_detail(3).ready and not hud.spells[3].unavailable,"party ward stays usable")
		g.request_mend(last.slot)
		g.companions[0].hp=g.companions[0].max_hp*.33
		hud.refresh()
		expect(not hud.spell_detail(1).ready and "full health" in hud.spell_detail(1).state,"pinned full")
		expect(hud.spells[1].unavailable,"pinned tint")
		expect(hud.spell_detail(0).ready and hud.spell_detail(2).ready and hud.spell_detail(4).ready,"basic and party triage")
		var pin=frames.mend_button(last.slot)
		expect(not pin.disabled and pin.selected_for_heal and "Auto" in pin.details.description and not "Press 2 to heal" in pin.details.description,"full portrait allows returning to auto")
		expect(not g.schools.cast(2) and g.mana==100. and g.cooldowns[2]==0.,"no false cast")
		g.cooldowns[2]=.12
		expect("Ready in" in hud.spell_detail(1).state,"cooldown first")
		g.cooldowns[2]=0.
		g.mana=0.
		expect("mana" in hud.spell_detail(1).state,"cost first")
		g.mana=100.
		last.hp=last.max_hp*.21
		hud.refresh()
		expect(hud.spell_detail(1).ready and not hud.spells[1].unavailable,"injury enables pinned healing immediately")
		var hp:float=last.hp
		expect(g.schools.cast(2) and last.hp>hp,"cast succeeds")
		g.cooldowns[2]=0.
		last.hp=0.
		hud.refresh()
		expect(hud.spell_detail(1).ready and not hud.spells[1].unavailable,"fallen pin falls back to triage")
		hp=g.companions[0].hp
		expect(g.schools.cast(2) and g.companions[0].hp>hp and g.heal_slot==-2,"fallback actually heals")
		restore()
		g.charge=40.
		expect("Charging" in hud.spell_detail(4).state,"charge first")
		g.magic.clear()
		await process_frame

func actual()->Array:
	var rows:=[]
	for b in frames._mend_buttons:
		rows.append([b.visible,b.disabled,b.selected_for_heal,b.incoming,b.incoming_amount,b.requested,b.casting_progress,b.look_index,b.following,b.accessibility_name,b.accessibility_description,b.details.duplicate()])
	for b in frames._group_buttons:rows.append([b.visible,b.disabled,b.tooltip_text])
	return rows

func equivalent(label:String):
	frames.refresh()
	var before:=actual()
	# Drop all per-portrait memoization and rebuild using this same instant.
	# Any missing invalidation now shows up as a change in a visible reading.
	frames._portrait_context.clear()
	for b in frames._mend_buttons:b._reading=[]
	frames.refresh()
	var after:=actual()
	for i in before.size():expect(before[i]==after[i],"stale "+label+" "+str(i))

func changes():
	restore()
	equivalent("all healthy")
	# Isolate damage warnings without changing health, both on the same
	# portrait and as the last member crosses into shelter.
	var far:Dictionary=g.companions.back()
	var point:Vector3=far.node.position
	var boss:Dictionary=g.boss_actor()
	var harrow=boss.get("harrow")
	var prior:int=g.watchfire.active_index
	var prior_mode:String=g.watchfire.mode
	boss.harrow=true
	g.watchfire.active_index=0
	g.watchfire.mode="warning"
	var ring:Vector3=g.watchfire.CENTERS[0]
	far.node.position=ring+Vector3(10,0,0)
	var gaze:={"kind":"pearl_gaze","left":1.,"e":boss,"pos":far.node.position}
	g.hazards.append(gaze)
	equivalent("gaze and frost")
	var card=frames.mend_button(38)
	expect("Whiteout" in card.details.description and "Pearl Gaze" in card.details.description,"two simultaneous warnings")
	far.node.position=ring
	gaze.pos=ring
	equivalent("only gaze")
	expect("Whiteout" not in card.details.description and "Pearl Gaze" in card.details.description,"entering shelter")
	gaze.left=0.
	equivalent("safe again")
	expect("Pearl Gaze" not in card.details.description,"end gaze")
	g.hazards.erase(gaze)
	far.node.position=point
	g.watchfire.mode=prior_mode
	g.watchfire.active_index=prior
	if harrow==null:boss.erase("harrow")
	else:boss.harrow=harrow
	equivalent("end warning")
	# Group I includes the player. Group VIII reaches the final two bits.
	for i in [-1,0,3,4,18,19,30,31,32,37,38]:
		if i<0:g.hp=g.armour*.5
		else:g.companions[i].hp=g.companions[i].max_hp*.5
		equivalent("wound "+str(i))
		g.heal_slot=i
		equivalent("pin "+str(i))
		expect(frames.mend_button(i).selected_for_heal,"pin selection")
		g.crew.revived.clear()
		g.crew.revived[i]=1.
		equivalent("revive "+str(i))
		expect("used" in frames.mend_button(i).details.effects,"revive credit")
	# The portrait and belt use the same keyboard or controller bindings.
	for controller in [1,2,0]:
		g.harbor_pad.using_pad=controller!=0
		g.harbor_pad._sony=controller==2
		hud.refresh()
		equivalent("control "+str(controller))
		var key:String=hud.spells[1].binding
		expect("["+key+"]" in frames.mend_button(38).details.description and "Press "+key in frames.mend_button(38).details.description,"direct binding")
	g.cooldowns[2]=.57
	equivalent("cooldown")
	for left in [.47,.43,.3,.04,0.]:
		g.cooldowns[2]=left
		equivalent("timer "+str(left))
		for target in [-1,0,38]:
			var button=frames.mend_button(target)
			var expected:String=g.spell_blocker(2)
			expect(("Ready in" in button.details.description)==(left>0.),"timer visibility")
			if expected.is_empty():
				expect(not "Ready in" in button.tooltip_text and not "Ready in" in button.accessibility_description,"no delay after cooldown")
			else:
				expect(expected in button.tooltip_text and expected in button.accessibility_description,"timer refresh %s %s [%s] [%s]"%[left,target,expected,button.accessibility_description])
	g.mana=2.
	equivalent("cost")
	g.mana=100.
	g.heal_slot=-2
	g.crew.revived.clear()
	g.schools.choose(3)
	equivalent("caster")
	var aid=g.mending
	var caster:Dictionary=g.companions[1]
	var end:Dictionary=g.companions[38]
	caster.healing_path=2
	equivalent("holy")
	aid.requested_slot=38
	equivalent("order")
	aid.target_slot=38
	aid.requested_slot=-2
	for tick in 48:
		aid.remaining=aid.DURATION*(1.-tick/48.)
		if tick==20:end.hp=end.max_hp*.24
		if tick==24:end.tag="Selkie"
		equivalent("cast "+str(tick))
		expect(absf(frames.mend_button(1).casting_progress-tick/48.)<.0001,"cast progress")
		if tick>=24:expect("Selkie" in frames.mend_button(1).details.description,"new patient name")
	aid.target_slot=-2
	caster.hp=0.
	equivalent("mender down")
	expect(frames.mend_button(38).disabled,"no mender")
	caster.hp=caster.max_hp
	equivalent("mender back")
	expect(not frames.mend_button(38).disabled,"can request again")
	end.calling="Keeper"
	equivalent("calling")
	expect("Keeper" in frames.mend_button(38).details.description,"new calling")
	g.hp=0.
	equivalent("spectating")
	g.crew.observed=38
	equivalent("watch")
	g.hp=g.armour
	g.schools.choose(6)
	equivalent("back in play")
	frames.set_layout_preview(true)
	equivalent("layout")
	frames.set_layout_preview(false)
	equivalent("play")
	frames.set_layout_preview(true)
	frames.set_layout_preview(false)
	frames.refresh()
	expect(frames.mend_button(38).visible and frames._group_buttons[7].visible,"rapid layout toggle retains group VIII")
	equivalent("fast layout toggle")

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.profile.school=6
	g.profile.aspect=0
	g.profile.healing_path=0
	g.profile.nacrewing=false
	g.join(14,false,true)
	await process_frame
	if g.companions.size()!=39:g.end_session(1);return
	hud=g.hud.fight_hud
	frames=hud.party_frames
	hud.refresh_tooltips()
	hud.refresh()
	for phase in 3:
		for kind in ["idle","mana","single","raid"]:sample(kind,phase)
		await process_frame
	await readings()
	changes()
	print("READINESS checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
