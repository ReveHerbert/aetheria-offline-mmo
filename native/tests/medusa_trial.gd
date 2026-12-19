extends RefCounted

const SHOAL := [Vector3(-.32,0.,-2.28), Vector3(-3.12,0.,-.76), Vector3(2.82,0.,-1.6)]
const PARTY := [Vector3(-3.76,0.,1.43), Vector3(-1.9,0.,2.15),
		Vector3(1.55,0.,2.25), Vector3(3.62,0.,1.18)]

var trial
var input
var game
var shared: Mesh
var report := {"ordinary":0, "picked":false, "frozen":false, "velis":false, "night_lens":false}

func _init(harness, viewport_input) -> void:
	trial = harness
	input = viewport_input
	game = trial.g

func inspect_bell(foe: Dictionary) -> MeshInstance3D:
	var pivot := foe.figure.get_node_or_null("Joint0/Joint1") as Node3D
	var bell := foe.figure.find_child("PelagicBell",true,false) as MeshInstance3D
	if not pivot or not bell or not pivot.is_ancestor_of(bell) or not bell.is_visible_in_tree():return null
	var surface := bell.material_override as ShaderMaterial
	if not surface or not surface.shader or surface.shader.resource_path != "res://code/medusa.gdshader":return null
	if not bell.mesh or not foe.pick_meshes.has(bell) or foe.figure.scene_file_path != "res://assets/beastJ.scn":return null
	if not shared:shared = bell.mesh
	return bell if shared == bell.mesh else null

func frame_party() -> void:
	game.player.position = Vector3(0.,0.,.8)
	for i in game.companions.size():
		var ally: Dictionary = game.companions[i]
		ally.node.position = PARTY[i]
		ally.wait = 120.
		game.face(ally.node,game.enemies[0].node.position - ally.node.position)
	game.face(game.player,game.enemies[0].node.position - game.player.position)
	game.world.distance = 12.8
	game.world.follow(game.player.position,1.,false)
	game.hud.refresh(0.)
	game.target_plate.refresh()
	await input.settle()

func check_shoal() -> void:
	game.join(1)
	if game.enemies.size() != SHOAL.size():
		trial.check(false,"Glasswater Vault opens with three Veil Medusas")
		return
	for i in SHOAL.size():
		var foe: Dictionary = game.enemies[i]
		foe.node.position = SHOAL[i]
		foe.wait = 120.
		if foe.kind == "J" and not foe.boss and foe.tag == "Veil Medusa" and inspect_bell(foe):
			report.ordinary += 1
	trial.check(report.ordinary == 3,"Three visible Veil Medusas share the pickable bell mesh under their animated pivots")
	if report.ordinary != 3:return
	await frame_party()
	await trial.snap("Medusa-Glasswater")
	var target: Dictionary = game.enemies[0]
	var bell := inspect_bell(target)
	input.click(game.world.camera.unproject_position(bell.to_global(Vector3(0.,1.25,0.))))
	report.picked = is_same(game.selected_enemy,target) and game.cooldowns[1] > 0.
	trial.check(report.picked,"Clicking the central bell selects that Medusa and fires a bolt")
	input.press_key(KEY_2)
	trial.step(9)
	report.frozen = game.cooldowns[2] > 0. and target.frozen > 0. and target.mark > 0.
	trial.check(report.frozen,"Key 2 freezes and marks the selected Medusa")
	game.hud.refresh(0.)
	game.target_plate.refresh()
	await trial.snap("Medusa-Frost")

func last_boss() -> Dictionary:
	game.chamber = game.route().rooms.size() - 1
	game.enter_room()
	return game.boss_actor()

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var zoom: float = game.world.distance
	game.set_physics_process(false)
	await check_shoal()
	var velis := last_boss()
	report.velis = velis.get("velis",false) and velis.figure.scene_file_path == "res://assets/velis.scn" and not velis.figure.find_child("PelagicBell",true,false)
	trial.check(report.velis,"Velis retains its dedicated model without a Medusa bell")
	game.join(7)
	var lens := last_boss()
	report.night_lens = lens.get("tag","") == "The Night Lens" and lens.boss and lens.node.scale.is_equal_approx(Vector3.ONE * 1.55) and inspect_bell(lens) != null
	trial.check(report.night_lens,"The Night Lens uses the same bell at native boss scale")
	if report.night_lens:
		lens.node.position = Vector3(1.98,0.,-.98)
		await frame_party()
		await trial.snap("Medusa-Night-Lens")
	game.world.distance = zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report
