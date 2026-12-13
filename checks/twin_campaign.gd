extends SceneTree
# Drive the same match as the HUD without spawning a render target. No time,
# HP, damage or position overrides. The flank controller follows the coast,
# then attacks the next open objective along the chosen road.
const Match=preload("res://code/twin_match.gd")
var checks:=0
var failed:=0
var turns:=0
var reports:=PackedStringArray()

func test(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		if failed<8:print("FAIL ",what)
		failed+=1

func pilot(b:Match,lane:int)->void:
	if b.player.hp<=0.:
		turns=0
		return
	if b.kills[0]>=6 and b.promotion<0:b.promote(0)
	var u:=b.player
	var foe:=b._nearest(u,u.reach+.5)
	if foe:
		b.pick(foe.id)
		b.cast(3)
		b.cast(1)
		b.cast(2)
		b.cast(4)
		return
	if u.hp<u.cap*.82:b.cast(3)
	var tower:=b.fort(1,lane)
	var count:=4 if tower.tier==1 else 5 if tower.hp>0. else b.BENDS.size()
	while turns<count:
		var mark:Vector2=b.BENDS[turns]*Vector2(1,lane)
		if u.p.distance_to(mark)<.25 or u.p.x>mark.x:
			turns+=1
			continue
		if b.destination!=mark:b.move_to(mark)
		return
	b.pick(tower.id if tower.hp>0. else b.cores[1].id)

func battle(fighter:int,lane:int)->void:
	var b:=Match.new()
	b.start(3,0,fighter,{},lane==0)
	turns=0
	var active_roads:={}
	var reached:=false
	var peak:=0
	var paid:=0
	var samples:=PackedInt32Array()
	var hits:=0
	var sieges:=0
	var begin:=Time.get_ticks_usec()
	while b.result=="" and b.tick_no<18001:
		if lane!=0 and b.tick_no%5==0:pilot(b,lane)
		var start:=Time.get_ticks_usec()
		b.advance()
		samples.append(Time.get_ticks_usec()-start)
		for event in b.events:
			if event[0]=="kill":paid+=1
			if event[0]=="spell":hits+=1
			if event[0]=="breach":sieges+=1
			if event[0]=="attack":
				for id in [event[5],event[6]]:
					var unit:=b.unit(id)
					if unit and unit.wave==1 and not unit.captain and not unit.structure:
						active_roads[Vector2i(unit.team,unit.lane)]=true
		b.events.clear()
		peak=maxi(peak,b.units.size())
		if lane!=0 and b.player.p.x>5.3 and absf(b.player.p.y-68.*lane)<7.:reached=true
		if b.tick_no%30==0:
			for u in b.units:
				test(b.Paths.inside(u.p),"unit outside chart "+str(u.p))
				test(b.unit(u.id)==u,"index")
				if u.wave==1 and not u.structure and absf(u.p.x)<6.:
					active_roads[Vector2i(u.team,u.lane)]=true
					test(absf(u.p.y-u.lane*68.)<6.,"troops stay on their road")
			test(b.index.size()==b.units.size(),"no stale id")
			for team in 2:
				var roster:=b.units.filter(func(u):return u.team==team)
				test(b._side[team]==roster,"captains and troops in spawn order")
	var cost:=Time.get_ticks_usec()-begin
	samples.sort()
	test(b.result!="" and b.elapsed<=600.,"outcome")
	test(b.kills[0]==paid and b.breaks[0]+b.breaks[1]==sieges,"one receipt per event")
	test(b.elapsed>=b.LIMIT or (b.exposed(0) and b.cores[0].hp==0.) or (b.exposed(1) and b.cores[1].hp==0.),"legitimate ending")
	# Heroes may intercept a column before the bridge, or clear a road
	# so quickly their own guards never need to stop and attack.
	test(active_roads.size()==6,"first columns reached bridge or combat "+str(active_roads))
	if lane!=0:
		test(reached and hits>0,"crossed the assigned bridge and fought")
		test(b.promotion==0,"siege upgrade")
	else:
		test(b.wave>=13 and b.elapsed<b.LIMIT,"late siege decided by combat")
	var ended:=b.tick_no
	for i in 12:b.advance()
	test(b.events.is_empty() and b.tick_no==ended,"no extra rewards")
	var report:="%d %d %d %s %s %s %d %d %d %d"%[fighter,lane,b.tick_no,b.result,b.kills,b.breaks,b.deaths,hits,peak,b.wave]
	reports.append(report)
	print("FLANK ",report," usec p50=",samples[samples.size()/2]," p95=",samples[floori(samples.size()*.95)]," p99=",samples[floori(samples.size()*.99)]," total_ms=",cost/1000)

func _initialize():
	if DisplayServer.get_name()!="headless" or not OS.get_environment("APPDATA").replace("\\","/").contains("/work/checks/cypress-"):
		quit(3)
		return
	call_deferred("_start")

func _start():
	for fighter in 4:
		for lane in [-1,1]:
			battle(fighter,lane)
			await process_frame
	battle(3,0)
	print("CAMPAIGN checks=",checks," errors=",failed," signature=","\n".join(reports).sha256_text())
	quit(0 if failed==0 else 1)
