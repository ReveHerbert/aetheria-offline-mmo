extends RefCounted

# A separate rehearsal clock keeps a spell at the quay from consuming
# combat resources or putting a spell on cooldown in the next instance.
const Schools = preload("res://code/wizard_schools.gd")
const Effects = preload("res://code/school_effects.gd")
const FallingStar = preload("res://code/falling_star.gd")
const Flight = preload("res://code/aurel_flight.gd")
const RANGE := 13.0
const REST := [0.,.32,.90,1.10,.95,2.4]

var ready := PackedFloat64Array([0.,0.,0.,0.,0.,0.])
var sparks: Array[Dictionary] = []

func period(school:int,slot:int)->float:
	return Schools.BOOK[school][0].cd if slot==1 else REST[slot]

func reset() -> void:
	ready.fill(0.)
	sparks.clear()

func cross(game) -> void:
	# The shortcut changes banks without rebuilding the scene. Clear the
	# trails in the old view and stop repeating a held key across the hop.
	Flight.stop(game,true)
	FallingStar.cancel_flights(game)
	game.magic.clear()
	game.held_basic=false
	game.primary_keys.clear()
	game.cast_time=0.
	reset()

func blocker(game, slot:int) -> String:
	if slot<1 or slot>5:return "Expeditions only"
	if game.hud.page!="" or game.arena.state!="" or game.arena.choosing:return "Paused"
	if ready[slot]>game.clock:return "Ready in %.1f s"% (ceilf((ready[slot]-game.clock)*10.)/10.)
	return ""

func aim(game) -> Vector3:
	var root:Vector3=game.player.global_position
	var pointer:Vector2=game.spell_pointer if game.spell_pointer.is_finite() else game.get_viewport().get_mouse_position()
	var point=game.world.ground_point(pointer)
	if point==null or not point.is_finite():
		return root+game.player.global_basis.z*4.
	# Near the horizon the ray can reach miles past the island. Never
	# change walk_target here, and allow casting out over the open water.
	return root+(point-root).slide(Vector3.UP).limit_length(RANGE)

func cast(game, slot:int,from_belt:=false) -> void:
	if not game.town or not blocker(game,slot).is_empty():return
	var school:int=game.profile.school
	var origin:Vector3=game.player.global_position
	var target:Vector3=origin+game.player.global_basis.z*5. if from_belt else aim(game)
	var direction:=origin.direction_to(target)
	var self_cast:=slot==4 and school in [0,1,4,Schools.HEALER]
	if self_cast:target=origin
	var hand:Vector3=origin+Vector3.UP*(1.48+game.leap.height)
	if game.riding:
		# A casting animation would overwrite the seated pose. Keep the
		# rider's reins and steering intact and lift the source over the tack.
		var chest:Node3D=game.player.get_node("Figure/Joint0/Joint1/Joint2")
		hand=chest.to_global(Vector3(.32,1.33,.2))
	elif not self_cast:
		game.face(game.player,direction)
	if not game.riding:
		game.animate(game.player.get_node("Figure"),"cast")
		game.cast_time=.43
	ready[slot]=game.clock+period(school,slot)
	var aspect:int=game.schools.aspect_for(school)
	game.spell_voice(school,slot,aspect,game.profile.healing_path)
	game.orders.cast(game,slot,{})
	if school!=Schools.ARCANE or aspect:
		game.magic.Litany.cast(game.magic,school,slot,aspect,game.profile.healing_path,hand,target,game.player.global_basis.z)
	if aspect:
		game.schools.aspect_effect(aspect,slot,origin if self_cast else hand-Vector3.UP*1.41,target)
		if aspect>=3:
			return
	if school==Schools.ARCANE:
		preload("res://code/tidecall.gd").arcane(game,slot,hand,target)
		_arcane(game,slot,hand,target,direction)
		return
	var launch:Vector3=hand-Vector3.UP*1.41 if game.riding else origin+Vector3.UP*game.leap.height
	Effects.cast(game,school,slot,launch,target)
	if slot==5:
		# The wave, thorns and storm have no enemy formation to spread to.
		# Let the two side crests answer the central strike.
		var side:=direction.cross(Vector3.UP)
		if side.is_zero_approx():side=Vector3.RIGHT
		for signum:float in [-1.,1.]:
			Effects.cast(game,school,2,target,target+side*(signum*1.92)+direction*.64,true,false)

func _arcane(game,slot:int,hand:Vector3,target:Vector3,direction:Vector3) -> void:
	match slot:
		1:
			var bolt:Node3D=game.magic.starbolt_projectile()
			bolt.global_position=hand
			var tip:=target+Vector3.UP*.18
			game.aim_projectile(bolt,tip)
			sparks.append({"node":bolt,"tip":tip})
		2:
			game.magic.frost(target)
		3:
			FallingStar.launch(game,target,{})
		4:
			# Fork above the ground instead of jumping to passing travelers.
			var fork:=target+Vector3.UP*.50
			var side:=direction.cross(Vector3.UP)
			if side.is_zero_approx():side=Vector3.RIGHT
			game.magic.chain_strike(hand,fork,0)
			for arm:float in [-1.,1.]:
				game.magic.chain_strike(fork,target+side*(1.38*arm)+direction*.67+Vector3.UP*.10,1)
		5:
			game.dragon_pass=Flight.launch(game,target,{})

func advance(game,dt:float) -> void:
	if game.held_basic and ready[1]<=game.clock:cast(game,1)
	# In town the encounter roster is empty. The visual passes use that
	# roster exclusively, never the independent list of social visitors.
	if not game.meteors.is_empty():FallingStar.advance(game,dt)
	if not game.dragon_pass.is_empty():Flight.advance(game,dt)
	for i in range(sparks.size()-1,-1,-1):
		var bolt:Node3D=sparks[i].node
		if not is_instance_valid(bolt):
			sparks.remove_at(i)
			continue
		var point:Vector3=sparks[i].tip
		bolt.global_position=bolt.global_position.move_toward(point,dt*29.)
		if bolt.global_position.is_equal_approx(point):
			game.magic.bolt_impact(point,bolt,false)
			bolt.hide()
			bolt.queue_free()
			sparks.remove_at(i)
