extends RefCounted

func run(t,keys) -> void:
	var game=t.g
	var water:ShaderMaterial=game.world.harbor_surface
	var story=game.world.first_light
	var table=game.crossroads
	var original:Dictionary=game.profile.duplicate(true)
	var previous:bool=game.is_physics_processing()
	game.set_physics_process(false)
	game.city()
	table=game.crossroads
	var initial:Vector3=table.fragment.position
	t.check(story.active and story.lights==Vector4.ZERO and water.get_shader_parameter("beyond_ice"),"The crossing starts dark under the ice")
	t.check(game.travelers.size()==12 and table.guests.size()==4 and game.travelers[0].mount==0,"Two pairs meet without replacing the mounted visitors")
	for node in game.world.stage.get_children():
		var script=node.get_script()
		t.check(not script or not script.resource_path.ends_with("/harbor_standards.gd"),"No heraldic cloth remains on the waterfront")
	for id in [4,5,6,15]:
		t.check(not game.world.stage.get_node("Joint0/Joint1/Joint%d"%id).visible,"Baked pennons and their finials are hidden")
	await keys.settle()
	await t.snap("Lysmer-Before")
	t.step(103)
	t.check(story.lights.x>.99 and story.lights.z==0. and story.lights.y==0. and story.lights.w==0.,"One light precedes the answer")
	await t.snap("First-Light")
	var frozen:Vector3=table.fragment.position
	var time:float=story.elapsed
	keys.press_key(KEY_J)
	t.step(130)
	t.check(story.elapsed==time and frozen==table.fragment.position,"Opening the journal freezes the gathering and its light")
	keys.press_key(KEY_ESCAPE)
	t.step(116)
	t.check(story.lights.z>.9 and story.lights.y==0. and story.lights.w==0.,"The opposite bay answers before the distant houses")
	t.check(table.fragment.position.distance_to(initial)>.75,"The suspended shard moves between traders")
	t.check(water.get_shader_parameter("window_light")==story.lights,"The harbor receives the current light levels")
	await keys.settle()
	await t.snap("Lysmer-Reply")
	var visitor=game.travelers[0]
	var pointer=game.world.camera.unproject_position(visitor.node.position+Vector3.UP*1.6)
	keys.click(pointer,MOUSE_BUTTON_RIGHT)
	await keys.settle()
	t.check(game.hud.page=="inspect" and game.inspected.tag==visitor.tag,"Right click seats a mounted visitor at the table")
	if game.hud.page!="inspect":return
	var visit=game.hud.modal.find_child("UsualTable",true,false)
	if not is_instance_valid(visit):
		t.check(false,"Conversation panel exists")
		return
	var painting:Texture2D=visit.get_child(0).texture
	t.check(painting!=null and painting.resource_path=="res://art/the_usual_table.png","The client loads the imported table painting")
	var greeting:String=visit.line.text
	var start_hand:String=visit.held.text
	keys.click_control(visit,"TableAsk")
	await keys.settle()
	t.check(visit.line.text!=greeting,"The visitor answers a question")
	await t.snap("Table")
	keys.click_control(visit,"TableTrade")
	await keys.settle()
	t.check(visit.held.text!=start_hand and game.profile==original,"A keepsake changes hands without spending Spellings")
	keys.click_control(visit,"TableTrade")
	t.check(visit.held.text==start_hand,"The same visitor can trade back")
	keys.press_key(KEY_ESCAPE)
	await keys.settle()
	t.check(game.hud.page.is_empty(),"Escape leaves the table")
	game.world.distance=12.8
	game.player.position=Vector3(7.31,0,6.14)
	game.world.follow(game.player.position,1.,true)
	await keys.settle()
	await t.snap("Crossroads")
	for seat in table.SEATS:
		var actor=game.travelers[seat]
		var point:Vector3=actor.node.position+Vector3.UP*1.35
		game.world.follow(actor.node.position,1.,true)
		t.check(is_same(game.pick_traveler(game.world.camera.unproject_position(point)),actor),"The seated traveler remains inspectable")
	game.world.distance=16.
	game.player.position=Vector3(6.11,0,-2.1)
	game.world.follow(game.player.position,1.,true)
	t.step(150)
	t.check(story.lights.y>.64 and story.lights.w>.51 and not story.active,"Approaching the shore awakens the distant pair once")
	await keys.settle()
	await t.snap("Below-The-Ice")
	game.join(0)
	t.check(not game.town and game.companions.size()==4 and not is_instance_valid(table),"Joining immediately frees the exchange and brings the full party")
	t.check(story.lights==Vector4.ZERO and not water.get_shader_parameter("beyond_ice"),"No homeward lights bleed into combat")
	game.city()
	t.step(34)
	game.join(1)
	t.check(not game.town and game.site==1 and not story.active,"Departing mid-reply requires no cinematic or timer")
	t.check(game.profile==original,"The crossing and the visitors do not alter progress")
	game.set_physics_process(previous)
