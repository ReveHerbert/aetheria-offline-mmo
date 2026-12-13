extends SceneTree
var g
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
func key(code:Key):
	for pressed in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.physical_keycode=code
		k.pressed=pressed
		root.push_input(k,true)
func click(hit:Control)->void:
	var at:=hit.get_global_transform_with_canvas()*(hit.size*.5)
	var motion:=InputEventMouseMotion.new()
	motion.position=at
	root.push_input(motion,true)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=at
		e.global_position=at
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=pressed
		root.push_input(e,true)

func _start():
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.profile.school=6
	g.profile.aspect=0
	g.profile.hero_name="Aster"
	g.direct_mode=false
	key(KEY_I)
	await process_frame
	var journal=g.hud.modal.find_child("ExpeditionJournal",true,false)
	if not journal:
		expect(false,"I opens Instances")
		g.end_session(1)
		return
	journal.select_destination(0)
	key(KEY_B)
	expect(not journal._forty.visible and not journal._grand,"no dungeon")
	for id in g.SeaRoutes.RAIDS:
		journal.select_destination(id)
		for trial in 2:
			journal._set_high_tide(trial==1)
			key(KEY_B)
			expect(journal._forty.button_pressed and journal._grand and "40" in journal._roster.text and "8 healers" in journal._roster.text,"grand listing")
			expect(not journal._voyage.button_pressed and not journal._direct.button_pressed,"exclusive")
			expect(journal._enter.text.contains("40") or journal._enter.text.contains("Grand"),"CTA")
			key(KEY_V)
			expect(not journal._grand and journal._voyage.button_pressed and "20" in journal._roster.text,"back to voyage")
	journal.select_destination(14)
	journal._set_high_tide(false)
	await process_frame
	await process_frame
	click(journal._forty)
	expect(journal._grand and not g.direct_mode,"mouse choice")
	journal._list.grab_focus()
	journal.pad_button(JOY_BUTTON_DPAD_RIGHT)
	expect(root.gui_get_focus_owner()==journal._forty,"pad choice")
	journal.pad_button(JOY_BUTTON_DPAD_LEFT)
	expect(root.gui_get_focus_owner()==journal._voyage,"pad voyage")
	journal.pad_button(JOY_BUTTON_DPAD_RIGHT)
	journal.pad_button(JOY_BUTTON_A)
	click(journal._enter)
	await process_frame
	expect(g.toll!=null and g.companions.size()==39 and g.voyage.direct and g.voyage.leg==2,"entered")
	if g.toll==null:g.end_session(1);return
	var deck=g.hud.fight_hud
	var cells=deck.party_frames
	var tags:={}
	var medics:=1
	var spots:=[g.player.position]
	for a in g.companions:
		var b:Vector3=a.node.position
		expect(not tags.has(a.tag),"name "+a.tag)
		tags[a.tag]=true
		expect(g.bound(b).is_equal_approx(b),"spawn bound")
		for at in spots:expect(b.distance_to(at)>1.39,"spawn gap "+a.tag)
		spots.append(b)
		if a.role=="Mender":medics+=1
	expect(medics==8 and g.meter.actors.size()==40,"8 healers")
	var clicks:=0
	var old=g.selected_enemy
	for dims in [Vector2i(1440,810),Vector2i(1080,810),Vector2i(1920,810)]:
		root.size=dims
		await process_frame
		for view in [true,false]:
			g.set_camera_view(view)
			for scale in 3:
				g.hud.set_combat_scale(scale)
				g.hud.refresh(.1)
				await process_frame
				var bounds:=Rect2(Vector2.ZERO,Vector2(dims))
				g.heal_slot=-2
				for i in range(-1,39):
					var btn=cells.mend_button(i)
					var r:Rect2=btn.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,btn.size)
					expect(btn.visible and bounds.encloses(r),"visible "+str(i))
					for head in cells._group_buttons:expect(not btn.get_rect().intersects(head.get_rect()),"header gap")
					click(btn)
					expect(g.heal_slot==i,"heal "+str(i)+" scale "+str(scale)+" "+str(dims))
					clicks+=1
				expect(g.walk_target==null and is_same(g.selected_enemy,old),"input consumed")
	expect(clicks==720,"720 portrait taps")
	for i in 8:
		g.companions[3+i*5].hp*=.38
	g.hud.refresh(.1)
	await process_frame
	g.heal_slot=-2
	for i in 8:
		var header=cells._group_buttons[i]
		expect(not header.disabled,"header ready")
		click(header)
		expect(g.heal_slot==3+i*5,"group "+str(i))
	cells.cycle_group(true)
	expect(g.heal_slot==3,"pad wrap")
	cells.cycle_group(false)
	expect(g.heal_slot==38,"pad reverse")
	for path in 6:
		g.profile.healing_path=path
		g.schools.paths.reset()
		g.heal_slot=38
		var last=g.companions[38]
		last.hp=last.max_hp*.21
		g.cooldowns[2]=0.
		g.mana=100.
		expect(g.schools.cast(2) and last.hp>last.max_hp*.21,"direct heal "+str(path))
	# Test all four pairs on the live roster, keeping incident damage
	# separate from the independent full-match scenarios in grand_trial.
	for a in g.companions:a.hp=a.max_hp
	g.hp=g.armour
	g.schools.paths.reset()
	var t=g.toll
	var boss=g.enemies[0]
	t.advance(g,6.1)
	g.hud.open("pause")
	expect(t._reeds.visible and t._reeds.multimesh.visible_instance_count==30,"ten trios")
	var held:Transform3D=t._reeds.multimesh.get_instance_transform(29)
	var frozen:float=t.left
	g._physics_process(.25)
	expect(t.left==frozen and held==t._reeds.multimesh.get_instance_transform(29),"pause")
	g.hud.close()
	for turn in 4:
		if turn>0:t.advance(g,13.)
		for i in 8:expect(t.marked(i)==(i%4==turn),"column")
		t.advance(g,.75)
		expect(t._reeds.visible and t._reeds.multimesh.visible_instance_count==30,"branches %d"%turn)
		t.advance(g,3.35)
		expect(not t._reeds.visible,"no old flowers")
		for a in g.companions:
			var group:=floori((a.slot+1)/5.)
			expect((a.hp<a.max_hp)==(group%4==turn),"damage "+str(a.slot))
			a.hp=a.max_hp
	expect(t.sounded==4 and t.echoes==4,"miss accumulation")
	g.invulnerable=0.
	g.hp=g.armour
	t.advance(g,13.)
	g.hit(boss,1800.,false)
	t.advance(g,.1)
	expect(t.broken==1 and t.echoes==0 and g.hp>g.armour*.8,"break weakens")
	t.advance(g,13.)
	g.meter.restored+=8000.
	t.advance(g,.1)
	expect(t.broken==2,"healing counter")
	for a in g.companions:a.hp=a.max_hp
	g.companions[38].hp=0.
	await process_frame
	expect(not g.request_mend(38),"dead target")
	var memorials=0
	for node in g.world.get_children():
		if node.get_script()==g.world.FieldRevival:
			expect(node.seals.size()==39 and node.seals[38].visible,"last revival seal")
			memorials+=1
	expect(memorials==1,"one revival field")
	t.turn=3
	t.advance(g,13.)
	expect(t._reeds.multimesh.visible_instance_count==27,"skip casualties")
	g.hit(boss,boss.hp*5.,false)
	expect(not t._reeds.visible and t.left==0.,"dismiss on kill")
	g.city()
	await process_frame
	expect(g.toll==null and not g.direct_mode,"preference preserved")
	g.join(14)
	await process_frame
	expect(g.companions.size()==19 and g.toll==null and not g.voyage.direct,"20 route")
	expect(not cells.mend_button(38).visible and not cells._group_buttons[7].visible,"extra rows hidden")
	g.city()
	await process_frame
	g.join(0,false,true)
	expect(g.toll==null and g.companions.size()==4,"5 safety")
	g.city()
	await process_frame
	print("GRAND_RAID portraits=",clicks," checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
