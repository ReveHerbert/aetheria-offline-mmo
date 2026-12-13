extends SceneTree

const Lights=preload("res://code/twin_lights.gd")
const Match=preload("res://code/twin_match.gd")
var checks:=0
var broken:=0
var width:=0.

func verify(ok:bool,msg:String)->void:
	checks+=1
	if ok:return
	if broken<6:print("FAIL ",msg)
	broken+=1

func _initialize():
	if DisplayServer.get_name()!="headless" or not OS.get_environment("APPDATA").replace("\\","/").contains("/work/checks/cypress-"):
		quit(3)
		return
	call_deferred("_run")

func _run():
	var t:=Lights.new()
	root.add_child(t)
	await process_frame
	await process_frame
	var m:=t.marks
	verify(m.crests!=null and m.crests.get_size().x>=672.,"local emblems")
	verify(m.zones.size()==12 and m.zones.has("start"),"all choices")
	for fighter in 4:
		t._key(KEY_1+fighter,true)
		await process_frame
		await process_frame
		verify(t.choice==fighter and m.sample.fighter==fighter,"portrait")
		for i in 6:
			var r:Rect2=m.zones["inspect"+str(i)]
			verify(r.position.x>0. and r.end.y<m.canvas.y,"bounds")
			for key in m.zones:
				if key!="inspect"+str(i):verify(not r.intersects(m.zones[key]),"overlap "+str(key))
			var e:=InputEventMouseMotion.new()
			e.position=r.get_center()*m.ratio
			t._input(e)
			verify(t.inspect_slot==i and not t.using_pad and t.board==null,"mouse")
			var k:=InputEventJoypadButton.new()
			k.button_index=JOY_BUTTON_DPAD_DOWN
			k.pressed=true
			t._input(k)
			verify(t.using_pad and t.inspect_slot==(i+1)%6 and t.page=="choose","pad")
			t._key(KEY_UP,true)
			verify(t.inspect_slot==i and t.board==null and t.xp()==0,"no side effects")
	for fighter in 4:
		for school in 7:
			for mod in [{},{"heal":2.,"power":2.,"guard":1.65}]:
				var live=Match.new()
				live.start(school,1,fighter,mod)
				var s=Match.new()
				s.prepare(school,1,fighter,mod)
				verify(s.units.is_empty() and s.events.is_empty(),"preview")
				verify(live.player.delay==s.interval(0),"attack speed")
				for i in 6:
					verify(live.spell(i)==s.spell(i) and s.spell(i)!="","label")
					verify(live.description(i)==s.description(i) and live.detail(i)==s.detail(i),"same rules")
					verify(s.interval(i)==(live.player.delay if i==0 else live.CDS[i]),"cooldown")
					for line in [s.description(i),s.detail(i)]:
						var w:=m.solid.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
						width=maxf(w,width)
						verify(w>0 and w<568.,"wrap "+line)
					if i in [1,2,4] and not (i==4 and live.school==6):
						var enemy=live.units.filter(func(u):return u.team==1 and u.captain)[0]
						enemy.p=live.player.p+Vector2.RIGHT
						live.pick(enemy.id)
						live.cooldowns[i]=0.
						var root_before:bool=enemy.root>0.
						enemy.cap=5000.0
						enemy.hp=enemy.cap
						verify(live.cast(i),"cast")
						var n:int=roundi((enemy.cap-enemy.hp)/(2. if i==2 and root_before else 1.))
						verify(str(n) in s.description(i),"damage %d"%n)
	t.exit_mode()
	await process_frame
	await process_frame
	print("CODEX checks=",checks," width=",width," failures=",broken)
	quit(0 if broken==0 else 1)
