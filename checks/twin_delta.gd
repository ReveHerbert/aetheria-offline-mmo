extends SceneTree
# Isolate navigation, objective locks and the speed received by each input.
const Match=preload("res://code/twin_match.gd")
const Paths=preload("res://code/twin_paths.gd")
var checks:=0
var failures:=0

func expect(ok:bool,what:String):
	checks+=1
	if not ok:
		if failures<12:print("FAIL ",what)
		failures+=1

func well(fighter:int):
	for i in 4:
		var b:=Match.new()
		b.start(3,0,fighter)
		var u=b.player
		u.hp=u.cap*.5
		u.p=Match.WELLS[i]
		var at:Vector2=u.p
		b.moving=Vector2.RIGHT
		b.advance()
		var step:float=u.speed*b.STEP
		expect(is_equal_approx(u.hp,u.cap*.6),"ten percent heal")
		expect(is_equal_approx(b.well_ready[i]-b.elapsed,42.),"well dormancy")
		expect(is_equal_approx(u.current_until-b.elapsed,8.),"speed duration")
		expect(absf(at.distance_to(u.p)-step*1.35)<.00001,"directional well speed")
		b.moving=Vector2.ZERO
		b.move_to(at+Vector2.RIGHT*4.)
		var p:Vector2=u.p
		b.advance()
		expect(absf(p.distance_to(u.p)-step*1.35)<.00001,"click well speed")
		b.moving=Vector2.UP*.42
		p=u.p
		b.advance()
		expect(absf(p.distance_to(u.p)-step*1.35*.42)<.00001,"stick strength")
		expect(is_equal_approx(u.hp,u.cap*.6),"no repeat on visit")
		u.root=.25
		p=u.p
		b.advance()
		expect(u.p==p,"root holds even under current")
		u.root=0.
		b.moving=Vector2.LEFT
		b.tick_no=240
		b.advance()
		expect(absf(p.distance_to(u.p)-step)<.00001,"boost ends at eight seconds")
		b._return(u)
		expect(u.current_until==0. and u.p.distance_to(b.START[0])<5.,"return resets current")
		var other=b.units.filter(func(e):return e.team==1 and e.captain)[0]
		other.p=at
		other.hp=10.
		b._tidewell(other)
		expect(other.hp==10.,"shared cooldown")
		b.elapsed=b.well_ready[i]
		b._tidewell(other)
		expect(other.hp>10. and other.current_until>b.elapsed,"opposition can take next charge")

func gates():
	for team in 2:
		for lane in Match.LANES:
			var b:=Match.new()
			b.start(3,0,2)
			var attacker=b.units.filter(func(e):return e.team!=team and e.captain)[0]
			var core=b.cores[team]
			var outer=b.fort(team,lane)
			var inner=b.towers.filter(func(t):return t.team==team and t.lane==lane and t.tier==2)[0]
			expect(b.locked(core) and b.locked(inner) and not b.locked(outer),"starting defences")
			for target in [core,inner]:
				b._hit(attacker,target,1.e6)
				expect(target.hp==target.cap,"ward blocks all damage")
			b._hit(attacker,outer,1.e6)
			b._hit(attacker,b.fort(team,(lane+2)%3-1),1.e6)
			expect(not b.exposed(team) and not b.locked(inner) and b.fort(team,lane)==inner,"two outer towers never expose the lighthouse")
			b._hit(attacker,inner,1.e6)
			expect(b.exposed(team) and not b.locked(core),"open one complete road")
			b._hit(attacker,core,1.e6)
			var ticks:=b.tick_no
			var result:=b.result
			b.advance()
			expect(b.result==("win" if team==1 else "loss") and b.result==result and b.tick_no==ticks,"terminal result")
			expect(b.kills==[0,0],"no enemy XP for towers")

func traverse():
	for from_side:float in [-1.,1.]:
		for gap:Vector2 in Paths.BRIDGES:
			var a:=Vector2(from_side*90.,gap.x)
			var goal:=Vector2(-a.x,gap.x)
			var crossing:=false
			for i in 1000:
				if a==goal:break
				var p:=Paths.advance(a,goal,.37)
				expect(Paths.inside(p) and p.distance_to(a)<=.3701,"legal stride")
				for fraction in [.25,.5,.75]:
					expect(Paths.inside(a.lerp(p,fraction)),"swept stride")
				if absf(p.x)<5.:
					crossing=true
					expect(absf(p.y-gap.x)<gap.y,"matching crossing")
				a=p
			expect(crossing and a==goal,"road destination")
	for grove in Paths.groves():
		var a:=grove.get_center()-Vector2(grove.size.x*.5+1.,0.)
		expect(not Paths.inside(grove.get_center()),"blocked thicket")
		var dash:=Paths.drive(a,Vector2(3.4,.75))
		expect(Paths.inside(dash) and dash.x<grove.position.x and dash.y>a.y,"slide along grove")
		var end:=grove.get_center()+Vector2(grove.size.x*.5+1.,0.)
		var turns:=Paths.path(a,end)
		expect(turns.size()>=3 and turns[-1]==end,"walk around grove")
		for next in turns:
			for i in 25:
				expect(Paths.inside(a.lerp(next,i/24.)),"clear detour")
			a=next

func _initialize():
	if DisplayServer.get_name()!="headless" or not OS.get_environment("APPDATA").replace("\\","/").contains("/work/checks/cypress-"):
		quit(3)
		return
	for fighter in 4:well(fighter)
	gates()
	traverse()
	print("DELTA checks=",checks," errors=",failures)
	quit(0 if failures==0 else 1)
