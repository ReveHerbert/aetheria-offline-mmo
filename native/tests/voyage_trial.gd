extends RefCounted

const ITINERARY := [3,1,17]
const SIGNS := {3:"Voyage-Choir", 1:"Voyage-Glasswater"}

var trial
var game
var input
var wizard
var rendered: bool
var first_profile: Dictionary
var report := {"routes":[], "chambers":[], "samples":[], "journals":[], "signs":[], "returned":false}

func _init(harness, controls) -> void:
	trial = harness
	game = trial.g
	input = controls
	wizard = preload("res://tests/aurel_trial.gd").new(harness,controls)
	rendered = DisplayServer.get_name()!="headless"

func click_ground(at: Vector3) -> void:
	input.click(game.world.camera.unproject_position(game.bound(at)))

func measure(label: String, shot: String = "") -> Dictionary:
	# Give the old room's queued nodes and the new UI layout time to settle.
	# Only this stack frame retains the pixel readback, including when a
	# published screenshot and a chamber sample occur on the same frame.
	await input.settle()
	await trial.get_tree().process_frame
	var sample := {"stage":label, "texture_bytes":null, "video_bytes":null, "buffer_bytes":null,
			"engine_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC)), "render_px":null, "varied":false}
	if rendered:
		await RenderingServer.frame_post_draw
		sample.texture_bytes = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
		sample.video_bytes = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
		sample.buffer_bytes = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)
		var frame: Image = trial.get_viewport().get_texture().get_image()
		if frame == null or frame.is_empty():
			trial.check(false,"Nonempty frame at " + label)
		else:
			var px := frame.get_size()
			sample.render_px = [px.x,px.y]
			var middle := frame.get_pixelv(px/2)
			for point in [Vector2(.31,.43),Vector2(.57,.48),Vector2(.68,.57),Vector2(.42,.64)]:
				if frame.get_pixelv(Vector2i(Vector2(px)*point)) != middle:
					sample.varied = true
					break
			trial.check(sample.varied and px in [Vector2i(1280,720),Vector2i(1920,1080)]
					and DisplayServer.window_get_size()==px,"Visible scene and native window match at " + label)
			if not shot.is_empty():
				var path: String = trial.capture_path(shot)
				if not path.is_empty():trial.save_frame(frame,path)
	report.samples.append(sample)
	return sample

func harbor(returning: bool) -> void:
	var dock = game.hud.harbor_dock
	var items: Array = dock.items
	var mount := "mount%d" % int(first_profile.mount)
	trial.check(game.town and game.hud.page.is_empty() and game.world.stage_asset=="lysmer"
			and game.travelers.size()==12 and game.world.camera.is_current(),"The populated harbor is active")
	trial.check(dock.is_visible_in_tree() and dock.hero_name==first_profile.hero_name and dock.wizard_look==first_profile.look
			and dock.mount_type==first_profile.mount and dock.focus_id==first_profile.focus
			and items.all(func(item):return is_instance_valid(item.art)),"Harbor art and Wizard selections are present")
	trial.check(items.map(func(item):return item.title)==["Expeditions","Wizard","Equipment","Stables"]
			and game.FOCI[first_profile.focus] in items[2].tooltip_text,"The four harbor controls display the active equipment")
	trial.check(game.profile.hero_name==first_profile.hero_name and game.profile.look==first_profile.look
			and game.profile.mount==first_profile.mount and game.player.get_node("Figure").scene_file_path.ends_with("/wizard%d.scn"%int(first_profile.look)),
			"The Wizard's name, robe and chosen mount survive travel")
	for i in 3:
		trial.check(game.world.cached_scenes.has("mount%d"%i),"The harbor residents display mount %d"%i)
	if returning:
		input.press_key(KEY_M)
		await input.settle()
		trial.check(game.riding and is_instance_valid(game.mounted) and game.mounted.scene_file_path.ends_with("/"+mount+".scn"),
				"M saddles the same selected mount on the return to Lysmer")
		# Ride across the dock using the same click-to-move control as combat.
		var start: Vector3 = game.player.position
		click_ground(start+Vector3(2.8,0.,-.6))
		for i in 75:
			await trial.get_tree().physics_frame
			if game.player.position.distance_to(start)>=2.4:break
		trial.check(game.player.position.distance_to(start)>=2.4,"The returning Wizard can ride along the quay")
	await measure("Lysmer return" if returning else "Lysmer departure","Voyage-Homecoming" if returning else "Voyage-Departure")

func queue_route(site: int, from_site: int) -> bool:
	input.press_key(KEY_J)
	await input.settle()
	var modal = game.hud.modal
	var journal = modal.find_child("ExpeditionJournal",true,false) if is_instance_valid(modal) else null
	trial.check(game.hud.page=="finder" and is_instance_valid(journal),"J opens the expedition journal from the harbor or debrief")
	if not is_instance_valid(journal):return false
	var arena:=modal.find_child("OpenArena",true,false) as Button
	trial.check((is_instance_valid(arena) and arena.is_visible_in_tree())==(from_site<0),
			"Arena is available in the harbor journal only")
	if from_site>=0:
		trial.check(journal.selected_id==from_site and not journal.selected_high_tide,"The debrief journal reopens on the completed route")
	if site>=10:
		if not input.click_control(modal,"RaidTab"):return false
		await input.settle()
	var list := modal.find_child("Destinations",true,false) as ItemList
	if not is_instance_valid(list):
		trial.check(false,"The journal's expedition list is present")
		return false
	# Give the list focus with a physical click, then use the normal native
	# list-navigation keys. This also reaches the last row on a 720p display.
	input.click(list.get_global_transform_with_canvas()*Vector2(35.,list.get_item_rect(0).size.y*.5))
	input.press_key(KEY_HOME)
	for i in (site-10 if site>=10 else site):input.press_key(KEY_DOWN)
	await input.settle()
	var selected: bool = journal.selected_id==site and not journal.selected_high_tide
	trial.check(selected,"Mouse and keyboard select "+str(game.routes[site].name))
	if not selected:return false
	report.journals.append({"from":from_site,"to":site,"selected":journal.selected_id})
	if not input.click_control(modal,"EnterExpedition"):return false
	await input.settle()
	trial.check(not game.town and game.site==site and game.chamber==0 and game.hud.page.is_empty(),"Instant queue enters the selected expedition")
	return not game.town and game.site==site

func room_entry(site: int, index: int) -> void:
	var label: String = "%s / %s" % [game.route().name,game.room().get("name","Chamber %d" % (index+1))]
	var sample := await measure(label)
	var party_nodes: Array = []
	for ally in game.companions:
		if is_instance_valid(ally.node) and ally.node.is_inside_tree() and ally.hp>0.:party_nodes.append(ally.node.get_instance_id())
	var looks: Array = [int(game.profile.look)]
	var roles: Array = []
	for ally in game.companions:
		looks.append(int(ally.look))
		roles.append(ally.role)
	var count:=19 if site>=10 else 4
	var healthy: bool = party_nodes.size()==count and game.hp>0. and game.enemies.any(func(foe):return foe.hp>0.)
	trial.check(healthy and game.world.camera.is_current() and game.world.stage.is_inside_tree()
			and game.hud.fight_hud.is_visible_in_tree(),"Live Wizard, %d companions and an enemy in %s"%[count,label])
	trial.check(roles.size()==count and roles.slice(0,4)==["Warden","Mender","Evoker","Invoker"]
			and roles.count("Mender")== (4 if site>=10 else 1) and looks.all(func(look):return game.world.cached_scenes.has("wizard%d"%look))
			and game.world.cached_scenes.has(game.world.stage_asset),"Party roles, Wizard scenes and the active stage are present in "+label)
	trial.check(not game.hud.harbor_dock.is_visible_in_tree() and game.hud.harbor_dock.items.all(func(item):return item.art==null),
			"Harbor controls release their texture references in "+label)
	var mounts: Array = game.world.cached_scenes.keys().filter(func(key):return String(key).begins_with("mount"))
	trial.check(mounts.is_empty(),"No harbor mount scene remains cached in "+label)
	var detail := {"site":site, "index":index, "stage":game.world.stage_asset, "party":party_nodes.size(),
			"healthy":healthy, "mounts_cached":mounts.size(), "render_px":sample.render_px,
			"varied":sample.varied, "texture_bytes":sample.texture_bytes, "video_bytes":sample.video_bytes}
	report.chambers.append(detail)
	print("VOYAGE_CHAMBER ",JSON.stringify(detail))
	if index==game.route().rooms.size()-1 and site==3:
		click_ground(Vector3(-2.,0.,-1.6))
	else:
		click_ground(game.player.position + Vector3(1.35,0.,-.35))

func landmark(site: int, boss: Dictionary) -> bool:
	if not SIGNS.has(site) or site in report.signs or boss.is_empty():return false
	if site==3:
		if not boss.get("ithren",false) or not is_instance_valid(game.tidal_organ) or game.tidal_organ.active_bank<0:return false
		trial.check(game.tidal_organ.get_parent()==game.world.stage and is_instance_valid(game.tidal_organ.get_node_or_null("CarvedFront")),
				"Ithren's real cast voices the carved organ")
	else:
		if not boss.get("velis",false) or not game.hazards.any(func(h):return h.kind=="pearl_gaze" and h.open):return false
		trial.check(game.world.stage_asset=="glassvault","The iris opens in the Glasswater Vault")
	await measure(str(game.route().name)+" / encounter",SIGNS[site])
	report.signs.append(site)
	return true

func expedition(site: int) -> void:
	var started := Time.get_ticks_msec()
	var seen := -1
	var next_attack := 0.
	while Time.get_ticks_msec()<started+160000 and not game.run_finished:
		await trial.get_tree().physics_frame
		if game.run_finished:break
		if game.chamber!=seen:
			seen=game.chamber
			await room_entry(site,seen)
		if game.end_clock>0.:continue
		var boss: Dictionary = game.boss_actor()
		if SIGNS.has(site) and not boss.is_empty() and site not in report.signs:
			if not await landmark(site,boss):continue
			if site==1:input.press_key(KEY_2)
		if game.clock>=next_attack:
			wizard.fight_live()
			next_attack=game.clock+.12
	var cleared: bool = game.hp>0. and game.run_finished and game.hud.page=="result"
	trial.check(cleared,"The live party clears "+str(game.routes[site].name))
	if not cleared:return
	await input.settle()
	var destination := game.hud.modal.find_child("ResultDestination",true,false) as Label
	trial.check(is_instance_valid(destination) and destination.text==game.routes[site].name,"Debrief title matches the route")
	var passage: Dictionary = game.passage_report()
	trial.check(passage.rows.size()==game.route().rooms.size() and passage.rows.all(func(row):return row.state=="cleared" and row.duration_ms>0)
			and game.passage_best_ms(site,false)==passage.elapsed_ms and int(game.profile.clears.get(str(site),0))==1,
			"The debrief and first-victory record contain every chamber")
	report.routes.append({"site":site, "destination":game.routes[site].name, "chambers":passage.rows.size(),
			"wall_s":snappedf((Time.get_ticks_msec()-started)*.001,.001), "combat_s":game.run_clock,
			"elapsed_ms":passage.elapsed_ms,"wizard_hp":game.hp})
	await measure(str(game.route().name)+" / debrief")

func run() -> Dictionary:
	var started := Time.get_ticks_msec()
	if game.save_path=="user://lysmer.cfg":
		game.save_path = "user://voyage-qa-%d.cfg" % OS.get_process_id()
	trial.check(game.town and game.profile.clears.is_empty() and game.profile.passage_records.is_empty(),
			"A fresh Wizard begins in Lysmer with empty expedition records")
	first_profile=game.profile.duplicate(true)
	report["headless"] = not rendered
	report["renderer"] = RenderingServer.get_current_rendering_method()
	report["driver"] = RenderingServer.get_current_rendering_driver_name()
	report["gpu"] = RenderingServer.get_video_adapter_name()
	if rendered:
		if "--voyage-opengl" in OS.get_cmdline_user_args():
			trial.check(report.renderer=="gl_compatibility" and str(report.driver).begins_with("opengl"),"The OpenGL voyage uses the desktop compatibility renderer")
		else:
			trial.check(report.renderer=="forward_plus" and report.driver=="vulkan","The Windows voyage uses Vulkan Forward+")
	game.hud.refresh(0.)
	await harbor(false)
	var from_site := -1
	for site in ITINERARY:
		if not await queue_route(site,from_site):break
		await expedition(site)
		if game.hud.page!="result" or game.hp<=0.:break
		from_site=site
	if from_site==ITINERARY.back() and input.click_control(game.hud.modal,"ReturnToLysmer"):
		await input.settle()
		await harbor(true)
		report.returned=game.town and game.riding
	var saved := ConfigFile.new()
	trial.check(saved.load(game.save_path)==OK and saved.get_value("wizard","clears",{})==game.profile.clears
			and saved.get_value("wizard","passage_records",{})==game.profile.passage_records,
			"The native save contains the three route records displayed during this session")
	trial.check(report.returned and report.routes.size()==3 and report.journals.size()==3 and report.chambers.size()==7
			and report.signs==[3,1] and game.profile.clears.size()==3,"A single uninterrupted voyage returns home after all seven chambers")
	report["wall_s"] = snappedf((Time.get_ticks_msec()-started)*.001,.001)
	return report
