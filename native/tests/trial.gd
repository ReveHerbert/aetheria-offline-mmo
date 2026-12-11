extends Node
var errors=[]
var captured=[]
var g
func check(ok:bool,what:String):
	if not ok:
		errors.append(what);push_error(what)
func key(code,down=true):
	var e=InputEventKey.new();e.physical_keycode=code;e.pressed=down
	g._unhandled_input(e)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var where=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):where=arg.trim_prefix("--capture=")
	if where!="":
		var path=where.path_join(label+".png")
		check(get_viewport().get_texture().get_image().save_png(path)==OK,"Save "+label)
		captured.append(path)
func step(n:int):
	for i in n:g._physics_process(1./60)
func run(game):
	g=game;g.set_physics_process(false)
	check(g.town and g.travelers.size()==12 and g.routes.size()==18,"Capital and routes")
	step(4);await snap("Lysmer")
	key(KEY_C);check(g.hud.page=="wizard","Appearance");g.equip("wizard",5);g.hud.close()
	key(KEY_M);check(g.riding,"Mount");key(KEY_M)
	key(KEY_I);check(g.hud.page=="equipment" and not g.owns("equipment",1),"Starting inventory");g.hud.close()
	var destination=g.world.ground_point(get_viewport().get_visible_rect().size*.54)
	if destination!=null:
		var click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_RIGHT;click.pressed=true;click.position=get_viewport().get_visible_rect().size*.54
		var old=g.player.position;g._unhandled_input(click);step(20);check(g.player.position.distance_to(old)>.15,"Mouse navigation")
	key(KEY_J);check(g.hud.page=="finder","Group finder");g.join(0)
	check(g.companions.size()==4 and g.enemies.size()==3,"Five-person party")
	key(KEY_1);check(g.cooldowns[1]>0 and g.bolts.size()==1,"1 Starbolt");key(KEY_1,false);step(32)
	key(KEY_2);check(g.cooldowns[2]>0 and g.enemies.any(func(e):return e.mark>0),"2 Frostbind")
	key(KEY_3);check(g.meteors.size()==1,"3 Falling Star")
	key(KEY_4);check(g.cooldowns[4]>0,"4 Chain Lightning")
	key(KEY_5);check(not g.dragon_pass.is_empty(),"5 Dragonsong")
	step(21);await snap("Drowned-Belfry")
	key(KEY_SPACE);check(g.invulnerable>0,"Mist Step");step(12)
	g.hp=120;key(KEY_H);check(g.potions==1 and g.hp>120,"Crimson Tonic")
	g.join(17);step(76);check(g.enemies.size()==1 and g.hazards.any(func(h):return h.kind=="breath"),"Vaelora breath")
	await snap("Vaelora-Inhale");step(58);await snap("Vaelora-White-Breath")
	var routes_cleared=[]
	for id in range(18):
		g.join(id)
		for frame in range(16000):
			if g.hud.page=="result":break
			g.held_basic=true
			if frame%35==0:
				if g.mana>66:g.cast(2);g.cast(3)
				elif g.mana>40:g.cast(4)
				g.cast(5)
				if g.hp<175:g.cast(7)
			g._physics_process(1./60)
			if frame%150==0:await get_tree().process_frame
		check(g.hud.page=="result" and g.hp>0,"Expedition %d"%id)
		if g.hp>0:routes_cleared.append(id)
	g.city();g.equip("equipment",1);check(g.profile.focus==1 and g.owns("equipment",2),"Foci recovered and equipped")
	if not g.save_path.begins_with("user://"):
		g.profile.focus=0;g.profile.look=0;g.load_profile()
		check(g.profile.focus==1 and g.profile.look==5 and g.profile.clears.size()==18,"Saved Wizard restored")
	g.hud.open("settings");check(g.hud.page=="settings","Graphics menu");g.hud.close()
	g.join(17);g.hp=0;step(1);check(g.hud.page=="result","Defeat")
	g.join(17);check(g.hp==320 and g.enemies.size()==1,"Retry")
	print("NATIVE_QA ",JSON.stringify({"gpu":RenderingServer.get_video_adapter_name(),"rt_supported":g.world.rt_supported,"cleared":routes_cleared,"captures":captured,"failures":errors}))
	get_tree().quit(0 if errors.is_empty() else 1)
