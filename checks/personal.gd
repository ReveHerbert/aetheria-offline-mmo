extends SceneTree
const HUD=preload("res://code/combat_hud.gd")
const Card=preload("res://code/spell_tooltip.gd")
const Realm=preload("res://code/realm.gd")
var checks:=0
var errors:=[]
var g
var ui
var max_height:=.0
var sample:=0

func _initialize()->void:
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null or not home.contains("/work/checks/personal-") or OS.get_environment("APPDATA")!=OS.get_environment("LOCALAPPDATA") or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(8)
		return
	call_deferred("go")

func test(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		print("FAIL ",msg)
		errors.append(msg)

func eq(actual:float,want:float,msg:String):
	test(is_equal_approx(actual,want),msg+" "+str(actual)+" want "+str(want))

func examine(card)->void:
	ui.refresh_tooltips()
	for i in 7:
		var detail:Dictionary=ui.spell_detail(i)
		card.display(detail,ui.spells[i].art,ui.spells[i].region)
		if i<5:
			test(not detail.effects.is_empty(),"no summary "+detail.title)
			test(detail.effects in ui.spells[i].accessibility_description,"screen reader")
		else:test(detail.effects.is_empty(),"utility")
		max_height=maxf(max_height,card.size.y)
		sample+=1

func go()->void:
	root.size=Vector2i(1440,810)
	g=Realm.new()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if "direct_mode" in g:g.direct_mode=false
	g.join(0,false)
	await process_frame
	ui=g.hud.fight_hud
	var card:=Card.new()
	card.setup(g.hud.letters,g.hud.words)
	var foe:Dictionary=g.enemies[0]
	foe.hp=1.e7
	var old_boss:bool=foe.boss
	for kit in [0,511]:
		g.season.equipped=kit
		g.profile.focus=2
		var weapon:=1.26 if kit else 1.
		var gear:=1.18 if kit else 1.
		for isboss in [false,true]:
			foe.boss=isboss
			var total:=31.*16.5*weapon*(3. if isboss else 1.)
			var before:float=foe.hp
			g.charge=0.
			g.hit(foe,31.)
			eq(before-foe.hp,total,"spell damage")
			eq(g.charge,31.*.042,"unchanged damage charge")
			eq(ui._damage(31.,isboss),total,"tooltip")
			before=foe.hp
			g.hit(foe,31.,false)
			eq(before-foe.hp,310.,"nonpersonal")
		foe.boss=old_boss
		for s in 7:
			g.profile.school=s
			g.profile.aspect=0
			for path in (6 if s==6 else 1):
				g.profile.healing_path=path
				examine(card)
		for aspect in range(1,g.Schools.ASPECTS.size()):
			g.profile.school=g.Schools.ASPECT_SCHOOLS[aspect]
			g.profile.aspect=aspect
			examine(card)
		g.profile.school=3
		g.profile.aspect=0
		ui.refresh_tooltips()
		test(ui._value(31.*16.5*weapon) in ui.spell_detail(0).description,"Arcane base")
		test(ui._value(31.*16.5*3.*weapon) in ui.spell_detail(0).effects,"Arcane boss")
		eq(ui._rime_bonus(),roundi(g.RIME_DAMAGE*49.5*weapon),"rime")
		ui.starfall_card={"state":"ready","eligible":2,"marked":2,"hits":2,"remaining":2.,"bonus":636.}
		eq(ui.spell_detail(2).starfall.bonus,636.*16.5*weapon,"Falling Star")
		ui.starfall_card={}
		ui.watchfire_card={"state":"charged","seconds":1.}
		test(ui._value(g.watchfire.BONUS_DAMAGE*49.5*weapon) in ui.spell_detail(0).effects,"watchfire")
		ui.watchfire_card={}
		g.profile.school=6
		g.profile.healing_path=0
		g.hp=100.
		eq(g.schools.restore(-1,20.,false),280.*gear,"self")
		eq(g.schools.restore(-1,20.,false,false),200.,"companion")
		g.hp=g.armour-50.
		eq(g.schools.restore(-1,20.,false),50.,"overheal")
		for path in 6:
			g.schools.paths.reset()
			g.profile.healing_path=path
			g.hp=100.
			for ally in g.companions:ally.hp=ally.max_hp
			var total:float=[1.,1.146,1.33,1.33,.81,1.11][path]
			if path==0:g.schools.restore(-1,84.,false)
			else:
				g.schools.paths.cast(g,2,-1,false)
				g.clock+=3.1
				g.schools.paths.tick(g,false)
			eq(g.hp-100.,84.*14.*gear*total,"path %d"%path)
	g.season.equipped=0
	g.profile.healing_path=0
	for missing in [120.,1700.]:
		g.hp=g.armour-missing
		g.charge=0.
		g.cooldowns[2]=0.
		g.mana=100.
		g.cast_time=0.
		test(g.schools.cast(2,-1),"cast")
		eq(g.hp,g.armour-missing+minf(missing,1176.),"actual heal")
		eq(g.charge,minf(840.,missing)*.011,"healing charge")
	card.free()
	print("PERSONAL checks=",checks," sample cards=",sample," max height=",max_height," errors=",errors)
	g.end_session(0 if errors.is_empty() else 92)
