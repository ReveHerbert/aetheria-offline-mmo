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
# Test the whole perimeter, actual frame/hit routing, and cancellation on
# transitions separately from the uncapped combat trials.
func _start():
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.profile.aspect=0
	g.profile.school=3
	var initial:int=g.season.xp
	g.direct_mode=true
	for i in 21:
		g.set_camera_view(i%2==0)
		var harder:=i%3==1
		g.join(i,harder)
		await process_frame
		var b:Dictionary=g.enemies[0]
		var t=g.briar
		expect(b.boss and t!=null and not g.toll,"boss %d"%i)
		expect(t.left==0. and t.rest==t.OPENING and t.rank==0,"reset")
		t.advance(g,b,t.OPENING-.05)
		expect(t.left==0.,"opening")
		t.advance(g,b,.06)
		expect(t.left>0. and t.left==t.span and is_equal_approx(t.span,2.25 if harder else 2.65),"start %d"%i)
		expect(t._bed.visible and t._bed.get_parent()==g.allies_root,"plant")
		for j in 72:
			var a:=TAU*j/72.
			var axis:Vector3=t._bed.transform.basis*Vector3.RIGHT.rotated(Vector3.UP,a)
			var p:Vector3=t.anchor+axis*t.reach(a)
			expect(absf(t.distance_left(p))<.0005,"edge")
			expect(t.distance_left(p-axis*.015)>0. and t.distance_left(p+axis*.015)<0.,"sides")
			expect(t.distance_left(t.anchor+axis*3.22)<0.,"dash length")
			expect(t.distance_left(p-axis*.02+Vector3.UP*2.)>0.,"jump stays caught")
		var deck=g.hud.fight_hud
		g.hud.refresh(.1)
		await process_frame
		var frozen:float=t.left
		var stem:float=t._thorns.scale.y
		var start:Vector3=t.anchor
		g.hud.open("pause")
		g._physics_process(.25)
		expect(t.left==frozen and t._thorns.scale.y==stem,"paused")
		g.hud.close()
		t.advance(g,b,.6)
		expect(t._thorns.scale.y>stem and t.anchor==start,"growth")
		g.invulnerable=0.
		var before:float=g.hp
		var allies:=[]
		for a in g.companions:allies.append(a.hp)
		t.advance(g,b,t.left+.01)
		var factor:float=g.Balance.DAMAGE*g.ENEMY_FORCE*(1.16 if harder else 1.)
		expect(t.struck==1 and t.rank==1 and is_equal_approx(before-g.hp,86.*factor),"leader damage")
		for a in g.companions:
			expect(is_equal_approx(allies[a.slot]-a.hp,56.*factor),"ally damage "+str(i))
		var low:float=g.hp
		t.advance(g,b,.7)
		expect(g.hp==low and t.struck==1 and not t._bed.visible,"single pulse")
		# Escaping works even on the last tick. No phantom pulse on return.
		t.advance(g,b,t.rest+.05)
		g.player.position=start+Vector3.BACK*3.17
		t.advance(g,b,t.left)
		g.player.position=start
		t.advance(g,b,.65)
		expect(t.broken==1 and t.rank==0 and g.hp==low and not t._bed.visible,"release")
		t.advance(g,b,t.rest+.05)
		g.hit(b,1e7,false)
		expect(t.left==0. and t.verdict==0. and not t._bed.visible,"boss death")
		g.city()
		expect(g.briar==null,"return")
		await process_frame
	g.direct_mode=false
	g.join(14)
	await process_frame
	for i in 2:
		expect(g.briar==null and not g.enemies[0].boss,"no briar patrol")
		g.voyage.open_passage(g)
		g.player.position=Vector3(g.voyage.center()+33.5,0.,0.)
		g.voyage.advance(g,.02)
	var b:Dictionary=g.enemies[0]
	expect(g.briar!=null and b.boss,"final room")
	g.player.position=Vector3(-19.,0.,0.)
	g.briar.advance(g,b,6.)
	expect(g.briar.left==0.,"no roots on bridge")
	g.player.position=Vector3(-7.,0.,0.)
	g.briar.advance(g,b,6.)
	expect(g.briar.left>0.,"arrived")
	g.city()
	g.join(14,true,true)
	expect(g.briar==null and g.toll!=null,"Drowned Toll only")
	g.city()
	for size in [5,20]:
		g.endless.start(g,size)
		expect(g.briar==null and g.endless.active,"waves")
		g.city()
	# The real Space action, without changing speed or the dash clock.
	g.direct_mode=true
	for mmo in [false,true]:
		g.set_camera_view(mmo)
		g.join(3)
		await process_frame
		for i in 160:g._physics_process(1./30.)
		expect(g.briar.left>0.,"armed")
		key(KEY_SPACE)
		for i in 20:g._physics_process(1./30.)
		expect(g.briar.broken==1 and g.briar.struck==0,"space exit "+str(mmo))
		g.city()
		await process_frame
	expect(initial==g.season.xp,"no abandonment rewards")
	print("BRIAR checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
