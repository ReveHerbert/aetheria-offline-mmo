extends SceneTree
# Integrate the real stable, renderer, focus routing and mount choices in a
# throwaway profile. No inventory or input is read from the desktop game.
class Fixture extends "res://code/realm.gd":
	var deny:=false
	var attempts:=0
	func test_game():pass
	func save()->Error:
		attempts+=1
		if deny:return ERR_CANT_CREATE
		return super.save()
const Registry=preload("res://code/stable_registry.gd")
var g
var book
var failures:=[]
var checks:=0
var pages:=0
var narrowest:=10000.
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--qa"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)
func settle():
	for i in 4:await process_frame
func key(k:Key):
	for pressed in [true,false]:
		var e:=InputEventKey.new()
		e.pressed=pressed
		e.keycode=k
		e.physical_keycode=k
		root.push_input(e,true)
func pad(k:JoyButton):
	for pressed in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=33
		e.button_index=k
		e.pressed=pressed
		root.push_input(e,true)
func stick(axis:JoyAxis,n:float):
	var motion:=InputEventJoypadMotion.new()
	motion.device=33
	motion.axis=axis
	motion.axis_value=n
	root.push_input(motion,true)
func click(c:Control,button:=MOUSE_BUTTON_LEFT,twice:=false):
	var p:=c.get_global_rect().get_center()
	var m:=InputEventMouseMotion.new()
	m.position=p
	m.relative=Vector2.ONE*15.
	root.push_input(m,true)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.pressed=pressed
		e.button_index=button
		e.position=p
		e.global_position=p
		e.double_click=twice and pressed
		root.push_input(e,true)

func open():
	g.hud.open("stable")
	await settle()
	book=g.hud.modal.find_child("TideStables",true,false)
	expect(book.selected==g.profile.mount,"initial selection")
	expect(book.Folio.get_size()==Vector2(1008,864),"portrait sheet")
func inspect():
	await settle()
	pages+=1
	var box:Rect2=g.hud.modal.get_global_rect()
	expect(root.get_visible_rect().encloses(box),"modal "+str(box))
	var index:=0
	var prev:=-1.
	for node in book.choices[0].get_parent().get_children():
		if not node.is_visible_in_tree() or not node is Button or node not in book.choices:continue
		var b:Button=node
		var id:int=book.choices.find(b)
		var offset:int=floori(book.catalog.find(book.selected)/5.)*5
		expect(id==book.catalog[offset+index],"draw order")
		expect(b.get_global_rect().position.y>prev,"overlap")
		prev=b.get_global_rect().end.y
		var spare:float=b.size.x-77.-g.hud.words.get_string_size(Registry.NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		narrowest=minf(narrowest,spare)
		expect(spare>=0,"caption "+Registry.NAMES[id])
		expect(b.accessibility_name==Registry.NAMES[id] and b.accessibility_description.contains(book._short_status(id)),"spoken caption")
		index+=1
	expect(index>0 and index<=5 and book.choices[book.selected].visible,"visible selection")
	for c in book.tabs+book.choices+[book._hint,book.picture,book.verse,book.size_button,book._style,book.nameplate,book.balance,book.previous_page,book.next_page,book.page_label,book.status,book.action,book.back]:
		if not c.visible:continue
		expect(box.encloses(c.get_global_rect()),"outside "+c.name)
		if c is Label:expect(c.get_line_count()<=c.get_visible_line_count(),"clipped "+c.name)
	expect(book.action.disabled!=g.owns("stable",book.selected),"ownership")
	expect(book.picture.size.y>300 and book.picture.size.x>550,"full portrait")
	expect(book._water.scale.x>3. if book.figure.scale.x>4. else book._water.scale.x==1.,"dais")
func _start():
	g=Fixture.new()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	g.save_path=OS.get_environment("APPDATA").path_join("stables.cfg")
	if g.riding:g.toggle_mount()
	g.profile.mount=0
	g.season.xp=0
	g.profile.clears.clear()
	g.profile.stable_bonds.clear()
	g.profile.tide_records.clear()
	var original:Vector3=g.player.position
	await open()
	var attempts:int=g.attempts
	expect(book._families[1]==[0],"single starter")
	var all_ids:=[]
	for i in range(3,7):all_ids.append_array(book._families[i])
	all_ids.sort()
	expect(all_ids==range(37),"species partition")
	for width in [1080,1440,1920]:
		root.size=Vector2i(width,810)
		await settle()
		print("Testing stable width ",width)
		for i in range(7):
			click(book.tabs[i])
			expect(book.section==i,"section mouse "+str(i))
			key(KEY_HOME)
			await inspect()
			var visit=book.catalog.duplicate()
			# One complete traversal plus the first and last pages for
			# each aspect ratio. Pressing End must keep the selection visible.
			if width!=1440:visit=visit.slice(0,mini(5,visit.size()))
			for id in visit:
				if id!=book.selected:key(KEY_DOWN)
				expect(book.selected==id,"visit "+str(id))
				expect(book.action.disabled==(id!=0),"only starter")
				if id==1:expect("dungeon" in book.status.text,"first dungeon")
				if id==2:expect("raid" in book.status.text,"first raid")
				if id in [30,31,32]:expect(g.routes[id-12].name in book.status.text,"special clear")
				if book.catalog.find(id)%5==4:await inspect()
			key(KEY_END)
			await inspect()
		key(KEY_LEFT)
		expect(book.section==5,"previous family")
		key(KEY_PAGEUP)
		key(KEY_HOME)
		var last:int=book.catalog.back()
		key(KEY_PAGEDOWN)
		expect(book.selected==book.catalog[5],"page down")
		key(KEY_END)
		expect(book.selected==last,"last")
		key(KEY_ENTER)
		expect(g.hud.page=="stable" and g.profile.mount==0,"locked mount")
		pad(JOY_BUTTON_DPAD_RIGHT)
		await inspect()
		expect(book._pad and book.section==6,"controller family")
		pad(JOY_BUTTON_DPAD_UP)
		pad(JOY_BUTTON_DPAD_DOWN)
		pad(JOY_BUTTON_RIGHT_SHOULDER)
		expect(book.selected==book.catalog[6],"pad page")
		pad(JOY_BUTTON_LEFT_SHOULDER)
		expect(book.selected==book.catalog[1],"previous page")
		var angle:float=book.turntable.rotation.y
		var distance:float=g.world.distance
		book._process(.03)
		stick(JOY_AXIS_RIGHT_X,.05)
		book._process(.03)
		expect(is_equal_approx(angle,book.turntable.rotation.y),"no drift")
		stick(JOY_AXIS_RIGHT_X,.8)
		stick(JOY_AXIS_RIGHT_Y,-.7)
		book._process(.03)
		expect(book.turntable.rotation.y>angle and book.zoom<1.,"orbit")
		stick(JOY_AXIS_RIGHT_X,0.)
		stick(JOY_AXIS_RIGHT_Y,0.)
		pad(JOY_BUTTON_RIGHT_STICK)
		expect(book.zoom==1. and is_equal_approx(book.turntable.rotation.y,angle),"stick reset")
		expect(g.world.distance==distance,"no camera leak")
		pad(JOY_BUTTON_A)
		expect(g.hud.page=="stable" and g.profile.mount==0,"locked pad")
		await settle()
		click(book.picture,MOUSE_BUTTON_WHEEL_UP)
		expect(not book._pad and book.zoom<1.,"mouse after pad")
		click(book.picture,MOUSE_BUTTON_LEFT,true)
		expect(book.zoom==1. and not book.dragging,"reset view")
	expect(g.profile.mount==0 and g.attempts==attempts and g.player.position==original,"preview only")
	stick(JOY_AXIS_RIGHT_X,.8)
	stick(JOY_AXIS_RIGHT_Y,-.7)
	var camera_distance:float=g.world.distance
	pad(JOY_BUTTON_B)
	await settle()
	expect(g.hud.page=="","close from pad")
	g.harbor_pad.steer(g,.1)
	expect(camera_distance==g.world.distance,"held stick does not zoom on exit")
	stick(JOY_AXIS_RIGHT_X,0.)
	stick(JOY_AXIS_RIGHT_Y,0.)
	g.profile.clears={"0":1,"19":1}
	g.profile.stable_bonds[Registry.KEYS[36]]=true
	g.season.xp=300
	await open()
	expect(book._families[1]==[0,1,2,5,31,36],"combined sources")
	pad(JOY_BUTTON_DPAD_RIGHT)
	pad(JOY_BUTTON_DPAD_RIGHT)
	expect(book.selected==11,"nearest unlock")
	var milestone:=0
	for id in book.catalog:
		expect(Registry.UNLOCK_XP[id]>=milestone and not g.owns("stable",id),"price order")
		milestone=Registry.UNLOCK_XP[id]
	pad(JOY_BUTTON_DPAD_LEFT)
	pad(JOY_BUTTON_DPAD_DOWN)
	expect(book.selected==1,"manta")
	g.deny=true
	pad(JOY_BUTTON_A)
	expect(g.hud.page=="stable" and not g.riding and g.profile.mount==0 and book.action.has_focus(),"save failure")
	var swap:=InputEventMouseMotion.new()
	swap.position=Vector2(45,34)
	swap.relative=Vector2(20,18)
	root.push_input(swap,true)
	expect(book.action.text=="Try again" and "save" in book.status.text,"retry survives device change")
	g.deny=false
	pad(JOY_BUTTON_A)
	await settle()
	expect(g.hud.page=="" and g.riding and g.profile.mount==1,"retry pad")
	g.player.position.y=4.25
	var old=g.mounted
	var sizes:Dictionary=g.profile.mount_sizes.duplicate()
	await open()
	book.show_mount(36)
	g.deny=true
	pad(JOY_BUTTON_X)
	expect(g.profile.mount_sizes==sizes,"size failure")
	await settle()
	click(book.action)
	expect(g.hud.page=="stable" and g.mounted==old and old.is_inside_tree() and g.riding and g.profile.mount==1 and g.player.position.y==4.25,"preserve flight")
	g.deny=false
	key(KEY_ENTER)
	await settle()
	expect(g.hud.page=="" and g.riding and g.profile.mount==36,"retry Enter")
	var file:=ConfigFile.new()
	expect(file.load(g.save_path)==OK and file.get_value("wizard","mount",-1)==36,"saved mount")
	expect(g.season.xp==300,"no currency spent")
	g.free_flight=true
	await open()
	expect(not book.tabs[2].visible and book._families[1].size()==37,"free flight")
	book.filter_by(1)
	pad(JOY_BUTTON_DPAD_RIGHT)
	expect(book.section==3,"skip empty category")
	pad(JOY_BUTTON_X)
	expect(g.profile.mount_sizes!=sizes,"temporary size")
	await inspect()
	pad(JOY_BUTTON_B)
	g.free_flight=false
	print("STABLE checks=",checks," pages=",pages," name margin=",narrowest," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
