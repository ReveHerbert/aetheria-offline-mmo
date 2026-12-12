extends RefCounted

const BASE_DAMAGE := 106.
const RESULT_LIFETIME := 1.05
const Omen = preload("res://code/falling_star_omen.gd")

static func in_circle(game, enemy: Dictionary, point: Vector3) -> bool:
	return enemy.hp > 0. and enemy.node.position.distance_squared_to(point) < game.FALLING_STAR_RADIUS * game.FALLING_STAR_RADIUS

static func exposed_at(enemy: Dictionary, when: float) -> bool:
	return enemy.get("shell_open_until", 0.) > when or enemy.get("exposed_until", 0.) > when

static func marked_damage(game, exposed: bool) -> float:
	var damage := BASE_DAMAGE * (2.5 if game.profile.focus == 2 else 2.)
	return damage * game.EXPOSED_SHATTER_MULTIPLIER if exposed and game.hp > 0. else damage

static func survey(game, point: Vector3, delay: float, airborne: bool) -> Dictionary:
	var hits := 0
	var marked := 0
	var eligible := 0
	var bonus := 0.
	var earliest := INF
	for enemy in game.enemies:
		if not in_circle(game, enemy, point): continue
		hits += 1
		if enemy.mark <= 0.: continue
		marked += 1
		var margin: float = enemy.mark - delay
		if margin < 0. or (not airborne and margin <= 0.): continue
		eligible += 1
		earliest = minf(earliest, margin)
		bonus += (marked_damage(game, exposed_at(enemy, game.clock + delay)) - BASE_DAMAGE)*(game.Balance.BOSS_SPELL_POWER if enemy.boss else 1.)
	return {"center":point, "hits":hits, "marked":marked, "eligible":eligible, "bonus":bonus,
			"remaining":earliest if eligible else 0., "reason":""}

static func reading(game) -> Dictionary:
	if game.town or game.run_finished or game.hp <= 0. or game.hud.page != "": return {}
	if not game.meteors.is_empty():
		var star: Dictionary = game.meteors.back()
		var flight := survey(game, star.pos, star.left, true)
		if star.get("marked_at_launch", false) or flight.marked > 0:
			flight.state = "flight"
			flight.remaining = maxf(0.,star.left)
			return flight
		return {}
	if not game.starfall_result.is_empty() and game.starfall_result.expires > game.clock:
		var result: Dictionary = game.starfall_result.duplicate()
		result.remaining = result.expires - game.clock
		return result
	if not game.enemies.any(func(enemy): return enemy.hp > 0. and enemy.mark > 0.): return {}
	var target: Dictionary = game.spell_target(3, game.selected_enemy)
	if target.is_empty(): return {}
	var preview := survey(game, target.node.position, game.FALLING_STAR_FLIGHT, false)
	if preview.marked == 0: return {}
	preview.reason = game.spell_blocker(3)
	preview.state = "late" if preview.eligible == 0 else ("ready" if preview.reason.is_empty() else "blocked")
	return preview

static func launch(game, point: Vector3, target: Dictionary) -> void:
	var omen := Omen.new()
	game.world.stage.add_child(omen)
	omen.setup(point,game.FALLING_STAR_RADIUS)
	var marked: bool = game.enemies.any(func(enemy): return enemy.mark > 0. and in_circle(game,enemy,point))
	game.starfall_result.clear()
	game.meteors.append({"left":game.FALLING_STAR_FLIGHT, "pos":point, "body":omen,
			"target":target, "marked_at_launch":marked})
	game.sound("star")

static func impact(game, point: Vector3) -> void:
	var hits := 0
	var marked := 0
	var bonus := 0.
	for enemy in game.enemies:
		if not in_circle(game, enemy, point): continue
		hits += 1
		var damage := BASE_DAMAGE
		if enemy.mark > 0.:
			var exposed: bool = exposed_at(enemy,game.clock) and game.hp > 0.
			damage = marked_damage(game,exposed)
			if exposed and enemy.velis: enemy.iris_shatter_until = game.clock + game.IRIS_SHATTER_GLEAM_TIME
			marked += 1
			bonus += (damage - BASE_DAMAGE)*(game.Balance.BOSS_SPELL_POWER if enemy.boss else 1.)
			game.release_shatter_sigil(enemy,true,exposed)
		game.hit(enemy,damage)
	if marked > 0:
		game.starfall_result = {"state":"spent", "reason":"", "center":point, "hits":hits,
				"marked":marked, "eligible":marked, "bonus":bonus, "expires":game.clock+RESULT_LIFETIME}
	game.magic.star_impact(point,game.FALLING_STAR_RADIUS)
	game.sound("shatter" if marked > 0 else "star")

static func advance(game, delta: float) -> void:
	for index in range(game.meteors.size()-1,-1,-1):
		var star: Dictionary = game.meteors[index]
		star.left -= delta
		if is_instance_valid(star.body):
			star.body.set_progress(1. - clampf(star.left/game.FALLING_STAR_FLIGHT,0.,1.))
		if star.left > 0.: continue
		if is_instance_valid(star.body): star.body.finish()
		impact(game, star.pos)
		game.meteors.remove_at(index)

static func cancel_flights(game) -> void:
	for star in game.meteors:
		if is_instance_valid(star.body): star.body.finish()
	game.meteors.clear()
