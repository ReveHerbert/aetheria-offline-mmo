extends SceneTree

# Reference client regression. Run as arena_clock.gd with a fresh triadplay- profile.
var errors:=[]
var checks:=0

func _initialize():
	var root_path:=OS.get_environment("APPDATA")
	var local:=root_path.replace("\\","/").simplify_path()
	if not local.contains("/work/checks/triadplay-") or OS.get_environment("LOCALAPPDATA")!=root_path or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(local+"/") or FileAccess.file_exists("user://lysmer.cfg") or DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args()!=PackedStringArray(["--study"]):
		quit(3)
		return
	create_timer(60.).timeout.connect(func():quit(124))
	begin.call_deferred()

func expect(condition:bool,what:String):
	checks+=1
	if not condition and errors.size()<10:errors.append(what)

func begin():
	root.size=Vector2i(1440,810)
	var g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	g.quick_arena(3)
	var a=g.arena
	expect(a.state=="battle","start")
	for time in [0.,24.,60.,90.]:
		a.time_left=a.ROUND-time
		a.duel_seconds=time
		expect(a.recovery_scale()==1.,"no dampening")
	for team in [0,1]:
		var foe:Dictionary=a.units[(1-team)*3]
		for i in 3:
			var caster:Dictionary=a.units[team*3+i]
			var target:Dictionary=a.units[team*3]
			g.orders.rolls.seed=8831+i
			for healing in [false,true]:
				var tiers:={}
				for k in 800:
					g.clock+=1.3
					target.hp=a.VITALITY*.65
					foe.hp=a.VITALITY
					var old:float=caster.healing if healing else caster.damage
					if healing:a._heal(caster,target,10.)
					else:a._hurt(caster,foe,10.)
					var base:float=10.*a.Balance.RESTORE*(2. if caster.school==6 else 1.) if healing else 10.*a.Balance.DAMAGE*1.35
					var mult:float=((caster.healing if healing else caster.damage)-old)/base
					var tier:=roundi(mult)
					tiers[tier]=true
					expect(tier>=1 and tier<=5 and absf(tier-mult)<.0001,"power")
					var label:String=a.view._burst(caster)
					expect(label==("" if tier==1 else ("+" if healing else "")+str(tier)+"×"),"label")
				expect(tiers.size()==5,"missing tier")
			target.hp=a.VITALITY-1.
			var before:float=caster.healing
			a._heal(caster,target,50.)
			expect(caster.healing-before==1.,"overheal")
			var rng:int=g.orders.rolls.state
			a._heal(caster,target,50.)
			expect(rng==g.orders.rolls.state,"no wasted roll")
	a.leave()
	await process_frame
	print("BURSTS checks=",checks," errors=",errors)
	g.end_session(0 if errors.is_empty() else 1)
