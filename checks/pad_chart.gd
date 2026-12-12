extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/padchart-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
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

const OKAY:=JOY_BUTTON_A
const BACK:=JOY_BUTTON_B
const MENU:=JOY_BUTTON_START
const U:=JOY_BUTTON_DPAD_UP
const D:=JOY_BUTTON_DPAD_DOWN
const L:=JOY_BUTTON_DPAD_LEFT
const R:=JOY_BUTTON_DPAD_RIGHT

func keyboard():
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=KEY_SHIFT
		event.physical_keycode=KEY_SHIFT
		event.pressed=down
		root.push_input(event,true)

func settle():
	for i in 4:
		g.hud.refresh(.02)
		await process_frame

func menu():
	return g.hud.modal.find_child("PauseMenu",true,false)

func owner():
	return root.gui_get_focus_owner()

func chart_check(sony:bool):
	var m=menu()
	var pad=g.harbor_pad
	expect(m._chart.is_visible_in_tree() and not m._tonic.visible and not m._keys.visible,"controller chart")
	expect(m._resume.text==("Options" if sony else "Start"),"start label")
	expect(m._rows[3].text==("Look around" if g.world.mmo else "Zoom"),"camera")
	for i in 5:
		expect(not m._spell_keys[i].visible and m._casts[i].visible!=g.town,"spell visibility")
		expect(m._casts[i].text==(pad.menu_keys()[i] if i<3 else pad.bindings()[i]),"pad spell")
	if g.town:
		expect(m._rows[4].text==(pad.flight_keys()[0] if g.riding else pad.menu_keys()[3]),"travel action")
		expect(m._rows[12].text==pad.menu_keys()[0],"interact")
	else:
		expect("Cycle" in m._rows[5].text,"battle")
	var bounds:Rect2=g.hud.modal.get_global_rect()
	expect(root.get_visible_rect().encloses(bounds.grow(6.)),"fits screen")
	for cell in m._rows+[m._footer]:
		expect(bounds.encloses(cell.get_global_rect()),"fits "+cell.text)
		expect(cell.get_line_count()==1 and cell.size.x>=cell.get_combined_minimum_size().x,"one line "+cell.text)
	for i in 5:
		expect(m._rows[4*i].get_global_rect().end.x<m._rows[4*i+1].get_global_rect().position.x,"left gap")
		expect(m._rows[4*i+1].get_global_rect().end.x<m._rows[4*i+2].get_global_rect().position.x,"center gap")

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await settle()
	var dock=g.hud.harbor_dock
	var pad=g.harbor_pad
	if g.riding:tap(JOY_BUTTON_Y)
	g.hud.welcome("Original keyboard hint")
	tap(JOY_BUTTON_RIGHT_STICK)
	await settle()
	expect("D-pad left" in g.hud.notice_label.text,"walking intro")
	keyboard()
	await settle()
	expect(g.hud.notice_label.text=="Original keyboard hint","restore intro")
	g.hud.toast("Message")
	tap(JOY_BUTTON_RIGHT_STICK)
	await settle()
	expect(g.hud.notice_label.text=="Message","preserve notices")
	for mmo in [true,false]:
		g.set_camera_view(mmo)
		for width in [1080,1440,1920]:
			root.size=Vector2i(width,810)
			for sony in [true,false]:
				pad._sony=sony
				tap(U)
				await settle()
				expect(dock.pad_item==dock.items[0],"controller shelf")
				expect(dock.portals.text=="Portals","no misleading direct key while navigating")
				expect(dock._dash==("Square" if sony else "X"),"dash glyph")
				expect(dock.commands.text.begins_with("Circle" if sony else "B"),"shelf cancel")
				expect(dock.station.text==g.gates.action(g),"shelf navigation")
				for item in dock.get_node("QuickPlay").get_children():
					expect("    " not in item.text and item.size.x>=item.get_combined_minimum_size().x,"link "+item.name)
				tap(BACK)
				g.hud.refresh(.02)
				expect(dock.station.text.ends_with(pad.menu_keys()[0]),"interact key")
				tap(L)
				expect(g.hud.page=="portals","direct gates")
				tap(BACK)
				await settle()
				expect(g.hud.page=="" and dock.pad_item==null,"close gates")
				tap(MENU)
				await settle()
				var m=menu()
				chart_check(sony)
				tap(D)
				expect(owner()==m.camera_button,"camera focus")
				tap(OKAY)
				await settle()
				expect(g.world.mmo!=mmo,"change view")
				chart_check(sony)
				keyboard()
				await settle()
				expect(m._keys.visible and m._tonic.visible and not m._chart.visible and m._resume.text=="Esc","keyboard")
				expect(owner()==m.camera_button,"focus kept")
				expect(("LMB" in m.travel_keys.text)==mmo,"movement")
				axis(JOY_AXIS_LEFT_X,.1)
				await settle()
				expect(m._keys.visible,"drift")
				axis(JOY_AXIS_LEFT_X,.8)
				axis(JOY_AXIS_LEFT_X,0.)
				await settle()
				chart_check(sony)
				tap(OKAY)
				tap(U)
				tap(U)
				expect(owner().name=="QuitToDesktop","wrap")
				button(OKAY,true)
				button(OKAY,true)
				button(OKAY,false)
				expect(not g.ending_session and m._confirm==owner(),"guard quit")
				tap(BACK)
				expect(m._confirm==null and g.hud.page=="pause","cancel")
				tap(BACK)
				tap(JOY_BUTTON_Y)
				tap(MENU)
				await settle()
				chart_check(sony)
				tap(OKAY)
				expect(g.hud.page=="","resume")
				tap(JOY_BUTTON_Y)
				keyboard()
				await settle()
				expect(not dock._pad_hint and dock._dash=="Space" and dock.station.text.ends_with(g.key_label(KEY_F)),"keyboard dock")
				expect(dock.get_node("QuickPlay/QuickDungeon").text.ends_with(("Shift+" if mmo else "")+g.key_label(KEY_Q)),"return shortcut")
	root.size=Vector2i(1440,810)
	tap(MENU)
	await settle()
	tap(D)
	tap(D)
	expect(owner().name=="EditCombatLayout","layout focus")
	var saved:Dictionary=g.profile.hud_layout.duplicate(true)
	for apply in [false,true]:
		tap(OKAY)
		await settle()
		expect(g.hud.page=="layout","layout open")
		var edit=g.hud.layout_editor
		for test in [false,true]:
			pad._sony=test
			await settle()
			expect(root.get_visible_rect().encloses(edit._panel.get_global_rect().grow(10.)),"panel width")
			expect(edit._select_help.get_line_count()==1 and edit._panel.get_global_rect().encloses(edit._select_help.get_global_rect()),"layout legend")
		var frame=edit._combat.region_rect("party")
		tap(JOY_BUTTON_LEFT_SHOULDER)
		expect(edit.selected=="belt","previous frame")
		tap(JOY_BUTTON_RIGHT_SHOULDER)
		expect(edit.selected=="party","next frame")
		button(JOY_BUTTON_X,true)
		tap(R)
		button(JOY_BUTTON_X,false)
		tap(D)
		expect(edit._combat.region_rect("party").position.is_equal_approx(frame.position+Vector2(10,1)),"nudge")
		tap(OKAY if apply else BACK)
		await settle()
		expect(g.hud.page=="pause" and owner().name=="EditCombatLayout","return to layout")
		expect((g.profile.hud_layout!=saved)==apply,"apply or discard")
	tap(D)
	expect(owner().name=="GraphicsSettings","graphics focus")
	tap(OKAY)
	await settle()
	expect(g.hud.page=="settings" and owner()!=null,"graphics")
	tap(BACK)
	await settle()
	expect(g.hud.page=="pause" and owner().name=="GraphicsSettings","return from graphics")
	tap(MENU)
	g.join(0,false)
	await settle()
	for sony in [true,false]:
		pad._sony=sony
		tap(MENU)
		await settle()
		chart_check(sony)
		tap(U)
		tap(U)
		expect(owner().name=="ReturnToLysmer","leave focus")
		tap(OKAY)
		expect(menu()._confirm==owner() and not g.town,"guard leave")
		tap(D)
		expect(menu()._confirm==null,"navigate cancels")
		tap(MENU)
	tap(MENU)
	tap(U)
	tap(U)
	tap(OKAY)
	tap(OKAY)
	await settle()
	expect(g.town and g.hud.page=="","confirm departure")
	print("PAD_CHART checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
