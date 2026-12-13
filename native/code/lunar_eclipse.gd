extends RefCounted
const Balance=preload("res://code/battle_scale.gd")

# One instance belongs to the Heir. Each warning takes a snapshot of its
# purpose, so crossing 48% during White Breath cannot change its verdict.
const CHOIR := "Eclipse Choir"
const BASE := 44
const PER_LIGHT := 24
var lights := 0
var first_choir := -1
var spent := false
var reflected := 0

# Preview is pure. Count from the first second-phase cast, independently
# of the lifetime cycle that selects the boss's next movement target.
func next_code(cycle: int) -> String:
	if first_choir < 0: return "X"
	return "XBW".substr(posmod(cycle - first_choir, 3), 1)

func begin(boss: Dictionary, kind: String) -> StringName:
	if boss.phase == 0:
		return &"gather" if kind == "breath" else &""
	if first_choir < 0 and kind == "choir":
		first_choir = boss.cycle - 1
		boss.attack = CHOIR
		return &"reflect"
	return &""

func hint(part: StringName, threatened: bool) -> String:
	if part == &"gather":
		return "Sidestep to catch moonlight" if threatened else "Stay clear with your healers"
	if threatened: return "Leave all circles to reflect"
	return "Hold clear for %d damage" % ((BASE + lights * PER_LIGHT)*Balance.DAMAGE)

func gather(game, h: Dictionary) -> void:
	if not game.current_score_boss(h.e) or game.inside_breath(game.player.position,h.pos,h.aim,h.r): return
	# When the Wizard heals, a Seer fills the first Mender's place.
	# Count the actual living roles at impact, once per group of five.
	var safe := int(game.profile.school == game.Schools.HEALER)
	for ally in game.companions:
		if ally.hp <= 0. or ally.role != "Mender": continue
		if not game.inside_breath(ally.node.position,h.pos,h.aim,h.r): safe += 1
	lights = maxi(lights, mini(4, safe/2 if game.companions.size()==39 else safe))
	if lights > 0:
		game.hud.toast(("Moonlight held   ·   %d of 4 pairs" if game.companions.size()==39 else "Moonlight held   ·   %d of 4 healers") % lights, 1.6)

func release(game, h: Dictionary) -> void:
	# All five warnings share one strike. Judge the entire footprint even
	# if the Wizard has left their own circle, and spend it only once.
	if spent or not game.current_score_boss(h.e): return
	spent = true
	if h.choir_field.covers(game.player.position): return
	reflected = BASE + lights * PER_LIGHT
	game.magic.arc(game.player.position + Vector3.UP, h.e.node.position + Vector3.UP * 1.4, Color("#a4d6dc"), .026)
	game.sound("toll_recoil", true)
	game.hit(h.e, reflected,false)
	game.hud.toast("Eclipse reflected   ·   %d damage" % (reflected*Balance.DAMAGE), 1.6)
