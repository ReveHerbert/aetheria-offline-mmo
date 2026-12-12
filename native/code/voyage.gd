extends RefCounted
const SeaRoutes=preload("res://code/sea_routes.gd")

# A chart describes place names, scenery and garrisons. Only the last
# entry has the boss flag. The party lives on the same stage throughout.
const Coast=preload("res://code/tidecourt.gd")
const Charts=preload("res://code/sunken_road.gd")
const STEPS:=[-84.,-42.,0.]
const STOPS:=[
	["The Bell Foundry","Vesper Wharf","CCJ","SJC"],
	["The Faceted Eye","Flooded Galleries","JJJ","JSSJ"],
	["Moulting Grounds","Watchfire Steps","WW","DCW"],
	["Saltwind Pipes","The Sinking Loft","CJJC","JJSJ"],
	["The Ivory Arcade","A Crown in Pieces","SCW","WJJW"],
	["The Cinder Cloister","The Burning Root","DDC","DWCW"],
	["Coral Ossicles","The Shell Gate","CCCC","SCCS"],
	["The Ring of Dusk","The Dark Meridian","WDW","JWWJ"],
	["The Watch Below","The Broken Keel","SSS","CSJC"],
	["The Pilgrims’ Quay","The Vault of Oaths","WDD","DDJC"],
	["The Submerged Bell","Flood Rose","CCSJJ","SSCCJW"],
	["Night Watch","Winter Wreck","JJSWC","WDSJSC"],
	["The Quiet Verdict","The Winged Law","WCDWC","DDSCJW"],
	["Whalebone Lyre","Mother of Pearls","CCSJJ","JJSCCW"],
	["The Silver Tide","Unclaimed Diadem","SSCWW","WDSCJJ"],
	["Fallen Oculus","Captive Comet","JWDWC","DWDSJC"],
	["The Sextons","Funeral Keel","CCSJJ","SJCWDW"],
	["The Star Reader","Vaelora's Sign","DWSJC","DCJWDS"],
	["The Rusted Escapement","Pearl Sluice","CCS","SJCC"],
	["The Silkmaker’s Choir","Moonlit Lofts","JWW","WJCJ"],
	["The Smelter","Cinder Gate","DDJ","CJWD"]]
var active:=false
var direct:=false
var leg:=0
var crossing:=false
var _boss_models:=PackedStringArray()
var _scene:Node3D
var _recover:=0.

static func chart(id:int,boss:Dictionary)->Array:
	var rooms:=[]
	for i in 2:
		var title:String=Charts.Dungeon.NAMES[id*2+i] if id<10 else STOPS[id][i]
		rooms.append({"title":title,"map":boss.map,"roster":STOPS[id][i+2],"name":"","score":"K","last":"K"})
	rooms.append(boss)
	return rooms

func stop()->void:
	active=false
	direct=false
	leg=0
	crossing=false
	_scene=null
	_boss_models.clear()
	_recover=0.

func begin(on:bool,one_room:=false)->void:
	stop()
	active=on
	direct=on and one_room
	if direct:leg=2

func center()->float:
	return STEPS[leg] if active else .0

func enter(g,models:PackedStringArray)->void:
	_boss_models=models.duplicate()
	if direct:
		_scene=Charts.direct(g.world.stage,SeaRoutes.coast(g.site))
		_spawn(g)
		return
	_scene=Charts.new()
	g.world.stage.add_child(_scene)
	_scene.call("raise_islands",SeaRoutes.coast(g.site))
	_spawn(g)

func _spawn(g)->void:
	g.chamber=leg
	var entry:Dictionary=g.room()
	if leg==2:
		g.spawn_pack(entry,_boss_models)
		g.enemies[0].ward_strike_at=g.run_clock+1.65
		g.hud.toast(("Direct     ·     " if direct else "III     ·     ")+entry.name,2.4)
	else:
		var bodies:=PackedStringArray()
		for letter in String(entry.roster):bodies.append("beast"+letter)
		g.spawn_pack(entry,bodies)
		g.hud.toast(("I" if leg==0 else "II")+"     ·     "+entry.title,2.4)
	_scene.call("set_course",leg,false)

func spawn_point(index:int)->Vector3:
	var z:float=[-.55,2.18,-2.86,3.83,-4.47,.74][index]
	var x:float=[1.43,.93,.58,3.11,3.94,4.87][index]
	return Vector3(center()+x,0.,z if leg==0 else -z)

# The two western decks taper all the way to their bridge landings.
# Narrow passages are traversed at walking speed, including after a dash.
func limit(p:Vector3)->Vector3:
	if not active or direct:return Coast.limit(p)
	var front:=17.65 if leg==2 else center()+(33.75 if crossing else 13.88)
	var x:=clampf(p.x,-99.65,front)
	var z:=2.46
	if x>=-17.65:
		z=Coast.limit(Vector3(x,0.,99.)).z
	elif x<=-26.:
		var dx:=minf(absf(x+84.),absf(x+42.))
		z=clampf(2.46+(15.92-dx)*1.13,2.46,9.12)
	return Vector3(x,0,clampf(p.z,-z,z))

func path(here:Vector3,goal:Vector3)->Vector3:
	if direct:return goal
	if absf(goal.x-here.x)<.15:return goal
	var east:=goal.x>here.x
	for gate:float in ([-63.,-21.] if east else [-21.,-63.]):
		if maxf(here.x,goal.x)<gate-5. or minf(here.x,goal.x)>gate+5.:continue
		if absf(here.z)>2.31 and (here.x-gate)*(1. if east else -1.)<5.:
			return Vector3(gate,0.,clampf(goal.z,-1.7,1.7))
		if absf(goal.z)>2.31 and absf(here.x-gate)<6.:
			return Vector3(gate+(6.6 if east else -6.6),0.,clampf(goal.z,-1.94,1.94))
	return goal

func step(here:Vector3,proposal:Vector3)->Vector3:
	var next:=limit(proposal)
	var length:=here.distance_to(proposal)
	if here.distance_squared_to(next)>length*length+.000001:
		next=limit(here.move_toward(next,length))
		if here.distance_to(next)>length+.0002:
			return limit(Vector3(here.x,0.,move_toward(here.z,next.z,length)))
	return next

func open_passage(g)->void:
	g.passage.clear_room(leg,maxi(1,roundi(g.run_clock*1000.)))
	crossing=true
	_recover=0.
	g.tide_wave.reset()
	g.cancel_revive()
	g.clear_pack()
	g.auto_attack=false
	g.rally.clear()
	g.sound("chime",true,.78+.09*leg)
	_scene.call("set_course",leg,true)
	g.hud.toast("Passage open     ·     Follow the lanterns east",3.)

func advance(g,dt:float)->bool:
	if not active or not crossing or g.hp<=0.:return false
	# Each member walks their own file to the far landing. A living scout
	# can open a room, even if the wizard stayed back to rescue someone.
	var arrival:=center()+33.43
	var reached:bool=g.player.position.x>=arrival
	var lead:float=-INF
	for a in g.companions:
		if a.hp>0.:lead=maxf(lead,a.node.position.x)
	var dt_heal:=minf(dt,maxf(0.,2.8-_recover))
	_recover+=dt_heal
	g.hp=minf(g.armour,g.hp+g.armour*dt_heal*.15)
	for a in g.companions:
		if a.hp<=0.:
			# Preserve fallen allies in place until the party revives them.
			continue
		a.hp=minf(a.max_hp,a.hp+a.max_hp*.15*dt_heal)
		a.wait=maxf(.12,a.wait-dt)
		a.cast=maxf(.0,a.cast-dt)
		var rank:=floori(a.slot/4.)
		var file:float=[-.62,1.76,-1.76,.62][a.slot%4]
		var goal:=limit(Vector3(arrival+.27,0.,file))
		var speed:float=4.12+.09*(int(a.slot)%4)
		speed+=clampf((lead-a.node.position.x-1.4*rank-1.5)*.45,0.,1.42)
		if _recover<.85+.11*(a.slot%4)+.09*rank:speed=0.
		if g.rally.mode=="held":goal=g.rally.slot_goal(g,a.slot)
		g.move_actor(a,goal,speed,dt)
		if g.rally.mode!="held" and a.node.position.x>=arrival:reached=true
	# Combat AI is idle here. Retire a requested heal only if recovery
	# filled the wound or the patient is no longer alive.
	if g.mending.requested_slot != g.mending.NONE and not g.mending.wounded(g,g.mending.requested_slot):
		g.mending.requested_slot = g.mending.NONE
	g.advance_revive(dt)
	if reached:
		crossing=false
		leg+=1
		g.tide_wave.reset()
		g.cancel_revive()
		if g.player.position.x>=arrival:
			g.walk_target=null
			g.step_mark.clear()
		g.rally.clear()
		_spawn(g)
	return true

