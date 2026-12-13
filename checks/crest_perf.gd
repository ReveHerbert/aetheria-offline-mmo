extends SceneTree

# The same external probe can time a reference pack or the current project.
# Measure synchronous work, excluding rendering, sleeps and preparing test data.
var g
var samples:={}
var errors:=[]
var checks:=0
var layout:=[]
var wave_nodes:={}
var toll_nodes:={}
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	checks+=1
	if not ok and not errors.has(msg):errors.append(msg)
func sample(label:String,t:int):
	if not samples.has(label):samples[label]=[]
	samples[label].append(t)
func stats():
	for key in samples:
		var s:Array=samples[key]
		s.sort()
		print("CPU us ",key," n=",s.size()," median=",s[s.size()/2]," p90=",s[floori(.9*s.size())]," max=",s[-1])
func counts()->Dictionary:
	var resources:={}
	var visible:=0
	var n:=0
	for part in g.magic.find_children("*","GeometryInstance3D",true,false):
		if not part.visible or part.is_queued_for_deletion():continue
		if part is MeshInstance3D:
			visible+=1
			n+=1
			resources[part.mesh.get_instance_id()]=true
		elif part is MultiMeshInstance3D:
			visible+=1
			n+=part.multimesh.instance_count
			resources[part.multimesh.mesh.get_instance_id()]=true
	return {"items":visible,"meshes":resources.size(),"parts":n}
func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.rng.seed=5009
	g.direct_mode=true
	g.join(14,false,true)
	await process_frame
	var toll=g.toll
	var death:=0
	for i in 47:
		g.hp=g.armour
		for a in g.companions:a.hp=a.max_hp
		g.magic.clear()
		toll.advance(g,13.)
		expect(toll.left==4.,"armed")
		var t:=Time.get_ticks_usec()
		toll.advance(g,4.2)
		var duration:=Time.get_ticks_usec()-t
		if i>=2:sample("raid_recoil",duration)
		if i==2:toll_nodes=counts()
		expect(toll.sounded==i+1 and toll.left==0.,"unbroken")
		# Normal level of a failed shield never consumes an extra life in this test.
		for a in g.companions:
			if a.hp<=0.:death+=1
		g.magic.advance(.2)
		await process_frame
	print("RAID ",toll_nodes," fallen=",death)
	expect(toll_nodes.parts==120 and death==0,"ten forked strikes")
	g.city()
	await process_frame
	for players in [5,20]:
		g.endless.start(g,players)
		await process_frame
		var tide=g.endless
		for n in range(1,19):
			expect(tide.wave==n and not tide.overlap,"next wave")
			var early:=n%2==1
			var ts:=Time.get_ticks_usec()
			if early:tide.advance(g,12.)
			else:
				for foe in g.enemies:g.hit(foe,1.e8)
				tide.on_clear(g)
			var mark:=Time.get_ticks_usec()-ts
			if early:sample("warning"+str(players),mark)
			if players==20 and n==15:wave_nodes=counts()
			var count:int=tide._roster(n+1).length()
			var before:int=g.enemies.size()
			var tick:=0
			var maxstep:=mark if early else 0
			var peak:=0
			while tick<94:
				tick+=1
				ts=Time.get_ticks_usec()
				tide.advance(g,1./60.)
				var step:=Time.get_ticks_usec()-ts
				maxstep=maxi(step,maxstep)
				if g.enemies.size()!=before:
					sample("arrival"+str(players),step)
					break
				peak=maxi(peak,step)
			sample("prep_peak"+str(players),peak)
			sample("worst_tick"+str(players),maxstep)
			expect(tick<94 and g.enemies.size()==before+count and tide.overlap==early,"timing")
			var roster:=[]
			if g.enemies.size()!=before+count:
				g.end_session(1)
				return
			for i in count:
				var mob=g.enemies[before+i]
				expect(mob.tide_wave==n+1 and mob.node.position==tide.spawn(i,count),"arrival")
				expect(mob.figure.is_inside_tree() and mob.figure.get_parent()==mob.node,"attachment")
				roster.append([mob.kind,mob.tag,mob.hp,mob.wait,mob.plate_height,mob.node.position,mob.pick_meshes.size()])
			layout.append([players,n,early,tick,roster])
			if early:
				for foe in g.enemies:
					if foe.tide_wave==n:g.hit(foe,1.e8)
				tide.on_clear(g)
			g.magic.clear()
			await process_frame
		g.city()
		await process_frame
	print("WAVES ",wave_nodes," layout=",str(layout).sha256_text()," xp=",g.season.xp)
	stats()
	print("CREST checks=",checks," errors=",errors)
	g.end_session(0 if errors.is_empty() else 1)
