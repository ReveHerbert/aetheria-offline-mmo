extends SceneTree

class Fixture extends "res://code/realm.gd":
	func test_game():pass
	func save()->Error:return OK

const Contacts = preload("res://code/spell_contact.gd")
var checks:=0
var failures:=0
var n_casts:=0
var n_contacts:=0
var baseline:=[]
var g

func check(cond:bool,message:String)->void:
	checks+=1
	if not cond:
		failures+=1
		if failures<=15:print("FAIL ",message)

func _initialize()->void:
	call_deferred("_probe")

func run_school(school:int,shader:Shader)->Array:
	g.profile.soothing=shader!=Contacts.CONTACT_SHADER
	g.graphics.apply_soothing()
	var fired:=0
	g.schools.choose(school)
	g.direct_mode=true
	g.clock=0.
	g.rng.seed=17722
	g.join(9)
	g.orders.rolls.seed=1234
	for a in g.companions:a.wait=90.
	for e in g.enemies:e.wait=90.
	# Run the real contact manager with the control or candidate material.
	var material:ShaderMaterial=Contacts._surface.surface_get_material(0)
	material.shader=shader
	g.magic.contacts._sequence=0
	var initial_xp:int=g.season.xp
	var result:=[]
	for slot in range(1,6):
		g.charge=100.
		g.mana=100.
		if school==6:
			for a in g.companions:g.damage_companion(a,25.)
		g.selected_enemy=g.enemies[0]
		g.cast(slot)
		n_casts+=1
		check(g.cooldowns[slot]>0.,"cast %d/%d"%[school,slot])
		var first:=-1
		var peak:=0
		var track:=[]
		for i in 106:
			g._physics_process(1./60.)
			fired=maxi(fired,g.magic.contacts.resonance._serial)
			var count:int=g.magic.contacts.active.size()
			peak=maxi(count,peak)
			check(count<=12,"bounded contact count")
			if count and first<0:first=i
			for hit in g.magic.contacts.active:
				check(is_same(hit.visual.mesh.surface_get_material(0).shader,shader),"material binding")
				track.append([i,hit.phase,hit.visual.position,hit.visual.visible])
			if i in [3,20,50,105]:
				track.append([i,g.hp,g.charge,g.mana,g.enemies.map(func(a):return a.hp),
					g.companions.map(func(a):return a.hp),g.cooldowns.duplicate(),g.season.xp-initial_xp])
		if peak>0:n_contacts+=1
		check(first>=0 or (school==3 and slot==5),"expected spray %d/%d"%[school,slot])
		if shader!=Contacts.CONTACT_SHADER:
			baseline.append(track)
		else:
			var prior:Array=baseline[slot-1]
			check(prior.size()==track.size(),"length of tracked state")
			for i in mini(track.size(),prior.size()):
				if prior[i]!=track[i]:
					print("First difference ",school,"/",slot," ",prior[i]," ",track[i])
					break
		result.append([slot,first,peak,hash(track)])
	check(fired==0 if g.profile.soothing else fired>0,"impact policy for "+str(school))
	check(g.magic.contacts.resonance._voices.size()<=4,"voice cap")
	for v in g.magic.contacts.resonance._voices:
		check(v.bus==g.music.CUES,"bus")
	g.magic.clear()
	check(g.magic.contacts.active.is_empty(),"released between fights")
	return result

func _probe()->void:
	if not "--qa" in OS.get_cmdline_user_args() or not OS.get_user_data_dir().replace("\\","/").contains("/test-runs/"):
		printerr("Need isolated fixture")
		quit(2)
		return
	g=Fixture.new()
	root.add_child(g)
	g.set_physics_process(false)
	check(g.QA and g.town,"real realm setup")
	# The reference shader ships with the test suite, outside the game export.
	var fixture:String=get_script().resource_path.get_base_dir().path_join("control.gdshader")
	var control:=load(fixture) as Shader
	if not control or control.code.is_empty() or control==Contacts.CONTACT_SHADER:
		printerr("Missing or invalid impact reference shader: ",fixture)
		quit(2)
		return
	Contacts._surface=Contacts._build()
	for kind in 7:
		baseline.clear()
		var a:=run_school(kind,control)
		var b:=run_school(kind,Contacts.CONTACT_SHADER)
		if a!=b:print("MISMATCH ",kind," ",a," ",b)
		check(a==b,"matched contact sequence and gameplay "+str(kind))
		print("School ",kind," paired ",a==b," observations ",b)
	g.city()
	check(not FileAccess.file_exists(g.save_path),"no character file")
	g.queue_free()
	for i in 12:
		OS.delay_msec(12)
		await process_frame
	print("CASTS ", "OK" if failures==0 else "FAIL"," casts=",n_casts," with contacts=",n_contacts,
		" checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
