extends "strait_support.gd"

var widest:=0.
var v

func _line_for(device:int)->String:
	g.harbor_pad.using_pad=device!=0
	g.harbor_pad._sony=device==2
	var text:String=v._cue_text(a.units[0],v._patient_note(),v._keys(),device!=0)
	var measured:float=v._body.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	widest=maxf(widest,measured)
	check(measured<=v.CUE.size.x-192.,"readable at 17 px")
	return text

func _expect_hint(content:String):
	for device in 3:
		var text:=_line_for(device)
		check(content in text,"missing "+content+" in "+text)

func _ally(slot:int):
	var me:Dictionary=a.units[0]
	var mate:Dictionary=a.units[slot]
	a.heal_target=slot
	var point:Vector3=mate.node.position
	var name:String=mate.tag
	mate.tag="WWWWWWWWWWWWWWWW"
	mate.hp=mate.max_hp
	_expect_hint("Full health")
	mate.hp-=.01
	_expect_hint("99%")
	check("Full health" not in _line_for(0),"still wounded")
	mate.hp=mate.max_hp*.5
	mate.node.position=me.node.position+Vector3.RIGHT
	var labels:=["2","B","O"]
	for device in 3:
		var line:=_line_for(device)
		check("50%" in line and "[%s] Heal"%labels[device] in line,"direct heal key")
		check(("Click again" if device==0 else "Up / down") in line,"unpin or browse")
	check(a._cast(0,2,a.target),"direct cast")
	check(me.cd[2]>0. and mate.hp>mate.max_hp*.5 and mate.hp<mate.max_hp,"partial healing")
	_expect_hint("Heal in %.1f s"%(ceilf(me.cd[2]*10.)/10.))
	me.cd[2]=.04
	_expect_hint("Heal in 0.1 s")
	mate.node.position=me.node.position+Vector3.RIGHT*20.
	_expect_hint("Move closer")
	var source:Vector3=me.node.position
	me.node.position=a.PILLARS[0]+Vector3.LEFT*2.35
	mate.node.position=a.PILLARS[0]+Vector3.RIGHT*2.35
	_expect_hint("Behind cover")
	me.node.position=source
	mate.node.position=point
	mate.tag=name
	me.stun=.2
	me.rooted=.4
	_expect_hint("Stunned")
	me.stun=0.
	_expect_hint("to break free")
	a.dash_cd=.71
	for device in 3:check(_line_for(device)=="Rooted","no dash offered")
	me.rooted=0.
	me.cd[2]=0.
	a.dash_cd=0.
	mate.hp=mate.max_hp
	a.heal_target=-1

func _play():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	v=a.view
	check(not v.CUE.intersects(v.SPELL_BAR.grow(2.)),"cornice")
	check(not v.CUE.intersects(v.STRAIT_TIP),"spell tip")
	check(not v.STRAIT_TIP.intersects(v.STRAIT_NOTICE),"notice")
	for count in [5,10,20]:
		g.set_camera_view(count==10)
		g.arena_lobby()
		a.last_stand(count)
		await process_frame
		for i in 6:
			g.schools.choose(6,i)
			_ally(count-1)
		a._hurt(a.units[count],a.units[0],1.e6)
		a.tick(.01)
		check(a.spectator==1,"first survivor")
		check("Tab" in _line_for(0) and "Left / right" in _line_for(1),"watch hints")
		pad(JOY_BUTTON_DPAD_RIGHT)
		check(a.spectator==2 and a.units[2].tag in _line_for(2),"follow right")
		for i in range(1,count):
			if i!=2:a._hurt(a.units[count],a.units[i],1.e6)
		_expect_hint("Last ally")
		check(not "Switch" in _line_for(1),"no phantom allies")
		a.leave()
		await process_frame
	g.quick_arena(222)
	await process_frame
	a.units[0].hp=0.
	a.tick(.01)
	_expect_hint(a.units[1].tag)
	a.units[1].hp=0.
	a.tick(.01)
	var first:int=a.spectator
	check(first>=2 and "Tab" in _line_for(0) and "Left / right" in _line_for(2),"rival spectator")
	pad(JOY_BUTTON_DPAD_RIGHT)
	a.tick(.01)
	check(a.spectator>=2 and a.spectator!=first,"change rival")
	pad(JOY_BUTTON_DPAD_LEFT)
	a.tick(.01)
	check(a.spectator==first,"reverse rival")
	a.leave()
	await process_frame
	print("CUES checks=",n," max_width=",widest," failures=",bad)
	g.end_session(0 if bad.is_empty() else 1)
