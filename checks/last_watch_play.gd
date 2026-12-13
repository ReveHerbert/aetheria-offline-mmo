extends "strait_skirmish.gd"

# Deterministic live matches. No changes to damage, health, cooldowns or scores.
func _play():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	var ratings:Dictionary=g.profile.arena_ladder.duplicate(true)
	var sizes:=[20,10,5]
	for side in 2:
		g.set_camera_view(side==1)
		if side==0:g.schools.choose_class(3)
		else:g.schools.choose(6,3)
		for count in sizes:
			g.orders.rolls.seed=7601+count+side*2
			var before:int=g.season.xp
			g.arena_lobby()
			a.last_stand(count)
			if not a.elimination or a.units.size()!=2*count:
				check(false,"entry failed")
				g.end_session(1)
				return
			await process_frame
			var deaths:={}
			var watched:=false
			var first_drop:=90.
			var first_hit:=90.
			var ticks:=0
			var frames:=0
			var dps:=0
			for i in 2705:
				if a.state!="battle":break
				if i%12==0 and a.units[0].hp>0.:
					a.target=a._best_enemy(0)
					a.auto=true
					for spell in [4,2,5,3,1]:a._cast(0,spell,a.target)
				var then:=Time.get_ticks_usec()
				a.tick(1./30.)
				ticks+=Time.get_ticks_usec()-then
				frames+=1
				for j in a.units.size():
					var u:Dictionary=a.units[j]
					if u.hp<u.max_hp:first_hit=minf(first_hit,i/30.)
					if u.hp<=0.:
						first_drop=minf(first_drop,i/30.)
						deaths[j]=true
					elif deaths.has(j):
						check(false,"unexpected return")
					if i%75==0:
						check(u.node.position.is_finite(),"movement finite")
						check(u.node.position.distance_to(a._floor(u.node.position))<.005 or u.hp<=0.,"movement legal")
				if a.units[0].hp<=0. and a.state=="battle":
					watched=true
					check(a.spectator>0 and a.spectator<count and a.units[a.spectator].hp>0.,"watch living ally")
				if i%120==0:await process_frame
			await process_frame
			var live:=[0,0]
			for u in a.units:
				if u.hp>0.:live[u.team]+=1
				if u.team==0:dps+=u.kills
			var gain:int=g.season.xp-before
			var expected:int=dps*g.season.KILL_XP+(g.season.VICTORY_XP if a.winner==0 else g.season.FINISH_XP)
			check(gain==expected,"XP by kill and conclusion")
			check(a.state=="result","timeout")
			check(not a.crown.active and not a.receipt and g.profile.arena_ladder==ratings,"no scores or rating")
			check(live.min()==0 or a.time_left<=0.,"cannot end early")
			check(dps==count-live[1],"no duplicate kills")
			check(first_hit<8.,"clash")
			check(a.units[0].healing>0. if side else a.units[0].damage>0.,"player participated")
			print("LAST WATCH ",count," mmo=",side," seconds=",snappedf(90.-a.time_left,.01)," clash=",first_hit," first fall=",first_drop," standing=",live," watching=",watched," XP=",gain," us/tick=",roundi(ticks/float(maxi(1,frames))))
			a.leave()
			await process_frame
	print("WATCH LIVE checks=",n," failures=",bad)
	g.end_session(0 if bad.is_empty() else 1)
