extends SceneTree

# Compare against the expedition rules before the preview was added.
# Integrate the equipment screen, live bonuses and input routing in a
# throwaway profile. No inventory or input is read from the desktop game.
class Fixture extends "res://code/realm.gd":
	var deny:=false
	var attempts:=0
	func test_game():pass
	func save()->Error:
		attempts+=1
		if deny:return ERR_CANT_CREATE
		return super.save()
var g
var book
var failures:=[]
var checks:=0
var s
var variants:=0
var views:=0
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--qa"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)
func settle():
	for i in 4:await process_frame
func key(k:Key):
	for pressed in [true,false]:
		var e:=InputEventKey.new()
		e.pressed=pressed
		e.keycode=k
		e.physical_keycode=k
		root.push_input(e,true)
func pad(k:JoyButton):
	for pressed in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=33
		e.button_index=k
		e.pressed=pressed
		root.push_input(e,true)
func stick(axis:JoyAxis,n:float):
	var motion:=InputEventJoypadMotion.new()
	motion.device=33
	motion.axis=axis
	motion.axis_value=n
	root.push_input(motion,true)
func click(c:Control,button:=MOUSE_BUTTON_LEFT,twice:=false):
	var p:=c.get_global_rect().get_center()
	var m:=InputEventMouseMotion.new()
	m.position=p
	m.relative=Vector2.ONE*15.
	root.push_input(m,true)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.pressed=pressed
		e.button_index=button
		e.position=p
		e.global_position=p
		e.double_click=twice and pressed
		root.push_input(e,true)

func reference(mask:int)->Vector4i:
	var bonus:=Vector4i(g.Balance.WIZARD,0,0,0)
	var base:=[Vector4i(100,0,0,0),Vector4i(0,0,0,5),Vector4i(0,6,0,0),Vector4i(0,0,10,0),
		Vector4i(300,0,0,0),Vector4i(0,8,8,0),Vector4i(120,0,0,0),Vector4i(240,0,0,0),Vector4i(0,12,0,0)]
	for slot in 9:
		if mask&(1<<slot):
			bonus+=base[slot]
			bonus+=Vector4i(s.moons.ARMOUR[slot],s.moons.POWER[slot],s.moons.HEALS[slot],0)*s.moons.tier(slot)
	if mask==511:bonus+=Vector4i(100,5,5,0)*floori(s.moons.best/30.)
	return bonus
func fits(line:Label):
	var key:String=line.name
	if line.autowrap_mode!=TextServer.AUTOWRAP_OFF:
		expect(line.get_line_count()<=line.get_visible_line_count(),"height "+key+" "+str(line.get_theme_font_size("font_size")))
	else:
		var width:=line.get_theme_font("font").get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,line.get_theme_font_size("font_size")).x
		expect(width<=line.size.x+.5,"width "+key)
func check_stats():
	var mask:int=s.equipped
	var old:=reference(mask)
	var compare:=reference(mask^(1<<book.selected))
	for i in 4:
		var actual:String=book.stat_values[i].text
		var shown:=str(old[i]) if i==0 else "+%d%%"%old[i]
		var projected:=str(compare[i]) if i==0 else "+%d%%"%compare[i]
		expect(actual.begins_with(shown),"current value "+str(i))
		if old[i]==compare[i]:expect(actual==shown,"unchanged "+str(i))
		else:expect("→" in actual and actual.ends_with(projected),"updated "+str(i))
		fits(book.stat_values[i])
		fits(book.stat_names[i])
	for line in [book.title,book.header,book.effect,book.story,book.status,book.seal_note,book.get_node("Spin"),book.get_node("Rules"),book.get_node("Where")]:
		fits(line)
	expect(not book.status.get_rect().intersects(book.seal_note.get_rect()),"status overlap")
	expect(not book.seal_note.get_rect().intersects(book.action.get_rect()),"action overlap")
	views+=1

func matrix():
	var profiles:=[]
	for i in 6:
		profiles.append([i,0,0,false])
		profiles.append([6,i,0,false])
	for i in range(1,6):profiles.append([g.schools.ASPECT_SCHOOLS[i],0,i,false])
	profiles.append([1,0,0,true])
	for profile in profiles:
		g.profile.school=profile[0]
		g.profile.healing_path=profile[1]
		g.profile.aspect=profile[2]
		g.profile.nacrewing=profile[3]
		await process_frame
		await process_frame
		expect(book.get_node("School").text.begins_with(g.schools.title(profile[0]).to_upper()),"active title "+str(profile))
		for id in 9:
			book._choose(id)
			check_stats()
			book._toggle_forms()
			var equipped:int=s.variant(id)
			for k in 8:
				book._preview(k)
				var power:String=s.legendary_text(id,k)
				expect(power==book.form_power.text,"legendary text")
				expect(power in book.apply_form.accessibility_description,"reader")
				var current:String=s.legendary_text(id)
				if k!=equipped and not current.is_empty():
					expect(current in book.prior_power.text,"active power")
				expect(book.apply_form.disabled==(equipped==k),"apply button")
				for line in [book.form_title,book.form_base,book.form_status,book.prior_power,book.form_power,book.choices[k].get_node("Name")]:fits(line)
				variants+=1
			book._toggle_forms()
			if id==4:await process_frame
	expect(variants==1296,"all legendary forms")

func check_lens():
	var doll=book.wizard
	doll.reset_view()
	var aim:Vector2=Vector2(.23,.27)*doll.size
	var pixels:=Vector2(doll._view.size)
	var spot:Vector3=doll._lens.project_position(aim/doll.size*pixels,6.98)
	for i in 4:doll.magnify(1.2,aim)
	var pixel:Vector2=doll._lens.unproject_position(spot)
	expect((pixel-aim/doll.size*pixels).length()<.01,"portrait cursor anchor")
	var pos:Vector2=doll._centre
	var saved:float=doll._zoom
	for i in 20:doll.magnify(1.2,aim)
	expect(is_equal_approx(doll._zoom,3.5),"zoom upper bound")
	for i in 25:doll.magnify(1./1.2,aim)
	expect(doll._zoom==1. and doll._centre.is_zero_approx(),"zoom lower bound")
	expect(pos.length()>0. and saved>2.,"centred lens")
	click(doll,MOUSE_BUTTON_WHEEL_UP)
	expect(doll._zoom>1.,"wheel")
	click(doll,MOUSE_BUTTON_LEFT,true)
	expect(doll._zoom==1.,"mouse reset")
	var distance:float=g.world.distance
	stick(JOY_AXIS_RIGHT_X,.85)
	stick(JOY_AXIS_RIGHT_Y,1.)
	book._process(.05)
	expect(doll._zoom>1. and doll._angle!=doll.INITIAL,"stick lens "+str(root.size))
	expect(g.world.distance==distance,"no camera zoom from portrait")
	stick(JOY_AXIS_RIGHT_X,0.)
	stick(JOY_AXIS_RIGHT_Y,0.)
	pad(JOY_BUTTON_RIGHT_STICK)
	expect(doll._zoom==1. and doll._angle==doll.INITIAL,"stick reset")

func _start():
	g=Fixture.new()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	g.save_path=OS.get_environment("APPDATA").path_join("gear.cfg")
	g.profile.school=1
	g.profile.aspect=0
	g.profile.nacrewing=false
	s=g.season
	g.hud.open("equipment")
	await settle()
	book=g.hud.modal.find_child("Moonwake",true,false)
	book._choose(2)
	book._toggle_forms()
	for mode in [1,2,0]:
		g.profile.aspect=int(mode==1)
		g.profile.nacrewing=mode==2
		await settle()
		print("SPECIALTY ",g.schools.title(1)," shown=",book.get_node("School").text," form=",book.form_power.text)
		expect(book.get_node("School").text.begins_with(g.schools.title(1).to_upper()),"school "+str(mode))
		expect(book.form_power.text==s.legendary_text(2,0),"power "+str(mode))

	book._toggle_forms()
	var writes:int=g.attempts
	for rank in [0,1,6,28,29,30,31,59,61,90,120,150,178,180]:
		s.moons.best=rank
		for mask in 512:expect(s.expedition_stats(mask)==reference(mask),"mask "+str(rank))
	expect(writes==g.attempts and s.equipped==0,"no side effects on inspection")
	s.moons.best=0
	s._sync()
	for width in [1080,1440,1920]:
		root.size=Vector2i(width,810)
		await settle()
		expect(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(book.get_global_rect()),"bounds "+str(width))
		check_lens()
		for slot in s.ORDER:
			book._choose(slot)
			check_stats()
			expect(book.action.disabled and "XP" in book.status.text,"sealed chest")
			book._toggle_forms()
			expect(book.apply_form.disabled and "XP" in book.form_status.text,"locked legendary")
			book._guide()
			book._guide()
			expect(book.panel==book.FORMS and book.form_power.text==s.legendary_text(slot,0),"guide return")
			book._toggle_forms()
	expect(writes==g.attempts,"no browsing saves")
	var distance:float=g.world.distance
	stick(JOY_AXIS_RIGHT_X,.8)
	stick(JOY_AXIS_RIGHT_Y,-.7)
	pad(JOY_BUTTON_B)
	await settle()
	g.harbor_pad.steer(g,.1)
	expect(g.hud.page=="" and g.world.distance==distance,"held stick neutral when leaving")
	stick(JOY_AXIS_RIGHT_X,0.)
	stick(JOY_AXIS_RIGHT_Y,0.)
	s.award(135000)
	for id in 9:
		expect(s.open_chest(id),"open")
		expect(s.attune(id,id%8),"attune")
	expect(s.equipped==511 and g.armour==7320,"full outfit")
	g.hud.open("equipment")
	await settle()
	book=g.hud.modal.find_child("Moonwake",true,false)
	writes=g.attempts
	var saved:Dictionary=g.profile.season.duplicate(true)
	await matrix()
	expect(saved==g.profile.season and g.attempts==writes,"pure comparisons")
	root.size=Vector2i(1440,810)
	await settle()
	click(book.gear[5])
	await settle()
	expect(book.selected==5 and "Lose" in book.seal_note.text,"remove crown")
	expect("7320" in book.stat_values[0].text and "6720" in book.stat_values[0].text,"armour seal")
	expect("164%" in book.stat_values[1].text and "96%" in book.stat_values[1].text,"power seal")
	expect("144%" in book.stat_values[2].text and "70%" in book.stat_values[2].text,"healing seal")
	g.deny=true
	click(book.action)
	expect("Try again" in book.status.text and g.profile.season==saved and g.armour==7320,"save refused")
	g.deny=false
	click(book.action)
	expect(g.armour==6720 and not s.wearing(5) and "Gain" in book.seal_note.text,"remove accepted")
	check_stats()
	var actual:int=s.equipped
	pad(JOY_BUTTON_X)
	expect(book.wizard.preview_set and "7320" in book.get_node("Rules").text and "+164%" in book.get_node("Rules").text,"full outfit estimate")
	expect(s.equipped==actual and g.armour==6720,"preview pure")
	pad(JOY_BUTTON_X)
	expect(not book.wizard.preview_set,"return to gear")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	expect(book.selected==s.ORDER.front() and book.gear[0].has_focus(),"wrap slots")
	pad(JOY_BUTTON_Y)
	expect(book.panel==book.FORMS and book.choices[0].has_focus(),"controller forms")
	pad(JOY_BUTTON_LEFT_SHOULDER)
	expect(book.selected==5 and book.choices[5].has_focus(),"switch forms")
	expect("600 armour" in book.prior_power.text and "68% spell power" in book.prior_power.text and "74% healing" in book.prior_power.text,"legendary gain includes seals")
	await settle()
	click(book.choices[3])
	expect(not book._pad and book.chosen==3,"switch to mouse")
	g.deny=true
	click(book.apply_form)
	expect("Try again" in book.form_status.text and not s.wearing(5) and s.variant(5)==5,"attune refused")
	g.deny=false
	click(book.apply_form)
	expect(s.wearing(5) and s.variant(5)==3 and g.armour==7320,"attune retry")
	pad(JOY_BUTTON_Y)
	expect(book.panel==book.DETAILS and book.form_button.has_focus(),"controller back")
	key(KEY_J)
	await settle()
	expect(g.hud.page=="","close keyboard")
	g.load_profile()
	s.setup(g)
	expect(s.wearing(5) and s.variant(5)==3 and g.armour==7320 and s.xp==135000,"reload")
	print("GEAR checks=",checks," sheets=",views," forms=",variants," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
