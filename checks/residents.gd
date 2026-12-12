extends SceneTree
const Home=preload("res://code/harbor_visitors.gd")
const Veil=preload("res://code/veil_travelers.gd")
const Exchange=preload("res://code/social_exchange.gd")
const Realm=preload("res://code/realm.gd")
var g
var checks:=0
var faults:={}
const STEP:=1./18.

func _initialize()->void:
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null or not home.contains("/work/checks/residents-") or OS.get_environment("APPDATA")!=OS.get_environment("LOCALAPPDATA") or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(8)
		return
	call_deferred("go")

func test(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if not faults.has(what):print("ISSUE ",what)
	faults[what]=faults.get(what,0)+1

func run_hub(c,duration:int)->void:
	var homes:={}
	var last:={}
	var dist:={}
	var exits:={}
	var labels:={}
	var longest:=.0
	var residents:=0
	var overlaps:=0
	var table_min:=INF
	var old:int=g.rng.state
	for a in g.travelers:
		homes[a.tag]=a.node
		last[a.tag]=a.node.position
		dist[a.tag]=0.
	test(homes.size()==12,"population")
	for i in 18*duration:
		if i==18*32:g.player.position=Vector3(47,0,3)
		if i==18*68:g.player.position=Vector3(77,12,3)
		c.advance(g,STEP)
		g.crossroads.advance(STEP)
		if c._exchange.pair.size()==2:
			labels[c._exchange._text.text]=true
			test(c._exchange._text.is_visible_in_tree(),"speech")
		var active:={}
		var roster:=[]
		for person in g.travelers:
			var uid:int=person.node.get_instance_id()
			var p:Vector3=person.node.position
			test(p.is_finite() and person.node.visible,"valid")
			test(not active.has(person.tag),"duplicate name")
			active[person.tag]=uid
			var drift:float=p.distance_to(last.get(person.tag,p))
			if homes.has(person.tag):
				test(homes[person.tag]==person.node,"resident replacement")
				test(person.social,"resident controlled")
				dist[person.tag]+=drift
				longest=maxf(longest,drift)
				residents+=1
				table_min=minf(table_min,p.distance_to(Home.TABLE))
				for other in roster:
					if other.distance_squared_to(p)<.33:overlaps+=1
				roster.append(p)
			else:
				test(p.distance_to(g.Airspace.project(p,false))<.003,"offpath")
			test(drift<.15,"discontinuity")
			last[person.tag]=p
		for name in last.keys():
			if not active.has(name):
				exits[name]=true
				last.erase(name)
		if i%150==0:await process_frame
	for name in dist:test(dist[name]>11.,"stalled "+name)
	print("HUB seconds=",duration," exchanges=",c._exchange.exchanges," lines=",labels.size()," departures=",exits.size()," longest step=",longest," overlap samples=",overlaps,"/",residents," table minimum=",table_min)
	print("DISTANCE ",dist)
	test(exits.size()>0 and labels.size()>=6,"itinerary")
	test(g.rng.state==old,"combat rng")

func go()->void:
	root.size=Vector2i(1440,810)
	g=Realm.new()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	var c=g.gates.crowd
	c._rng.seed=223344
	g.crossroads._rng.seed=33089
	var actors:Array=g.travelers.duplicate()
	test(g.crossroads._days.size()==12,"12 routines")
	for i in 24:
		c.advance(g,STEP)
		g.crossroads.advance(STEP)
	test(c._exchange.pair.size()==2,"first meeting")
	var silas:Dictionary=g.travelers[5]
	g.inspected=g.pick_traveler(g.world.camera.unproject_position(silas.node.global_position+Vector3.UP))
	test(is_same(g.inspected,silas),"right-click selection")
	g.inspected=silas
	var at:Vector3=g.inspected.node.position
	var started:float=c._exchange._elapsed
	g.hud.open("inspect")
	for i in 18:
		c.advance(g,STEP)
		g.crossroads.advance(STEP)
	test(g.inspected.node.position==at and c._exchange._elapsed==started,"inspect pause")
	g.hud.close()
	g.inspected={}
	# Restart to check autonomous growth across one uninterrupted clock.
	await run_hub(c,157)
	for guest in c._visits:
		if guest.state!=c.WAITING:continue
		var before:Dictionary=guest.actor
		if before.get("speaking",false):continue
		g.player.position=before.node.position+Vector3.RIGHT*1.35
		c._gap=0.
		guest.time=0.
		guest.stay=0.
		c.advance(g,STEP)
		test(guest.state==c.LEAVING and g.travelers.has(before),"portal at close range")
		for i in 12:c.advance(g,STEP)
		test(not g.travelers.has(before),"departed next to wizard")
		print("EXIT verified near player")
		break
	for id in [3,10]:
		for item in g.travelers:item.node.hide()
		c.setup_away(g,id)
		g.gates.current=id
		c._away._rng.seed=2027
		var watch:={}
		for i in 18*135:
			c.advance_away(g,STEP)
			for v in c._away._visits:
				if v.actor.is_empty():continue
				var p:Vector3=v.actor.node.position
				var k:int=v.actor.node.get_instance_id()
				test(watch.get(k,p).distance_to(p)<.15,"away discontinuity")
				test(p.distance_to(g.gates.confine(p))<.001,"away bounds")
				watch[k]=p
			if i%200==0:await process_frame
		print("AWAY ",id," travelers=",watch.size()," exchanges=",c._away._exchange.exchanges)
		test(watch.size()>3,"new guest")
		c.clear_away(g)
		await process_frame
	g.gates.current=0
	c.reset()
	await process_frame
	test(g.travelers.size()==12,"resident retention")
	for original in actors:test(g.travelers.has(original),"resident retained")
	g.release_audio()
	g.free()
	await process_frame
	print("RESIDENTS ",checks," failures=",faults)
	quit(0 if faults.is_empty() else 92)
