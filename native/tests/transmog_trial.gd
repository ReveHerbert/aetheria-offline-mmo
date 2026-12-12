extends RefCounted

var trial
var keys
var game

# The fitted dragon carries its livery on the body, membranes and four
# feet. Check the actual style seen in both views after a fresh fitting.
func drake_matches(figure:Node3D,style:int) -> bool:
	var chest:=figure.get_node_or_null("Joint0/Joint1")
	if not chest or not chest.has_node("OldWatch"):return false
	var torso:MeshInstance3D=chest.get_node("Joint16")
	var skin:ShaderMaterial=torso.get_active_material(0)
	if skin==null or skin.get_shader_parameter("tack")!=style:return false
	for path in [^"Joint16",^"Joint7/Joint8",^"Joint14/Joint15"]:
		var part:MeshInstance3D=chest.get_node(path)
		if part.get_active_material(0)!=skin:return false
		var silk:ShaderMaterial=part.get_active_material(1)
		if not silk or silk.get_shader_parameter("livery")!=style:return false
	for path in preload("res://code/spectral_legs.gd").LEGS:
		if chest.get_node(path).get_node("Carpus").get_active_material(0)!=skin:return false
	return true

func click(id:String) -> void:
	keys.click_control(game.hud.modal,id)
	await keys.settle()

func cloth_count(figure: Node3D, style: int) -> int:
	var found := 0
	for part: MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		if not part.mesh:continue
		for i in part.mesh.get_surface_count():
			var source := part.get_active_material(i) as ShaderMaterial
			if source and source.shader==preload("res://code/wizard_regalia.gdshader") and source.get_shader_parameter("surface_kind")==3:
				if source.get_shader_parameter("raiment")==style:found+=1
	return found

func run(t,input) -> void:
	trial=t
	keys=input
	game=t.g
	preload("res://tests/mount_motion_trial.gd").new().run(t)
	var cam:Camera3D=game.world.camera
	var guest=game.travelers[0]
	var hit:=cam.unproject_position(guest.node.position+Vector3.UP*1.6)
	keys.click(hit,MOUSE_BUTTON_RIGHT)
	t.check(game.hud.page=="inspect" and is_same(guest,game.inspected),"Right click inspects a mounted traveler")
	keys.press_key(KEY_ESCAPE)
	await keys.settle()
	var original:Dictionary=game.profile.duplicate(true)
	keys.press_key(KEY_C)
	await keys.settle()
	await click("OpenTransmog")
	var panel=game.hud.modal.find_child("WizardAtelier",true,false)
	if game.hud.page!="transmog" or panel==null:
		t.check(false,"Transmog opens from C")
		return
	await click("Style1")
	await click("Slot1")
	await click("Style2")
	t.check(game.profile==original and game.player.get_node("Figure").find_child("Orrery",true,false).visible,"Preview cannot equip a staff")
	t.check(cloth_count(panel.figure,1)>0 and not panel.figure.find_child("Orrery",true,false).visible,"Preview shows both garment and staff")
	await t.snap("Moonwake")
	await click("RevertStyles")
	t.check(panel.draft==original.transmog,"Revert restores all slots")
	await click("Style1")
	keys.press_key(KEY_ESCAPE)
	t.check(game.profile==original,"Closing discards pending changes")
	await keys.settle()
	keys.press_key(KEY_B)
	await keys.settle()
	await click("MountAppearance")
	t.check(game.hud.page=="mount_style","Stables open on the correct tab")
	panel=game.hud.modal.find_child("WizardAtelier",true,false)
	await click("Style2")
	t.check(drake_matches(panel.figure,2),"Deep Current covers the preview dragon, sails and feet")
	await t.snap("Deep-Current")
	await click("Slot0")
	await click("Style2")
	await click("Slot1")
	await click("Style1")
	await t.snap("Outfit")
	await click("ApplyStyles")
	var applied:Dictionary=original.duplicate(true)
	applied.transmog={"outfit":2,"staff":1,"mount":2}
	t.check(game.profile==applied and not game.riding and not game.owns("stable",1),"Applying the appearance leaves stats, mount state and progression alone")
	keys.press_key(KEY_ESCAPE)
	await keys.settle()
	t.check(game.hud.page=="","Escape closes the applied preview in one press")
	if game.QA and not game.save_path.begins_with("user://"):
		game.profile.transmog=original.transmog.duplicate()
		game.load_profile()
		t.check(game.profile==applied,"Reload restores independent appearance choices")
	keys.press_key(KEY_M)
	t.check(game.riding and drake_matches(game.mounted,2),"Field mount keeps the chosen tack")
	game.world.distance=11.2
	game.player.rotation.y=.79
	game.world.follow(game.player.position,1.,true)
	await keys.settle()
	await t.snap("Saddle")
	keys.press_key(KEY_M)
	for id in [1,2]:
		game.profile.mount=id
		game.hud.open("mount_style")
		await keys.settle()
		await click("Style1")
		await t.snap("Mount"+str(id))
		game.hud.close()
	game.profile.mount=0
	game.join(0)
	for x in [-4303.6,4303.6]:
		var edge:Vector3=game.bound(Vector3(x,0,-8392.4))
		t.check(edge.z<0. and edge.is_equal_approx(game.bound(edge)),"Dungeon horizon remains on the correct side of the arena")
	t.check(cloth_count(game.player.get_node("Figure"),2)>0 and not game.player.get_node("Figure").find_child("Orrery",true,false).visible,"Transmog follows the Wizard into combat")
	for ally in game.companions:
		t.check(cloth_count(ally.figure,2)==0 and ally.figure.find_child("Orrery",true,false).visible,"Shared party materials remain untouched")
	var foe=game.enemies[0]
	game.world.follow(game.player.position,1.,false)
	var click_pos:=cam.unproject_position(foe.node.position+Vector3.UP*.4)
	keys.click(click_pos,MOUSE_BUTTON_RIGHT)
	t.check(game.auto_attack and is_same(game.selected_enemy,foe),"World right click starts Starbolt")
	keys.click(cam.unproject_position(game.player.position+Vector3.RIGHT))
	t.check(not game.auto_attack and game.walk_target!=null,"Left click moves and stops automatic fire")
	keys.click(click_pos,MOUSE_BUTTON_RIGHT)
	keys.press_key(KEY_ESCAPE)
	t.check(game.hud.page=="pause" and not game.auto_attack,"Pause stops automatic fire")
	t.check(game.Transmog.sanitize({"mount":44,"outfit":false,"staff":2})=={"outfit":0,"staff":2,"mount":0} and game.Transmog.sanitize(null)==original.transmog,"Missing or malformed slots revert independently")
