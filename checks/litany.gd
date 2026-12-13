extends SceneTree
# No normal save, no visible display. Rehearsal, the Drowned Belfry, PvP
# and a saturated volley all exercise the same time and memory limits.
var g
var failures:=[]
var checks:=0
var peak:=0
var total:=0
var unique:={}
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/litany-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func count()->int:
	var n:=0
	for f in g.magic.flashes:
		if f.has("litany"):n+=1
	return n

func inspect(label:String,seen:bool=true):
	expect(count()==int(seen),label+" primary")
	for f in g.magic.flashes:
		if not f.has("litany"):continue
		var art=f.node
		expect(art.is_inside_tree() and art.global_basis.is_finite() and is_equal_approx(art.global_basis.determinant(),1.),label+" frame")
		expect(art.mesh.get_surface_count()==1,label+" draw")
		var n:int=art.mesh.surface_get_array_len(0)
		var id:int=art.mesh.get_instance_id()
		if not unique.has(id):
			unique[id]=n
			peak=maxi(peak,n)
			total+=n
			expect(n<=2400 and n>0 and art.mesh.get_aabb().is_finite(),"mesh budget "+label+" "+str(n))
		var pos:Vector3=g.player.position
		var hp:float=g.hp
		art.advance(art.arrival)
		if art.lamp:
			expect(art.lamp.position.is_finite() and art.lamp.light_energy>0. and art.lamp.light_energy<5.2,label+" lamp")
			var at:Vector3=art.lamp.position
			art.advance(art.arrival)
			expect(at.is_equal_approx(art.lamp.position),label+" still")
		else:expect(label.ends_with("3/1"),label+" launch")
		expect(g.player.position==pos and is_equal_approx(g.hp,hp),label+" simulation")
	g.magic.advance(1.7)
	expect(count()==0,label+" retired")
	g.magic.clear()

func equip(f:int):
	g.profile.healing_path=clampi(f-6,0,5) if f<12 else 0
	if f>11:g.schools.choose_class(f-11)
	else:g.schools.choose(mini(f,6))

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	for family in 17:
		equip(family)
		for slot in range(1,6):
			g.social_magic.ready[slot]=0.
			g.cast(slot,true)
			inspect("quay %s/%s"%[family,slot])
		await process_frame
	g.join(0,false)
	for family in 17:
		equip(family)
		var boss=g.enemies[0]
		for slot in range(1,6):
			boss.hp=1.e7
			boss.max_hp=boss.hp
			g.selected_enemy=boss
			g.mana=100.
			g.charge=100.
			g.hp=g.armour*.3
			g.cooldowns[slot]=0.
			g.cast(slot,true)
			var note:="boss %s/%s"%[family,slot]
			expect(g.cooldowns[slot]>0.,note+" accepted")
			inspect(note)
		await process_frame
	g.city()
	await process_frame
	equip(5)
	g.quick_arena(5)
	var arena=g.arena
	var hero=arena.units[0]
	var other=arena.units[arena.target]
	other.node.position=hero.node.position+Vector3(.32,0.,.04)
	for slot in range(1,6):
		hero.cast=0.
		hero.cd[slot]=0.
		other.hp=arena.VITALITY
		expect(arena._cast(0,slot,arena.target),"duel "+str(slot))
		inspect("arena 5/"+str(slot))
	other.cd[3]=0.
	other.stun=0.
	other.hp=arena.VITALITY
	other.cast=0.
	expect(arena._cast(arena.target,3,0),"enemy")
	expect(count()==0,"no bot overlays")
	arena.leave()
	await process_frame
	var host=g.magic
	for i in 12:
		host.Litany.cast(host,5,5,0,0,Vector3.UP*1.41,Vector3.RIGHT*8.,Vector3.RIGHT)
		host.advance(.0)
	expect(count()==4,"limited")
	var lamps:=0
	for f in host.flashes:
		if f.has("litany") and f.node.lamp:lamps+=1
	expect(lamps<=2,"two lights")
	host.clear()
	expect(count()==0,"cleared")
	host.Litany.cast(host,0,1,0,0,Vector3.ZERO,Vector3.INF,Vector3.RIGHT)
	expect(count()==0,"nonfinite")
	host.bolt_impact(Vector3(2.,.7,1.),null,false)
	inspect("bolt")
	await process_frame
	print("LITANY checks=",checks," meshes=",unique.size()," vertices=",total," peak=",peak," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
