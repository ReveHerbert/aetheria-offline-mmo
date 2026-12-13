extends SceneTree
# Drive the actual viewport, including the instant a spectator becomes
# playable again. No ordinary profile can be opened by this test.
var g
var failures:=[]
var checks:=0
var count:=0
var widths:={}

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

func key(code:Key,shift:=false):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.shift_pressed=shift
		e.pressed=down
		root.push_input(e,true)

func pad(code:JoyButton):
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=33
		e.button_index=code
		e.pressed=down
		root.push_input(e,true)

func pointer(at:Vector2,down:bool):
	var m:=InputEventMouseMotion.new()
	m.position=at
	root.push_input(m,true)
	var e:=InputEventMouseButton.new()
	e.position=at
	e.global_position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	root.push_input(e,true)

func center(hit:Control)->Vector2:
	return hit.get_global_transform_with_canvas()*(hit.size*.5)

func fits(field:String,font:Font,caption:String,px:int,limit:float):
	var width:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	widths[field]=maxf(widths.get(field,0.),width)
	expect(width<=limit,field+" width "+caption)

func check_ally(slot:int):
	var h=g.hud.fight_hud
	var group=h.party_frames
	g.hud.refresh(0.)
	var a:Dictionary=g.companions[slot]
	expect(g.crew.observed==slot,"following chosen portrait "+str(slot))
	expect(not h.belt.visible and not g.hud.spell_tip.visible,"no inactive belt")
	expect(not group.rally_button.visible and not group.focus_button.visible,"no battle orders")
	var hit=group.mend_button(slot)
	expect(hit.following and not hit.selected_for_heal and hit.details.state=="Watching","distinct frame state")
	expect(hit.accessibility_name.contains(a.tag) and hit.accessibility_name.contains("Watching"),"spoken name")
	var info:Dictionary=h.watch_card
	expect(not info.is_empty(),"observer strip")
	if info.is_empty():return
	expect(info.title.ends_with(a.tag) and info.look==a.look and info.role.begins_with(a.calling),"correct portrait and calling")
	expect(is_equal_approx(info.health,a.hp/a.max_hp),"live health")
	fits("title",h.title_font,info.title,16,212.)
	fits("role",h.body_font,info.role,14,143.)
	fits("status",h.body_font,info.status,14,200.)
	fits("tip",h.body_font,info.tip,13,155.)

func scenario(size:int,waves:bool,mmo:bool):
	root.size=Vector2i(1080 if mmo else 1440,810)
	g.set_camera_view(mmo)
	g.schools.choose(6 if mmo else 3)
	if waves:g.endless.start(g,size)
	else:g.join(14 if size>5 else 0,false,size==40)
	await process_frame
	var h=g.hud.fight_hud
	var group=h.party_frames
	var n:=size-1
	g.hud.refresh(0.)
	expect(g.companions.size()==n and h.belt.visible,"active party")
	g.invulnerable=0.
	g.damage_player(g.armour*100.)
	g.hud.refresh(0.)
	expect(g.hp>0. and g.crew.revived.has(-1) and h.belt.visible,"personal revive stays playable")
	expect(g.hud.notice_label.text.contains("You revived"),"initial protection notice")
	# Preserve the real protection timer. Probe the first lethal hit after
	# grace, before the next wave can restore anyone or replace the notice.
	var frames:=0
	while g.invulnerable>0. and frames<86:
		g._physics_process(1./60.)
		frames+=1
		if frames==30:
			g.damage_player(g.armour*100.)
			expect(g.hp>0. and g.hud.notice_label.text.contains("You revived"),"protection still active")
	expect(frames in [75,76],"grace at 60 fps")
	expect(not g.hud.notice_label.text.contains("You revived"),"grace expired")
	print("GRACE ",size," wave=",waves," MMO=",mmo," ticks=",frames," notice=",g.hud.notice_clock)
	if waves and mmo:g.hud.toast("Wave warning",1.3)
	g.damage_player(g.armour*100.)
	g.hud.refresh(0.)
	await process_frame
	expect(not g.hud.notice_label.text.contains("You revived"),"no false revive %d %s %s"%[size,waves,mmo])
	if waves and mmo:expect(g.hud.notice_label.text=="Wave warning","preserve separate warning")
	expect(g.hp<=0 and g.crew.observed>=0 and group.mend_button(-1).disabled,"watch on second fall")
	var xp:int=g.season.xp
	var old_slot:int=g.heal_slot
	var request:int=g.mending.requested_slot
	for slot in n:
		var at:=center(group.mend_button(slot))
		pointer(at,true)
		pointer(at,false)
		count+=1
		check_ally(slot)
	expect(g.heal_slot==old_slot and g.mending.requested_slot==request and not g.auto_attack,"camera sends no orders")
	g.companions[0].hp=0.
	g.hud.refresh(0.)
	key(KEY_TAB)
	check_ally(1)
	key(KEY_TAB,true)
	check_ally(n-1)
	pad(JOY_BUTTON_DPAD_RIGHT)
	check_ally(1)
	expect("D-pad" in h.watch_card.tip,"gamepad instruction")
	pad(JOY_BUTTON_DPAD_LEFT)
	check_ally(n-1)
	pad(JOY_BUTTON_START)
	var stamp:float=g.run_clock
	key(KEY_TAB)
	g._physics_process(.3)
	expect(g.hud.page=="pause" and g.run_clock==stamp and g.crew.observed==n-1,"pause and menu focus")
	pad(JOY_BUTTON_START)
	expect(g.hud.page=="","resume from pad")
	g._physics_process(.01)
	if mmo:expect(g.world.view._last_position.distance_to(g.companions[n-1].node.position)<.2,"camera follows living ally")
	g.companions[n-1].hp=0.
	g.hud.refresh(0.)
	expect(g.crew.observed>=0 and g.crew.observed!=n-1 and group.mend_button(n-1).disabled,"fall picks survivor")
	var old:int=g.crew.observed
	var fallen:=center(group.mend_button(n-1))
	pointer(fallen,true)
	pointer(fallen,false)
	expect(old==g.crew.observed,"ignore fallen portrait")
	key(KEY_1)
	pad(JOY_BUTTON_A)
	pointer(Vector2(711,475),true)
	pointer(Vector2(711,475),false)
	expect(not g.held_basic and g.walk_target==null and not g.auto_attack and not g.harbor_pad.repeating,"no queued orders")
	expect(g.season.xp==xp and g.hp==0.,"spectator cannot cast or earn free XP")
	var return_click:=center(group.mend_button(1))
	pointer(return_click,true)
	if waves:
		var tide=g.endless
		tide.advance(g,6.)
		tide.advance(g,2.)
		for foe in g.enemies:
			if foe.tide_wave==1 and not is_same(foe,g.enemies[0]):g.hit(foe,foe.hp*100.,false)
		g.hud.refresh(0.)
		expect(tide.overlap and h.watch_card.status=="Return after wave 1  ·  1 left","only first wave blocks return")
		g.hit(g.enemies[0],g.enemies[0].hp*100.,false)
		tide.on_clear(g)
		expect(tide.wave==2 and g.hp>0. and g.crew.revived.has(-1),"wave raises without new token")
	else:
		g.crew.recover(g,.45)
	g.hud.refresh(0.)
	pointer(return_click,false)
	expect(g.heal_slot==old_slot and g.mending.requested_slot==request,"no heal on release across revive")
	expect(not g.hud.notice_label.text.contains("Downed"),"recovered ally")
	expect(h.belt.visible and h.watch_card.is_empty() and group.rally_button.visible,"restore belt and orders")
	if mmo:
		pointer(return_click,true)
		pointer(return_click,false)
		expect(g.heal_slot==1 and group.mend_button(1).selected_for_heal,"portrait heals again")
	g.city()
	await process_frame

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.direct_mode=true
	for mmo in [false,true]:
		for size in [5,20,40]:
			await scenario(size,false,mmo)
			if size<40:await scenario(size,true,mmo)
	expect(not FileAccess.file_exists("user://lysmer.cfg") and not FileAccess.file_exists("user://free-flight.cfg"),"save isolation")
	print("WATCH checks=",checks," portraits=",count," widths=",widths," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
