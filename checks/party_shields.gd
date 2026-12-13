extends SceneTree
# Simulated wounds and equipment, real casts, clock and HUD. Can also
# run against the previous offline package to reproduce the conflict.
var g
var hud
var frames
var failures:=0
var checks:=0
var first:={}
var max_width:=0.
var max_tip:=0.

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var path:=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or not path.begins_with(home+"/") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,what:String):
	checks+=1
	if ok:return
	if not first.has(what):print("FAIL ",what)
	first[what]=int(first.get(what,0))+1
	failures+=1

func show_ward(hero:String):
	g.hud.refresh(.1)
	var rail=hud.readout
	var label:Label=hud.barrier_notice
	var message=rail.caption
	expect(label.visible,"surviving shield")
	expect(rail.visible and hero in message,"target or power retained "+hero)
	expect(not label.get_rect().intersects(rail.get_rect()),"separate readouts")
	expect(hud.belt.get_rect().size.x>=label.get_rect().end.x and label.position.y>=0.,"label inside bar")
	expect(label.mouse_filter==Control.MOUSE_FILTER_IGNORE,"pass-through")
	if rail.visible:expect(rail.width_at(rail.type_size)<=rail.available(),"patient fits")
	var width:float=hud.body_font.get_string_size(label.text,0,-1,label.get_theme_font_size("font_size")).x
	max_width=maxf(width,max_width)
	expect(width+6.<=label.size.x,"no cropped shield text")
	for button in hud.spells:expect(not label.get_rect().intersects(button.get_rect()),"no spell covered")

func portrait(slot:int,amount:int):
	var btn=frames.mend_button(slot)
	var detail:String=btn.details.get("effects","")
	var phrasing:="Absorbs %d damage"%amount
	if amount>0:
		expect(phrasing in detail,"shield on portrait")
		expect(phrasing in btn.accessibility_description,"spoken shield")
		expect(phrasing in btn.tooltip_text,"shield in keyboard tooltip")
	else:
		expect(not "Absorbs " in detail and not "Absorbs " in btn.accessibility_description,"no stale shield")
	expect("Auto-revive" in detail,"revive retained")
	frames.mend_tip.display(btn.details,frames.Portraits.ATLAS,frames.Portraits.region(btn.look_index))
	max_tip=maxf(max_tip,frames.mend_tip.size.y)
	expect(frames.mend_tip.size.y<410.,"tip height")

func reset_field():
	g.powers.reset()
	g.hp=g.armour
	g.mana=100.
	g.cooldowns.fill(0.)
	g.schools.paths.reset()
	for ally in g.companions:ally.hp=ally.max_hp

func run_party(size:int):
	g.direct_mode=true
	expect(g.schools.choose(6,0),"equip healer")
	g.join(14 if size>5 else 0,false,size==40)
	await process_frame
	expect(g.companions.size()==size-1,"party count")
	hud=g.hud.fight_hud
	frames=hud.party_frames
	var last:Dictionary=g.companions.back()
	var xp:int=g.season.xp
	for path in 6:
		reset_field()
		expect(g.schools.select_path(path),"healing path")
		if g.heal_slot!=last.slot:g.request_mend(last.slot)
		last.hp=last.max_hp*.05
		expect(g.schools.cast(4),"ward cast")
		expect(g.powers.barrier(-1)==100.,"chest proc")
		for scale in 3:
			g.hud.set_combat_scale(scale)
			show_ward(last.tag)
			expect("Ward" in hud.readout.duration,"party ward clock")
			expect("100" in hud.barrier_notice.text,"self amount in the belt")
			portrait(-1,100)
			portrait(last.slot,0)
		await process_frame
		var hp:float=last.hp
		expect(g.schools.cast(2) and last.hp>hp and g.heal_slot==last.slot,"direct heal without retarget")
		g.powers._protect(g,last.slot,170.,4.)
		show_ward(last.tag)
		expect("170" in hud.barrier_notice.accessibility_name,"separate spoken values")
		portrait(last.slot,170)
		expect(g.powers.absorb(g,last.slot,60.5)==0.,"fractional absorption")
		show_ward(last.tag)
		portrait(last.slot,110)
		expect(is_equal_approx(g.powers.absorb(g,last.slot,120.),10.5),"exact spill")
		show_ward(last.tag)
		portrait(last.slot,0)
		# An unchanged shield survives changing the school, its label moves.
		expect(g.schools.choose(3),"switch to arcane")
		g.hud.refresh(.1)
		expect(not hud.readout.visible and hud.barrier_notice.visible,"normal notice")
		expect(g.schools.choose(6,path),"switch back")
		g.request_mend(last.slot)
		show_ward(last.tag)
		g.clock+=4.2
		g.powers.advance(g,0.)
		g.hud.refresh(.1)
		expect(not hud.barrier_notice.visible and hud.readout.visible,"expired")
		portrait(-1,0)
		g.magic.clear()
		await process_frame
	reset_field()
	g.arena.choosing=true
	expect(g.set_nacrewing(true,0,false,true),"equip wyvern")
	g.arena.choosing=false
	last.hp=last.max_hp*.1
	expect(g.nacre_spells.pve(g,4),"reliquary")
	show_ward(last.tag)
	expect(hud.readout.duration=="2.0 s","reliquary clock")
	g.nacre_spells.tick_pve(g,.53)
	show_ward(last.tag)
	expect(hud.readout.duration=="1.4 s","reliquary countdown")
	g.nacre_spells.reset()
	for a in g.companions:g.powers._protect(g,a.slot,180.,4.)
	show_ward("The Pale Accord")
	await process_frame
	expect(hud.barrier_notice.text=="%d shielded"%size,"crowded roster summary")
	for a in g.companions:portrait(a.slot,180)
	last.hp=0.
	show_ward("The Pale Accord")
	expect(hud.barrier_notice.text=="%d shielded"%(size-1),"fallen excluded")
	portrait(last.slot,0)
	last.hp=last.max_hp
	show_ward("The Pale Accord")
	portrait(last.slot,180)
	g.schools.choose(3)
	g.hud.refresh(.1)
	expect(hud.barrier_notice.text=="%d shielded"%size and not hud.readout.visible,"unclipped central notice")
	expect(g.season.xp==xp,"no reward change")
	g.city()
	await process_frame
	print("SHIELDS size=",size," checks=",checks," errors=",failures," max_width=",max_width," tip=",max_tip)

func _start():
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.season.opened=1<<7
	g.season.equipped=1<<7
	for n in [5,20,40]:await run_party(n)
	expect(not FileAccess.file_exists("user://lysmer.cfg") and not FileAccess.file_exists("user://free-flight.cfg"),"no profile written")
	print("SHIELDS checks=",checks," errors=",failures," categories=",first)
	g.end_session(0 if failures==0 else 1)
