extends SceneTree
var g
var failures:=[]
var checks:=0
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)
func key(code:Key):
	for pressed in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.physical_keycode=code
		k.pressed=pressed
		root.push_input(k,true)
func _start():
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.riding=false
	g.rebuild_player()
	for person in g.travelers:
		if person.mount<0:expect(person.figure.find_child("ChurchwardenLit",true,false)!=null,"visitor")
	for look in 6:
		g.profile.look=look
		g.rebuild_player()
		var stem=g.player.find_child("ChurchwardenLit",true,false)
		await process_frame
		expect(stem!=null and stem.visible,"lit %d"%look)
		for j in 505:
			var t:=j/60.
			stem.hold(t)
			var actual:Vector3=stem.rig.to_local(stem.elbow.to_global(stem.PALM))
			var needed:Vector3=stem.transform*stem.Briar.BOWL
			expect(actual.distance_to(needed)<.0002,"palm %d %.4f"%[look,actual.distance_to(needed)])
			if t>=1.84 and t<=4.08:
				var lip:Vector3=stem.head.transform*Vector3(-.013,stem.Briar.LIP_HEIGHT[look],.098)
				expect(lip.distance_to(stem.position)<.0001,"lip")
		key(KEY_X)
		await process_frame
		expect(not stem.visible and stem.original.visible,"put away")
		key(KEY_X)
		await process_frame
		expect(stem.visible and not stem.original.visible,"resume")
	print("PIPE ",checks)
	key(KEY_U)
	for j in 4:await process_frame
	expect(g.hud.page=="orders","open")
	var container=g.hud.modal.find_child("House0",true,false).get_parent().get_parent()
	print("MODAL ",g.hud.modal.get_rect()," ledger ",container.ledger.size)
	expect(g.hud.modal.position.y>=0 and g.hud.modal.get_rect().end.y<=811,"height")
	var names:={}
	var gifts:={}
	for j in 5:
		container.houses[j].pressed.emit()
		await process_frame
		for i in 13:
			container.buttons[i].pressed.emit()
			var r:Dictionary=g.orders.rows[container.choice]
			expect(container.choice==j*13+i and container.ritual.text.contains(r.spell),"identity")
			names[r.name]=true
			gifts[r.spell]=true
			expect(g.orders.equip(g,container.choice) and g.orders.active(g.profile)==container.choice,"equip")
			expect(g.orders.chance(g.profile)==r.crit,"crit")
			var b:Button=container.buttons[i]
			expect(b.get_minimum_size().x<=b.size.x+.5,"caption")
			expect(container.ritual.get_minimum_size().x<873.,"ritual")
	expect(names.size()==65 and gifts.size()==65,"65 names")
	container.houses[0].pressed.emit()
	container.buttons[0].pressed.emit()
	container.learn.pressed.emit()
	expect(g.hud.page=="" and g.orders.active(g.profile)==0,"confirm")
	g.free_flight=false
	g.save_path="user://orders-test.cfg"
	g.profile.moonleaf=false
	for i in [0,2,7,12,16,24,46,59,64]:
		expect(g.orders.equip(g,i),"write order")
		g.profile.order_id=-1
		g.profile.moonleaf=true
		g.load_profile()
		expect(g.orders.active(g.profile)==i and not g.profile.moonleaf,"order restored %d"%i)
	g.free_flight=true
	g.join(0,false)
	await process_frame
	var target:Dictionary=g.enemies[0]
	target.hp=1.e7
	target.max_hp=target.hp
	for i in g.orders.rows.size():
		var r:Dictionary=g.orders.rows[i]
		g.profile.order_id=i
		g.profile.school=r.school
		g.profile.healing_path=r.path
		g.profile.aspect=r.aspect
		g.schools.paths.reset()
		g.orders.reset()
		g.charge=100.
		g.mana=100.
		g.hp=g.armour*.22
		g.selected_enemy=target
		for u in g.companions:u.hp=u.max_hp*.21
		for slot in [r.a,r.b]:
			g.cooldowns[slot]=0.
			g.cast(slot,true)
		expect(g.orders.procs==1 and g.orders.last==r.spell,"sequence "+r.name)
		g.orders.cast(g,r.a,target)
		g.orders.cast(g,r.b,target)
		expect(g.orders.procs==1,"lockout "+r.name)
		g.magic.clear()
		await process_frame
	g.profile.school=6
	g.profile.aspect=0
	g.profile.healing_path=0
	g.profile.order_id=-1
	g.hp=500.
	expect(is_equal_approx(g.schools.restore(-1,30.),840.),"double heal")
	g.profile.school=1
	expect(is_equal_approx(g.schools.restore(-1,30.),420.),"ordinary healing")
	g.orders.rolls.seed=1033
	var doubles:=0
	for i in 500:
		var old:float=target.hp
		g.hit(target,1.)
		var diff:=old-float(target.hp)
		var base:float=g.Balance.personal_damage(1.,g.season.power(),true)
		if absf(diff-base*2.)<.001:doubles+=1
		else:expect(absf(diff-base)<.001,"base damage")
	expect(doubles>21 and doubles<78,"crit chance")
	print("ORDERS active=",names.size()," crit=",doubles," checks=",checks," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
