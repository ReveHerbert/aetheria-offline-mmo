extends RefCounted

func run(trial) -> void:
	var game = trial.g
	var origin: Transform3D = game.player.transform
	var selection: int = game.profile.mount
	var aim: Vector3 = game.aim_last
	var peaks := PackedFloat32Array()
	var zoom:float=game.world.distance
	game.world.distance=5.
	game.world.follow(game.player.position,1.,true)
	var screen:Vector2=trial.get_viewport().get_visible_rect().size
	for column in [0.02,0.12,0.25,0.37,0.63,0.75,0.88,0.98]:
		for row in [0.20,0.21,0.22,0.23,0.24,0.25,0.26]:
			var point=game.world.ground_point(screen*Vector2(column,row))
			if point==null:continue
			var stop:Vector3=game.bound(point)
			trial.check(stop.z<=7.39 and stop.z>=-3.641 and stop.is_equal_approx(game.bound(stop)),
					"Far clicks remain on the reachable quay at full zoom")
	trial.check(game.bound(Vector3(-4303.6,0,-8392.4)).is_equal_approx(Vector3(-14.5,0,-1.755)),
			"The horizon projects to the north edge without inverting the destination")
	game.world.distance=zoom
	game.world.follow(game.player.position,1.,true)
	for species in game.MOUNTS.size():
		var title: String = game.MOUNTS[species]
		game.profile.mount = species
		game.player.transform = Transform3D(Basis(Vector3.UP, PI * .5), origin.origin)
		trial.key(KEY_M)
		trial.check(game.riding and is_instance_valid(game.mounted), title + " saddles with M")
		var rider: Node3D = game.player.get_node("Figure")
		var seat := rider.position
		var motion = game.mount_motion
		var goal := origin.origin + Vector3.RIGHT * 10.
		game.walk_target = goal
		trial.step(2)
		trial.check(motion.speed > 0. and motion.speed < 2. and game.player.position.x > origin.origin.x,
				title + " eases into a move order through the normal physics loop")
		var peak := 0.
		var overshot := false
		var braking := false
		for i in 150:
			motion.advance(game, Vector3.ZERO, 1./60.)
			peak = maxf(peak, motion.speed)
			if game.player.position.x > goal.x + .001:overshot = true
			if game.walk_target == null:break
			if motion.speed < peak * .6:braking = true
		peaks.append(peak)
		trial.check(peak > 7. and braking and not overshot and game.walk_target == null
				and game.player.position.is_equal_approx(goal) and motion.speed == 0.,
				title + " brakes to the clicked destination without overshooting")
		for i in 24:motion.advance(game, Vector3.LEFT, 1./30.)
		var yaw: float = game.player.rotation.y
		motion.advance(game, Vector3.FORWARD, 1./30.)
		var turn := absf(angle_difference(yaw,game.player.rotation.y))
		trial.check(turn > 0. and turn < .6 and absf(game.mounted.rotation.z) > .005
				and rider.position.is_equal_approx(game.mounted.transform * seat)
				and game.mounted.get_node("Animator").current_animation == "walk"
				and rider.get_node("Animator").current_animation == "idle",
				title + " banks under a seated Wizard while its own stride plays")
		var release: Vector3 = game.player.position
		for i in 60:motion.advance(game, Vector3.ZERO, 1./120.)
		trial.check(motion.speed == 0. and game.player.position.distance_to(release) > .01
				and game.player.position.distance_to(release) < 1.5 and absf(game.mounted.rotation.z) < .001
				and game.mounted.get_node("Animator").current_animation == "idle",
				title + " coasts to rest and settles after keyboard release")
		for i in 24:motion.advance(game, Vector3.RIGHT, 1./60.)
		var nearby: Vector3 = game.player.position + Vector3.LEFT * .04
		game.walk_target = nearby
		for i in 45:motion.advance(game, Vector3.ZERO, 1./60.)
		trial.check(game.walk_target == null and game.player.position.is_equal_approx(nearby),
				title + " can reverse to reach a point closer than one stride")
		for i in 12:motion.advance(game, Vector3.LEFT, 1./60.)
		trial.key(KEY_M)
		trial.check(not game.riding and game.mounted == null and motion.speed == 0.
				and game.player.get_node("Figure").transform.is_equal_approx(Transform3D.IDENTITY),
				title + " dismounts without transferring speed or tilt to the Wizard")
	trial.check(peaks[0] != peaks[1] and peaks[1] != peaks[2] and peaks[0] != peaks[2],
			"The three species have distinct cruising speeds")
	game.profile.mount = selection
	game.player.transform = origin
	game.aim_last = aim
	game.world.follow(game.player.position,1.,true)
