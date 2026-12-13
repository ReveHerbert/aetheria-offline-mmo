extends "strait_support.gd"

const MeterPanel=preload("res://code/damage_panel.gd")
var widest:=0.
var v

func _width(label:String,pt:int,space:float):
	var width:float=v._body.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	check(width<=space,"unclipped "+label)
	if pt==17:widest=maxf(widest,width)

func _layout_checks(expanded:bool):
	v._layout()
	var box:Rect2=v._rival_box()
	check(box.has_area() and v._canvas.encloses(box),"frame in canvas")
	check(box.size.y==(99. if expanded else 55.),"no opening countdown posing as a cast")
	check(not box.grow(6.).intersects(v._strait_score_box()),"clock clear")
	for i in 2:check(not box.grow(6.).intersects(v._strait_roster_box(i)),"team clear")
	for plate:Rect2 in v._plates.values():check(not box.grow(6.).intersects(plate),"nameplates clear")
	var screen:=Rect2(v._origin+box.position*v._zoom,box.size*v._zoom)
	var avoid:=MeterPanel._avoid(g)
	check(avoid.any(func(r:Rect2):return r.is_equal_approx(screen)),"floating numbers avoid frame")
	var meter:=MeterPanel._scaled_box(v.size,5,avoid,minf(1.,v._zoom))
	check(meter.has_area() and not meter.intersects(screen),"meter clear")
	var center:Vector2=v.get_global_transform_with_canvas()*screen.get_center()
	check(v.pick(center)=="hud","no click through")
	var prior:int=a.target
	var patient:int=a.heal_target
	for button in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		var tap:=InputEventMouseButton.new()
		tap.position=center
		tap.button_index=button
		tap.pressed=true
		a.handle(tap)
		check(a._walk==null and a.target==prior and a.heal_target==patient and not a.auto,"no movement or retarget")

func _book_checks():
	for i in range(20,40):
		var u:Dictionary=a.units[i]
		var book:Array=v._unit_book(u)
		_width(u.tag,18,128.)
		_width(v._unit_school(u),15,100.)
		for slot in range(1,6):
			var label:String=book[slot-1].title
			var expect:String=a.Schools.BOOK[u.school][slot-1].title
			if u.aspect:expect=a.Schools.GRIMOIRE[u.aspect][slot-1][0]
			elif u.school==a.Schools.HEALER:expect=g.schools.paths.SPELLS[2][slot-1][0]
			check(label==expect,"opponent book "+expect)
			_width(label,17,156.)
			var icon:Texture2D=v._ability_icon(u,slot)
			check(icon!=null and icon==v.SpellArt.icon(u.school,slot,u.healing_path,u.aspect),"training icon "+expect)
	for status in ["Immune","Shielded","Stunned","Rooted","Out of range","Behind cover","In reach"]:_width(status,15,100.)
	_width("Last spell   ·   89 s ago",14,156.)
	_width("100%",16,52.)

func _play():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	v=a.view
	for mmo in [false,true]:
		g.set_camera_view(mmo)
		g.schools.choose(6,3)
		g.arena_lobby()
		a.last_stand(20)
		await process_frame
		check(a.units.size()==40 and a.state=="battle","Last Watch")
		_book_checks()
		click("unit19")
		click("unit39")
		keyboard(KEY_TAB)
		check(a.target==20 and a.heal_target==19,"independent locks")
		var foe:Dictionary=a.units[20]
		var hero:Dictionary=a.units[0]
		var holy:Dictionary=a.units[22]
		check(v._rival_status(foe)=="Out of range","opening range")
		check(not a._cast(20,2,0) and not foe.has("last_spell"),"failed cast not recorded")
		_layout_checks(false)
		var rock:Vector3=a.PILLARS[0]
		hero.node.position=rock-Vector3.RIGHT*2.
		foe.node.position=rock+Vector3.RIGHT*2.
		check(v._rival_status(foe)=="Behind cover","line of sight")
		check(not a._cast(20,2,0) and not foe.has("last_spell"),"cover")
		hero.node.position=Vector3.ZERO
		foe.node.position=Vector3.RIGHT
		check(v._rival_status(foe)=="In reach","range and sight")
		check(a._cast(20,2,0) and foe.last_spell==2 and v._last_spell_label(foe)=="Last spell","successful attack")
		a.time_left-=2.2
		check(not a._cast(20,2,0) and v._last_spell_label(foe)=="Last spell   ·   2 s ago","cooldown refused")
		foe.stun=1.
		check(not a._cast(20,3,0) and foe.last_spell==2 and v._rival_status(foe)=="Stunned","interrupted")
		foe.stun=0.
		foe.rooted=1.
		check(v._rival_status(foe)=="Rooted","root")
		foe.rooted=0.
		foe.immune=.2
		check(v._rival_status(foe)=="Immune","immune")
		foe.immune=0.
		check(a._cast(20,4,0) and foe.last_spell==4 and v._unit_book(foe)[3].title=="Ferryman’s Lantern","replace cast")
		pad(JOY_BUTTON_DPAD_RIGHT)
		check(a.target==21 and a.heal_target==19 and v._rival_box().size.y==55.,"no leakage")
		pad(JOY_BUTTON_DPAD_RIGHT)
		check(a.target==22 and a._cast(22,4,22),"holy ward")
		check(v._rival_status(holy)=="Shielded" and v._unit_book(holy)[holy.last_spell-1].title=="Golden Vault","opponent healing path")
		keyboard(KEY_ESCAPE)
		a.tick(3.)
		check(a.state=="paused" and not v._rival_box().has_area(),"pause")
		keyboard(KEY_ESCAPE)
		check(v._last_spell_label(holy)=="Last spell","age paused")
		for dims in [Vector2i(640,360),Vector2i(1080,810),Vector2i(1440,810),Vector2i(1920,810),Vector2i(3840,2160)]:
			root.size=dims
			await process_frame
			_layout_checks(true)
		keyboard(KEY_T)
		check(a.choosing and not v._rival_box().has_area(),"school book")
		keyboard(KEY_F9)
		if a.choosing:keyboard(KEY_T)
		check(g.profile.nacrewing,"wyvern selected")
		_book_checks()
		check(v._unit_book({"school":1,"aspect":0})[0].title=="Ice Needle","Frost never borrows Nacrewing")
		click("unit20")
		a._hurt(hero,foe,1.e6)
		check(not v._rival_box().has_area(),"dead target")
		a._cycle(1)
		check(v._rival_box().has_area(),"next target")
		a._hurt(holy,hero,1.e6)
		check(not v._rival_box().has_area(),"spectating")
		for i in range(20,40):a._hurt(a.units[1],a.units[i],1.e6)
		a._resolve(0.)
		check(a.state=="result" and not v._rival_box().has_area(),"result")
		keyboard(KEY_R)
		check(a.state=="battle" and a.units.all(func(u):return not u.has("last_spell")),"clean rematch")
		a.leave()
		await process_frame
	for count in [5,10]:
		g.arena_lobby()
		a.last_stand(count)
		check(not v._rival_box().has_area(),"unchanged smaller format")
		a.leave()
		await process_frame
	print("RIVAL FOCUS checks=",n," widest=",widest," failures=",bad)
	g.end_session(0 if bad.is_empty() else 1)
