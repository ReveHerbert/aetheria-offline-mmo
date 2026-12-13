extends "strait_skirmish.gd"

# Compare the same camera and unit snapshots across builds. Durations are
# diagnostic only. Scene load, rendering, UI painting and AI motion are excluded.
var geometry:=[]
var decisions:=[]
var samples:=[]
var searches:=[]
var actions:=0

func _sample(seed_id:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=1234+seed_id
	for i in a.units.size():
		var u:Dictionary=a.units[i]
		var point:=Vector3(rng.randf_range(-11.,11.),0.,rng.randf_range(-9.,9.))
		if seed_id%4==0:point*=.32
		u.node.position=a._floor(point)
		u.node.rotation.y=rng.randf_range(-PI,PI)
		# Freeze the animated armour at a known phase on either side of
		# each comparison, regardless of scene construction time.
		var anim:=u.figure.get_node_or_null("Animator") as AnimationPlayer
		if anim:
			anim.stop()
			anim.play("idle",0.)
			anim.seek((i+seed_id)%17*.035,true)
			anim.pause()
		u.hp=0. if i%7==3 and seed_id%3==0 else rng.randf_range(.1,1.)*a.VITALITY
		u.immune=.5 if (seed_id+i)%9==2 else 0.
	a.target=a.size_mode
	a.heal_target=1
	a.notice=""
	var cam:Camera3D=g.world.camera
	var at:Vector3=a.units[0].node.position
	var axis:=Vector3(.34,.93,.61) if seed_id%2==0 else Vector3(-1.,.32,0.)
	var span:=20. if seed_id%2==0 else 8.
	cam.global_position=at+axis.normalized()*span
	cam.look_at(at+Vector3.UP*.94)
	var v=a.view
	v._layout()
	geometry.append(v._boxes.hash())
	geometry.append(v._plates.hash())
	var shown:Array=[]
	if a.size_mode==20:check(v._plates.size()<=8,"label limit")
	for id in v._plates:
		var b:Rect2=v._plates[id]
		check(a.units[id].hp>0. and v._canvas.encloses(b),"living wizard on screen")
		check(v._at(b.get_center())=="unit%d"%id,"correct portrait")
		for rect:Rect2 in shown:check(not rect.intersects(b),"separate labels")
		shown.append(b)
	for i in a.units.size():
		if a.units[i].hp<=0.:continue
		var choice:int=a._best_enemy(i)
		check(a._enemy(i,choice),"rival")
		decisions.append(choice)
		actions+=1
	if a.size_mode!=20:return
	for repeat in 5:
		var begin:=Time.get_ticks_usec()
		v._layout()
		samples.append(Time.get_ticks_usec()-begin)
		begin=Time.get_ticks_usec()
		for i in a.units.size():a._best_enemy(i)
		searches.append(Time.get_ticks_usec()-begin)

func summary(label:String,values:Array):
	values.sort()
	print(label," n=",values.size()," median_us=",values[values.size()/2]," p90_us=",values[values.size()*9/10])

func _play():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	g.schools.choose(6,3)
	for mode in [2,3,222,5,10,20]:
		g.arena_lobby()
		if mode in [5,10,20]:a.last_stand(mode)
		else:
			a.set_format(mode)
			a.start()
		await process_frame
		for dims in [Vector2i(1080,810),Vector2i(1440,810),Vector2i(1920,810)]:
			root.size=dims
			await process_frame
			for i in 12:_sample(i+mode*60)
		a.leave()
		await process_frame
	summary("40 wizards, label layout",samples)
	summary("40 target searches",searches)
	print("SNAPSHOTS layouts=",geometry.size()/2," signature=",geometry.hash()," choices=",actions," signature=",decisions.hash())
	print("PROJECTION checks=",n," failures=",bad)
	g.end_session(0 if bad.is_empty() else 1)
