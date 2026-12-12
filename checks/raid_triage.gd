extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/triage-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func axis(code:JoyAxis,v:float,pad:=33):
	var e:=InputEventJoypadMotion.new()
	e.device=pad
	e.axis=code
	e.axis_value=v
	root.push_input(e,true)

func button(code:JoyButton,down:bool,pad:=33):
	var e:=InputEventJoypadButton.new()
	e.device=pad
	e.button_index=code
	e.pressed=down
	root.push_input(e,true)

func tap(code:JoyButton,pad:=33):
	button(code,true,pad)
	button(code,false,pad)

func ticks(count:int,hz:=60.):
	for i in count:g._physics_process(1./hz)

func click(target:Control):
	var p:Vector2=target.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=p
	motion.global_position=p
	root.push_input(motion,true)
	await process_frame
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=p
		e.global_position=p
		e.button_index=MOUSE_BUTTON_LEFT
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		e.pressed=down
		root.push_input(e,true)
		await process_frame

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	var pad=g.harbor_pad
	var frames=g.hud.fight_hud.party_frames
	for mmo in [false,true]:
		g.set_camera_view(mmo)
		g.schools.choose(6)
		g.join(14,false)
		await process_frame
		tap(JOY_BUTTON_DPAD_RIGHT)
		var lock=g.selected_enemy
		var mana=g.mana
		expect(g.companions.size()==19,"raid")
		for scale in 3:
			g.hud.set_combat_scale(scale)
			for a in g.companions:a.hp=a.max_hp
			g.hp=g.armour
			g.heal_slot=-2
			g.hud.refresh(.1)
			await process_frame
			for i in 4:
				var btn=frames._group_buttons[i]
				expect(btn.visible and btn.disabled and frames.group_patient(i)==-2,"healthy")
			for i in 20:
				var hit=frames.mend_button(i-1)
				expect(hit.position==frames.RAID_ORIGIN+frames.RAID_STEP*Vector2(floori(i/5.),i%5) and hit.size==frames.RAID_CELL,"stable hit region")
				for btn in frames._group_buttons:expect(not btn.get_rect().intersects(hit.get_rect()),"no overlap")
			g.hp=g.armour*.18
			for a in g.companions:a.hp=a.max_hp*.88
			for id in [4,9,16]:g.companions[id].hp=g.companions[id].max_hp*.21
			g.companions[14].hp=0.
			g.hud.refresh(.1)
			var patients:=[-1,4,9,16]
			for i in 4:
				var btn=frames._group_buttons[i]
				var id:int=patients[i]
				expect(frames.group_patient(i)==id and not btn.disabled,"weakest")
				expect(frames.mend_button(id).accessibility_description.contains("Critical"),"spoken danger")
				await click(btn)
				expect(g.heal_slot==id and frames.mend_button(id).selected_for_heal,"header click %d/%d/%s"%[scale,i,mmo])
				await click(btn)
				expect(g.heal_slot==id,"no pin lost")
				expect(g.walk_target==null and not g.world.view._dragging and g.mana==mana and is_same(g.selected_enemy,lock),"click isolated")
			await click(frames.mend_button(16))
			expect(g.heal_slot==-2,"portrait toggles auto")
			axis(JOY_AXIS_TRIGGER_LEFT,1.)
			expect(pad._triage and pad.lift()==0.,"ground modifier")
			for id in [-1,4,9,16,-1]:
				tap(JOY_BUTTON_DPAD_DOWN)
				expect(g.heal_slot==id,"forward "+str(id))
			for id in [16,9,4,-1]:
				tap(JOY_BUTTON_DPAD_UP)
				expect(g.heal_slot==id,"reverse "+str(id))
			for i in range(4,9):g.companions[i].hp=g.companions[i].max_hp
			tap(JOY_BUTTON_DPAD_DOWN)
			expect(g.heal_slot==9,"skip healthy")
			for i in range(14,19):g.companions[i].hp=0.
			tap(JOY_BUTTON_DPAD_DOWN)
			expect(g.heal_slot==-1,"skip fallen")
			axis(JOY_AXIS_TRIGGER_LEFT,.5)
			expect(pad._triage,"hysteresis")
			axis(JOY_AXIS_TRIGGER_LEFT,0.)
			tap(JOY_BUTTON_DPAD_DOWN)
			expect(not pad._triage and g.heal_slot==0,"normal targeting")
			g.companions[0].hp=g.companions[0].max_hp*.18
			expect(frames.group_patient(0)==0,"keep pinned at equal health")
			axis(JOY_AXIS_TRIGGER_LEFT,1.)
			pad.focus(false)
			pad.focus(true)
			expect(not pad._triage,"suspend")
			axis(JOY_AXIS_TRIGGER_LEFT,0.)
			g.hud.open("layout")
			g.hud.refresh(.1)
			expect(not frames.pick_group(0),"editor")
			for hit in frames._group_buttons:expect(not hit.visible,"hidden in layout")
			g.hud.finish_layout()
		g.hud.refresh(.1)
		for path in 6:
			g.schools.select_path(path)
			g.hp=g.armour
			g.companions[1].hp=g.companions[1].max_hp*.02
			g.cooldowns[2]=0.
			g.mana=100.
			expect(frames.pick_group(0) and g.heal_slot==1,"choose by group")
			var before=g.companions[1].hp
			tap(JOY_BUTTON_B)
			expect(g.companions[1].hp>before and is_same(lock,g.selected_enemy),"cast and preserve enemy")
		g.schools.choose(3)
		g.mending.target_slot=1
		g.mending.requested_slot=9
		g.hud.refresh(.1)
		expect(frames.mend_button(1).incoming and frames.mend_button(9).requested,"Mender")
		for hit in frames._group_buttons:expect(not hit.visible,"no nonhealer action")
		expect(not frames.pick_group(0),"class guard")
		g.city()
		await process_frame
		g.schools.choose(6)
		g.join(0,false)
		g.hud.refresh(.1)
		axis(JOY_AXIS_TRIGGER_LEFT,1.)
		expect(not pad._triage and not frames.pick_group(0),"small party guard")
		for hit in frames._group_buttons:expect(not hit.visible,"no dungeon groups")
		axis(JOY_AXIS_TRIGGER_LEFT,0.)
		g.city()
		await process_frame
	print("RAID_TRIAGE checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
