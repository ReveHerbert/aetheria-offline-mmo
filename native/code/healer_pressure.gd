extends RefCounted
const SeaRoutes=preload("res://code/sea_routes.gd")

const OPENING:=1.65
const INTERVAL:=4.5
const POWER:=48.
const RESERVE:=.25

static func tick(g)->void:
	if g.town or g.run_finished or g.hp<=0. or g.site<0 or g.site in SeaRoutes.RAIDS or g.profile.school!=g.Schools.HEALER:return
	if g.enemies.is_empty() or g.companions.is_empty():return
	var boss:Dictionary=g.enemies[0]
	if not boss.boss or boss.hp<=0. or g.run_clock<float(boss.get("ward_strike_at",OPENING)):return
	# Consume the beat even when interrupted. No catch-up burst on thaw,
	# revival or re-entry, and a fresh encounter owns its own clock.
	boss.ward_strike_at=g.run_clock+INTERVAL
	var guard:Dictionary=g.companions[0]
	if guard.hp<=0. or boss.frozen>0. or boss.get("mourner_stagger_until",0.)>g.clock:return
	# Keep the Warden above a quarter of full health from this strike
	# alone. The regular damage channel still honours protective spells.
	var power:=minf(POWER,(guard.hp-guard.max_hp*RESERVE)/(g.Balance.DAMAGE*g.ENEMY_FORCE*g.endless.damage_scale()))
	if power<=0.:return
	var origin:Vector3=boss.node.position+Vector3.UP*1.65
	var impact:Vector3=guard.node.position+Vector3.UP*1.07
	var crest:=origin.lerp(impact,.56)+Vector3.UP*.88
	g.magic.arc(origin,crest,Color("#d175ae"),.035)
	g.magic.arc(crest,impact,Color("#ffc586"),.042)
	g.magic.ring(guard.node.position,.53,Color("#f09a78"),.36)
	g.damage_companion(guard,power)
