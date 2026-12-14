extends SceneTree

# Exercise the same GUI dispatch path as a player. A frozen simulation keeps
# the scene, avatar, health and timer comparable between the two views.
var folder:=OS.get_environment("APPDATA")
var game
var errors:=[]
var checks:=0
var headless:=DisplayServer.get_name()=="headless"
var frames:={}

func _initialize():
	var path:=folder.replace("\\","/").simplify_path()
	if not path.get_file().begins_with("cypress-lens-") or OS.get_environment("LOCALAPPDATA")!=folder or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(path+"/") or FileAccess.file_exists("user://lysmer.cfg") or OS.get_cmdline_user_args()!=PackedStringArray(["--lens-proof"]):
		quit(3)
		return
	if not headless:
		root.set_flag(Window.FLAG_NO_FOCUS,true)
		root.position=Vector2i(-7300,-7300)
		root.set_flag(Window.FLAG_BORDERLESS,true)
	root.set_meta(&"realm_choice",false)
	create_timer(90.).timeout.connect(func():quit(124))
	begin.call_deferred()

func expect(ok:bool,what:String):
	checks+=1
	if not ok:
		errors.append(what)
		print("FAIL ",what)

func settle():
	for n in 3:await process_frame

func key(code:Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)
		await process_frame
	await settle()

func hover(at:Vector2):
	var motion:=InputEventMouseMotion.new()
	motion.position=at
	motion.global_position=at
	root.push_input(motion,true)

func pointer(at:Vector2):
	hover(at)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=at
		e.global_position=at
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(e,true)
	await settle()

func tap(control:Control,tag:String):
	var area:=control.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,control.size)
	var screen:=root.get_visible_rect()
	expect(control.is_visible_in_tree() and screen.encloses(area),tag+" visible")
	print("BUTTON ",tag," ",area," at 960x540 ",(area.get_center()/screen.size*Vector2(960,540)).round())
	await pointer(area.get_center())

func shot(label:String):
	await settle()
	if not headless:await RenderingServer.frame_post_draw
	var camera:Camera3D=game.world.camera
	var seat:Vector3=game.player.position+Vector3.UP*1.52
	if game.riding:seat.y+=1.38+preload("res://code/mount_stature.gd").shoulder(game)
	var pos:=camera.unproject_position(seat)
	frames[label]={"screen":str(root.get_visible_rect().size),"mmo":game.world.mmo,"eye":str(camera.global_position),"subject":str(seat),"projection":str(pos),"fov":camera.fov}
	expect(camera.global_transform.is_finite() and camera.is_position_in_frustum(seat),label+" framing")
	if headless:return
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty():
		errors.append(label+" missing")
		return
	expect(image.save_png(folder.path_join(label+".png"))==OK,label+" PNG")
	var low:=1.
	var high:=0.
	for i in 24:
		for j in 16:
			var value:=image.get_pixel(int((i+.5)*image.get_width()/24.),int((j+.5)*image.get_height()/16.)).get_luminance()
			low=minf(low,value)
			high=maxf(high,value)
	expect(high-low>.09,label+" contrast")

func change(label:String):
	var town:bool=game.town
	var view:bool=game.world.mmo
	var position:Vector3=game.player.position
	var mounted:bool=game.riding
	var timer:float=game.arena.time_left
	var health:float=game.hp
	hover(root.get_visible_rect().get_center())
	await settle()
	await key(KEY_ESCAPE)
	if town:
		if not is_instance_valid(game.frost_gate):
			errors.append(label+" winter menu")
			return
		var options:=game.frost_gate.find_child("Settings",true,false) as Button
		if options==null:
			errors.append(label+" settings")
			return
		await tap(options,"Options")
	if game.arena.state=="paused":
		var panel=game.arena.view
		panel._layout()
		var box:Rect2=panel._boxes.camera
		var point:Vector2=panel.get_global_transform_with_canvas()*(panel._origin+box.get_center()*panel._zoom)
		expect(panel.pick(point)=="camera","arena hit test")
		await pointer(point)
		await shot("arena-pause")
	else:
		if game.hud.page!="pause":
			errors.append(label+" pause menu")
			return
		var menu=game.hud.modal.find_child("PauseMenu",true,false)
		await tap(menu.camera_button,label)
		expect(menu.camera_button.text.contains("ARPG" if view else "MMO"),label+" caption")
		expect(menu.travel_keys.text.contains("LMB")==view,label+" hints")
		expect(root.get_visible_rect().encloses(game.hud.modal.get_global_rect()),label+" bounds")
		if label=="hub-mmo":await shot("hub-pause")
	await key(KEY_ESCAPE)
	expect(game.world.mmo!=view,label+" view")
	expect(game.riding==mounted and game.player.position==position,label+" position")
	expect(game.hp==health and game.arena.time_left==timer,label+" simulation")
	expect(game.arena.state=="battle" or game.hud.page=="",label+" back to play")
	await shot(label)

func combat_kit(pvp:bool):
	if game.get("watch_spells")==null:return
	var kit=game.watch_spells
	var a=game.arena
	var hp:float=game.hp
	var origin:Vector3=game.player.position
	expect(kit.visible and game.potions==1,"kit on entry")
	await key(KEY_H)
	expect(game.potions==1,"no potion waste")
	await key(KEY_8)
	var cover:float=kit.shield
	expect(cover==.25*float(a.VITALITY if pvp else game.armour),"shield amount")
	if pvp:
		a._hurt(a.units[3],a.units[0],1.)
		expect(a.units[0].hp==a.VITALITY,"PvP absorption")
	else:
		game.invulnerable=0.
		game.damage_player(4.)
		expect(game.hp==hp,"PvE absorption")
	expect(kit.shield<cover,"shield was consumed")
	await key(KEY_8)
	expect(kit.shield<cover,"no cooldown reset")
	kit.step(6.)
	expect(kit.shield==0. and kit.ward_cd>0.,"expires")
	var rivals:Array=a.units.slice(3) if pvp else game.enemies
	expect(rivals.size()>=2,"multiple enemies")
	for foe in rivals:foe.node.position=origin+Vector3.RIGHT*.5
	await key(KEY_9)
	for foe in rivals:
		expect(foe.stun>0. if pvp else foe.frozen>0.,"group stun")
	expect(kit.pulse_cd>0.,"stun cooldown")
	var ally:Dictionary=a.units[1] if pvp else game.companions[0]
	if pvp:expect(ally.stun==0. and a.units[0].stun==0.,"allies safe")
	ally.hp=ally.max_hp*.2
	kit.drink(ally)
	var after:float=ally.hp
	expect(after>ally.max_hp*.2 and game.potions==1,"independent bottle")
	ally.hp=ally.max_hp*.2
	kit.drink(ally)
	expect(ally.hp<after,"no second bottle")
	if pvp:a.units[0].hp=a.VITALITY*.25
	else:game.hp=hp*.25
	await key(KEY_H)
	expect(game.potions==0,"potion consumed")
	var healed:float=a.units[0].hp if pvp else game.hp
	expect(healed>(a.VITALITY if pvp else hp)*.25,"potion heals")
	await key(KEY_H)
	expect((a.units[0].hp if pvp else game.hp)==healed,"potion stays empty")

func orbit_left():
	var v=game.world.view
	var point:=root.get_visible_rect().size*Vector2(.44,.55)
	hover(point)
	var down:=InputEventMouseButton.new()
	down.position=point
	down.button_index=MOUSE_BUTTON_LEFT
	down.button_mask=MOUSE_BUTTON_MASK_LEFT
	down.pressed=true
	var target=game.walk_target
	var old:float=v.yaw if game.world.mmo else v.top_turn
	var pitch:float=v.pitch if game.world.mmo else v.top_tilt
	root.push_input(down,true)
	expect(v._pressed,"left captured")
	v._since-=320
	var motion:=InputEventMouseMotion.new()
	motion.relative=Vector2(70,23)
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	motion.position=point+motion.relative
	root.push_input(motion,true)
	root.push_input(motion,true)
	var current:float=v.yaw if game.world.mmo else v.top_turn
	expect(absf(current-old)>.46 and absf((v.pitch if game.world.mmo else v.top_tilt)-pitch)>.09,"continuous orbit")
	down.pressed=false
	down.button_mask=0
	root.push_input(down,true)
	motion.button_mask=0
	root.push_input(motion,true)
	expect(not v._pressed and is_equal_approx(v.yaw if game.world.mmo else v.top_turn,current),"release stops orbit")
	expect(game.walk_target==target,"no unwanted move")
	if not game.world.mmo:
		await key(KEY_HOME)
		expect(v.top_turn==0. and v.top_tilt==0.,"ARPG reset")
	else:
		v.yaw=old
		v.pitch=pitch

func begin():
	game=load("res://realm.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	if headless:root.size=Vector2i(1280,720)
	await settle()
	expect(game.town and not game.world.mmo,"fresh session")
	await key(KEY_I)
	expect(game.hud.page=="" and game.town,"I unbound")
	await key(KEY_TAB)
	expect(game.arena.state=="lobby","Tab opens PvP")
	if not headless:root.get_texture().get_image().save_png(folder.path_join("lobby.png"))
	game.arena.leave()
	await settle()
	if headless:await orbit_left()
	expect(game.target_plate.has_node("VisibleNames"),"world labels")
	await shot("hub-arpg")
	await change("hub-mmo")
	if headless:await orbit_left()
	if errors.is_empty():
		var point:=root.get_visible_rect().size*Vector2(.58,.54)
		await pointer(point)
		expect(game.walk_target==null,"MMO floor tap")
		if headless:
			var v=game.world.view
			var old:float=v.yaw
			var btn:=InputEventMouseButton.new()
			btn.position=point
			btn.button_index=MOUSE_BUTTON_RIGHT
			btn.pressed=true
			root.push_input(btn,true)
			var motion:=InputEventMouseMotion.new()
			motion.button_mask=MOUSE_BUTTON_MASK_RIGHT
			motion.relative=Vector2(126,21)
			motion.position=point+motion.relative
			root.push_input(motion,true)
			btn.pressed=false
			btn.position=motion.position
			root.push_input(btn,true)
			expect(absf(v.yaw-old)>.25 and not v._pressed and game.hud.page=="","orbit gesture")
			await key(KEY_HOME)
			for i in 140:game.world.follow(game.player.position,1./60.,true)
			expect(game.world.view_direction(Vector3.FORWARD).dot(game.player.basis.z)>.999,"Home recenter")
		game.profile.mount=0
		await key(KEY_Z)
		expect(game.riding,"Z mount")
		game.player.position.y=12.
		game.world.follow(game.player.position,0.,true)
		await shot("flight-mmo")
		await change("flight-arpg")
		game.player.position.y=0.
		await key(KEY_Z)
		expect(not game.riding,"Z dismount")
		game.join(0)
		await shot("dungeon-arpg")
		if headless:await orbit_left()
		await change("dungeon-mmo")
		await combat_kit(false)
		game.city()
		game.arena.open()
		game.arena.set_format(3)
		game.arena.start()
		await shot("arena-mmo")
		if headless:await orbit_left()
		await change("arena-arpg")
		if headless:await orbit_left()
		await combat_kit(true)
		game.arena.leave()
		expect(game.town and not game.world.mmo,"return")
	var file:=FileAccess.open(folder.path_join("framing.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(frames,"  "))
	file.close()
	expect(frames.size()==10,"complete tour")
	print("LENS_WALK checks=",checks," errors=",errors)
	game.end_session(0 if errors.is_empty() else 1)
