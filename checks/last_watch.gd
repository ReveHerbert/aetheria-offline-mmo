extends "strait_support.gd"

func _check_positions(count:int):
	var named:={}
	var medics:=[0,0]
	var rects:Array[Rect2]=[]
	var v=a.view
	v._layout()
	for i in count*2:
		var u:Dictionary=a.units[i]
		var point:Vector3=u.node.position
		var b:Rect2=v._boxes["unit%d"%i]
		check(v._canvas.encloses(b),"portrait visible")
		check(v._strait_roster_box(u.team).encloses(b),"reserved space")
		check(v._at(b.get_center())=="unit%d"%i,"portrait %d"%i)
		for other in rects:check(not b.intersects(other),"no overlap")
		rects.append(b)
		check(point.distance_to(a._floor(point))<.001,"inside field "+str(point))
		check(point.distance_to(-a.units[(i+count)%(2*count)].node.position)<.001,"mirror")
		check(not u.tag in named,"distinct names")
		named[u.tag]=true
		check(not u.has("revive"),"no revive clock")
		for j in i:
			check(point.distance_to(a.units[j].node.position)>1.65,"clearance")
		if u.school==a.Schools.HEALER:medics[u.team]+=1
		check(u.armour==a.VITALITY and u.hp==a.VITALITY,"armour")
	check(medics==[count/5,count/5],"assigned healers")
	check(g.meter.actors.size()==count,"damage meter squad")
	check(a._isle.get_node_or_null("PilotsChart")==null,"no capture signals")
	if count==20:check(v._plates.size()<=8,"focus limit")

func _play():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	var ratings:Dictionary=g.profile.arena_ladder.duplicate(true)
	var team=a.LastWatch
	check(team.winner([1,1],[440.,440.])==-1,"draw remaining")
	check(team.winner([2,1],[100.,400.])==0,"survivors first")
	check(team.winner([1,1],[30.,300.])==1,"then armour")
	check(team.winner([0,0],[0.,0.])==-1,"mutual exit")
	a.last_stand(11)
	check(a.state=="" and g.town,"unsupported size")
	for trial in 6:
		var count:int=[5,10,20][trial%3]
		root.size=[Vector2i(1080,810),Vector2i(1440,810),Vector2i(1920,810)][trial%3]
		g.set_camera_view(trial>2)
		g.schools.choose(6,trial)
		var before:int=g.season.xp
		if trial<3:
			keyboard(KEY_I)
			await process_frame
			var journal=g.hud.modal.find_child("ExpeditionJournal",true,false)
			journal.find_child("OpenArena",true,false).pressed.emit()
		else:keyboard(KEY_O)
		await process_frame
		check(a.state=="lobby","regular lobby")
		a.set_format(222)
		var prior:int=a._next_map
		keyboard(KEY_L)
		check(a.watch_size==5,"L opens elimination")
		keyboard(KEY_TAB)
		check(a.watch_size==0,"back to ranked")
		a.set_format(222)
		if trial<2:
			click("watch%d"%count)
		elif trial<4:
			for i in trial%3+1:keyboard(KEY_L)
		else:
			for i in trial%3+1:pad(JOY_BUTTON_LEFT_STICK)
		await process_frame
		check(a.watch_size==count,"select watch "+str(count))
		if trial<2:click("start")
		elif trial<4:keyboard(KEY_ENTER)
		else:pad(JOY_BUTTON_A)
		await process_frame
		if not (a.state=="battle" and a.units.size()==count*2 and not a.crown.active and a.elimination):
			check(false,"entry "+str(trial))
			g.end_session(1)
			return
		_check_positions(count)
		var role:String=a.view._unit_school(a.units[0])
		check(role==g.schools.paths.TITLES[trial],"healer path shown")
		var last:Dictionary=a.units[count-1]
		var foe:Dictionary=a.units[2*count-1]
		click("unit%d"%(count*2-1))
		check(a.target==count*2-1,"last rival")
		for i in count:pad(JOY_BUTTON_DPAD_DOWN)
		check(a.heal_target==count-1,"last patient")
		click("unit%d"%(count-1))
		check(a.heal_target==-1,"auto")
		click("unit%d"%(count-1))
		check(a.heal_target==count-1,"last portrait")
		last.node.position=g.player.position+Vector3.RIGHT*.7
		last.hp*=.5
		var old:float=last.hp
		keyboard(KEY_2)
		check(last.hp>old and a.units[0].healing>0,"healed last wizard")
		check(a.target==count*2-1,"retained enemy")
		a._hurt(a.units[1],foe,1.e6)
		a._hurt(a.units[1],foe,1.e6)
		check(g.season.xp==before+10,"allied kill, once")
		a._hurt(a.units[count],a.units[0],1.e6)
		a.tick(.016)
		check(a.spectator==1 and a.heal_target==-1,"watch on death")
		g.schools.choose_class(3)
		check(a.view._unit_school(a.units[0])==role,"last role stays on board")
		check(a.units[0].hp==0. and a.spectator==1,"new class cannot revive")
		g.schools.choose(6,trial)
		pad(JOY_BUTTON_DPAD_RIGHT)
		check(a.spectator==2,"watch next")
		a._hurt(a.units[count],a.units[2],1.e6)
		a.tick(.016)
		check(a.spectator==3,"follow surviving ally")
		keyboard(KEY_TAB)
		check(a.spectator==4,"switch with Tab")
		keyboard(KEY_ESCAPE)
		var left:float=a.time_left
		a.tick(.135)
		check(a.time_left==left,"paused")
		keyboard(KEY_ESCAPE)
		for i in 200:a.tick(1./30.)
		check(a.state=="battle" and a.units[0].hp==0. and foe.hp==0. and a.units[2].hp==0.,"no returns after six seconds")
		if trial%2==0:
			for i in range(count,2*count):a._hurt(a.units[1],a.units[i],1.e6)
		else:
			for i in count:a._hurt(a.units[count],a.units[i],1.e6)
		a._resolve(0.)
		a._resolve(.1)
		await process_frame
		var bonus:int=g.season.VICTORY_XP if trial%2==0 else g.season.FINISH_XP
		var kills:=count if trial%2==0 else 1
		check(a.winner==trial%2 and a.state=="result","resolved for surviving side")
		check(g.season.xp==before+bonus+10*kills,"payment only once")
		check(g.profile.arena_ladder==ratings and a.receipt.is_empty(),"no rating")
		var paid:int=g.season.xp
		keyboard(KEY_R)
		check(a.elimination and not a.crown.active and a.units.size()==2*count,"rematch")
		check(a.spectator==0 and a._isle._wizard==g.player and a.units.all(func(u):return u.hp==u.max_hp),"restore life and camera")
		if trial==2 or trial==5:
			# One side has a single extra life but less total health.
			var favoured:=0 if trial==2 else 1
			for i in count:a.units[favoured*count+i].hp*=.4
			a._hurt(a.units[favoured*count],a.units[(1-favoured)*count],1.e6)
			a.time_left=.01
			a.tick(.02)
			check(a.state=="result" and a.winner==favoured,"last tick favours survivors")
			paid+=g.season.VICTORY_XP+10 if favoured==0 else g.season.FINISH_XP
			check(g.season.xp==paid and g.profile.arena_ladder==ratings,"last tick pays only unranked XP")
			keyboard(KEY_R)
		pad(JOY_BUTTON_START)
		pad(JOY_BUTTON_BACK)
		await process_frame
		check(not a.elimination and a.state=="lobby" and a.format_id()==222 and a._next_map==prior,"restore lobby and rotation")
		check(g.season.xp==paid,"no pay on withdrawal")
		if trial==0:
			a.battleground(true)
			check(a.crown.active and a.size_mode==10 and a._isle.has_node("PilotsChart"),"Strait restored")
		a.leave()
		await process_frame
	print("LAST WATCH checks=",n," failures=",bad)
	g.end_session(0 if bad.is_empty() else 1)
