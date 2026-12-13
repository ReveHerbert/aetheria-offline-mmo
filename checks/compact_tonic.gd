extends SceneTree

class Fixture extends "res://code/realm.gd":
	var writes:=0
	var alternate:=false
	func test_game():pass
	func save()->Error:
		writes+=1
		return OK
	func key_label(physical:Key)->String:
		return "D" if alternate and physical==KEY_H else super.key_label(physical)

var g
var checks:=0
var failures:=0
var pages:=0
var pad_rounds:=0
var drinks:=0
var minimum_margin:=10000.
var bottom_margin:=10000.

func check(cond:bool,msg:String)->void:
	checks+=1
	if not cond:
		failures+=1
		if failures<=15:print("FAIL ",msg)

func settle()->void:
	for n in 4:await process_frame

func key(code:Key,shift:=false)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		e.shift_pressed=shift
		root.push_input(e,true)

func mouse(code:MouseButton,pos:=Vector2(70,80))->void:
	var m:=InputEventMouseMotion.new()
	m.position=pos
	root.push_input(m,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=code
		e.position=pos
		e.global_position=pos
		e.pressed=down
		root.push_input(e,true)

func walk(m)->void:
	var active:=[]
	for b in m.actions:
		if b.is_visible_in_tree():active.append(b)
	for i in active.size():
		var btn:Button=active[i]
		var next=active[(i+1)%active.size()]
		var prev=active[posmod(i-1,active.size())]
		check(btn.find_next_valid_focus()==next,"next "+str(btn.name))
		check(btn.find_prev_valid_focus()==prev,"previous "+str(btn.name))
		check(btn.get_node(btn.focus_neighbor_top)==prev,"up "+str(btn.name))
		check(btn.get_node(btn.focus_neighbor_bottom)==next,"down "+str(btn.name))

func bound(m)->void:
	var tonic=m._tonic
	var box:Rect2=g.hud.modal.get_global_rect()
	bottom_margin=minf(bottom_margin,root.get_visible_rect().end.y-box.end.y)
	check(root.get_visible_rect().encloses(box.grow(6.)),"modal fits "+str(root.size)+" "+str(box))
	for child in tonic.get_children()+[m._chart]:
		if not child.is_visible_in_tree():continue
		check(box.encloses(child.get_global_rect()),"inside %s %s %s"%[child.name,child.get_global_rect(),box])
		check(child.size.x>=child.get_combined_minimum_size().x,"width "+str(child.name))
		minimum_margin=minf(minimum_margin,box.end.x-child.get_global_rect().end.x)

func exercise(alt:bool)->void:
	g.alternate=alt
	g.profile.tonic_button=0
	g.hud.open("pause")
	await settle()
	var m=g.hud.modal.find_child("PauseMenu",true,false)
	var t=m._tonic
	var b:Button=t.bind_button
	var r:Button=t.reset
	var nameplate:Label=t.get_child(0)
	var shortcut:String=g.key_label(KEY_H)
	var count:=0
	for label in m.find_children("*","Label",true,false):
		if label.visible and "Tonic" in label.text:count+=1
	check(count==1 and nameplate.text.ends_with(shortcut),"tonic appears once with localized shortcut")
	check(shortcut+" always" in b.tooltip_text and shortcut+" or" in b.accessibility_name,"accurate binding text")
	check(not r.visible and b.visible,"default omits no-op reset")
	walk(m)
	bound(m)
	var writes:int=g.writes
	b.grab_focus()
	key(KEY_TAB)
	check(root.gui_get_focus_owner()==m.actions[0],"default Tab wraps")
	key(KEY_TAB,true)
	check(root.gui_get_focus_owner()==b,"default Shift Tab")
	mouse(MOUSE_BUTTON_LEFT,b.get_global_rect().get_center())
	await settle()
	check(t.listening and r.visible and r.text=="Cancel","bind mode")
	walk(m)
	bound(m)
	key(KEY_ESCAPE)
	await settle()
	check(g.hud.page=="pause" and not t.listening and not r.visible and writes==g.writes,"Esc cancels binding")
	for id in [MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_XBUTTON1,MOUSE_BUTTON_XBUTTON2]:
		mouse(MOUSE_BUTTON_LEFT,b.get_global_rect().get_center())
		await settle()
		mouse(id)
		await settle()
		writes+=1
		check(not t.listening and r.visible and r.text=="Reset" and g.profile.tonic_button==id and writes==g.writes,"custom "+str(id))
		walk(m)
		bound(m)
		b.grab_focus()
		key(KEY_TAB)
		check(root.gui_get_focus_owner()==r,"custom Tab reaches reset")
		mouse(MOUSE_BUTTON_LEFT,b.get_global_rect().get_center())
		await settle()
		mouse(MOUSE_BUTTON_LEFT,r.get_global_rect().get_center())
		await settle()
		check(not t.listening and r.visible and r.text=="Reset" and g.profile.tonic_button==id and writes==g.writes,"cancel keeps binding")
		r.grab_focus()
		key(KEY_ENTER)
		await settle()
		writes+=1
		check(not r.visible and g.profile.tonic_button==0 and writes==g.writes,"custom reset")
		check(root.gui_get_focus_owner()==b,"reset returns focus")
	for sony in [false,true]:
		b.grab_focus()
		b.pressed.emit()
		g.harbor_pad._sony=sony
		g.harbor_pad.using_pad=true
		await settle()
		check(not t.listening and not t.visible and m._chart.visible and not m._keys.visible,"controller handoff")
		check(root.gui_get_focus_owner()==m.actions[0],"controller focus returns")
		walk(m)
		bound(m)
		m.pad_button_pressed(JOY_BUTTON_DPAD_UP)
		check(root.gui_get_focus_owner().name=="QuitToDesktop","controller wraps")
		key(KEY_SHIFT)
		await settle()
		check(not m._chart.visible and t.visible and not r.visible,"back to keyboard")
		pad_rounds+=1
	key(KEY_ESCAPE)
	await settle()
	check(g.hud.page=="","Esc resumes")
	pages+=1

func drink(button:int,custom:int,expected:bool)->void:
	g.potions=2
	g.hp=g.armour*.5
	g.cooldowns[7]=0.
	g.profile.tonic_button=custom
	if button==0:key(KEY_H)
	else:mouse(button)
	check(g.potions==(1 if expected else 2),"drink custom %s mouse %s"%[custom,button])
	if g.potions==1:drinks+=1

func _initialize()->void:
	call_deferred("_probe")

func _probe()->void:
	if not "--qa" in OS.get_cmdline_user_args() or DisplayServer.get_name()!="headless" or not OS.get_user_data_dir().replace("\\","/").contains("/probe-"):
		quit(3)
		return
	g=Fixture.new()
	root.add_child(g)
	g.set_physics_process(false)
	for size in [Vector2i(1280,720),Vector2i(1080,810),Vector2i(1920,810)]:
		root.size=size
		for mmo in [false,true]:
			g.set_camera_view(mmo)
			await exercise(mmo)
			g.toggle_mount()
			check(g.riding,"mounted")
			await exercise(not mmo)
			g.toggle_mount()
			check(not g.riding,"dismounted")
			g.direct_mode=true
			g.join(0,false)
			await exercise(not mmo)
			for custom in [0,MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_XBUTTON1,MOUSE_BUTTON_XBUTTON2]:
				drink(0,custom,true)
				for id in [MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_XBUTTON1,MOUSE_BUTTON_XBUTTON2]:
					drink(id,custom,id==custom if custom else id!=MOUSE_BUTTON_XBUTTON1)
			g.city()
	check(not FileAccess.file_exists(g.save_path),"no save")
	# Flush deferred dummy audio work after the last synthetic potion burst.
	for voice in g.find_children("*","AudioStreamPlayer",true,false):voice.stop()
	await create_timer(.25).timeout
	g.queue_free()
	await create_timer(.25).timeout
	print("COMPACT ", "OK" if failures==0 else "FAIL", " checks=",checks," menus=",pages," pad_rounds=",pad_rounds," drinks=",drinks," margin=",minimum_margin," bottom=",bottom_margin," failures=",failures)
	quit(0 if failures==0 else 1)
