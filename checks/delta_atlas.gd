extends SceneTree
# Original, offline navigation plate. Every strategic marker is sampled from the game.
const Paths=preload("res://code/twin_paths.gd")
const Match=preload("res://code/twin_match.gd")
# Bake the guide from the simulation. No network or player profile is used.
const DARK:="#091b22"
const LIGHT:="#e9d291"
const TEAMS:=["#72e0cb","#f5b561"]
var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="800" viewBox="0 0 1280 800">'
var checks:=0
var errors:=0
var rng:=RandomNumberGenerator.new()
func spot(p:Vector2)->Vector2:
	return Vector2(640.,400.)+p*Vector2(5.2,3.8)
func at(p:Vector2)->String:return "%.2f,%.2f"%[p.x,p.y]
func ring(p:Vector2,r:float,hue:String,w:=1.,fill:="none"):
	svg+='<circle cx="%.2f" cy="%.2f" r="%.2f" fill="%s" stroke="%s" stroke-width="%.1f"/>'%[p.x,p.y,r,fill,hue,w]
func road(points:Array,color:String,w:float):
	var body:=""
	for p in points:body+=at(p)+" "
	svg+='<polyline points="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round"/>'%[body,color,w]
func crest(p:Vector2,style:String,hue:String):
	svg+='<g transform="translate(%s)">'%at(p)
	if style=="light":
		ring(Vector2.ZERO,35,DARK,5.,DARK)
		ring(Vector2.ZERO,34,hue,2.)
		ring(Vector2.ZERO,30,hue,1.)
		svg+='<path d="M-16 19H16L11 15H-11Z M-9 12H9L6 -3H-6Z M-9 -5H9V-7H-9Z M-6 -9H6V-15H-6Z M-10 -17L0 -23L10 -17Z M-10 -12L-24 -17V-7Z M10 -12L24 -17V-7Z" fill="%s"/>'%hue
	elif style=="well":
		ring(Vector2.ZERO,16,DARK,3.,DARK)
		ring(Vector2.ZERO,15,hue,1.3)
		svg+='<path d="M0 -14 L4 -4 14 0 4 4 0 14 -4 4 -14 0 -4 -4Z" fill="%s"/>'%hue
	else:
		ring(Vector2.ZERO,23,DARK,4.,DARK)
		ring(Vector2.ZERO,22,hue,1.6)
		svg+='<path d="M-12 -11H-7V-7H-3V-11H3V-7H7V-11H12V-3L9 -1V9L12 12H-12L-9 9V-1L-12 -3Z" fill="%s"/>'%hue
		if style=="inner":
			svg+='<path d="M-3 10V4Q0 -2 3 4V10Z" fill="#15242a"/>'
			ring(Vector2.ZERO,18,hue,.9)
		else:road([Vector2(0,8),Vector2(0,1)],DARK,3.)
	svg+='</g>'
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-"):
		quit(3)
		return
	rng.seed=12397
	var b:=Match.new()
	b.start(3,0,0)
	svg+='<rect width="1280" height="800" fill="#081521"/><rect x="22" y="22" width="1236" height="756" fill="#153738" stroke="#897147" stroke-width="1.5"/><path d="M640 23H1257V777H640Z" fill="#393127"/>'
	for x in 23:
		var col:=spot(Vector2(x*10-110,0)).x
		road([Vector2(col,26),Vector2(col,774)],"#264341" if x<11 else "#443a2c",1.)
	for z in 19:
		var row:=spot(Vector2(0,z*10-90)).y
		for i in 2:road([Vector2(26+614*i,row),Vector2(640+614*i,row)],"#264341" if i==0 else "#443a2c",1.)
	for k in 6:
		ring(Vector2(640,400),52+k*48,"#465044",.9)
	svg+='<rect x="614" y="24" width="52" height="752" fill="#092536" stroke="#59746b" stroke-width="2"/>'
	for i in 75:
		var p:=Vector2(rng.randf_range(622,655),rng.randf_range(32,765))
		road([p,p+Vector2(2,7)],"#296060",1.3)
	for s in [-1,1]:
		var color:="#7b7050"
		for z in [-34,34]:
			road([spot(Vector2(0,z)),spot(Vector2(84*s,z))],color,3.5)
		for x in [11,36]:
			road([spot(Vector2(x*s,-68)),spot(Vector2(x*s,68))],color,2.1)
		for z in [-1,1]:
			road([spot(Vector2(75*s,0)),spot(Vector2(74*s,34*z))],color,2.1)
			road([spot(Vector2(36*s,34*z)),spot(Vector2(76*s,53*z))],color,2.1)
	for gap:Vector2 in Paths.BRIDGES:
		var p:=spot(Vector2(0,gap.x))
		for y in [-1,1]:
			var e:=Vector2(0,y*gap.y*3.8)
			road([p+e-Vector2(28,0),p+e+Vector2(28,0)],"#b99960",4.)
		for x in 12:
			var c:=p+Vector2(x*5-27.5,0)
			road([c-Vector2(0,gap.y*3.8-2),c+Vector2(0,gap.y*3.8-2)],"#857c65",4.2)
	for lane in Match.LANES:
		var roadpoints:Array=[spot(Paths.START[0])]
		if lane!=0:
			for mark:Vector2 in Match.BENDS:roadpoints.append(spot(mark*Vector2(1,lane)))
		roadpoints.append(spot(Paths.START[1]))
		road(roadpoints,DARK,16.)
		road(roadpoints,"#94764e",11.)
		road(roadpoints,LIGHT,3.)
		for x in [370,546,734,910]:
			var q:=Vector2(x,spot(Vector2(0,lane*68.)).y)
			road([q+Vector2(-5,-6),q+Vector2(2,0),q+Vector2(-5,6)],LIGHT,3.)
	for rect in Paths.groves():
		var center:=spot(rect.get_center())
		var span:=rect.size*Vector2(5.2,3.8)
		for i in 22:
			var p:=center+Vector2(rng.randf_range(-.47,.47),rng.randf_range(-.45,.45))*span
			var r:=rng.randf_range(6.,13.)
			ring(p,r,"#102929",1.1,"#183a31")
			road([p+Vector2(-r*.45,0),p-Vector2(0,r*.75),p+Vector2(r*.45,0)],"#568269",1.6)
	for i in 2:crest(spot(b.cores[i].p),"light",TEAMS[i])
	for tower in b.towers:crest(spot(tower.p),"inner" if tower.tier==2 else "outer",TEAMS[tower.team])
	for well in Match.WELLS:crest(spot(well),"well","#78fce1")
	for x in [22,1258]:
		for z in [22,778]:
			var p:=Vector2(x,z)
			ring(p,11,LIGHT,1.7,DARK)
			ring(p,4,LIGHT,1.2,"#9d784f")
	svg+='</svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK or image.get_size()!=Vector2i(1280,800):
		quit(1)
		return
	var dir:=home.path_join("chart")
	DirAccess.make_dir_recursive_absolute(dir)
	var code:=image.save_png(dir.path_join("delta.png"))
	verify(code==OK,"atlas image")
	var stations:Array[Vector2]=[]
	var pins:=[]
	for core in b.cores:stations.append(core.p)
	for well in Match.WELLS:stations.append(well)
	for tower in b.towers:
		stations.append(tower.p)
		var k:=stations.size()-7
		verify(tower.team==k/6 and tower.lane==(k%3)-1 and tower.tier==1+(k%6)/3,"tower order")
	for p in stations:
		verify(Paths.inside(p),"pin on terrain")
		var coord:=spot(p)
		pins.append([roundi(coord.x*100.)/100.,roundi(coord.y*100.)/100.])
	var routes:={}
	var bridges:={}
	for a in stations.size():
		for z in stations.size():
			if a==z:continue
			var start:=stations[a]
			var goal:=stations[z]
			var p:=start
			var steps:=at(spot(start))
			var meters:=0.
			var bridge:=-1
			for turn in Paths.path(start,goal):
				verify(Paths.inside(turn) and Paths._clear(p,turn),"obstacle")
				if p.x*turn.x<0.:
					var river_y:=lerpf(p.y,turn.y,-p.x/(turn.x-p.x))
					for slot in Paths.BRIDGES.size():
						var gap:Vector2=Paths.BRIDGES[slot]
						if absf(river_y-gap.x)<=gap.y:
							bridge=slot
							bridges[slot]=true
				meters+=p.distance_to(turn)
				p=turn
				steps+=" "+at(spot(turn))
			verify(p==goal and meters>0.,"destination")
			verify((start.x*goal.x<0.)==(bridge>=0),"bridge")
			# Independent controller walk. The same turn points must work during play.
			var here:=start
			var step:=b.player.speed*Match.STEP
			var walked:=0.
			var crossed:=false
			for tick in ceili(meters/step)+3:
				var before:=here
				here=Paths.advance(here,goal,step)
				verify(Paths.inside(here),"walk off ground")
				walked+=before.distance_to(here)
				if not crossed and before.x*here.x<=0.:
					crossed=true
					if bridge>=0:
						var bank:Vector2=Paths.BRIDGES[bridge]
						verify(absf(here.y-bank.x)<=bank.y,"walk used different bridge")
				if here==goal:break
			verify(here==goal,"walk didn't reach landmark")
			verify(crossed==(bridge>=0),"walk crossing")
			# One frame can cut the chord of a bend instead of sampling its vertex.
			verify(absf(walked-meters)<.5,"walk length")
			routes["%d-%d"%[a,z]]=[steps,roundi(meters),bridge]
	verify(pins.size()==18 and routes.size()==306 and bridges.size()==5,"coverage")
	var file:=FileAccess.open(dir.path_join("routes.json"),FileAccess.WRITE)
	if not file:
		quit(4)
		return
	file.store_string(JSON.stringify({"pins":pins,"routes":routes}))
	file.close()
	print("DELTA ATLAS ",checks," routes=",routes.size()," bridges=",bridges.size()," failures=",errors)
	quit(0 if errors==0 else 1)

func verify(valid:bool,what:String):
	checks+=1
	if valid:return
	errors+=1
	if errors<=8:print("FAIL ",what)
