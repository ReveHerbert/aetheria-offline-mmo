extends SceneTree
# Execute only under an isolated APPDATA. This script changes its temporary
# test character's school. Start a fresh profile for each invocation.
var g
var a
var failures:Array[String]=[]
var checks:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var profile:=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or not profile.begins_with(home+"/") or not "--free-flight" in OS.get_cmdline_user_args():
		quit(3)
		return
	call_deferred("_run")

func verify(ok:bool,label:String):
	checks+=1
	if not ok:
		failures.append(label)
		print("FAIL ",label)

func cue()->String:
	var view=a.view
	var caption:String=view._cue_text(a.units[0],"",view._keys(),false)
	verify(view._body.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<=view.CUE.size.x-192.,"caption width")
	return caption

func exercise(mode:String,prior:float):
	var hero:Dictionary=a.units[0]
	var ally:Dictionary=a.units[1]
	var foe:Dictionary=a.units[a.size_mode]
	var label:="%s %s %s prior %.2f"%["Watch" if a.elimination else "Crown" if a.crown.active else "Arena",a.format_label(),mode,prior]
	hero.node.position=Vector3(0,0,1.8)
	ally.node.position=Vector3(.4,0,1.8)
	foe.node.position=Vector3(0,0,-1.)
	hero.node.rotation.z=0.
	hero.hp=a.VITALITY
	hero.immune=0.
	hero.stun=0.
	hero.cast=0.
	hero.cd[4]=0.
	ally.hp=a.VITALITY*.37
	ally.immune=0.
	ally.shield=0.
	ally.stun=prior
	ally.cast=0.
	ally.pause=0.
	ally.cd[1]=0.
	foe.immune=0.
	foe.hp=a.VITALITY
	a.target=a.size_mode
	verify(a._cast(0,4,a.target),label+" accepted")
	verify(g.nacre_spells.protected_ally(ally) and not g.nacre_spells.protected_ally(hero),label+" correct recipient")
	var initial:=cue()
	verify(ally.tag in initial and "2.0 s" in initial,label+" ward name and time")
	var before:float=ally.hp
	a._hurt(foe,ally,4.)
	verify(ally.hp==before,label+" shield active")
	verify(not a._cast(1,1,a.target),label+" restraint holds while shield active")
	var fixed:Vector3=ally.node.position
	a._pause()
	g.nacre_spells.tick_pvp(a,3.)
	verify(g.nacre_spells.protected_ally(ally),label+" pause preserves shield")
	verify(cue()==initial,label+" duration held while paused")
	a._pause()
	g.nacre_spells.tick_pvp(a,.10)
	a._advance(1,.10)
	verify("1.9 s" in cue(),label+" ward countdown")
	hero.stun=.1
	verify(cue()=="Stunned",label+" control warning first")
	hero.stun=0.
	verify(ally.node.position.is_equal_approx(fixed),label+" held while ward active")
	verify(ally.pause<=0. and not ally.walking,label+" no artificial retry delay")
	ally.pause=5.
	if mode=="overwrite":
		ally.stun=.28
		g.nacre_spells.tick_pvp(a,.35)
		a._advance(1,.35)
		verify(not a._cast(1,1,a.target),label+" short enemy stun cannot end ward restraint")
		g.nacre_spells.reset()
		ally.cast=0.
		ally.cd[1]=0.
	match mode:
		"death":
			a._hurt(foe,hero,100000.)
			verify(hero.hp==0.,label+" caster killed")
			g.nacre_spells.tick_pvp(a,1./60.)
		"switch":
			g.schools.choose(4)
			verify(not g.profile.nacrewing,label+" caster changed school")
		"expiry":
			for i in 20:
				g.nacre_spells.tick_pvp(a,.10)
				a._advance(1,.10)
			verify(ally.hp>before,label+" healing pulses delivered")
	var expected:=maxf(0.,prior-.10) if mode!="expiry" else 0.
	verify(not g.nacre_spells.protected_ally(ally),label+" shield ended")
	verify("Sheltered" not in cue(),label+" clear display")
	var hp:float=ally.hp
	a._hurt(foe,ally,4.)
	verify(ally.hp<hp,label+" damage resumes")
	print("WARD ",label," stun ",ally.stun," expected ",expected)
	verify(is_equal_approx(ally.stun,expected),label+" no leftover friendly stun, preserve hostile stun")
	verify(a._cast(1,1,a.target)==(expected<=0.),label+" ally spell eligibility")

func _run():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.profile.nacrewing:g.set_nacrewing(true,0)
	a=g.arena
	for mode in [20,10,5,2,3,222,-5,-10]:
		var size:=2 if mode==222 else absi(mode)
		a.open()
		if not g.profile.nacrewing:g.set_nacrewing(true,0,false,true)
		if mode in [2,3,222]:
			a.set_format(mode)
			a.start()
		elif mode<0:a.battleground(size==10)
		else:a.last_stand(size)
		var count:=size*(3 if mode==222 else 2)
		verify(a.state=="battle" and a.units.size()==count and g.profile.nacrewing,"Nacrewing entry")
		if a.units.size()!=count or not g.profile.nacrewing:break
		var hero:Dictionary=a.units[0]
		hero.hp=a.VITALITY*.25
		var name_before:String=hero.tag
		hero.tag="WWWWWWWWWWWWWWWW"
		verify(a._cast(0,4,a.target) and g.nacre_spells.protected_ally(hero),"self ward")
		verify("Sheltered" in cue() and "2.0 s" in cue(),"self protection display")
		hero.tag=name_before
		var pos:Vector3=hero.node.position
		a._keys[KEY_W]=true
		a._advance(0,.1)
		a._keys.clear()
		verify(pos.distance_to(hero.node.position)>.02,"self ward permits movement")
		g.nacre_spells.reset()
		exercise("expiry",0.)
		exercise("overwrite",0.)
		exercise("death",0.)
		exercise("death",.75)
		exercise("switch",0.)
		await process_frame
	print("WARD checks=",checks," failures=",failures.size())
	g.end_session(0 if failures.is_empty() else 1)
