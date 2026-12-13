extends SceneTree

var g
var a
var checks:=0
var failures:=[]
var ratings:Dictionary
var xp:int
const DT:=1./30.

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var user_path:=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.get_file().begins_with("cypress-") or not home.contains("/work/") or not user_path.begins_with(home+"/") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func push(code:Key,down:bool):
	var k:=InputEventKey.new()
	k.keycode=code
	k.physical_keycode=code
	k.pressed=down
	root.push_input(k,true)

func key(code:Key):
	push(code,true)
	push(code,false)

func clean_rewards(label:String):
	expect(g.profile.arena_ladder==ratings,"unrated "+label)
	expect(g.season.xp==xp,"XP "+label)

func check_roster()->bool:
	var ready:bool=a.state=="battle" and a.crown.active and a.size_mode==10 and a.team_count==2 and a.units.size()==20
	expect(ready,"10v10 roster")
	if not ready:return false
	expect(a.crown.points==[0,0] and a.crown.returns==0 and a.crown.flips==0,"fresh objectives")
	expect(a.crown.lamps.size()==a.crown.POSTS.size(),"objective count")
	for i in a.crown.lamps.size():
		var lamp=a.crown.lamps[i]
		expect(is_instance_valid(lamp) and lamp.is_inside_tree() and lamp.get_parent()==a._isle and lamp.position.is_equal_approx(a.crown.POSTS[i]),"lamp %d"%i)
	for i in 20:
		var u:Dictionary=a.units[i]
		var p:Vector3=u.node.position
		expect(u.team==(0 if i<10 else 1) and u.hp==u.max_hp and u.origin.is_equal_approx(p),"team/health/origin %d"%i)
		expect(p.is_finite() and p.distance_to(a._floor(p))<.001,"free spawn %d"%i)
		for j in i:
			expect(p.distance_squared_to(a.units[j].node.position)>.01,"distinct spawns")
		if i<10:
			var q:Vector3=a.units[i+10].node.position
			expect(p.x<0. and (p+q).length()<.001,"opposed pair %d"%i)
	return true

func movement_and_spells(mmo:bool):
	var start:Vector3=g.player.position
	push(KEY_W if mmo else KEY_D,true)
	for frame in 7:a.tick(DT)
	push(KEY_W if mmo else KEY_D,false)
	expect(g.world.mmo==mmo and g.world.camera.global_transform.is_finite(),"camera")
	expect(g.player.position.distance_to(start)>.12 and g.player.position.distance_to(a._floor(g.player.position))<.001,"keyboard movement")
	var moving:=0
	for i in range(1,20):
		var bot:Dictionary=a.units[i]
		if bot.node.position.distance_to(bot.origin)>.02:moving+=1
	expect(moving>=10,"bot movement")
	var pillar:Vector3=a.PILLARS[0]
	var gap:=Vector3.RIGHT*(float(a.ROCK)+.55)
	g.player.position=pillar-gap
	a.units[10].node.position=pillar+gap
	expect(a._blocked(pillar-gap,pillar+gap) and not a._cast(0,1,10) and a.units[0].cd[1]==0.,"cover stops cast without cooldown")
	# All ten attempts share a tick. Healers use the protective ward, which
	# does not require the first damage event to have already happened.
	var center:Vector3=a.crown.POSTS[1]
	for i in 10:
		var lane:=center+Vector3(0,0,(i-4.5)*.49)
		a.units[i].node.position=lane-Vector3.RIGHT
		a.units[10+i].node.position=lane+Vector3.RIGHT
	var cast_count:=0
	for i in 10:
		var actor:Dictionary=a.units[i]
		var slot:=4 if actor.school==a.Schools.HEALER else 1
		expect(not a._blocked(actor.node.position,a.units[i+10].node.position),"clear lane %d"%i)
		if a._cast(i,slot,10+i) and actor.cd[slot]>0. and actor.cast>0.:cast_count+=1
	expect(cast_count==10 and a.units[10].hp<a.units[10].max_hp,"ten simultaneous casts")
	print("STRAIT mmo=",mmo," moving=",moving," casts=",cast_count)

func score_and_respawn(side:int):
	# Separate objective rules from bot choices. Keep all normal arena ticks,
	# including damage, timers, camera, respawn, scoring and award handling.
	for u in a.units:
		u.node.position=u.origin
		u.pause=200.
		u.stun=200.
	var claimant:Dictionary=a.units[side*10+9]
	var opponent:Dictionary=a.units[(1-side)*10+9]
	var fallen:Dictionary=a.units[(1-side)*10+8]
	var post:Vector3=a.crown.POSTS[1]
	claimant.node.position=post
	fallen.node.position=post+Vector3.RIGHT*.5
	a._hurt(claimant,fallen,100000.)
	if side==0:xp+=g.season.KILL_XP
	clean_rewards("team knockout")
	expect(fallen.hp<=0. and a.crown.returns==0,"knockout")
	var before:float=a.time_left
	key(KEY_ESCAPE)
	a.tick(.3)
	expect(a.state=="paused" and is_equal_approx(a.time_left,before) and is_equal_approx(fallen.revive,a.crown.RETURN),"pause freezes both clocks")
	key(KEY_ESCAPE)
	var elapsed:=0.
	var first_score:=-1
	while elapsed<a.crown.RETURN+.1 and fallen.hp<=0.:
		a.tick(DT)
		elapsed+=DT
		if elapsed+DT*.2<a.crown.RETURN:expect(fallen.hp<=0.,"early revival")
		if first_score<0 and elapsed>=3.1:
			first_score=a.crown.points[side]
			expect(a.crown.owners[1]==side and first_score>0,"outer roster slot captures")
			opponent.node.position=post+Vector3.RIGHT*(a.crown.RADIUS*.8)
		elif first_score>=0 and elapsed>=4.4:
			expect(a.crown.contested[1] and a.crown.points[side]==first_score,"equal occupants stop income")
	expect(absf(elapsed-a.crown.RETURN)<=DT+.001 and a.crown.returns==1,"respawn timer")
	expect(fallen.hp==fallen.max_hp and fallen.node.position.distance_to(fallen.origin)<.001 and fallen.immune>0.,"full protected revival at origin")
	fallen.stun=200.
	fallen.pause=200.
	opponent.node.position=opponent.origin
	for i in a.crown.POSTS.size():
		a.units[side*10+i].node.position=a.crown.POSTS[i]
	# Never assign score or round time. Simulate through the actual win limit.
	for frame in ceili(a.time_left*10.)+2:
		if a.state!="battle":break
		a.tick(.1)
	expect(a.state=="result" and a.winner==side and a.crown.points[side]>=a.crown.LIMIT,"objective victory")
	print("STRAIT result=",a.state," points=",a.crown.points," elapsed=",before-a.time_left," revival=",elapsed," winner=",a.winner)
	xp+=g.season.VICTORY_XP if side==0 else g.season.FINISH_XP
	a._resolve(.1)
	a.tick(.1)
	clean_rewards("single award")

func _start():
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:
		quit(3)
		return
	a=g.arena
	ratings=g.profile.arena_ladder.duplicate(true)
	xp=g.season.xp
	g.orders.equip(g,0)
	for mode in 2:
		g.set_camera_view(mode==1)
		g.orders.rolls.seed=871+mode
		key(KEY_O)
		await process_frame
		expect(a.state=="lobby" and not a.crown.active,"O opens lobby")
		if a.state!="lobby":break
		key(KEY_1)
		key(KEY_G)
		await process_frame
		if not check_roster():break
		movement_and_spells(mode==1)
		await process_frame
		score_and_respawn(mode)
		await process_frame
		if a.state!="result":break
		key(KEY_R)
		await process_frame
		if not check_roster():break
		clean_rewards("replay")
		key(KEY_ESCAPE)
		key(KEY_K)
		await process_frame
		expect(a.state=="lobby" and not a.crown.active and a.units.is_empty(),"return to lobby")
		if mode==0:
			a.set_format(5)
			key(KEY_ENTER)
			expect(a.state=="battle" and a.size_mode==5 and a.units.size()==10 and not a.crown.active and is_equal_approx(a.VITALITY,g.Balance.DUELIST*4.7),"classic 5v5 restored")
		else:
			key(KEY_N)
			expect(a.state=="battle" and a.size_mode==5 and a.units.size()==10 and a.crown.active and a.crown.points==[0,0] and a.crown.lamps.size()==3,"beacons restored")
		if a.state=="battle":a.tick(DT)
		a.leave()
		await process_frame
		expect(g.town and not a.crown.active and a.state=="","leave to hub")
		clean_rewards("leave")
	print("STRAIT checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
