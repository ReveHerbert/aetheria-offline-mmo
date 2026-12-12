extends RefCounted

const STATIONS := [Vector3(.1,0.,-2.35), Vector3(-3.55,0.,-1.6),
		Vector3(3.35,0.,-2.4), Vector3(5.8,0.,.95)]
const COMPANIONS := [Vector3(-1.85,0.,.1), Vector3(-2.75,0.,2.15),
		Vector3(1.05,0.,2.6), Vector3(2.4,0.,1.45)]
# Joint indices emitted by the beastC authoring pass and packed in the native scene.
const CRUSHER_JAW := "Joint21"
const CRUSHER_PALM := "Joint23"
const FORELEG := "Joint3"
const SHELL := "Joint47"

var trial
var input
var game
var report := {}

func _init(harness, viewport_input) -> void:
	trial = harness
	input = viewport_input
	game = trial.g

func refresh() -> void:
	game.hud.refresh(0.)
	game.target_plate.refresh()

func scene_cast() -> Dictionary:
	game.join(6)
	var identities := {}
	var hide_materials := {}
	for index in game.enemies.size():
		var foe: Dictionary = game.enemies[index]
		identities[foe.figure.get_instance_id()] = true
		trial.check(foe.kind == "C" and not foe.boss and foe.tag == "Reef Warden", "An ordinary Warden occupies each station")
		foe.node.position = STATIONS[index]
		foe.node.rotation.y = [.58, .54, -.37, -.62][index]
		foe.wait = 120.
	for part: MeshInstance3D in game.enemies[0].pick_meshes:
		for i in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(i) as ShaderMaterial
			if material and material.shader and material.shader.resource_path.ends_with("/bell_chitin.gdshader"):
				hide_materials[material.get_instance_id()] = true
	report["native_wardens"] = identities.size()
	report["hide_materials"] = hide_materials.size()
	trial.check(identities.size() == 4 and game.companions.size() == 4 and hide_materials.size() >= 3,
			"Four distinct Wardens use separate shell, joint and worn-edge surfaces in the five-member party's Ossuary")
	for i in game.companions.size():
		var ally: Dictionary = game.companions[i]
		ally.node.position = COMPANIONS[i]
		ally.wait = 120.
	game.player.position = Vector3(0,0,.8)
	game.world.distance = 19.5
	game.world.follow(game.player.position,1.,false)
	refresh()
	return game.enemies[0]

func check_reliquaries() -> void:
	var reliquaries = game.world.stage.get_node_or_null("OssuaryReliquaries")
	if not is_instance_valid(reliquaries):
		trial.check(false, "The chamber contains the two ancient shell reliquaries")
		return
	var west := reliquaries.get_node_or_null("WestShell") as MeshInstance3D
	var east := reliquaries.get_node_or_null("EastShell") as MeshInstance3D
	if not is_instance_valid(west) or not is_instance_valid(east):
		trial.check(false, "The port and starboard relics have modeled shell surfaces")
		return
	var camera: Camera3D = game.world.camera
	var viewport: Rect2 = trial.get_viewport().get_visible_rect()
	for shell in [west,east]:
		var bounds: AABB = shell.global_transform * shell.get_aabb()
		var screen := camera.unproject_position(bounds.get_center())
		trial.check(shell.is_visible_in_tree() and viewport.has_point(screen) and bounds.end.z < -5.7,
				"The whole shell remains behind the combat lane and its center is visible")
	trial.check(west.mesh != null and west.mesh == east.mesh and west.mesh.get_surface_count() >= 3,
			"Two mounted shell relics share their authored mesh and material divisions")

func pick_claw(warden: Dictionary, palm: MeshInstance3D) -> void:
	# Find a point on the visible palm, independent of OS resolution. The candidates are
	# real triangle interiors, which also work for the hook's concave silhouette.
	var camera: Camera3D = game.world.camera
	var candidate := Vector2.INF
	var center := palm.to_global(palm.get_aabb().get_center())
	var best := INF
	for surface in palm.mesh.get_surface_count():
		var arrays := palm.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for triangle in range(0, indices.size()-2, 3 * maxi(1, floori(indices.size()/99.))):
			var world_point := palm.to_global((vertices[indices[triangle]] +
					vertices[indices[triangle+1]] + vertices[indices[triangle+2]])/3.)
			var weight := world_point.distance_squared_to(center)
			if weight >= best: continue
			var pixel := camera.unproject_position(world_point)
			if first_visible_mesh(warden, pixel) == palm:
				candidate = pixel
				best = weight
	if candidate == Vector2.INF:
		trial.check(false, "A visible triangle of the crusher palm can be picked")
		return
	input.click(candidate, MOUSE_BUTTON_RIGHT)
	trial.check(is_same(game.selected_enemy,warden) and game.bolts.size() > 0 and
			is_same(game.bolts.back().target,warden), "Right-clicking the actual crusher locks its owner and fires Starbolt")
	report["picked_crusher"] = is_same(game.selected_enemy,warden)

func first_visible_mesh(foe: Dictionary, pixel: Vector2) -> MeshInstance3D:
	var cam: Camera3D = game.world.camera
	var ray := cam.project_ray_origin(pixel)
	var direction := cam.project_ray_normal(pixel)
	var closest := INF
	var result: MeshInstance3D
	for part: MeshInstance3D in foe.pick_meshes:
		var inverse := part.global_transform.affine_inverse()
		var start := inverse*ray
		var aim := (inverse.basis*direction).normalized()
		if part.get_aabb().intersects_ray(start,aim) == null: continue
		if not game.pick_shapes.has(part.mesh):game.pick_shapes[part.mesh] = part.mesh.generate_triangle_mesh()
		var triangles: TriangleMesh = game.pick_shapes[part.mesh]
		if not triangles: continue
		var hit := triangles.intersect_ray(start,aim)
		if hit.is_empty(): continue
		var distance := ray.distance_squared_to(part.to_global(hit.position))
		if distance < closest:
			closest = distance
			result = part
	return result

func check_ring(hazard: Dictionary) -> void:
	if DisplayServer.get_name() == "headless": return
	await trial.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var viewport: Viewport = trial.get_viewport()
	var frame := viewport.get_texture().get_image()
	var scale := Vector2(frame.get_size())/viewport.get_visible_rect().size
	var valid := Rect2i(Vector2i.ZERO,frame.get_size())
	var warm_segments := 0
	for i in 24:
		var angle := TAU*i/24.
		var point: Vector3 = hazard.pos + Vector3(cos(angle)*hazard.r,.047,sin(angle)*hazard.r)
		var pixel := Vector2i((game.world.camera.unproject_position(point)*scale).round())
		var warm := false
		for x in range(-2,3):
			for y in range(-2,3):
				var sample := pixel+Vector2i(x,y)
				if not valid.has_point(sample): continue
				var tint := frame.get_pixelv(sample)
				if tint.r - tint.b > .04 and tint.r > .25:warm = true
		if warm:warm_segments += 1
	report["visible_ring_segments"] = warm_segments
	trial.check(warm_segments >= 5, "Several arcs of the actual warm ground warning remain visible against the slate")

func check_shell_exposure(warden: Dictionary, shell: MeshInstance3D) -> void:
	if DisplayServer.get_name() == "headless":return
	var camera: Camera3D = game.world.camera
	var bounds := shell.get_aabb()
	var top_left := Vector2(INF,INF)
	var bottom_right := Vector2(-INF,-INF)
	for corner in 8:
		var projected := camera.unproject_position(shell.to_global(bounds.get_endpoint(corner)))
		top_left = top_left.min(projected)
		bottom_right = bottom_right.max(projected)
	await trial.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var viewport: Viewport = trial.get_viewport()
	var frame := viewport.get_texture().get_image()
	var scale := Vector2(frame.get_size())/viewport.get_visible_rect().size
	var tones: Array[float] = []
	var white := 0
	for y in 12:
		for x in 16:
			var fraction := Vector2((x+.5)/16.,(y+.5)/12.)
			var point := top_left + (bottom_right-top_left)*fraction
			if not viewport.get_visible_rect().has_point(point) or first_visible_mesh(warden,point) != shell:continue
			var pixel := Vector2i((point*scale).floor())
			var color := frame.get_pixelv(pixel)
			tones.append(color.get_luminance())
			if minf(color.r,minf(color.g,color.b)) >= .91:white += 1
	if tones.size() < 12:
		trial.check(false,"Enough visible carapace triangles contribute to the close-up exposure check")
		return
	tones.sort()
	var spread := tones[floori(.9*(tones.size()-1))] - tones[floori(.1*(tones.size()-1))]
	var clipped := float(white)/tones.size()
	report["carapace_samples"] = tones.size()
	report["carapace_white_fraction"] = clipped
	report["carapace_luminance_spread"] = spread
	trial.check(clipped <= .40 and spread >= .05,
			"The interior of the modeled shield retains readable midtone variation and distinct pale edges")

func examine(warden: Dictionary, jaw: Node3D) -> void:
	var anim: AnimationPlayer = warden.figure.get_node("Animator")
	var closed: Quaternion = jaw.quaternion
	warden.wait = 0.
	trial.step(1)
	var active: Array = game.hazards.filter(func(h):return is_same(h.e,warden) and h.kind == "claw")
	if active.size() != 1:
		trial.check(false, "The selected Warden naturally begins its single Breaking Shell attack")
		return
	var hazard: Dictionary = active.front()
	var plate = game.target_plate.face
	trial.step(17)
	refresh()
	trial.check(anim.assigned_animation == "cast" and not plate.claw_cue.is_empty()
			and plate.claw_cue.get("name") == "Breaking Shell" and plate.claw_cue.get("hint") == "Leave the circle"
			and plate.claw_cue.get("threat",false), "The selected attacking Warden opens its crusher and warns the Wizard")
	var yaw := closed.angle_to(jaw.quaternion)
	report["jaw_windup_degrees"] = rad_to_deg(yaw)
	trial.check(yaw > .06,"The new crusher physically opens as the Warden winds up")
	await check_ring(hazard)
	await trial.snap("Reef-Warden-Breaking-Shell")
	var hp_before: float = game.hp
	var destination: Vector2 = game.world.camera.unproject_position(game.player.position+Vector3.RIGHT*3.4)
	input.click(destination)
	input.press_key(KEY_SPACE)
	for frame in 26:
		trial.step(1)
		if game.player.position.distance_to(hazard.pos) > hazard.r + .03:break
	refresh()
	trial.check(plate.claw_cue.get("hint") == "Clear of the strike" and not plate.claw_cue.get("threat",true),
			"Leaving the real strike circle switches the Warden's plate to the safe response")
	await trial.snap("Reef-Warden-Clear")
	trial.step(45)
	refresh()
	trial.check(not game.hazards.has(hazard) and plate.claw_cue.is_empty() and is_equal_approx(game.hp,hp_before),
			"The blow misses the Wizard, resolves its ground circle and clears the target warning")
	input.press_key(KEY_4)
	trial.check(game.cooldowns[4] > 0. and not game.chain_casts.is_empty(),"The 4 key strikes the armored target")
	report["safe_health"] = game.hp

func run() -> Dictionary:
	var physics: bool = game.is_physics_processing()
	var old_zoom: float = game.world.distance
	game.set_physics_process(false)
	var warden: Dictionary = scene_cast()
	await input.settle()
	check_reliquaries()
	input.press_key(KEY_TAB)
	trial.check(is_same(game.selected_enemy,warden),"Tab acquires the first Warden from the regular combat view")
	refresh()
	await trial.snap("Reef-Warden-Ossuary")
	await check_sculpt(warden)
	game.world.distance = old_zoom
	game.city()
	game.hud.refresh(0.)
	game.set_physics_process(physics)
	return report

func check_sculpt(warden: Dictionary) -> void:
	var jaw := warden.figure.find_child(CRUSHER_JAW,true,false) as Node3D
	var palm := warden.figure.find_child(CRUSHER_PALM,true,false) as MeshInstance3D
	var leg := warden.figure.find_child(FORELEG,true,false) as Node3D
	var shell := warden.figure.find_child(SHELL,true,false) as MeshInstance3D
	if not is_instance_valid(jaw) or not is_instance_valid(palm) or not is_instance_valid(leg) or not is_instance_valid(shell):
		trial.check(false,"The ordinary Warden exposes its articulated claw, palm and first walking leg")
		return
	var anim: AnimationPlayer = warden.figure.get_node("Animator")
	game.move_actor(warden,warden.node.position+Vector3.FORWARD,2.,1./60.)
	trial.check(anim.assigned_animation == "walk","Moving the living Warden selects its authored walk")
	anim.advance(.2)
	var stride := leg.quaternion
	anim.advance(.19)
	report["leg_travel_degrees"] = rad_to_deg(stride.angle_to(leg.quaternion))
	trial.check(stride.angle_to(leg.quaternion) > .025,"The front leg articulates during the native walking clip")
	warden.node.rotation.y = .58
	game.animate(warden.figure,"idle")
	anim.advance(.14)
	var viewport: Viewport = trial.get_viewport()
	var middle := viewport.get_visible_rect().get_center()
	for i in 7:input.click(middle,MOUSE_BUTTON_WHEEL_UP)
	trial.check(is_equal_approx(game.world.distance,12.8),"The physical wheel reaches the native close combat zoom")
	game.selected_enemy = {}
	game.world.follow(game.player.position,1.,false)
	refresh()
	pick_claw(warden,palm)
	# A separate art inspection keeps the native ARPG angle and scene lighting.
	var combat_zoom: float = game.world.distance
	game.selected_enemy = {}
	game.world.distance = 6.
	game.world.follow(warden.node.position+Vector3(0.,.1,.65),1.,false)
	refresh()
	await check_shell_exposure(warden,shell)
	await trial.snap("Reef-Warden-Carapace")
	game.world.distance = combat_zoom
	game.world.follow(game.player.position,1.,false)
	input.press_key(KEY_TAB)
	refresh()
	await examine(warden,jaw)
