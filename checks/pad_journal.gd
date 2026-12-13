extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/padbook-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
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

const U:=JOY_BUTTON_DPAD_UP
const D:=JOY_BUTTON_DPAD_DOWN
const L:=JOY_BUTTON_DPAD_LEFT
const R:=JOY_BUTTON_DPAD_RIGHT
const OKAY:=JOY_BUTTON_A
const BACK:=JOY_BUTTON_B
var dock
func owner()->Control:
	return root.gui_get_focus_owner()
func expect_focus(c:Control):
	var focused:=owner()
	expect(is_instance_valid(c) and c==focused and c.is_visible_in_tree(),"focus "+str(c.name)+" actual "+str(focused))
func settle():
	for i in 3:
		g.hud.refresh(.1)
		await process_frame
func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	if g.riding:g.toggle_mount()
	dock=g.hud.harbor_dock
	var q=dock.get_node("QuickPlay")
	for mmo in [false,true]:
		g.set_camera_view(mmo)
		for width in [1080,1440,1920]:
			root.size=Vector2i(width,810)
			await settle()
			var origin:Vector3=g.player.position
			axis(JOY_AXIS_LEFT_X,1.)
			tap(JOY_BUTTON_BACK if width==1440 else U)
			ticks(3)
			expect(dock.pinned,"pin")
			expect_focus(dock.items[0])
			for item in dock.items:
				expect_focus(item)
				tap(R)
			tap(U)
			for item in q.get_children():
				expect_focus(item)
				tap(R)
			tap(U)
			for item in dock.spell_keys:
				expect_focus(item)
				tap(R)
			tap(U)
			expect_focus(dock.portals)
			tap(U)
			expect_focus(dock.items[0])
			button(OKAY,true)
			button(OKAY,true)
			button(OKAY,false)
			await settle()
			expect(g.hud.page=="finder" and not dock.pinned and not dock.visible,"open journal once")
			var book=g.hud.modal.find_child("ExpeditionJournal",true,false)
			expect(is_instance_valid(book),"book")
			if not is_instance_valid(book):g.end_session(1);return
			expect_focus(book._list)
			tap(R,34)
			tap(BACK,34)
			expect(g.hud.page=="finder" and owner()==book._list,"second controller ignored while steering")
			expect("L1" in book._index_hint.text,"pad controls")
			expect(root.get_visible_rect().encloses(g.hud.modal.get_global_rect()),"fit "+str(width))
			book.select_destination(0)
			for id in [0,1,2,3,4,5,6,7,8,9,18,19,20]:
				expect(book.selected_id==id and g.hud.selection==id,"dungeon "+str(id))
				if id!=20:tap(D)
			tap(JOY_BUTTON_RIGHT_SHOULDER)
			for id in range(10,18):
				expect(book.selected_id==id,"raid "+str(id))
				if id!=17:tap(D)
			tap(JOY_BUTTON_LEFT_SHOULDER)
			expect(book.selected_id==20,"tab memory")
			tap(R)
			expect_focus(book._direct)
			tap(R)
			tap(OKAY)
			expect(not g.direct_mode,"voyage")
			tap(L)
			tap(OKAY)
			expect(g.direct_mode,"direct")
			tap(D)
			expect_focus(book._boss_detail)
			tap(OKAY)
			await settle()
			expect(book._boss_detail.button_pressed and book.find_child("OpeningBrief1",true,false).visible,"brief")
			tap(OKAY)
			tap(D)
			tap(OKAY)
			expect(book.selected_high_tide,"high tide")
			tap(D)
			expect_focus(book._enter)
			tap(D)
			for item in book._arena_buttons:
				expect_focus(item)
				tap(R)
			expect_focus(book._close)
			tap(R)
			tap(D)
			expect_focus(book._damage)
			tap(R)
			expect_focus(book._healer)
			for i in 6:
				tap(R)
				expect_focus(book._paths[i])
				expect(g.profile.school!=g.schools.HEALER,"path preview does not equip")
			tap(OKAY)
			expect(g.profile.school==g.schools.HEALER and g.profile.healing_path==5,"Water healer")
			expect_focus(book._list)
			tap(L)
			expect_focus(book._dungeons)
			tap(U)
			expect_focus(book._endless_buttons[0])
			tap(R)
			expect_focus(book._endless_buttons[1])
			tap(L)
			tap(U)
			tap(OKAY)
			expect(g.profile.school!=g.schools.HEALER,"damage again")
			expect_focus(book._list)
			tap(OKAY)
			expect_focus(book._enter)
			expect(g.town,"review before leaving")
			tap(BACK)
			await settle()
			expect(g.hud.page=="" and dock.pinned,"restore dock")
			expect_focus(dock.items[0])
			tap(BACK)
			ticks(3)
			expect(owner()==null and not dock.pinned,"release focus")
			expect(g.player.position.is_equal_approx(origin),"no controller drift")
			axis(JOY_AXIS_LEFT_X,0.)
		tap(U)
		tap(L)
		tap(OKAY)
		await settle()
		expect(g.hud.page=="stable","stable")
		tap(BACK)
		await settle()
		expect_focus(dock.items[3])
		tap(L)
		tap(OKAY)
		await settle()
		expect(g.hud.page=="equipment","equipment")
		tap(BACK)
		await settle()
		expect_focus(dock.items[2])
		tap(L)
		tap(OKAY)
		await settle()
		expect(g.hud.page=="wizard","wizard")
		tap(BACK)
		await settle()
		expect_focus(dock.items[1])
		tap(L)
		tap(D)
		tap(OKAY)
		await settle()
		expect(g.hud.page=="portals","portals")
		tap(BACK)
		await settle()
		expect_focus(dock.portals)
		tap(JOY_BUTTON_BACK)
		tap(U)
		Input.joy_connection_changed.emit(33,false)
		expect(not dock.pinned and owner()==null,"disconnect")
		tap(U)
		g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		expect(not dock.pinned and owner()==null,"focus loss")
		tap(U)
		tap(OKAY)
		await settle()
		var journal=g.hud.modal.find_child("ExpeditionJournal",true,false)
		journal.select_destination(0)
		if mmo:tap(JOY_BUTTON_RIGHT_SHOULDER)
		tap(OKAY)
		tap(OKAY)
		ticks(2)
		expect(not g.town and g.site==(10 if mmo else 0) and g.voyage.direct,"start from pad")
		g.hud.open("result")
		await settle()
		g.hud.open_result_journal()
		await settle()
		var result_book=g.hud.modal.find_child("ExpeditionJournal",true,false)
		expect_focus(result_book._list)
		tap(JOY_BUTTON_RIGHT_SHOULDER)
		expect(result_book.selected_id==(0 if mmo else 10),"result journal tabs")
		tap(R)
		expect_focus(result_book._direct)
		tap(BACK)
		await settle()
		expect(g.hud.page=="result","back to result")
		expect_focus(g.hud.modal.find_child("ResultJournal",true,false))
		g.city()
		await settle()
		expect(not dock.pinned and dock.pad_item==null and owner()==null,"combat return clear")
		tap(U)
		tap(U)
		tap(R)
		tap(R)
		if mmo:tap(R)
		tap(OKAY)
		ticks(2)
		expect(g.endless.active and g.endless.group_size==(20 if mmo else 5),"waves from pad")
		g.city()
		await settle()
	expect(not FileAccess.file_exists(g.save_path),"free flight writes nothing")
	print("PAD_JOURNAL checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
