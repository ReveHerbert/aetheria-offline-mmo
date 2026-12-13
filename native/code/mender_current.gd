extends RefCounted
const Balance=preload("res://code/battle_scale.gd")

const NONE := -2
const WIZARD := -1
const MENDER := 1
const DURATION := .8
const AMOUNT := 26.*Balance.RESTORE
const ALLY_AMOUNT := 34.*Balance.RESTORE
const RECOVERY := .55

var target_slot := NONE
var requested_slot := NONE
var remaining := 0.
var _manual_cast := false

func amount_for(slot: int) -> float:
	return AMOUNT if slot == WIZARD else ALLY_AMOUNT

func estimate(game,slot:int)->float:
	var base:=amount_for(slot)
	if game.companions.size()>MENDER and game.companions[MENDER].get("healing_path",0)==2:
		base*=1.28
		if health_fraction(game,slot)<.5:base*=4./3.
	return base

func health_fraction(game, slot: int) -> float:
	if slot == WIZARD:
		return game.hp / game.armour
	if slot < 0 or slot >= game.companions.size():
		return 0.
	var ally: Dictionary = game.companions[slot]
	return ally.hp / ally.max_hp

func wounded(game, slot: int) -> bool:
	var fraction := health_fraction(game,slot)
	return fraction > 0. and fraction < 1.

func can_request(game, slot: int) -> bool:
	if game.profile.school==6:
		return not game.town and not game.run_finished and game.hud.page=="" and game.hp>0. and game.end_clock<=0. and wounded(game,slot) and game.spell_blocker(2).is_empty()
	return not game.town and not game.run_finished and game.hud.page == "" and game.hp > 0. \
			and game.end_clock <= 0. and game.companions.size() > MENDER \
			and game.companions[MENDER].hp > 0. and wounded(game,slot)

func request(game, slot: int) -> bool:
	if not can_request(game,slot):
		return false
	# Any new portrait order or withdrawal supersedes the earlier request.
	_manual_cast = false
	requested_slot = NONE if requested_slot == slot else slot
	return true

func recipient(game, slot: int) -> Node3D:
	return game.player if slot == WIZARD else game.companions[slot].node

func begin(game, caster: Dictionary) -> bool:
	if target_slot != NONE:
		return false
	var chosen := requested_slot
	if not wounded(game,chosen):
		chosen = NONE
		var lowest := .87
		# Ties retain the Wizard, then the earliest party member in formation.
		for slot in range(WIZARD,game.companions.size()):
			var fraction := health_fraction(game,slot)
			if fraction > 0. and fraction < lowest:
				lowest = fraction
				chosen = slot
	_manual_cast = chosen != NONE and chosen == requested_slot
	requested_slot = NONE
	if chosen == NONE:
		return false
	var patient := recipient(game,chosen)
	target_slot = chosen
	remaining = DURATION
	caster.cast = DURATION
	game.face(caster.node,patient.position-caster.node.position)
	game.animate(caster.figure,"cast")
	game.magic.mend_draw(caster.node,patient)
	return true

func advance(game, caster: Dictionary, evading: bool, dt: float) -> void:
	if requested_slot != NONE and not wounded(game,requested_slot):
		requested_slot = NONE
	if target_slot == NONE:
		return
	if evading or not wounded(game,target_slot):
		# Keep the requested patient in the normal queue through a dodge.
		# The interrupted cast still cancels and recovery runs in full.
		if evading and _manual_cast and requested_slot == NONE and wounded(game,target_slot):
			requested_slot = target_slot
		interrupt(game,caster)
		return
	remaining = maxf(0.,remaining-dt)
	if remaining > .000001:
		return
	var patient := recipient(game,target_slot)
	game.crew.mend(game,caster,target_slot,estimate(game,target_slot)/Balance.RESTORE,false)
	_manual_cast = false
	target_slot = NONE
	remaining = 0.
	if requested_slot != NONE and not wounded(game,requested_slot):
		requested_slot = NONE
	game.magic.mend_land(patient)
	game.sound("mending_arrival",true)

func interrupt(game, caster: Dictionary) -> void:
	_manual_cast = false
	target_slot = NONE
	remaining = 0.
	game.magic.mend_cancel()
	caster.cast = 0.
	caster.wait = RECOVERY
	if caster.hp > 0.:
		game.animate(caster.figure,"idle")

func fallen(game, slot: int) -> void:
	if slot == MENDER:
		reset(game)
		return
	if requested_slot == slot:
		requested_slot = NONE
	if target_slot == slot:
		interrupt(game,game.companions[MENDER])

func reset(game) -> void:
	if target_slot != NONE:
		game.magic.mend_cancel()
	_manual_cast = false
	target_slot = NONE
	requested_slot = NONE
	remaining = 0.
