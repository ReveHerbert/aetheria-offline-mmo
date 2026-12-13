extends SceneTree
# Exercise the real finder and combat spell data with isolated free-flight profiles.
var g
var book
var failures:=[]
var checks:=0
var count:=0
var maximum:=Vector2.ZERO

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func key(code:int,logical:=0):
	for pressed in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=logical if logical else code
		k.physical_keycode=code
		k.pressed=pressed
		root.push_input(k,true)

func tap(button:int):
	for pressed in [true,false]:
		var b:=InputEventJoypadButton.new()
		b.device=33
		b.button_index=button
		b.pressed=pressed
		root.push_input(b,true)

func click(target:Control):
	var point:=target.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	root.push_input(motion,true)
	for pressed in [true,false]:
		var b:=InputEventMouseButton.new()
		b.position=point
		b.button_index=MOUSE_BUTTON_LEFT
		b.pressed=pressed
		root.push_input(b,true)

func wait_layout():
	for i in 4:await process_frame

func inspect(i:int,controller:=false):
	var strip=book._powers
	var card=strip._card
	var ctx:Dictionary=g.hud.fight_hud.spell_facts[i]
	var cell=g.hud.fight_hud.spells[i]
	var label:String=ctx.title
	var skill:Dictionary=g.schools.book(g.profile.school)[i]
	expect(strip._pinned==i and card.is_visible_in_tree(),"pin "+label)
	if not card.is_visible_in_tree():return
	expect(card.details.title==skill.title and card.details.title==label,"title "+label)
	expect(card.icon_texture==cell.art,"icon "+label)
	expect(card.details.focus==ctx.focus and card.details.effects==ctx.effects,"facts "+label)
	var prose:String=card.details.description
	var reader=strip._cells[i]
	expect(reader.accessibility_name==label+"  ["+card.details.binding+"]","announced key "+label)
	expect(prose in reader.accessibility_description and reader.accessibility_description==card.accessibility_description,"announced action "+label)
	if not controller:
		expect(prose==ctx.description,"keyboard facts "+label)
	else:
		var bindings:Array=g.harbor_pad.bindings()
		match label:
			"Starbolt","Dawn Ray":expect("Hold "+bindings[0]+" " in prose,"repeat "+label)
			"Dragonsong":expect("cursor" not in prose and "nearest" in prose,"aim "+label)
			"Thornfall","Icebreaker","Combustion":
				expect(bindings[1]+" or "+bindings[3] in prose,"primer "+label)
				if label=="Combustion":expect(bindings[0]+", " in prose,"kindle")
			"Night Parade":expect(bindings[2]+" or "+bindings[4] in prose,"empower")
			"Silver Current":expect("D-pad" in prose and "Auto" in prose,"cycle allies")
	expect(card.details.cost==ctx.cost and card.details.recharge==ctx.recharge,"cost "+label)
	expect(card.details.binding==(g.harbor_pad.bindings()[i] if controller else str(i+1)),"key "+label)
	expect(strip._cells[i].accessibility_name.contains(skill.title),"reader "+label)
	var window:Rect2=g.hud.modal.get_global_rect()
	var popup:Rect2=card.get_global_rect()
	maximum=maximum.max(popup.size)
	expect(window.encloses(popup),"outside "+str(popup))
	expect(not popup.intersects(book._hero.get_global_rect()),"cover "+label)
	expect(not popup.intersects(book._index_hint.get_global_rect()),"hint "+label)
	if g.profile.nacrewing:expect(not card.details.effects.is_empty(),"wing "+label)
	for b in [book._healer,book._damage,book._enter,book._tide_toggle]+book._paths:
		if b.is_visible_in_tree():expect(not b.get_global_rect().intersects(popup),"overlap "+b.name)
	for block in card.text_blocks:
		var extent:Vector2=block.paragraph.get_size()+block.origin
		expect(extent.y<=card.size.y and extent.x<=card.size.x,"overflow "+str(block.caption).left(20))
	count+=1

func validate(width:int):
	await wait_layout()
	var window:Rect2=g.hud.modal.get_global_rect()
	expect(root.get_visible_rect().encloses(window),"fit "+str(width)+" "+str(window))
	for b in book._arena_buttons+[book._close,book._powers,book._healer,book._damage,book._list,book._enter,book._hero]+book._paths:
		if b.is_visible_in_tree():expect(window.encloses(b.get_global_rect()),"outside "+b.name)
	expect(book._details.get_v_scroll_bar().max_value<=book._details.size.y+1.,"cropped "+str(book.selected_id)+" "+str(book._details.get_v_scroll_bar().max_value)+" in "+str(book._details.size.y))
	expect(book._kind.get_minimum_size().x+book._kind.position.x<book._hero.size.x,"XP "+str(book._kind.size.x))
	for i in 5:
		key(KEY_1+i)
		inspect(i)
	key(KEY_ESCAPE)
	expect(not book._powers._card.visible and g.hud.page=="finder","close card")
	key(KEY_2)
	key(KEY_ENTER)
	expect(g.town and g.hud.page=="finder" and not book._powers._card.visible,"no entry from pinned page")
	key(KEY_KP_3)
	inspect(2)
	key(KEY_KP_3)
	expect(not book._powers._card.visible,"toggle")
	var cell:Control=book._powers._cells[1]
	click(cell)
	inspect(1)
	click(book._powers._card)
	expect(not book._powers._card.visible,"click card")
	expect(g.town and g.hud.page=="finder" and not g.has_node("TableMatch"),"no click through")
	tap(JOY_BUTTON_Y)
	inspect(4,true)
	tap(JOY_BUTTON_X)
	inspect(0,true)
	# Rebind the same open page, including its body and reader, without casting.
	for sony in [true,false]:
		g.harbor_pad._sony=sony
		book._powers.scheme(true)
		inspect(0,true)
		for j in 5:
			book._powers.step(1)
			inspect((j+1)%5,true)
	var change:=InputEventMouseMotion.new()
	change.position=cell.get_global_rect().get_center()
	change.relative=Vector2(12.,3.)
	root.push_input(change,true)
	inspect(0)
	expect(not book._powers._pad_keys,"mouse restores numerical bindings")
	tap(JOY_BUTTON_B)
	expect(g.hud.page=="finder" and not book._powers._card.visible,"B returns to book")
	expect(g.town and not g.held_basic and g.mana==100. and g.season.xp==0,"no casts, no entry")
	expect(book._list.has_focus(),"keep focus")

func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	if g.riding:g.toggle_mount()
	for width in [1440,1080,1920]:
		root.size=Vector2i(width,810)
		await wait_layout()
		for n in 12:
			g.profile.focus=(n+width/360)%4
			if n<6:g.schools.choose(n)
			elif n<11:g.schools.choose_class(n-5)
			else:g.set_nacrewing(true,2)
			g.hud.fight_hud.refresh_tooltips()
			key(KEY_I)
			await wait_layout()
			book=g.hud.modal.find_child("ExpeditionJournal",true,false)
			if n==0:
				book.select_destination(6)
				book._boss_detail.button_pressed=true
				await wait_layout()
				var answer:Label=book._claw_brief
				if is_instance_valid(answer):
					for family in [1,2,0]:
						g.harbor_pad._sony=family==2
						book._show_controls(family!=0)
						var expected:String=g.harbor_pad.bindings()[5] if family!=0 else "6"
						expect("Mist Step ("+expected+")" in answer.text and book._boss_detail.button_pressed,"claw escape "+expected)
				else:expect(false,"missing Mourner response")
			book.select_destination(17 if n%2==0 else 0)
			if n%2==0:book._choose_grand()
			book._set_high_tide(true)
			await validate(width)
			var original:String=g.schools.title(g.profile.school)
			expect(book._rewards.text.contains(g.schools.book(g.profile.school)[1].title),"prism "+original)
			book._boss_detail.button_pressed=true
			key(KEY_2)
			key(KEY_F1+n%6)
			await wait_layout()
			expect(g.profile.school==6 and g.profile.healing_path==n%6,"role")
			inspect(1)
			expect(book._boss_detail.button_pressed,"retain first attack")
			book._boss_detail.button_pressed=false
			click(book._paths[(n+1)%6])
			await wait_layout()
			inspect(1)
			expect(g.profile.healing_path==(n+1)%6,"compare by click")
			key(KEY_ESCAPE)
			await validate(width)
			click(book._damage)
			await wait_layout()
			expect(g.schools.title(g.profile.school)==original,"return "+original)
			key(KEY_5)
			inspect(4)
			key(KEY_ESCAPE)
			key(KEY_ESCAPE)
			await wait_layout()
			expect(g.hud.page=="","close journal")
			if g.profile.nacrewing:g.set_nacrewing(false,2)
	print("GRIMOIRE checks=",checks," cards=",count," size=",maximum," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
