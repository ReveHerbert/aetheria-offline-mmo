extends RefCounted

const CREATURE_SCORES = {"C":"K", "J":"FO", "D":"BF", "W":"FU", "S":"UW"}
const KINDS = {"B":"breath", "T":"bell", "W":"tide", "K":"claw", "U":"undertow",
		"O":"starburst", "F":"shards", "X":"choir", "G":"pearl_gaze", "I":"whiteout"}
const ATTACKS = {
	"breath": {"name":"White Breath", "prep":"Leave room to sidestep", "move":"Sidestep the breath", "safe":"Clear of the breath"},
	"bell": {"name":"Echoing Bell", "prep":"Watch for the inner refuge", "move":"Step clear of the ring", "safe":"Clear of the ring"},
	"tide": {"name":"Winter Tide", "prep":"Find the gap or jump the crest"},
	"claw": {"name":"Breaking Shell", "prep":"Leave room to sidestep", "move":"Leave the thorns", "safe":"Clear of the strike"},
	"undertow": {"name":"Undertow", "prep":"Leave room to sidestep", "move":"Leave the undertow", "safe":"Clear of the undertow"},
	"starburst": {"name":"Starburst", "prep":"Watch the fern beds", "move":"Get out of the ferns", "safe":"Clear of the ferns"},
	"shards": {"name":"Shard Fan", "prep":"Watch the frost", "move":"Leave the frost", "safe":"Clear of the frost"},
	"choir": {"name":"Falling Choir", "prep":"Give the party room", "move":"Leave the marked circles", "safe":"Clear of the circles"},
	"pearl_gaze": {"name":"Pearl Gaze", "prep":"Ready Frostbind"},
	"whiteout": {"name":"Whiteout", "prep":"Watch the two beacons"},
	"toll": {"name":"First Toll", "prep":"Prepare to cross the rim"}
}
const TIDE_SPEED := 15.0
const TIDE_HALF_DEPTH := 0.7
const TIDE_CROSSING := 1.52
const BELL_REFUGE := 0.48

static func score_index(enemy: Dictionary) -> int:
	# Velis opens each phase with Pearl Gaze, even halfway through the old score.
	if enemy.velis and enemy.gaze_phase != enemy.phase:
		return 0
	return enemy.cycle

static func next_code(game, enemy: Dictionary) -> String:
	var room: Dictionary = enemy.tide_score if enemy.has("tide_score") else game.room()
	var score: String = room.get("score", "KF") if enemy.boss else CREATURE_SCORES[enemy.kind]
	if enemy.boss and enemy.phase > 0:
		if enemy.has("eclipse"): return enemy.eclipse.next_code(enemy.cycle)
		score = "WBU" if game.site == 17 and enemy.phase == 1 else room.get("last", score)
	if enemy.harrow: score = "I" + score
	if enemy.velis: score = "G" + score
	return score.substr(score_index(enemy) % score.length(), 1)

static func kind_for(code: String, enemy: Dictionary) -> String:
	return "toll" if code == "T" and enemy.bell_diver else KINDS[code]

# The marked disks are the actual hit areas. Centers stay at least
# two radii apart so one mistake cannot multiply a single strike.
const SIGNATURES:={18:["claw","Clockwork Vice","Leave the line of teeth"],
	19:["starburst","Lunar Silk","Hold the open center"],
	20:["shards","Cinder Fan","Slip between the embers"]}

static func atlas_name(site:int,kind:String)->String:
	if SIGNATURES.has(site) and SIGNATURES[site][0]==kind:return SIGNATURES[site][1]
	return ATTACKS[kind].name

static func signature(site:int,kind:String,at:Vector3,facing:Vector3,cycle:int)->Array:
	var out:=[]
	if not SIGNATURES.has(site) or SIGNATURES[site][0]!=kind:return out
	var side:=facing.cross(Vector3.UP).normalized()
	match site:
		18:
			var axis:=side if cycle%2 else facing
			for i in range(-2,3):out.append(at+axis*3.82*i)
		19:
			for i in 6:out.append(at+side.rotated(Vector3.UP,TAU*i/6.+cycle*.28)*4.06)
		20:
			out.append(at)
			for s:float in [-1.,1.]:
				var wing:=facing.rotated(Vector3.UP,s*.86)
				for i in [1,2]:out.append(at+wing*3.96*i)
	return out

static func forecast(game, boss: Dictionary) -> Dictionary:
	var code := next_code(game, boss)
	var attack: Dictionary = ATTACKS[kind_for(code, boss)]
	# The scheduler decrements all three clocks concurrently.
	var seconds := maxf(0., maxf(boss.wait, maxf(boss.cast, boss.frozen)))
	if boss.sounding:
		if boss.harrow and game.watchfire.mode == "warning":
			seconds = maxf(seconds, game.watchfire.remaining)
		elif boss.bell_diver:
			for h in game.hazards:
				if h.kind == "toll" and is_same(h.e, boss):
					seconds = maxf(seconds, h.left + (game.RETURN_TOLL_TIME if h.inner == 0. else 0.))
					break
	if boss.has("eclipse") and boss.phase > 0 and boss.eclipse.first_choir < 0:
		return {"name":boss.eclipse.CHOIR, "code":code, "seconds":seconds, "hint":"Leave all circles to reflect"}
	var hint:String=attack.prep
	if SIGNATURES.has(game.site) and SIGNATURES[game.site][0]==kind_for(code,boss):
		return {"name":SIGNATURES[game.site][1],"code":code,"seconds":seconds,"hint":SIGNATURES[game.site][2]}
	if code=="G":
		hint="Leave the circle" if game.profile.school==game.Schools.HEALER else "Ready "+game.schools.book(game.profile.school)[1].title
	return {"name":attack.name, "code":code, "seconds":seconds, "hint":hint}

static func tide_front_z(h: Dictionary) -> float:
	return h.pos.z + maxf(-h.left, 0.) * TIDE_SPEED

static func covers(at: Vector3, game, h: Dictionary) -> bool:
	var center: Vector3 = h.pos
	var radius: float = h.r
	match h.kind:
		"breath":
			return game.inside_breath(at, center, h.aim, radius)
		"tide":
			return h.left <= 0. and wave_floor(at,h) and absf(at.z - tide_front_z(h)) < TIDE_HALF_DEPTH and absf(at.x - center.x) > radius
		"undertow","starburst","shards","claw":
			return preload("res://code/salt_shore.gd").inside(at,center,radius)
		"bell":
			var distance := at.distance_to(center)
			return distance >= radius * BELL_REFUGE and distance < radius
		_:
			return at.distance_to(center) < radius

static func wave_floor(at:Vector3,h:Dictionary)->bool:
	var island:float=h.get("island",0.)
	var dx:=absf(at.x-island)
	var z:=absf(at.z)
	if island<0.:return dx<=16. and z<=9.7 and dx*1.13+z<=21.
	return dx<=18.4 and z<=11.45 and dx+z<=26.

static func tide_response(game, h: Dictionary) -> Dictionary:
	var at: Vector3 = game.player.position
	var front := tide_front_z(h)
	var finish: float = h.pos.z + TIDE_SPEED * TIDE_CROSSING
	var cleared := not wave_floor(at,h) or at.z + TIDE_HALF_DEPTH <= front or at.z - TIDE_HALF_DEPTH >= finish
	var reached: bool = h.struck.has(game.player)
	var in_gap: bool = absf(at.x - h.pos.x) <= h.r
	var travel := maxf(0., (at.z - TIDE_HALF_DEPTH - h.pos.z) / TIDE_SPEED)
	var seconds := maxf(0., h.left + travel)
	if cleared or reached: seconds = 0.
	var ready:bool=game.cooldowns[6]<=0.
	var hint := "Reach the gap or dash" if ready else "Reach the gap or jump"
	if reached: hint = "Wave already reached you"
	elif cleared: hint = "Clear of the wave"
	elif in_gap: hint = "Hold the gap"
	elif h.has("vaulted"):hint="Above the crest"
	elif seconds>0. and seconds<=.37:hint="Dash now  ·  Space" if ready else "Jump now  ·  Space"
	return {"name":ATTACKS.tide.name, "kind":"tide", "seconds":seconds,
			"progress":clampf(1. - seconds / (h.max + travel), 0., 1.), "hint":hint,
			"threat":not (in_gap or reached or cleared)}

static func response(game, boss: Dictionary) -> Dictionary:
	var first: Dictionary = {}
	var threatened := false
	for h in game.hazards:
		if not is_same(h.e, boss) or h.kind in ["toll", "pearl_gaze"] or h.has("rime_eligible"): continue
		if h.kind == "tide": return tide_response(game, h)
		if h.left <= 0.: continue
		if first.is_empty(): first = h
		# Starburst, Shard Fan and Choir place several simultaneous strikes.
		if h.kind == first.kind and covers(game.player.position, game, h):
			threatened = true
	if first.is_empty(): return {}
	var attack: Dictionary = ATTACKS[first.kind]
	var hint: String = attack.move if threatened else attack.safe
	if first.kind == "bell" and game.player.position.distance_to(first.pos) < first.r * BELL_REFUGE:
		hint = "Hold the inner refuge"
	if not threatened and first.has("chord") and first.chord.eligible:
		hint = "Hold clear to answer"
	var title: String = atlas_name(game.site,first.kind)
	if first.has("moon"):
		hint = boss.eclipse.hint(first.moon, threatened)
		if first.moon == &"reflect": title = boss.eclipse.CHOIR
	return {"name":title, "kind":first.kind, "seconds":first.left,
			"progress":clampf(1. - first.left / first.max, 0., 1.), "hint":hint, "threat":threatened}
