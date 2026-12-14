extends SceneTree

# Test the shipped studio scripts, with no profile or server dependency.
var game
var arena
var flags
var checks:=0
var failures:={}

func _initialize():
	var path:=OS.get_environment("APPDATA")
	var local:=path.replace("\\","/").simplify_path()
	if not local.get_file().begins_with("cypress-arena-") or OS.get_environment("LOCALAPPDATA")!=path or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(local+"/") or FileAccess.file_exists("user://lysmer.cfg") or DisplayServer.get_name()!="headless":
		quit(3)
		return
	create_timer(180.).timeout.connect(func():quit(124))
	begin.call_deferred()

func expect(ok:bool,key:String):
	checks+=1
	if not ok:failures[key]=failures.get(key,0)+1

func begin():
	root.size=Vector2i(1440,810)
	game=load("res://realm.tscn").instantiate()
	game.launch_action="arena"
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	arena=game.arena
	flags=arena.capture
	flags.toggle(arena)
	arena.start()
	for team in 2:
		check_contests(team)
		check_relief(team)
	if flags.has_method("contested"):check_breakaway()
	print("CONTESTS ",checks," failures=",failures)
	arena.open()
	for id in int(OS.get_environment("ORIVELDRA_FLAG_MAPS")):
		if id>0:
			arena.open()
			arena.cycle_court(1)
		play(id)
		await process_frame
	print("CAPTURE ",ProjectSettings.get_setting("application/config/name")," checks=",checks," errors=",failures)
	game.end_session(0 if failures.is_empty() else 1)

func reset_positions():
	for u in arena.units:
		u.node.position=Vector3(0,0,7)
		u.hp=arena.VITALITY
		u.shield=0.
		u.erase("carries_flag")
	for team in 2:flags._home_flag(team)

func check_contests(team:int):
	var ally:int=team*10+5
	var enemy:int=(1-team)*10+8
	var point:=Vector3(0,0,-6)
	for near in [0.,.35,1.1,1.479,1.5,1.64,1.66]:
		for far in [0.,.35,1.1,1.479,1.5,1.64,1.66]:
			for elevation in [0.,2.]:
				reset_positions()
				var f:Dictionary=flags.flags[team]
				f.point=point
				f.state="dropped"
				arena.units[ally].node.position=point+Vector3(near,elevation,0)
				arena.units[enemy].node.position=point+Vector3(-far,0,0)
				flags.advance(arena,0.)
				var returned:bool=near<=1.65 and (far>1.48 or near<=far)
				var taken:bool=not returned and far<=1.48
				expect(f.state==("home" if returned else "carried" if taken else "dropped"),"contest team "+str(team))
				expect((f.carrier==enemy)==taken and arena.units[enemy].has("carries_flag")==taken,"carrier team "+str(team))
	reset_positions()
	var base:Vector3=flags.bases[team]
	arena.units[enemy-1].node.position=base+Vector3.RIGHT*1.25
	arena.units[enemy].node.position=base+Vector3.RIGHT*.1
	flags.advance(arena,0.)
	expect(flags.flags[team].carrier==enemy,"nearest attacker")

func check_relief(team:int):
	arena.open()
	arena.start()
	reset_positions()
	var first:=team*10
	var enemy:=(1-team)*10+8
	for slot in [1,6,3,4]:
		var id:int=first+slot
		arena.units[id].hp=0.
		flags.on_death(arena,id)
	arena.units[enemy].node.position=flags.bases[team]
	flags.advance(arena,0.)
	arena.units[enemy].node.position=Vector3(2,0,-7)
	var attack:=0
	var defend:=0
	for id in range(first,first+10):
		var goal=flags.bot_goal(arena,id)
		var u:Dictionary=arena.units[id]
		if id==0 or u.hp<=0. or u.school==6:
			expect(goal==null,"preserve player and healer")
			continue
		if goal==flags.bases[1-team]:attack+=1
		if goal==arena.units[enemy].node.position:defend+=1
	expect(attack>=1,"relief runner")
	expect(defend>=1,"relief interceptor")
	arena.units[enemy].hp=0.
	flags.on_death(arena,enemy)
	expect(flags.flags[team].state=="dropped","drop")
	var returning:=0
	for id in range(first,first+10):
		if flags.bot_goal(arena,id)==flags.flags[team].point:returning+=1
	expect(returning>0,"relief return")

func check_breakaway():
	arena.open()
	arena.start()
	var seeds:={}
	for value in 2000:
		game.orders.rolls.seed=value
		var tier:int=game.orders.rolls.randi_range(2,5) if game.orders.rolls.randf()<.1 else 1
		seeds[tier]=value
		if seeds.size()==5:break
	expect(seeds.size()==5,"five rolls")
	for team in 2:
		var guard:Dictionary=arena.units[team*10+4]
		var thief:Dictionary=arena.units[(1-team)*10+6]
		var partner:Dictionary=arena.units[(1-team)*10+1]
		for mode in ["one","shield","immune","light","double","partner","recover","retry"]:
			reset_positions()
			thief.node.position=flags.bases[team]
			var other:Dictionary=arena.units[team*10+6]
			if mode!="one":other.node.position=flags.bases[1-team]
			flags.advance(arena,0.)
			expect(flags.contested()==(mode!="one"),"both flags")
			thief.node.position=Vector3(4,0,-6)
			other.node.position=Vector3(-4,0,-6)
			for tier in [1,2,3,4]:
				game.orders.rolls.seed=seeds[tier]
				arena._hurt(guard,thief,1.)
				flags.advance(arena,0.)
				expect(thief.has("carries_flag"),"lower tiers")
			guard.node.position=thief.node.position+Vector3.LEFT*5.
			if mode=="shield":thief.shield=4000.
			if mode=="immune":thief.immune=.5
			game.orders.rolls.seed=seeds[5]
			arena._hurt(guard,thief,1. if mode=="light" else 45.)
			thief.immune=0.
			if mode=="double":
				game.orders.rolls.seed=seeds[5]
				arena._hurt(partner,other,45.)
			flags.advance(arena,0.)
			if mode in ["one","shield","immune","light"]:
				expect(thief.has("carries_flag"),"protected "+mode)
				continue
			expect(flags.flags[team].state=="dropped" and not thief.has("carries_flag") and thief.hp>0.,"breakaway")
			var spot:Vector3=flags.flags[team].point
			expect(spot.is_equal_approx(Vector3(.8,0,-6)),"pulled toward attacker")
			thief.node.position=spot
			if mode=="double":expect(not other.has("carries_flag"),"simultaneous")
			game.clock+=2.99
			flags.advance(arena,0.)
			expect(not thief.has("carries_flag"),"lockout")
			if mode=="partner":partner.node.position=thief.node.position
			if mode=="recover":guard.node.position=thief.node.position
			if mode=="retry":game.clock+=.02
			flags.advance(arena,0.)
			if mode=="partner":expect(partner.has("carries_flag"),"pass")
			if mode=="recover":expect(flags.flag_label(team)=="Home","save")
			if mode=="retry":expect(thief.has("carries_flag"),"pickup again")
	arena.open()
	arena.start()
	expect(not flags.contested() and flags.scores==[0,0],"rematch")
	for f in flags.flags:expect(not f.has("lost_by") and not f.has("struck"),"new flag")

func play(id:int):
	game.orders.rolls.seed=1608+id
	arena.start()
	expect(arena.state=="battle" and arena.survivors(0)==10 and arena.survivors(1)==10 and flags.scores==[0,0],"fresh round")
	var longest:=0.
	var both:=0.
	var changes:=0
	var last:=[-1,-1]
	for frame in 2790:
		if arena.state=="result":break
		arena.tick(1./30.)
		var dual:=true
		for team in 2:
			var f:Dictionary=flags.flags[team]
			if f.carrier<0:dual=false
			if f.carrier!=last[team]:
				changes+=1
				last[team]=f.carrier
			if f.state=="carried":
				var carrier:Dictionary=arena.units[f.carrier]
				expect(carrier.hp>0. and carrier.team!=team and carrier.get("carries_flag",-1)==team,"live carrier")
		both=both+1./30. if dual else 0.
		longest=maxf(longest,both)
		if frame%300==0 and id==0:
			var positions:=[]
			for team in 2:
				var f:Dictionary=flags.flags[team]
				var pos:Vector3=f.point if f.carrier<0 else arena.units[f.carrier].node.position
				positions.append(pos.snapped(Vector3.ONE*.1))
			print("AT ",frame/30," carriers ",last," at ",positions," score ",flags.scores," alive ",arena.survivors(0),"/",arena.survivors(1))
	print("COURT ",arena.map_id," score ",flags.scores," carrier changes ",changes," longest dual ",snappedf(longest,.1)," winner ",arena.winner)
	expect(arena.state=="result","clock")
	expect(ceilf(arena.elapsed())<=91.,"timeout")
