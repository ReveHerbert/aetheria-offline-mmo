extends RefCounted

const MAX_HP: int = 20
const DECK_SIZE: int = 10
const HAND_SIZE: int = 4
const TIDE_BONUS: int = 2
const EBB: int = 0
const FLOOD: int = 1

# These indices are also the card IDs used in the deck, art and replay.
const CARDS: Array = [
	{"name": "Reef Warden", "tide": FLOOD, "attack": 1, "block": 5, "heal": 0,
		"text": "Your next card gains 1 attack.", "next_attack": 1},
	{"name": "Lantern Ray", "tide": EBB, "attack": 1, "block": 2, "heal": 1,
		"text": "Your next card gains 2 block.", "next_block": 2},
	{"name": "Tempest", "tide": FLOOD, "attack": 5, "block": 0, "heal": 0,
		"text": "Gain 1 attack if your last card matched its tide.", "bonus": "in_tide"},
	{"name": "Black Keel", "tide": EBB, "attack": 3, "block": 1, "heal": 0,
		"text": "Gain 2 attack if you have less HP than your rival.", "bonus": "behind"},
	{"name": "Siren", "tide": FLOOD, "attack": 2, "block": 1, "heal": 2,
		"text": "Your next card gains 2 attack.", "next_attack": 2},
	{"name": "Pearl Diver", "tide": EBB, "attack": 1, "block": 3, "heal": 1,
		"text": "Heal 2 more at 10 HP or less.", "bonus": "restore"},
	{"name": "Anchor", "tide": EBB, "attack": 2, "block": 5, "heal": 0,
		"text": "Start with 5 block before any bonus."},
	{"name": "Bell Tower", "tide": FLOOD, "attack": 1, "block": 2, "heal": 0,
		"text": "Your next card gains 3 attack.", "next_attack": 3},
	{"name": "Leviathan", "tide": FLOOD, "attack": 3, "block": 2, "heal": 0,
		"text": "Gain 1 attack from round 6 onward.", "bonus": "late"},
	{"name": "Moonwell", "tide": EBB, "attack": 1, "block": 2, "heal": 3,
		"text": "Your next card gains 1 block.", "next_block": 1},
	{"name": "Undertow", "tide": EBB, "attack": 2, "block": 2, "heal": 0,
		"text": "Gain 3 attack if you lost HP last round.", "bonus": "wounded"},
	{"name": "Glass Reef", "tide": FLOOD, "attack": 1, "block": 4, "heal": 0,
		"text": "Your next card gains 2 attack.", "next_attack": 2},
	{"name": "Harrier", "tide": FLOOD, "attack": 2, "block": 2, "heal": 0,
		"text": "Gain 2 attack if your last card had at least 3 block.", "bonus": "guarded"},
	{"name": "Tidecaller", "tide": EBB, "attack": 2, "block": 2, "heal": 0,
		"text": "Your next card gains 1 attack and 2 block.", "next_attack": 1, "next_block": 2},
	{"name": "Breakwater", "tide": EBB, "attack": 2, "block": 4, "heal": 0,
		"text": "Gain 1 block at 10 HP or less.", "bonus": "brace"},
	{"name": "Albatross", "tide": FLOOD, "attack": 2, "block": 2, "heal": 1,
		"text": "Gain 2 attack if your last card had healing.", "bonus": "healed"},
]

var hand: Array = []
var hp: Array = [MAX_HP, MAX_HP]
var round_no: int = 1
var tide: int = FLOOD
var result: int = 0
var history: Array = []
var hint: String = ""
var nacrewing:=false
var _draw: Array = []
var _rival_draw: Array = []
var _rival_hand: Array = []
var _committed: int = -1


func starter() -> Array:
	return range(DECK_SIZE)


func valid_deck(deck: Array) -> bool:
	if deck.size() != DECK_SIZE:
		return false
	var seen: Dictionary = {}
	for id in deck:
		if typeof(id) != TYPE_INT or id < 0 or id >= CARDS.size() or seen.has(id):
			return false
		seen[id] = true
	return true


func start(deck: Array, seed_value: int, frost_form:=false) -> void:
	nacrewing=frost_form
	hand = []
	hp = [MAX_HP, MAX_HP]
	round_no = 1
	tide = FLOOD
	result = 0
	history = []
	hint = ""
	_draw = []
	_rival_draw = []
	_rival_hand = []
	_committed = -1
	if not valid_deck(deck):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_draw = deck.duplicate()
	_shuffle(_draw, rng)
	_rival_draw = range(CARDS.size())
	_shuffle(_rival_draw, rng)
	_rival_draw.resize(DECK_SIZE)
	result = -1
	_deal()


func _shuffle(cards: Array, rng: RandomNumberGenerator) -> void:
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var saved: int = cards[i]
		cards[i] = cards[j]
		cards[j] = saved


func _deal() -> void:
	while hand.size() < HAND_SIZE and not _draw.is_empty():
		hand.append(_draw.pop_back())
		_rival_hand.append(_rival_draw.pop_back())
	# Commit before the player sees the hand. Only public state and rival
	# cards enter this decision. The hint describes the committed card.
	_committed = _rival_pick()
	var forecast := stats(_committed, 1)
	if forecast.heal >= 2:
		hint = "Mend"
	elif forecast.block >= 3:
		hint = "Guard"
	elif forecast.attack >= 6:
		hint = "Strike"
	else:
		hint = "Balanced"


func frost_ready() -> bool:
	if not nacrewing or history.is_empty():return false
	var last:Dictionary=history.back()
	return CARDS[last.you].tide!=last.tide

func stats(card_id: int, side: int) -> Dictionary:
	if card_id < 0 or card_id >= CARDS.size() or side < 0 or side > 1:
		return {"attack": 0, "block": 0, "heal": 0}
	var card: Dictionary = CARDS[card_id]
	var attack: int = card.attack + (TIDE_BONUS if card.tide == tide else 0)
	var block: int = card.block
	var heal: int = card.heal
	var last: Dictionary = {}
	var previous: Dictionary = {}
	var values: Dictionary = {}
	if not history.is_empty():
		last = history.back()
		previous = CARDS[last.you if side == 0 else last.rival]
		values = last.you_stats if side == 0 else last.rival_stats
		attack += int(previous.get("next_attack", 0))
		block += int(previous.get("next_block", 0))
	match card.get("bonus", ""):
		"in_tide":
			if not last.is_empty() and previous.tide == last.tide:
				attack += 1
		"behind":
			if hp[side] < hp[1 - side]:
				attack += 2
		"restore":
			if hp[side] <= 10:
				heal += 2
		"late":
			if round_no >= 6:
				attack += 1
		"wounded":
			if not last.is_empty() and last.after[side] < last.before[side]:
				attack += 3
		"guarded":
			if values.get("block", 0) >= 3:
				attack += 2
		"brace":
			if hp[side] <= 10:
				block += 1
		"healed":
			if values.get("heal", 0) > 0:
				attack += 2
	# The same preview feeds the hand, the resolver and saved move replay.
	# Casting against the tide trades immediate attack for a one-turn riposte.
	if nacrewing and side==0:
		if card.tide!=tide:block+=2
		elif frost_ready():attack+=2
	return {"attack": attack, "block": block, "heal": heal}


func _rival_pick() -> int:
	var best := -1
	var best_score := -1
	for id in _rival_hand:
		var card: Dictionary = CARDS[id]
		var now := stats(id, 1)
		# Press the attack on Flood, then defend on Ebb or at low HP.
		# A large guard may go to waste against a modest strike.
		var defend: bool = hp[1] <= 7 or tide == EBB
		var score: int = 10 * now.attack
		score += (15 if defend else 6) * mini(now.block, 5)
		score += (15 if defend else 6) * mini(now.heal, MAX_HP - hp[1] + 2)
		if round_no < DECK_SIZE:
			score += 8 * int(card.get("next_attack", 0)) + 6 * int(card.get("next_block", 0))
		if score > best_score:
			best = id
			best_score = score
	return best


func play(card_id: int) -> bool:
	if result != -1 or not hand.has(card_id):
		return false
	var mine := stats(card_id, 0)
	var theirs := stats(_committed, 1)
	var blocked := [mini(mine.block, theirs.attack), mini(theirs.block, mine.attack)]
	var damage := [theirs.attack - blocked[0], mine.attack - blocked[1]]
	var before := hp.duplicate()
	# Single net change per side. Healing can save a duelist at lethal
	# damage. Both outcomes are checked only after resolving both cards.
	hp[0] = clampi(before[0] + mine.heal - damage[0], 0, MAX_HP)
	hp[1] = clampi(before[1] + theirs.heal - damage[1], 0, MAX_HP)
	var summary := "You hit %d, blocked %d, healed %d. Rival hit %d, blocked %d, healed %d." % [
		damage[1], blocked[0], mini(mine.heal, MAX_HP - before[0] + damage[0]),
		damage[0], blocked[1], mini(theirs.heal, MAX_HP - before[1] + damage[1])]
	history.append({
		"round": round_no, "tide": tide, "you": card_id, "rival": _committed,
		"before": before, "after": hp.duplicate(), "summary": summary,
		"you_stats": mine, "rival_stats": theirs, "hint": hint,
	})
	hand.erase(card_id)
	_rival_hand.erase(_committed)
	if hp[0] == 0 or hp[1] == 0 or round_no == DECK_SIZE:
		result = 0 if hp[0] == hp[1] else (1 if hp[0] > hp[1] else 2)
		hint = ""
		_committed = -1
	else:
		round_no += 1
		tide = 1 - tide
		_deal()
	return true
