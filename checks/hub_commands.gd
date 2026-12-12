extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/hubcmd-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

var dock
var shelf
func settle(duration:=.4):
	for i in ceili(duration*30.):g.hud.refresh(1./30.)
	await process_frame
	await process_frame

func tab():
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.pressed=down
		e.physical_keycode=KEY_TAB
		e.keycode=KEY_TAB
		root.push_input(e,true)

func mouse(p:Vector2,drag:=false):
	var e:=InputEventMouseMotion.new()
	e.position=p
	e.global_position=p
	e.relative=Vector2(2.,2.)
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if drag else 0
	root.push_input(e,true)

func click(target:Control):
	var p:Vector2=target.get_global_rect().get_center()
	mouse(p)
	await settle(.12)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=p
		e.global_position=p
		e.button_index=MOUSE_BUTTON_LEFT
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		e.pressed=down
		root.push_input(e,true)
		await process_frame
	await settle()

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	dock=g.hud.harbor_dock
	shelf=dock.get_node("QuickPlay")
	for width in [1440,1080,1920]:
		root.size=Vector2i(width,810)
		await process_frame
		for mode in [false,true]:
			g.set_camera_view(mode)
			var center:Vector2=dock.size*.5
			var edge:=Vector2(center.x,dock.size.y-9.)
			mouse(center)
			await settle(2.)
			expect(not shelf.visible and not dock.items[0].visible and not dock.spell_keys[0].visible,"clear frame")
			mouse(edge,true)
			await settle()
			expect(not shelf.visible,"drag")
			mouse(center)
			mouse(edge)
			await settle()
			expect(shelf.visible and dock._last_alpha==1. and not dock.pinned,"edge")
			var prev:=0.
			for link in shelf.get_children():
				var r:Rect2=link.get_global_rect()
				expect(r.position.x>=prev and r.end.x<=dock.size.x and r.size.x>=link.get_combined_minimum_size().x,"text: "+str(link.name))
				prev=r.end.x
			mouse(center)
			await settle(2.)
			expect(not shelf.visible and not dock.items[2].visible,"fold")
			tab()
			await settle(2.)
			expect(dock.pinned and shelf.visible and dock.spell_keys[0].visible,"pinned")
			tab()
			await settle()
			expect(not shelf.visible,"unpin")
			await click(dock.commands)
			expect(dock.pinned and shelf.visible,"click commands")
			await click(dock.items[0])
			expect(g.hud.page=="finder" and not dock.pinned,"click instances")
			tab()
			await settle()
			expect(g.hud.page=="finder" and not dock.pinned,"journal tab")
			g.hud.close()
			mouse(center)
			await settle()
			mouse(Vector2(60,40))
			await settle()
			expect(dock.spell_keys[0].visible and not shelf.visible,"school peek")
			mouse(center)
			await settle()
			expect(not dock.spell_keys[0].visible,"no stray spell hits")
			if width==1440:
				tab()
				await settle()
				await click(shelf.get_node("WavesFive" if mode else "WavesTwenty"))
				expect(g.endless.active and g.endless.group_size==(5 if mode else 20),"wave button")
				tab()
				await settle()
				expect(not dock.pinned and not dock.is_visible_in_tree() and g.valid_lock(),"target cycle")
				g.city()
				await process_frame
	print("HUB_COMMANDS checks=",assertions," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
