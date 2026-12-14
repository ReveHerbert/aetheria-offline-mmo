extends SceneTree

var checks:=0
var failed:={}
var folder:=OS.get_environment("APPDATA")

func _initialize():
	var clean:=folder.replace("\\","/").simplify_path()
	if not clean.get_file().begins_with("cypress-camera-") or OS.get_environment("LOCALAPPDATA")!=folder or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(clean+"/") or FileAccess.file_exists("user://lysmer.cfg") or DisplayServer.get_name()!="headless":
		quit(3)
		return
	create_timer(65.).timeout.connect(func():quit(124))
	begin.call_deferred()

func expect(ok:bool,what:String):
	checks+=1
	if not ok:failed[what]=failed.get(what,0)+1

func press(key:int,down:=true,pos:=Vector2(703,390),twice:=false)->InputEventMouseButton:
	var event:=InputEventMouseButton.new()
	event.button_index=key
	event.position=pos
	event.pressed=down
	event.double_click=twice
	return event

func drag(delta:Vector2)->InputEventMouseMotion:
	var event:=InputEventMouseMotion.new()
	event.relative=delta
	return event

class Field extends Node3D:
	var world
	var player:=Node3D.new()
	var profile:={"soothing":true,"mount":0,"school":1,"mount_sizes":{}}
	var hud:={"page":""}
	var arena:={"state":"","choosing":false,"_walk":null}
	var gates:=preload("res://code/world_paths.gd").new()
	var step_mark:={}
	var walk_target
	var ending_session:=false
	var run_finished:=false
	var mount_motion:={"landing":false}
	var rally:={"mode":""}
	var riding:=false
	var town:=true
	var toll
	var taps:=0
	var harbor_pad
	var enemies:=[]
	func _world_action(_event):
		taps+=1

func begin():
	root.size=Vector2i(1440,810)
	components()
	if "--integrated" in OS.get_cmdline_user_args():
		await integrated()
	await process_frame
	await create_timer(.25).timeout
	print("ORIVELDRA_CAMERA ",checks," checks, failures ",failed)
	quit(0 if failed.is_empty() and checks>20 else 1)

func components():
	var g:=Field.new()
	root.add_child(g)
	g.add_child(g.player)
	var w=load("res://code/world.gd").new()
	g.world=w
	g.add_child(w)
	w.sky_light=OmniLight3D.new()
	w.camera=Camera3D.new()
	w.environment_node=WorldEnvironment.new()
	w.environment_node.environment=Environment.new()
	for ob in [w.sky_light,w.camera,w.environment_node]:w.add_child(ob)
	var v=w.view
	var stage:=Node3D.new()
	w.add_child(stage)
	w.frame_stage(stage)
	w.perspective(false)
	w.distance=17.
	w.follow(Vector3.ZERO,0.,true)
	var first:Transform3D=w.camera.transform
	expect(not w.mmo and is_equal_approx(w.camera.fov,32.),"default")
	w.perspective(true)
	w.face_view(Vector3.FORWARD)
	w.follow(Vector3.ZERO,0.,true)
	expect(is_equal_approx(w.distance,4.65),"MMO initial zoom")
	expect(is_equal_approx(w.camera.fov,56.) and w.camera.position.z>4.,"shoulder")
	for key in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		var taps:int=g.taps
		expect(v.handle(g,press(key)),"press")
		expect(v.handle(g,drag(Vector2(140,12))),"orbit")
		expect(v.handle(g,press(key,false)),"release")
		expect(g.taps==taps and not v._pressed,"drag cannot activate target")
		w.follow(Vector3.ZERO,.05,true)
		var heading:Vector3=-w.camera.basis.z.slide(Vector3.UP).normalized()
		expect(w.view_direction(Vector3.FORWARD).dot(heading)>.999,"movement relative to orbit")
		v.handle(g,press(key))
		v.handle(g,press(key,false))
		expect(g.taps==taps+1,"tap exactly once")
		v.handle(g,press(key))
		v.release()
		v.handle(g,press(key,false))
		expect(g.taps==taps+1,"interrupted tap")
	v.orbit_pad(Vector2(.5,.2),.2)
	v.recenter_pad(g)
	for i in 150:w.follow(Vector3.ZERO,1./60.,true)
	expect(w.view_direction(Vector3.FORWARD).dot(g.player.basis.z)>.999,"pad recenter")
	v.handle(g,press(MOUSE_BUTTON_WHEEL_UP))
	var close:float=w.distance
	expect(close<4.65 and close>=2.4,"wheel")
	w.zone_camera(false)
	expect(is_equal_approx(w.distance,4.7),"combat zoom")
	w.distance=8.
	w.perspective(false)
	expect(w.distance==20.,"ARPG combat preserved")
	w.distance=22.
	w.zone_camera(true)
	w.follow(Vector3.ZERO,0.,true)
	expect(w.distance==17. and w.camera.transform.is_equal_approx(first),"exact ARPG return")
	w.perspective(true)
	expect(w.distance==close,"town zoom restored")
	w.zone_camera(false)
	expect(w.distance==8.,"combat zoom restored")
	w.perspective(false)
	expect(w.distance==22.,"ARPG combat restored")
	w.zone_camera(true)
	w.perspective(true)
	w.face_view(Vector3.FORWARD)
	var wall:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3(10,6,.35)
	wall.mesh=box
	wall.position=Vector3(0,2,2)
	stage.add_child(wall)
	w.frame_stage(stage)
	w.follow(Vector3.ZERO,0.,true)
	expect(w.camera.position.z<1.83 and w.camera.position.z>.2,"wall")
	w.perspective(false)
	w.perspective(true)
	w.follow(Vector3.ZERO,0.,true)
	expect(w.camera.position.z<1.83,"wall after reentry")
	wall.free()
	for i in 100:w.follow(Vector3.ZERO,1./60.,true)
	expect(w.camera.position.z>3.5,"wall cleared")
	g.riding=true
	g.player.position.y=8.
	for id in preload("res://code/mount_stature.gd").NATIVE.size():
		g.profile.mount=id
		for option in 3:
			g.profile.mount_sizes[str(id)]=option
			for turn in 4:
				w.face_view(Vector3.FORWARD.rotated(Vector3.UP,PI*.5*turn))
				w.follow(g.player.position,0.,true)
				var seat:Vector3=g.player.position+Vector3.UP*(2.98+preload("res://code/mount_stature.gd").shoulder(g))
				expect(w.camera.global_transform.is_finite() and w.camera.is_position_in_frustum(seat),"rider %d"%id)
	for mode in [false,true]:
		w.perspective(mode)
		expect(v.handle(g,press(MOUSE_BUTTON_LEFT,true,Vector2(723,389),true)),"dive ready")
		v.handle(g,drag(Vector2(2,106)))
		expect(v.dive_strength(.1)>0.,"dive")
		v.handle(g,press(MOUSE_BUTTON_LEFT,false))
		expect(v.dive_strength(.1)==0.,"dive ends")
	g.free()

func integrated():
	# Load the offline scene into a frozen test tree. No menu launcher, multiplayer
	# connection, live input or user profile is used.
	root.set_meta(&"realm_choice",false)
	var g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	await process_frame
	var w=g.world
	var a=g.arena
	var start:Vector3=g.player.position
	expect(g.town and not w.mmo and g.profile.camera_view=="arpg","fresh profile")
	g.winter_gate()
	g.choose_winter("settings")
	await process_frame
	await process_frame
	var menu=g.hud.modal.find_child("PauseMenu",true,false)
	if not menu:
		expect(false,"options menu")
		g.free()
		return
	var current=g.save_path
	g.save_path="user://no-such-directory/camera.cfg"
	menu.camera_button.pressed.emit()
	expect(not w.mmo and g.profile.camera_view=="arpg","save error rollback")
	g.save_path=current
	w.distance=15.
	for i in 3:
		menu.camera_button.pressed.emit()
		expect(w.mmo==(i%2==0),"options click")
		expect(menu.camera_button.text.contains("MMO" if w.mmo else "ARPG"),"camera button")
		expect(menu.travel_keys.text.contains("LMB")!=w.mmo and menu.orbit_hint.visible==w.mmo,"movement hints")
		expect(is_equal_approx(w.distance,4.65 if w.mmo else 15.),"alternating zoom")
		expect(g.player.position==start,"character unchanged")
		expect(g.hud.modal.get_combined_minimum_size().y<=790,"pause fits")
	expect(w.camera.is_position_in_frustum(g.player.position+Vector3.UP*1.6),"hub framing")
	var saved:=ConfigFile.new()
	expect(saved.load(g.save_path)==OK and saved.get_value("wizard","camera_view","")=="mmo","saved choice")
	g.profile.camera_view="arpg"
	g.load_profile()
	expect(g.profile.camera_view=="mmo","reload")
	g.hud.close()
	await process_frame
	var at:=Vector2(661,429)
	var yaw:float=w.view.yaw
	g._unhandled_input(press(MOUSE_BUTTON_LEFT,true,at))
	g._input(drag(Vector2(100,0)))
	g._input(press(MOUSE_BUTTON_LEFT,false,at))
	expect(not w.view._pressed and absf(w.view.yaw-yaw)>.2 and g.walk_target==null,"MMO drag")
	g._unhandled_input(press(MOUSE_BUTTON_LEFT,true,at))
	g._input(press(MOUSE_BUTTON_LEFT,false,at))
	expect(g.walk_target==null,"no click movement")
	g.set_camera_view(false)
	g._unhandled_input(press(MOUSE_BUTTON_LEFT,true,at))
	expect(g.walk_target!=null,"ARPG click")
	g.set_camera_view(true)
	expect(g.walk_target==null,"cancel old move order")
	g.toggle_mount()
	expect(g.riding,"mounted")
	g.player.position.y=8.
	w.follow(g.player.position,0.,true)
	g.hud.open("pause")
	await process_frame
	await process_frame
	menu=g.hud.modal.find_child("PauseMenu",true,false)
	var height:float=g.hud.modal.size.y
	print("MOUNTED_PAUSE ",g.hud.modal.size)
	expect(height<=790,"mounted menu fits")
	for i in 2:
		menu.camera_button.pressed.emit()
		expect(g.riding and g.player.position.y==8.,"still in flight")
	g.hud.close()
	g.player.position.y=0.
	g.toggle_mount()
	g.join(0)
	await process_frame
	await process_frame
	expect(w.mmo and not g.town and is_equal_approx(w.camera.fov,60.),"PvE entry")
	g.hud.open("pause")
	await process_frame
	await process_frame
	print("DUNGEON_PAUSE ",g.hud.modal.size)
	menu=g.hud.modal.find_child("PauseMenu",true,false)
	var pos:Vector3=g.player.position
	var health:float=g.hp
	for i in 2:
		menu.camera_button.pressed.emit()
		expect(w.mmo==(i==1) and g.player.position==pos and g.hp==health,"PvE switch")
	expect(g.hud.modal.size.y<=790,"dungeon pause fits")
	g.hud.close()
	g.city()
	await process_frame
	a.open()
	a.set_format(3)
	a.start()
	await process_frame
	expect(w.mmo and a.state=="battle" and w.camera.fov==60.,"arena shoulder")
	var hero=a.units[0]
	pos=hero.node.position
	var timer:float=a.time_left
	a._pause()
	await process_frame
	a.view._layout()
	var box:Rect2=a.view._boxes.camera
	var point:Vector2=a.view.get_global_transform_with_canvas()*(a.view._origin+box.get_center()*a.view._zoom)
	expect(a.view.pick(point)=="camera","arena camera action")
	a.handle(press(MOUSE_BUTTON_LEFT,true,point))
	expect(not w.mmo and a.state=="paused","arena click")
	a.pad_button(JOY_BUTTON_X)
	expect(w.mmo and a.state=="paused" and timer==a.time_left and pos==hero.node.position,"arena controller")
	a._pause()
	a.auto=true
	a.handle(press(MOUSE_BUTTON_LEFT,true,Vector2(713,499)))
	expect(a._walk==null and a.auto,"arena click keeps attack")
	a._keys[KEY_W]=true
	expect(a._direction().dot(w.view.direction(Vector3.FORWARD))>.999,"arena direction")
	a._keys.clear()
	a.leave()
	await process_frame
	expect(g.town and w.mmo,"back to town")
	var disk_path:String=g.save_path
	g.free()
	await process_frame
	await process_frame
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	expect(disk_path==g.save_path and g.profile.camera_view=="mmo" and g.world.mmo,"fresh scene restores camera")
	g.set_camera_view(false)
	expect(saved.load(g.save_path)==OK and saved.get_value("wizard","camera_view","")=="arpg","save return")
	g.free()
