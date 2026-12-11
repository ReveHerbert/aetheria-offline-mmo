extends RefCounted

const Heart = preload("res://code/rimeheart.gd")
const EXHALE_TIME := .58

static func setup(dragon: Dictionary) -> void:
	dragon.rime_fx = Heart.new()
	dragon.figure.find_child("Muzzle",true,false).add_child(dragon.rime_fx)
	dragon.rime_anim = dragon.figure.get_node("Animator")
	dragon.rime_clip_length = dragon.rime_anim.get_animation("breath").length
	clear(dragon)

static func clear(dragon: Dictionary) -> void:
	dragon.rime_open_until = 0.
	dragon.rime_grounded_until = 0.
	dragon.rime_release_until = 0.
	dragon.sounding = false
	dragon.rime_fx.set_state("",0.)

static func begin(dragon: Dictionary) -> void:
	clear(dragon)
	dragon.sounding = true
	dragon.rime_anim.play("breath",0.)
	dragon.rime_anim.pause()
	inhale(dragon,0.)

static func inhale(dragon: Dictionary, fraction: float) -> void:
	dragon.rime_anim.seek(dragon.rime_clip_length * .34 * fraction,true)
	dragon.rime_fx.set_state("inhale",fraction)

static func release(dragon: Dictionary, game, earned: bool) -> void:
	dragon.rime_release_until = game.clock + EXHALE_TIME
	dragon.cast = EXHALE_TIME
	if earned:
		dragon.rime_open_until = game.clock + game.RIME_OPEN_TIME
		dragon.cast = game.RIME_OPEN_TIME
		dragon.attack = "Open Rimeheart"
		dragon.wait = maxf(dragon.wait,dragon.cast + .32)
		game.sound("rime_open",true)
	advance(dragon,game)

static func ground(dragon: Dictionary, game) -> void:
	dragon.rime_open_until = 0.
	dragon.rime_grounded_until = game.clock + game.RIME_DISCHARGE_TIME
	dragon.cast = game.RIME_DISCHARGE_TIME
	dragon.wait = maxf(dragon.wait,dragon.cast)
	dragon.attack = "Rimeheart grounded"
	game.charge = minf(100.,game.charge + game.RIME_CHARGE)
	game.sound("rime_ground",true)
	advance(dragon,game)

static func advance(dragon: Dictionary, game) -> void:
	if dragon.rime_release_until <= 0.:
		return
	var since_release: float = EXHALE_TIME + game.clock - dragon.rime_release_until
	var pose := lerpf(.34,.83,smoothstep(0.,.20,since_release))
	var open_left: float = dragon.rime_open_until - game.clock
	var discharge_left: float = dragon.rime_grounded_until - game.clock
	if open_left > 0.:
		pose = lerpf(1.,pose,smoothstep(0.,.24,open_left))
		dragon.rime_fx.set_state("open",clampf(1. - open_left/game.RIME_OPEN_TIME,0.,1.))
	elif discharge_left > 0.:
		var fraction := clampf(1. - discharge_left/game.RIME_DISCHARGE_TIME,0.,1.)
		pose = lerpf(.83,1.,smoothstep(.15,1.,fraction))
		dragon.rime_fx.set_state("grounded",fraction)
	elif since_release < EXHALE_TIME:
		pose = lerpf(pose,1.,smoothstep(.24,EXHALE_TIME,since_release))
		dragon.rime_fx.set_state("",0.)
	else:
		clear(dragon)
		dragon.cast = 0.
		dragon.rime_anim.play("idle",.12)
		return
	dragon.rime_anim.seek(pose * dragon.rime_clip_length,true)
