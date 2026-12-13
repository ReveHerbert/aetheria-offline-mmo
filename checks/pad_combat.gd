extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/padfight-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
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

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	var pad=g.harbor_pad
	for mmo in [false,true]:
		g.set_camera_view(mmo)
		g.schools.choose(g.schools.ARCANE)
		g.join(0,false)
		expect(pad.fighting(g),"enter dungeon")
		tap(JOY_BUTTON_DPAD_RIGHT)
		g.hud.refresh(.1)
		for index in 7:expect(g.hud.fight_hud.spells[index].binding==pad.XBOX[index],"belt key %d"%index)
		var lock=g.selected_enemy
		tap(JOY_BUTTON_DPAD_LEFT)
		expect(g.valid_lock() and not is_same(lock,g.selected_enemy),"previous enemy")
		tap(JOY_BUTTON_DPAD_RIGHT)
		expect(is_same(lock,g.selected_enemy),"next enemy")
		var pos=g.player.position
		var yaw=g.world.view.yaw
		var distance=g.world.distance
		axis(JOY_AXIS_LEFT_X,-.8)
		axis(JOY_AXIS_RIGHT_X,1.)
		axis(JOY_AXIS_RIGHT_Y,-.75)
		ticks(10)
		expect(pos.distance_to(g.player.position)>.25,"battle movement")
		expect(g.world.view.yaw!=yaw if mmo else g.world.distance!=distance,"battle view")
		axis(JOY_AXIS_LEFT_X,0.)
		axis(JOY_AXIS_RIGHT_X,0.)
		axis(JOY_AXIS_RIGHT_Y,0.)
		g.hp=g.armour*.5
		for i in [1,2,3,4,5,7]:
			g.mana=100.
			g.charge=100.
			tap(pad.SLOTS[i-1])
			expect(g.cooldowns[i]>0.,"cast %s"%i)
		expect(g.potions==1 and g.hp>g.armour*.5,"tonic")
		button(JOY_BUTTON_A,true)
		g.cooldowns[1]=0.
		ticks(1)
		expect(g.cooldowns[1]>0. and pad.repeating,"held A repeats")
		tap(JOY_BUTTON_START)
		ticks(1)
		expect(g.hud.page=="pause" and not pad.repeating,"pause stops repeat")
		tap(JOY_BUTTON_START)
		button(JOY_BUTTON_A,false)
		button(JOY_BUTTON_A,true)
		pad.focus(false)
		expect(not pad.fighting(g) and not pad.repeating,"focus loss")
		button(JOY_BUTTON_A,false)
		pad.focus(true)
		button(JOY_BUTTON_BACK,true)
		expect(g.revive_held,"rescue")
		button(JOY_BUTTON_BACK,false)
		expect(not g.revive_held,"end rescue")
		axis(JOY_AXIS_LEFT_X,1.)
		tap(JOY_BUTTON_X)
		expect(g.cooldowns[6]>0.,"dash")
		axis(JOY_AXIS_LEFT_X,0.)
		ticks(5)
		var rig=g.player.get_node("Figure").get_meta("footwork").gait
		expect(rig._surge.length()>.9 and g.dodge_time>0.,"Mist Step airborne")
		ticks(19)
		tap(JOY_BUTTON_X)
		ticks(6)
		expect(g.leap.height>0. and rig._flight>0.,"jump between dashes")
		g.cooldowns[1]=0.
		g.mana=100.
		pos=g.player.position
		tap(JOY_BUTTON_A)
		expect(g.cooldowns[1]>0. and g.cast_time>0. and g.player.position==pos,"cast instantly while jumping")
		button(JOY_BUTTON_A,true)
		Input.joy_connection_changed.emit(33,false)
		expect(not pad.repeating and pad.movement()==Vector2.ZERO,"disconnect")
		g.city()
		await process_frame
		g.schools.choose(g.schools.HEALER)
		g.join(10,false)
		tap(JOY_BUTTON_DPAD_RIGHT)
		lock=g.selected_enemy
		for i in range(-1,g.companions.size()):
			tap(JOY_BUTTON_DPAD_DOWN)
			expect(g.heal_slot==i,"raid portrait %s"%i)
		tap(JOY_BUTTON_DPAD_DOWN)
		expect(g.heal_slot==-2,"return to auto")
		tap(JOY_BUTTON_DPAD_DOWN)
		tap(JOY_BUTTON_DPAD_DOWN)
		var ally=g.companions[0]
		ally.hp=1000.
		tap(JOY_BUTTON_B)
		expect(ally.hp>1000. and is_same(g.selected_enemy,lock),"raid heal")
		g.companions[1].hp=0.
		tap(JOY_BUTTON_DPAD_DOWN)
		expect(g.heal_slot==2,"skip fallen ally")
		tap(JOY_BUTTON_DPAD_UP)
		expect(g.heal_slot==0,"skip fallen in reverse")
		g.city()
		await process_frame
		var a=g.arena
		for fmt in [2,3,222]:
			g.quick_arena(fmt)
			expect(pad.fighting(g) and a.format_id()==fmt,"arena entry")
			var target=a.target
			tap(JOY_BUTTON_DPAD_RIGHT)
			expect(target!=a.target and a._enemy(0,a.target),"arena enemy")
			tap(JOY_BUTTON_DPAD_LEFT)
			expect(a.target==target,"arena target reversed")
			for i in a.size_mode:
				tap(JOY_BUTTON_DPAD_DOWN)
				expect(a.heal_target==i,"arena ally")
			tap(JOY_BUTTON_DPAD_DOWN)
			expect(a.heal_target==-1,"arena auto")
			tap(JOY_BUTTON_DPAD_DOWN)
			tap(JOY_BUTTON_DPAD_DOWN)
			# Some maps have a central pillar. Use the clear spawn lane.
			pos=g.player.position
			var heading:Vector3=g.world.view_direction(Vector3.LEFT)
			a.units[1].node.position=pos+Vector3(0,0,.35)
			# The persistent cue has replaced the one-second selection notice.
			# It only offers the heal binding while a cast is possible.
			var view=a.view
			var cue:String=view._cue_text(a.units[0],view._patient_note(),view._keys(),view._controller())
			expect("Full health" in cue and a.units[1].tag in cue and a.notice.is_empty(),"pin without premature heal")
			a.units[1].hp=1000.
			cue=view._cue_text(a.units[0],view._patient_note(),view._keys(),view._controller())
			expect(("[%s] Heal"%pad.bindings()[1]) in cue and a.units[1].tag in cue,"heal prompt follows device")
			a.units[target].hp=500.
			tap(JOY_BUTTON_B)
			expect(a.units[1].hp>1000. and a.target==target and a.units[target].hp==500.,"duo heal stays in team")
			cue=view._cue_text(a.units[0],view._patient_note(),view._keys(),view._controller())
			expect("Heal in " in cue and not ("] Heal" in cue),"binding replaced by recharge")
			axis(JOY_AXIS_LEFT_X,-.75)
			ticks(3)
			expect((g.player.position-pos).dot(heading)>.05,"arena walk")
			tap(JOY_BUTTON_X)
			expect(a.dash_cd>0.,"arena dash")
			var crossed:bool=g.leap._push.length()>.0
			tap(JOY_BUTTON_START)
			expect(a.state=="paused","arena pause")
			tap(JOY_BUTTON_START)
			pos=g.player.position
			ticks(2)
			expect(a.state=="battle" and g.player.position==pos,"neutral required")
			if crossed:
				var stance=g.player.get_node("Figure").get_meta("footwork").gait
				expect(stance._compression>0. and stance._surge==Vector3.ZERO,"instant blink landing")
			axis(JOY_AXIS_LEFT_X,0.)
			tap(JOY_BUTTON_START)
			tap(JOY_BUTTON_BACK)
			expect(a.state=="lobby","return to lobby")
			tap(JOY_BUTTON_DPAD_RIGHT)
			expect(a.format_id()!=fmt,"format select")
			tap(JOY_BUTTON_A)
			expect(a.state=="battle","launch arena")
			tap(JOY_BUTTON_START)
			tap(JOY_BUTTON_B)
			expect(g.town,"exit arena")
			await process_frame
	expect(not FileAccess.file_exists(g.save_path),"free flight writes nothing")
	print("PAD_COMBAT checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
