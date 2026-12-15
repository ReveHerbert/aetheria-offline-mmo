extends RefCounted

const LOOK_CAPTURES = ["Wanderer","Queen","Stargazer","Oracle","Pilgrim","Exile"]
const CLIPS = ["idle","walk","cast","breath","fallen"]
var trial
var game
var input
var report := {"looks":0,"restored_rigs":0}

func _init(harness, viewport_input) -> void:
	trial=harness
	game=trial.g
	input=viewport_input

func select_row(list: ItemList, id: int) -> void:
	var row := list.get_item_rect(id)
	input.click(list.get_global_transform_with_canvas()*row.get_center())

func set_name(field: LineEdit, value: String) -> void:
	input.click(input.center(field))
	var select_all := InputEventKey.new()
	select_all.keycode=KEY_A
	select_all.physical_keycode=KEY_A
	select_all.ctrl_pressed=true
	for pressed in [true,false]:
		select_all.pressed=pressed
		trial.get_viewport().push_input(select_all,true)
	for letter in value:
		var event := InputEventKey.new()
		event.keycode=letter.to_upper().unicode_at(0) as Key
		event.physical_keycode=event.keycode
		event.unicode=letter.unicode_at(0)
		for pressed in [true,false]:
			event.pressed=pressed
			trial.get_viewport().push_input(event,true)
	input.press_key(KEY_ENTER)

func pose(player: AnimationPlayer, clip: String) -> void:
	player.play(clip,0.)
	player.seek(player.get_animation(clip).length*.63,true)
	player.advance(0.)

func verify_rig(figure: Node3D, id: int) -> void:
	var path := "res://assets/wizard%d.scn"%id
	var anim: AnimationPlayer = figure.get_node_or_null("Animator")
	if not is_instance_valid(anim) or not CLIPS.all(func(clip):return anim.has_animation(clip)):
		trial.check(false,"Appearance %d retains its five native animation clips"%id)
		return
	var reference: Node3D = load(path).instantiate()
	preload("res://code/churchwarden.gd").fit(reference,id,true)
	preload("res://code/wizard_astrolabe.gd").fit(reference,id)
	var fitting := figure.find_child("Astrolabe",true,false) as MeshInstance3D
	var field := game.player.get_node("Figure").find_child("Astrolabe",true,false) as MeshInstance3D
	var shared := fitting != null and field != null and fitting.mesh != null and fitting.mesh == field.mesh
	var rings := fitting.mesh as ArrayMesh if shared else null
	var triangles := int(rings.surface_get_array_index_len(0) / 3.0) if rings != null else 0
	trial.check(shared and fitting.mesh.get_surface_count() == 1 and triangles > 0 and triangles <= 1100
			and fitting.get_parent().name == field.get_parent().name,
			"The staff carries one shared astrolabe mesh in the atelier and the field for look %d" % id)
	if shared:
		report["staff_triangles"] = triangles
		var stones := 0
		for child in fitting.get_parent().get_children():
			if child is MeshInstance3D and child.material_override is ShaderMaterial \
					and child.material_override.shader == preload("res://code/wizard_moonstone.gdshader"):
				stones += 1
		trial.check(stones == 1, "The original moving jewel has one moonstone finish for look %d" % id)
	var socket := "Joint0/Joint1/Joint2/Joint3/Joint4" if id == 5 else "Joint0/Joint1/Joint2/Joint10"
	var pipe := figure.get_node_or_null(socket + "/Churchwarden") as MeshInstance3D
	var equipped := game.player.get_node_or_null("Figure/" + socket + "/Churchwarden") as MeshInstance3D
	trial.check(pipe != null and equipped != null and pipe.mesh != null and pipe.mesh == equipped.mesh
			and pipe.has_node("Smoke") == (id != 5), "The field and studio share the correct churchwarden fitting for look %d" % id)
	reference.hide()
	figure.get_parent().add_child(reference)
	var expected: AnimationPlayer = reference.get_node("Animator")
	var joints=figure.find_children("*","Node3D",true,false)
	# Any new rigid details must follow their original joint through a fall
	# and all returning clips, including when a cast follows the revival.
	var matches := true
	for clip in ["idle","walk","cast","breath"]:
		pose(anim,"fallen")
		pose(anim,clip)
		pose(expected,clip)
		for joint: Node3D in joints:
			var counterpart: Node3D = reference.get_node_or_null(figure.get_path_to(joint))
			if not is_instance_valid(counterpart) or not joint.transform.is_equal_approx(counterpart.transform):
				matches=false
				break
		if not matches:break
	trial.check(matches,"Appearance %d restores every articulated part after the fallen pose"%id)
	if matches:report.restored_rigs+=1
	reference.free()
	anim.play("idle",0.)
	anim.seek(0.,true)

func appearances() -> bool:
	var ground_camera: Camera3D=game.world.camera
	var camera_before := ground_camera.global_transform
	input.press_key(KEY_C)
	await input.settle()
	if game.hud.page!="wizard" or not is_instance_valid(game.hud.modal):
		trial.check(false,"C opens the Wizard atelier in Lysmer")
		return false
	var atelier=game.hud.modal.find_child("WizardAtelier",true,false)
	if not is_instance_valid(atelier):
		trial.check(false,"Native atelier is present")
		return false
	var list: ItemList=atelier.find_child("AppearanceList",true,false)
	var field: LineEdit=atelier.find_child("WizardName",true,false)
	if not is_instance_valid(list) or list.item_count!=LOOK_CAPTURES.size() or not is_instance_valid(field):
		trial.check(false,"All six Wizard appearances and the name field are available")
		return false
	trial.check(atelier.camera.get_viewport()==atelier.view and atelier.view.get_world_3d()!=ground_camera.get_world_3d(),
		"The atelier lights and camera belong to a separate live 3D world")
	set_name(field,"Maelin")
	await input.settle()
	trial.check(game.profile.hero_name=="Maelin","Typing a Wizard name updates the native profile")
	for id in LOOK_CAPTURES.size():
		select_row(list,id)
		await input.settle()
		var path := "res://assets/wizard%d.scn"%id
		var field_rig: Node3D = game.player.get_node("Figure")
		if not is_instance_valid(atelier.figure) or atelier.selected!=id or game.profile.look!=id or field_rig.scene_file_path!=path or atelier.figure.scene_file_path!=path:
			trial.check(false,"Row %d previews and equips the same native character scene"%id)
			return false
		report.looks+=1
		verify_rig(atelier.figure,id)
		var full_body: bool=id in [1,4]
		if bool(atelier.portrait_mode)==full_body:
			input.click_control(atelier,"PortraitView")
			await input.settle()
		trial.check(bool(atelier.portrait_mode)!=full_body,"The chosen 3D inspection framing is active")
		if id==2:
			var angle: float = atelier.turntable.rotation.y
			input.click_control(atelier,"TurnRight")
			await input.settle()
			trial.check(not is_equal_approx(angle,atelier.turntable.rotation.y),"Rotate moves the live character")
			input.click_control(atelier,"TurnLeft")
			await input.settle()
			trial.check(is_equal_approx(angle,atelier.turntable.rotation.y),"Opposite rotation returns to the original bearing")
			input.click_control(atelier,"PreviewCast")
			var animation: AnimationPlayer = atelier.figure.get_node("Animator")
			trial.check(animation.current_animation=="cast" and game.cast_time==0.,"Preview casting animates the figure without casting in Lysmer")
			animation.play("idle",0.)
		await trial.snap("Wizard-Atelier-"+LOOK_CAPTURES[id])
	select_row(list,2)
	await input.settle()
	input.click_control(atelier,"CloseAtelier")
	await input.settle()
	var file := ConfigFile.new()
	trial.check(file.load(game.save_path)==OK and file.get_value("wizard","hero_name","")=="Maelin" and file.get_value("wizard","look",-1)==2,
		"The local profile records the typed name and equipped Stargazer")
	trial.check(game.hud.page=="" and game.town and ground_camera.is_current() and ground_camera.global_transform.is_equal_approx(camera_before),
		"Closing the atelier returns to the original ARPG camera in Lysmer")
	return true

func field_cast() -> void:
	game.join(0)
	await input.settle()
	var center: Vector2 = trial.get_viewport().get_visible_rect().get_center()
	for i in 12:input.click(center,MOUSE_BUTTON_WHEEL_UP)
	trial.check(is_equal_approx(game.world.distance,12.8),"The gameplay shot uses the near limit of the ordinary camera")
	var destination := Vector3(-1.6,0.,.85)
	input.click(game.world.camera.unproject_position(destination),MOUSE_BUTTON_RIGHT)
	trial.check(game.walk_target!=null,"The expedition accepts a ground movement click")
	for i in 47:
		if game.is_physics_processing():await trial.get_tree().physics_frame
		else:trial.step(1)
	var figure: Node3D = game.player.get_node("Figure")
	trial.check(figure.scene_file_path=="res://assets/wizard2.scn" and game.companions.size()==4,
		"The equipped in-world Stargazer enters the expedition with four companions")
	input.press_key(KEY_2)
	trial.check(game.cooldowns[2]>0 and game.cast_time>0 and game.enemies.any(func(e):return e.mark>0),
		"The equipped Wizard freezes and marks an enemy with the physical 2 key")
	for i in 5:
		if game.is_physics_processing():await trial.get_tree().physics_frame
		else:trial.step(1)
	await trial.snap("Wizard-Regalia-Field")
	report["zoom"]=game.world.distance
	report["party_size"]=1+game.companions.size()
	report["field_cast"]=game.cooldowns[2]>0

func run() -> Dictionary:
	var original_path: String=game.save_path
	var original_profile: Dictionary=game.profile.duplicate(true)
	var original_zoom: float=game.world.distance
	var scratch_dir:=OS.get_user_data_dir()
	if original_path.is_absolute_path() and not original_path.begins_with("user://"):
		scratch_dir=original_path.get_base_dir()
	game.save_path=scratch_dir.path_join("disposable-wizard-atelier-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()])
	game.city()
	if await appearances():await field_cast()
	game.hud.close()
	if FileAccess.file_exists(game.save_path):DirAccess.remove_absolute(game.save_path)
	game.save_path=original_path
	game.profile=original_profile
	game.world.distance=original_zoom
	game.city()
	return report
