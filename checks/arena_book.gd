extends SceneTree

var g
var a
var v
var n:=0
var bad:=[]
var max_note:=0.
var min_tip:=17
var max_chain:=0.

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/") or FileAccess.file_exists("user://lysmer.cfg"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,what:String):
	n+=1
	if not ok and not bad.has(what):
		bad.append(what)
		print("FAIL ",what)

func pad(key:JoyButton):
	for pressed in [true,false]:
		var event:=InputEventJoypadButton.new()
		event.button_index=key
		event.device=32
		event.pressed=pressed
		root.push_input(event,true)
	expect(g.harbor_pad._held.is_empty(),"released "+str(key))

func keyboard(code:Key):
	for pressed in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=pressed
		root.push_input(e,true)

func point(id:String,click:=false):
	var at:Vector2=v.get_global_transform_with_canvas()*(v._origin+v._boxes[id].get_center()*v._zoom)
	expect(v.pick(at)==id,"pointer "+id)
	var motion:=InputEventMouseMotion.new()
	motion.position=at
	motion.relative=Vector2(1,1)
	root.push_input(motion,true)
	if click:
		for pressed in [true,false]:
			var e:=InputEventMouseButton.new()
			e.position=at
			e.button_index=MOUSE_BUTTON_LEFT
			e.pressed=pressed
			root.push_input(e,true)

func width(s:String,pt:int,heading:=false)->float:
	var f:Font=v._heading if heading else v._body
	return f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x

func page_check(id:int,path:int,aspect:int,nacre:bool):
	a.preview_nacre=nacre
	var data:Array=v.Fieldbook.page(id,path,aspect,nacre)
	var spells:Array=g.schools.book(id,path,aspect)
	var role:String="Flight and control" if nacre else a.CLASS_ROLE[aspect] if aspect else a.Schools.ROLES[id]
	var title:String=g.schools.title(id,path,aspect)
	expect(width(title,23,true)+width(role,17)<=403.,"role width "+title)
	expect(data.size()==7,"structure "+title)
	for labels in [["1","2","3","4","5","6"],g.harbor_pad.SONY,g.harbor_pad.XBOX]:
		var line:=0.
		for slot in data[5]:
			expect(slot>=1 and slot<=6,"slot "+title)
			line+=maxf(23.,ceilf(width(labels[slot-1],15))+9.)+6.
		max_chain=maxf(max_chain,line+width(data[6],14))
		expect(line+width(data[6],14)<=415.,"chain width "+title)
	for i in 5:
		var spell:Dictionary=spells[i]
		var what:=title+" "+str(i+1)
		expect(not data[i].is_empty() and not "mana" in data[i] and not "charge" in data[i],"duel rules "+what)
		expect(width(spell.title,19)<=253.,"title width "+what)
		var note:=width(data[i],16)
		max_note=maxf(note,max_note)
		expect(note<=360.,"caption width "+what+" "+str(note))
		var tip:String=v._field_tip(spell.title,data[i],spell.cd)
		var size:=17
		while size>13 and width(tip,size)>615.:size-=1
		min_tip=mini(min_tip,size)
		expect(width(tip,size)<=615.,"combat tip "+what)
		var crest:Texture2D=v._preview_icon(id,path,i+1,aspect)
		expect(crest!=null and crest.get_width()>0,"crest "+what)

func checks_layout():
	for dims in [Vector2(1440,810),Vector2(1080,810),Vector2(1920,810),Vector2(3840,2160)]:
		v.size=dims
		v._layout()
		for id in v._boxes:
			var r:Rect2=v._boxes[id]
			var at:Vector2=v.get_global_transform_with_canvas()*(v._origin+r.get_center()*v._zoom)
			expect(v.pick(at)==id,"click at "+id+" "+str(dims))
			expect(v._canvas.encloses(r),"inside "+id)
			for other in v._boxes:
				if other!=id:expect(not r.intersects(v._boxes[other]),id+" overlap "+other)
	v.size=Vector2(1440,810)
	v._layout()

func check_inputs():
	var old:Array=[g.profile.school,g.profile.aspect,g.profile.healing_path]
	var hits:={}
	for i in 13:
		pad(JOY_BUTTON_DPAD_DOWN)
		hits[str(a.preview_nacre)+str(a.preview)+"."+str(a.preview_aspect)]=true
		expect(old==[g.profile.school,g.profile.aspect,g.profile.healing_path],"preview only")
	expect(hits.size()==13,"all disciplines")
	for i in 6:
		pad(JOY_BUTTON_RIGHT_SHOULDER)
		expect(a.preview_path==(old[2]+i+1)%6 and a.preview==6 and a.preview_aspect==0,"healer "+str(i))
		expect(old==[g.profile.school,g.profile.aspect,g.profile.healing_path],"path preview only")
	pad(JOY_BUTTON_LEFT_SHOULDER)
	pad(JOY_BUTTON_X)
	expect(g.profile.school==6 and g.profile.healing_path==(old[2]+5)%6,"equip healer")
	for i in 5:
		pad(JOY_BUTTON_DPAD_DOWN)
		pad(JOY_BUTTON_X)
		expect(g.profile.aspect==i+1 and a.preview_aspect==i+1,"equip class "+str(i))
	g.harbor_pad._sony=true
	pad(JOY_BUTTON_DPAD_DOWN)
	expect(v._keys()==g.harbor_pad.SONY,"sony labels")
	point("class3")
	expect(not g.harbor_pad.using_pad and a.preview_aspect==3 and g.profile.aspect==5,"pointer takes preview")
	point("path2",true)
	expect(g.profile.school==6 and g.profile.healing_path==2,"mouse commit")
	keyboard(KEY_F8)
	expect(g.profile.aspect==5,"keyboard commit")
	for mode in [3,5,222,2]:
		pad(JOY_BUTTON_DPAD_RIGHT)
		expect(a.state=="lobby" and a.format_id()==mode,"bracket "+str(mode))
	pad(JOY_BUTTON_DPAD_LEFT)
	expect(a.format_id()==222,"reverse")
	keyboard(KEY_TAB)
	expect(a.format_id()==2,"keyboard format")

func pause_test():
	var before:float=a.time_left
	pad(JOY_BUTTON_START)
	pad(JOY_BUTTON_X)
	expect(a.state=="paused" and a.choosing,"open schools")
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_B)
	expect(not a.choosing and g.profile.aspect==5 and a.state=="paused","cancel change")
	keyboard(KEY_T)
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_A)
	expect(not a.choosing and g.profile.nacrewing and a.units[0].nacrewing and a.state=="paused","equip from schools")
	v._layout()
	point("attune",true)
	expect(a.choosing,"pointer opens schools")
	keyboard(KEY_ESCAPE)
	pad(JOY_BUTTON_A)
	expect(a.state=="battle" and not a.choosing and a.time_left==before and not g.harbor_pad.repeating,"return to battle")

func group_test():
	var u:Dictionary=a.units[0]
	var mate:Dictionary=a.units[1]
	var foe:Dictionary=a.units[a.target]
	u.node.position=Vector3.ZERO
	foe.node.position=Vector3(1.,0.,0.)
	var j:int=a.target
	g.schools.choose(3)
	expect(a._cast(0,2,j),"land mark")
	expect(v._combo_slot(u,0)==3,"consume mark")
	expect(a._cast(0,3,j) and v._combo_slot(u,0)==0,"mark spent")
	g.schools.choose_class(3)
	u.cd.fill(0.)
	expect(not a._cast(0,1,j),"school swap keeps basic attack spacing")
	a._advance(0,.16)
	expect(a._cast(0,1,j) and v._combo_slot(u,3)==3,"star mark")
	u.cd[3]=3.
	expect(v._combo_slot(u,3)==5,"Supernova works too")
	foe.immune=.2
	expect(v._combo_slot(u,3)==0,"immune rival")
	foe.immune=0.
	foe.node.position.x=12.
	expect(v._combo_slot(u,3)==0,"out of range")
	g.schools.choose(6)
	mate.node.position=Vector3(1.,0.,0.)
	for i in 6:
		g.schools.select_path(i)
		u.cd.fill(0.)
		a.heal_target=-1
		mate.hp=a.VITALITY
		a._toggle_mend(1)
		expect(v._patient_note()=="Full health","full "+str(i))
		expect(not a._cast(0,2,j) and u.cd[2]==0. and a.notice=="Target at full health","pin and wait")
		mate.hp=a.VITALITY*.25
		mate.node.position.x=15.
		expect(v._patient_note()=="Move closer" and not a._cast(0,2,j),"distance")
		var rock:Vector3=a.PILLARS[0]
		u.node.position=rock+Vector3.RIGHT*2.5
		mate.node.position=rock-Vector3.RIGHT*2.5
		expect(v._patient_note()=="Behind cover" and not a._cast(0,2,j),"cover")
		u.node.position=Vector3.ZERO
		mate.node.position=Vector3.RIGHT
		expect(v._patient_note()=="" and a._cast(0,2,j) and mate.hp>a.VITALITY*.25,"mend "+str(i))
		expect(a.heal_target==1 and a.target==j,"retain ally and enemy")
	g.magic.clear()

func body_check(hero:Dictionary,wing:bool,school:int,label:String):
	expect(hero.nacrewing==wing and hero.school==school,label+" kit")
	g.nacre_body._physics_process(.016)
	var joint:Node3D=hero.figure.get_node("Joint0")
	expect(g.nacre_body.active()==wing and joint.visible!=wing,label+" silhouette")
	var relic=joint.get_node_or_null("Joint1/Joint2/ShoulderRelic")
	expect(relic!=null and relic.mesh==g.schools.Regalia.pieces.get(school),label+" shoulder")

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	v=a.view
	g.schools.choose(3)
	a.open()
	await process_frame
	for i in 6:
		page_check(i,0,0,false)
		page_check(6,i,0,false)
	for aspect in range(1,6):page_check(a.CLASS_SCHOOL[aspect],0,aspect,false)
	checks_layout()
	check_inputs()
	pad(JOY_BUTTON_A)
	expect(a.state=="battle" and a.size_mode==2,"pad starts rated match")
	if a.state=="battle":
		pause_test()
		group_test()
	a.leave()
	await process_frame
	keyboard(KEY_T)
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	pad(JOY_BUTTON_A)
	expect(not a.choosing and g.profile.school==6 and g.profile.healing_path==0 and g.hud.page=="","college schools and release")
	g.set_nacrewing(true,0)
	a.open()
	await process_frame
	expect(g.profile.nacrewing,"wyvern")
	page_check(1,0,0,true)
	pad(JOY_BUTTON_Y)
	expect(a.crown.active and a.size_mode==5 and a.state=="battle","pad beacons")
	var hero:Dictionary=a.units[0]
	var icons:=[]
	for i in 5:icons.append(v._ability_icon(hero,i+1))
	a._hurt(a.units[5],hero,1.e6)
	expect(hero.hp==0.,"wyvern down")
	keyboard(KEY_T)
	keyboard(KEY_0)
	expect(g.profile.aspect==3 and v._unit_school(hero)=="Nacrewing","fallen form until respawn")
	body_check(hero,true,1,"wyvern awaiting return")
	for i in 5:expect(v._ability_icon(hero,i+1)==icons[i],"fallen crest "+str(i))
	hero.revive=.01
	a.crown.advance(a,.02)
	expect(hero.hp>0. and v._unit_school(hero)=="Astralist","new form on return")
	body_check(hero,false,3,"astral return")
	for i in 5:expect(v._ability_icon(hero,i+1)!=icons[i],"new crest "+str(i))
	# Test a new choice after a fall in the other direction. The visible
	# model must agree with the equipped kit even after the next rig tick.
	hero.immune=0.
	a._hurt(a.units[5],hero,1.e6)
	keyboard(KEY_T)
	keyboard(KEY_F9)
	expect(hero.hp==0. and g.profile.nacrewing and v._unit_school(hero)=="Astralist","defer wyvern")
	body_check(hero,false,3,"astral awaiting return")
	hero.revive=.01
	a.crown.advance(a,.02)
	body_check(hero,true,1,"wyvern return")
	# The two Frost loadouts have different combat rules despite the same school ID.
	keyboard(KEY_T)
	keyboard(KEY_2)
	body_check(hero,false,1,"frost return")
	for i in 5:expect(v._ability_icon(hero,i+1)==v.SpellArt.icon(1,i+1,0,0),"frost crest "+str(i))
	keyboard(KEY_T)
	keyboard(KEY_F9)
	body_check(hero,true,1,"wyvern from frost")
	a.leave()
	a.open()
	await process_frame
	pad(JOY_BUTTON_RIGHT_STICK)
	expect(a.crown.active and a.size_mode==10 and a.state=="battle","pad strait")
	a.leave()
	await process_frame
	expect(g.town and g.season.xp==0,"no XP on exit")
	print("ARENA_BOOK checks=",n," failures=",bad.size()," widest_caption=",max_note," chain=",max_chain," min_tip=",min_tip)
	g.end_session(0 if bad.is_empty() else 1)
