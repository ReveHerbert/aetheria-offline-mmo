extends Control

const Item=preload("res://code/season_icon.gd")
const Portrait=preload("res://code/season_wizard.gd")
const LegendaryIcon=preload("res://code/legendary_icons.gd")
const GOLD:=Color("#e6cb94")
const SEA:=Color("#8ce5cf")
const PEARL:=Color("#f2e9d8")
const GREY:=Color("#b2c7ca")
const LINE:=Color("#36565d")
const INK:=Color("#0c1a21")
const SLOTS:=[5,4,7,6,1,3,2,0,8]
enum { DETAILS, FORMS, GUIDE, TRACK }
var track:Button
var chapters:Array[Control]=[]
var chapter:=0
var panel:=DETAILS
var _previous_panel:=DETAILS
var form_button:Button
var choices:Array[Button]=[]
var forms:Array[Control]=[]
var form_title:Label
var form_base:Label
var form_power:Label
var form_status:Label
var apply_form:Button
var restore_base:Button
var chosen:=0
var large_icon:Control
var h
var g
var s
var selected:=0
var wizard:Control
var gear:Dictionary={}
var path:Dictionary={}
var header:Label
var status:Label
var title:Label
var story:Label
var type_text:Label
var effect:Label
var totals:Label
var progress:Label
var item:Control
var action:Button
var fitting:Button
var activities:Button
var itinerary:Array[Control]=[]
var details:Array[Control]=[]
var _shine:Tween
var _school:=-1
var _healing_path:=-1

func _at(child:Control,x:float,y:float,w:float,height:float)->void:
	add_child(child)
	child.position=Vector2(x,y)
	child.size=Vector2(w,height)

func _label(key:String,caption:String,x:int,y:int,w:int,height:int,pt:int,ink:Color,head:=false,align:=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var t:Label=h.label(caption,pt,head,ink)
	t.name=key
	_at(t,x,y,w,height)
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	t.horizontal_alignment=align
	t.clip_text=true
	return t

func _button(key:String,caption:String,callable:Callable,x:float,y:float,w:float,height:float)->Button:
	var b:Button=h.button(caption,callable)
	b.name=key
	b.alignment=HORIZONTAL_ALIGNMENT_CENTER
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",17)
	if height<43.:
		for state in ["normal","hover","pressed","disabled","focus"]:
			var compact:StyleBox=b.get_theme_stylebox(state).duplicate()
			compact.set_content_margin_all(5.)
			b.add_theme_stylebox_override(state,compact)
	_at(b,x,y,w,height)
	return b

func _icon(parent:Control,edge:float)->Control:
	var art:=Item.new()
	art.name="Artwork"
	parent.add_child(art)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art.position=(parent.size-Vector2.ONE*edge)*.5
	art.size=Vector2.ONE*edge
	return art

func setup(hud)->void:
	h=hud
	g=h.game
	s=g.season
	name="Moonwake"
	size_flags_vertical=SIZE_EXPAND_FILL
	size_flags_horizontal=SIZE_EXPAND_FILL
	custom_minimum_size=Vector2(976,644)
	selected=s.next_reward()
	var hero:=str(g.profile.hero_name)
	var pt:=29
	while pt>17 and h.letters.get_string_size(hero,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>445.:
		pt-=1
	_label("Wizard",hero,16,1,447,43,pt,PEARL,true)
	_label("School","",19,45,248,22,15,SEA)
	_label("Focus",g.FOCI[g.profile.focus],278,44,185,24,17,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
	fitting=_button("TrySet","Try full set",_try_set,479,13,153,44)
	fitting.tooltip_text="See all nine pieces on your wizard. Your gear and stats stay the same."
	_button("ArcaneFoci","Arcane Foci",func():h.open("focuses"),644,13,158,44)
	_button("CloseGear","Close    Esc",h.close,814,13,149,44)
	wizard=Portrait.new()
	wizard.name="WizardModel"
	_at(wizard,87,74,270,365)
	wizard.setup(g)
	for i in SLOTS.size():
		var id:int=SLOTS[i]
		var x:=10. if i<5 else 360.
		var y:=79.+72.*i if i<5 else 100.+82.*(i-5)
		var b:=_button("Gear%d"%id,"",_choose.bind(id),x,y,64,64)
		_icon(b,57.)
		gear[id]=b
	_label("Spin","Drag to turn your wizard",81,435,274,21,15,GREY,false,HORIZONTAL_ALIGNMENT_CENTER)
	header=_label("Stats","",471,81,294,26,16,GOLD)
	form_button=_button("Legendaries","Legendaries",_toggle_forms,778,76,181,38)
	form_button.add_theme_color_override("font_color",s.COLORS[1])
	totals=_label("Bonuses","",471,115,492,29,20,PEARL)
	item=Item.new()
	_at(item,462,155,102,102)
	large_icon=LegendaryIcon.new()
	large_icon.name="LegendaryItem"
	_at(large_icon,462,155,102,102)
	type_text=_label("Slot","",578,162,377,24,17,GREY)
	title=_label("ItemName","",578,188,383,43,26,PEARL,true)
	effect=_label("Effect","",578,231,381,27,19,SEA)
	story=_label("Story","",473,265,481,68,18,GREY)
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status=_label("Status","",473,338,475,29,17,GOLD)
	action=_button("Claim","",_activate,473,377,476,47)
	_label("Where","Equipment bonuses apply to dungeons and raids.",473,429,481,26,15,GREY)
	_label("SeasonTitle","Moonwake",14,473,177,40,22,PEARL,true)
	s.moons.refresh(int(Time.get_unix_time_from_system()))
	chapter=mini(5,floori(s.moons.rank/30.))
	track=_button("Almanac","",_track,195,472,235,43)
	track.add_theme_color_override("font_color",SEA)
	activities=_button("SeasonGuide","Ways to earn XP",_guide,444,472,182,43)
	activities.tooltip_text="See victory rewards and track your first discoveries."
	details.assign([header,totals,item,type_text,title,effect,story,status,action,get_node("Where")])
	progress=_label("SeasonXP","",630,476,331,36,19,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in s.ORDER.size():
		var id:int=s.ORDER[i]
		var x:float=22.+i*108.
		var b:=_button("Chest%d"%id,"",_choose.bind(id),x,522,70,65)
		_icon(b,59.)
		path[id]=b
		_label("Level%d"%id,str(s.target(id)),int(x-8.),589,86,24,16,GREY,false,HORIZONTAL_ALIGNMENT_CENTER)
	_label("Rules","Earn XP in dungeons, raids, arenas and the world." + ("   Free Flight progress is temporary." if g.free_flight else "   Your XP unlocks both chests and mounts."),9,615,960,27,16,SEA,false,HORIZONTAL_ALIGNMENT_CENTER)
	_show_panel(DETAILS)
	_refresh()
	path[selected].grab_focus()

func _process(_dt:float)->void:
	if not is_visible_in_tree() or not is_instance_valid(g):return
	if _school!=g.profile.school or _healing_path!=g.profile.healing_path:
		wizard.refresh()
		_refresh()

func _choose(id:int)->void:
	if panel in [GUIDE,TRACK]:_show_panel(_previous_panel)
	selected=id
	chosen=maxi(0,s.variant(id))
	_refresh()

func _track()->void:
	if chapters.is_empty():
		chapters.append(_label("SeasonNumber","",470,78,484,36,23,PEARL,true))
		chapters.append(_label("SeasonDate","",471,115,480,26,17,GOLD))
		for i in 6:
			var b:=_button("Phase%d"%i,"",_chapter.bind(i),471,157+39*i,480,35)
			b.alignment=HORIZONTAL_ALIGNMENT_LEFT
			chapters.append(b)
		chapters.append(_label("NextRank","",471,393,480,26,17,SEA))
		chapters.append(_label("Seal","Nine pieces worn  ·  Each chapter adds 100 armour, 5% power & healing",471,423,484,30,15,PEARL))
	if panel==TRACK:
		_show_panel(_previous_panel)
	else:
		if panel!=GUIDE:_previous_panel=panel
		_show_panel(TRACK)
	_refresh()

func _chapter(index:int)->void:
	chapter=index
	_refresh()

func _refresh_track()->void:
	var m=s.moons
	track.text="Back to gear" if panel==TRACK else "Six Moons    ·    Rank %d / 180"%m.rank
	track.tooltip_text="Follow six months of permanent upgrades for your gear. Earn 10 XP per enemy plus activity bonuses."
	get_node("SeasonTitle").text=m.NAMES[chapter] if panel==TRACK else "Moonwake"
	get_node("Rules").text=("Select an item for details. Upgrades stay on your gear after the season ends." if panel==TRACK else "+10 XP per enemy   ·   Bonus XP for completed activities.  ")+("   Free Flight progress is temporary." if g.free_flight else "")
	if panel!=TRACK:return
	_fit(get_node("SeasonNumber"),"Six Moons    /    Rank %d of 180"%m.rank,23)
	var period:String=("Until "+Time.get_datetime_string_from_unix_time(m.finish,true).substr(0,16)+" UTC") if m.finish>0 else "Six months from your first XP"
	_fit(get_node("SeasonDate"),"%s   ·   %d XP this season"%[period,m.points],17)
	for i in 6:
		var b:Button=get_node("Phase%d"%i)
		var count:int=clampi(m.rank-i*30,0,30)
		b.text="   %s    ·    %d – %d"%[m.NAMES[i],i*30+1,i*30+30]
		b.tooltip_text="%d / 30 ranks    ·    %d XP per rank"%[count,m.FEES[i]]
		b.accessibility_description=b.tooltip_text
		b.add_theme_stylebox_override("normal",h.style(Color("173b3f") if i==chapter else Color("101e23"),GOLD if i==chapter else LINE))
		if not b.has_meta("pips"):
			b.set_meta("pips",true)
			b.draw.connect(_marks.bind(b,i))
		b.queue_redraw()
	var next:String="All six seals earned. Your equipment keeps its power." if m.rank==180 else "%d XP to rank %d    ·    Best rank %d"%[m.threshold(m.rank+1)-m.points,m.rank+1,m.best]
	_fit(get_node("NextRank"),next,17)
	for i in 9:
		var slot:int=m.ORDER[i]
		var need:int=chapter*30+m.SEALS[i]
		var ready:bool=m.best>=need
		var b:Button=path[slot]
		b.get_node("Artwork").configure(s.ICONS[slot],not ready)
		var level:Label=get_node("Level%d"%slot)
		level.text="Rank %d"%need
		level.add_theme_color_override("font_color",SEA if ready else GREY)
		b.tooltip_text="%s   ·   %s %s\nRank %d    /    %d XP\n%s\n%s"%[s.NAMES[slot],m.NAMES[chapter],s.SLOTS[slot],need,m.threshold(need),m.bonus(slot,chapter+1),"Earned permanently" if ready else "Equip the item to use this upgrade once earned."]
		b.accessibility_name=b.tooltip_text

func _marks(b:Button,i:int)->void:
	var count:int=clampi(s.moons.rank-i*30,0,30)
	for j in 30:
		var x:=245.+j*7.4
		var seal:bool=(j+1) in s.moons.SEALS or j==29
		var c:Color=(GOLD if seal else SEA) if j<count else (Color("967855") if seal else LINE)
		b.draw_rect(Rect2(x,10. if seal else 13.,4.,15. if seal else 9.),c)

func _guide()->void:
	if itinerary.is_empty():_build_guide()
	if panel==GUIDE:
		_show_panel(_previous_panel)
	else:
		if panel!=TRACK:_previous_panel=panel
		_show_panel(GUIDE)
	_refresh()

func _show_panel(mode:int)->void:
	panel=mode
	for node in details:node.visible=panel==DETAILS
	for node in forms:node.visible=panel==FORMS
	for node in itinerary:node.visible=panel==GUIDE
	for node in chapters:node.visible=panel==TRACK
	_show_icon()
	if panel==FORMS:_refresh_forms()
	form_button.visible=panel not in [GUIDE,TRACK]
	form_button.text="Item details" if panel==FORMS else "Legendaries"
	form_button.tooltip_text="Return to the selected item." if panel==FORMS else "Compare eight legendary forms for this slot."
	activities.text=("Legendaries" if _previous_panel==FORMS else "Item details") if panel==GUIDE else "Ways to earn XP"
	activities.tooltip_text="Return to the selected item." if panel==GUIDE else "See victory rewards and track your first discoveries."
	queue_redraw()

func _show_icon()->void:
	var special:bool=s.variant(selected)>=0
	item.visible=panel==DETAILS and not special
	large_icon.visible=panel==DETAILS and special

func _fit(line:Label,text:String,points:int)->void:
	var font:=line.get_theme_font("font")
	while points>13 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>line.size.x-1.:
		points-=1
	line.add_theme_font_size_override("font_size",points)
	line.text=text

func _power(line:Label,text:String)->void:
	line.text=text
	line.add_theme_font_size_override("font_size",18)
	for points in [17,16,15]:
		if line.get_line_count()<=2 or line.get_line_count()<=line.get_visible_line_count():break
		line.add_theme_font_size_override("font_size",points)

func _toggle_forms()->void:
	if panel==FORMS:
		_show_panel(DETAILS)
		return
	if forms.is_empty():_build_forms()
	chosen=maxi(0,s.variant(selected))
	_show_panel(FORMS)
	choices[chosen].grab_focus()

func _build_forms()->void:
	form_title=_label("LegendarySlot","",471,81,300,26,16,s.COLORS[1])
	form_base=_label("BaseStats","",471,115,488,29,18,PEARL)
	forms.assign([form_title,form_base])
	for index in 8:
		var b:=_button("Form%d"%index,"",_select_form.bind(index),469+248*(index%2),155+44*(index/2),242,40)
		forms.append(b)
		choices.append(b)
		var art:Control=LegendaryIcon.new()
		art.name="Seal"
		b.add_child(art)
		art.position=Vector2(4,2)
		art.size=Vector2(36,36)
		var caption:Label=h.label("",17,false,PEARL)
		caption.name="Name"
		b.add_child(caption)
		caption.position=Vector2(45,0)
		caption.size=Vector2(192,40)
		caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		caption.clip_text=true
		b.focus_entered.connect(_select_form.bind(index))
	form_power=_label("LegendaryPower","",471,329,488,60,17,s.COLORS[1])
	form_power.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	form_power.mouse_filter=MOUSE_FILTER_PASS
	form_status=_label("LegendaryStatus","",471,389,488,24,16,SEA)
	apply_form=_button("EquipForm","Equip legendary",_attune.bind(false),469,415,242,40)
	restore_base=_button("RestoreBase","Restore base",_attune.bind(true),717,415,242,40)
	forms.append_array([form_power,form_status,apply_form,restore_base])
	for i in 8:
		var b:=choices[i]
		if i%2:b.focus_neighbor_left=b.get_path_to(choices[i-1])
		b.focus_neighbor_right=b.get_path_to(choices[i+1] if i%2==0 else choices[i])
		b.focus_neighbor_top=b.get_path_to(form_button if i<2 else choices[i-2])
		if i<6:b.focus_neighbor_bottom=b.get_path_to(choices[i+2])

func _select_form(index:int)->void:
	if chosen!=index:_preview(index)

func _refresh_forms()->void:
	var locked:bool=not s.owned(selected)
	form_title.text="LEGENDARY    /    "+s.SLOTS[selected].to_upper()
	_fit(form_base,"%s   ·   %s"%[s.NAMES[selected],s.moons.effect(selected,s.EFFECTS[selected])],18)
	for i in 8:
		var b:=choices[i]
		var caption:String=s.legendary_name(selected,i)
		var power:String=s.legendary_text(selected,i)
		_fit(b.get_node("Name"),caption,17)
		b.get_node("Seal").configure(selected,i,locked)
		b.tooltip_text="%s\n%s\n%s"%[caption,s.moons.effect(selected,s.EFFECTS[selected]),power]
		b.accessibility_name=caption
		b.accessibility_description=s.moons.effect(selected,s.EFFECTS[selected])+". "+power
		if i%2==0:b.focus_neighbor_left=b.get_path_to(gear[selected])
	_preview(chosen)

func _item_name(id:int)->String:
	var index:int=s.variant(id)
	return s.legendary_name(id,index) if index>=0 else s.NAMES[id]

func _preview(index:int)->void:
	chosen=index
	var current:int=s.variant(selected)
	var owned:bool=s.owned(selected)
	var worn:bool=s.wearing(selected)
	var orange:Color=s.COLORS[1]
	for i in 8:
		var b:=choices[i]
		var color:=orange if i==chosen else SEA if i==current else LINE
		var bg:=Color("#39281e") if i==chosen else Color("#102329")
		var style:StyleBoxFlat=h.style(bg,color)
		style.set_border_width_all(2 if i==chosen else 1)
		style.set_corner_radius_all(4)
		b.add_theme_stylebox_override("normal",style)
		b.add_theme_stylebox_override("hover",h.style(bg.lightened(.11),orange))
		b.get_node("Name").add_theme_color_override("font_color",orange if i==chosen else SEA if i==current else PEARL)
	var power:String=s.legendary_text(selected,chosen)
	_power(form_power,power)
	form_power.tooltip_text=choices[chosen].tooltip_text
	var state:String=("Equipped" if worn else "In collection")+"   ·   "+_item_name(selected)
	if not owned:
		state="Open this chest in Item details to equip a legendary." if s.unlocked(selected) else "Unlock this chest at %d seasonal XP."%s.target(selected)
	_fit(form_status,state,16)
	form_status.add_theme_color_override("font_color",SEA if owned else GOLD)
	apply_form.text="Equipped" if worn and current==chosen else "Replace legendary" if worn and current>=0 else "Equip legendary"
	apply_form.disabled=not owned or (worn and current==chosen)
	apply_form.tooltip_text=choices[chosen].tooltip_text
	apply_form.accessibility_description=choices[chosen].tooltip_text.replace("\n","   ")
	restore_base.disabled=not owned or current<0
	restore_base.tooltip_text="%s\n%s\n%s"%[s.NAMES[selected],s.moons.effect(selected,s.EFFECTS[selected]),s.FLAVOUR[selected]]
	restore_base.accessibility_description=restore_base.tooltip_text.replace("\n","   ")
	# Browse with the arrows. Tab moves directly from a preview to an action.
	var next:=apply_form if not apply_form.disabled else restore_base if not restore_base.disabled else form_button
	choices[chosen].focus_next=choices[chosen].get_path_to(next)
	choices[6].focus_neighbor_bottom=choices[6].get_path_to(next)
	choices[7].focus_neighbor_bottom=choices[7].get_path_to(next if restore_base.disabled else restore_base)
	apply_form.focus_previous=apply_form.get_path_to(choices[chosen])
	apply_form.focus_next=apply_form.get_path_to(form_button if restore_base.disabled else restore_base)
	restore_base.focus_previous=restore_base.get_path_to(choices[chosen] if apply_form.disabled else apply_form)
	restore_base.focus_next=restore_base.get_path_to(form_button)

func _attune(base:bool)->void:
	if panel!=FORMS or not s.owned(selected):return
	if not s.attune(selected,-1 if base else chosen):
		form_status.text="Could not save your change. Try again."
		form_status.add_theme_color_override("font_color",GOLD)
		return
	if wizard.preview_set:_try_set()
	else:wizard.refresh()
	_refresh()
	choices[chosen].grab_focus()

func _row(y:int,caption:String,reward:String,done:int=-1,total:int=0)->void:
	var key:="Journey%d"%y
	var color:=SEA if done==total else GREY
	var entry:=_label(key,caption,470,y,278,25,16,PEARL)
	itinerary.append(entry)
	if done>=0:
		itinerary.append(_label(key+"Progress","%d / %d"%[done,total],751,y,65,25,16,color,false,HORIZONTAL_ALIGNMENT_RIGHT))
	itinerary.append(_label(key+"XP",reward,820 if done>=0 else 750,y,135 if done>=0 else 205,25,16,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT))

func _build_guide()->void:
	var found:Dictionary=g.profile.discoveries
	var places:=0
	var books:=0
	var seals:=0
	var swaps:=0
	var gifts:=0
	for id in range(1,g.gates.NAMES.size()):places+=int(found.has("place%d"%id))
	for id in 3:books+=int(found.has("volume%d"%id))
	for level in g.journey.book.progress:seals+=level
	for guest in g.NAMES:
		swaps+=int(found.has("swap/"+guest))
		gifts+=int(found.has("gift/"+guest))
	itinerary.append(_label("Victories","VICTORIES",470,78,211,24,16,SEA))
	itinerary.append(_label("Difficulty","Standard   /   High Tide",704,78,251,24,16,GREY,false,HORIZONTAL_ALIGNMENT_RIGHT))
	_row(104,"Dungeon","%d   /   %d XP"%[s.expedition_xp(0,false),s.expedition_xp(0,true)])
	_row(130,"Raid","%d   /   %d XP"%[s.expedition_xp(10,false),s.expedition_xp(10,true)])
	_row(156,"Arena   ·   2v2, 3v3, 5v5, 2v2v2","%d XP"%s.VICTORY_XP)
	itinerary.append(_label("Defeat","Defeat or draw   +%d XP    ·    Leave early to keep only kill XP."%s.FINISH_XP,470,184,488,24,15,GREY))
	itinerary.append(_label("Discoveries","FIRST DISCOVERIES",470,216,253,26,16,SEA))
	itinerary.append(_label("Completed","Found",736,216,80,26,15,GREY,false,HORIZONTAL_ALIGNMENT_RIGHT))
	itinerary.append(_label("Reward","XP each",838,216,117,26,15,GREY,false,HORIZONTAL_ALIGNMENT_RIGHT))
	_row(244,"Places beyond the court","+15",places,g.gates.NAMES.size()-1)
	_row(273,"World seals","+30 / 30 / 90",seals,18)
	_row(302,"Fly above the lake centre","+75",int(found.has("lake")),1)
	_row(331,"Library manuscripts","+15",books,3)
	_row(360,"Orrery lesson","+75",int(found.has("orrery")),1)
	_row(389,"Keepsake trades","+15",swaps,g.NAMES.size())
	_row(418,"Return a familiar gift","+30",gifts,g.NAMES.size())
	itinerary.append(_label("WavesXP","Endless Tide    ·    20 XP to start, +5 each wave, +40 every third",470,443,488,24,15,SEA))
	for node in itinerary:node.hide()

func _try_set()->void:
	wizard.preview_set=not wizard.preview_set
	wizard.refresh()
	fitting.text="Show my gear" if wizard.preview_set else "Try full set"
	get_node("Spin").text="Full set preview    ·    Drag to turn" if wizard.preview_set else "Drag to turn your wizard"

func _tint_slot(b:Button,id:int,chest:bool,power:String)->void:
	var earned:bool=s.unlocked(id)
	var owned:bool=s.owned(id)
	var worn:bool=s.wearing(id)
	var index:int=s.variant(id)
	var tier:int=1 if index>=0 else s.TIERS[id]
	var glow:Color=s.COLORS[tier]
	var bright:=owned if not chest else earned
	var edge:=glow if bright else LINE
	var fill:=Color("#102329").lerp(glow,.14 if bright else .0)
	var style:StyleBoxFlat=h.style(fill,GOLD if selected==id else edge)
	style.set_border_width_all(2 if selected==id or (worn and not chest) else 1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(0)
	b.add_theme_stylebox_override("normal",style)
	b.add_theme_stylebox_override("hover",h.style(fill.lightened(.10),glow))
	var tip:="%s   ·   %s\n%s"%[_item_name(id),s.RARITY[tier],s.moons.effect(id,s.EFFECTS[id])]
	if not power.is_empty():tip+="\n"+power
	tip+="\n"+("Equipped" if worn else "In collection" if owned else "Open chest" if earned else "%d XP required"%s.target(id))
	b.accessibility_name=tip.replace("\n","   ")
	b.accessibility_description=s.FLAVOUR[id]
	b.tooltip_text=tip+"\n\n"+s.FLAVOUR[id]
	var art:=b.get_node("Artwork")
	var seal:=b.get_node_or_null("LegendaryArt")
	art.visible=chest or index<0
	if art.visible:
		art.configure((7 if owned else 6) if chest else s.ICONS[id],not bright)
		if seal:seal.hide()
	else:
		if not seal:
			seal=LegendaryIcon.new()
			seal.name="LegendaryArt"
			b.add_child(seal)
			seal.position=art.position
			seal.size=art.size
		seal.show()
		seal.configure(id,index,not bright)

func _refresh()->void:
	_school=g.profile.school
	_healing_path=g.profile.healing_path
	var school:String=g.schools.title(_school).to_upper()
	if _school==g.schools.HEALER and _healing_path>0:school+=" HEALER"
	_fit(get_node("School"),school+"     /     LEVEL 80",15)
	var id:=selected
	var index:int=s.variant(id)
	var grade:int=1 if index>=0 else s.TIERS[id]
	var tint:Color=s.COLORS[grade]
	var worn:bool=s.wearing(id)
	var owned:bool=s.owned(id)
	var unlocked:bool=s.unlocked(id)
	header.text="EXPEDITION GEAR"
	totals.text="%d armour    ·    +%d%% power    ·    +%d%% healing"%[roundi(g.armour),roundi((s.power()-1.)*100.),roundi((s.mending()-1.)*100.)]
	type_text.text=s.RARITY[grade].to_upper()+"     /     "+s.SLOTS[id].to_upper()
	type_text.add_theme_color_override("font_color",tint)
	_fit(title,_item_name(id),26)
	title.add_theme_color_override("font_color",tint)
	_fit(effect,s.moons.effect(id,s.EFFECTS[id]),19)
	var power:String=s.legendary_text(id)
	var legendary:=not power.is_empty()
	_power(story,power if legendary else s.FLAVOUR[id])
	story.add_theme_color_override("font_color",tint if legendary else GREY)
	story.tooltip_text=s.FLAVOUR[id] if legendary else ""
	story.mouse_filter=MOUSE_FILTER_PASS if legendary else MOUSE_FILTER_IGNORE
	story.accessibility_description=story.tooltip_text
	item.configure(s.ICONS[id],false)
	if index>=0:large_icon.configure(id,index,false)
	_show_icon()
	progress.text="%d lifetime XP"%s.xp if panel==TRACK else "%d seasonal XP"%s.xp
	var remaining:int=s.target(id)-s.xp
	status.text="Equipped" if worn else "In your collection" if owned else "A chest is waiting for you." if unlocked else "%d seasonal XP to go"%remaining
	action.text="Unequip" if worn else "Equip" if owned else "Open chest" if unlocked else "Unlock at %d XP"%s.target(id)
	action.tooltip_text=power
	action.accessibility_description=power
	action.disabled=not unlocked
	action.add_theme_stylebox_override("normal",h.style(Color("#14383a"),tint))
	for slot in s.ORDER:
		var ability:String=power if slot==id else s.legendary_text(slot)
		_tint_slot(gear[slot],slot,false,ability)
		_tint_slot(path[slot],slot,true,ability)
		get_node("Level%d"%slot).text=str(s.target(slot))
		get_node("Level%d"%slot).add_theme_color_override("font_color",SEA if s.owned(slot) else GOLD if s.unlocked(slot) else GREY)
	_refresh_track()
	if panel==FORMS:_refresh_forms()
	queue_redraw()

func _activate()->void:
	if not s.unlocked(selected):return
	var opening:bool=not s.owned(selected)
	var ok:bool=s.open_chest(selected) if opening else s.toggle(selected)
	if not ok:
		status.text="Could not save your change. Try again."
		return
	if wizard.preview_set:_try_set()
	else:wizard.refresh()
	_refresh()
	if opening:
		if _shine:_shine.kill()
		item.pivot_offset=item.size*.5
		item.scale=Vector2.ONE*.62
		_shine=create_tween()
		_shine.tween_property(item,"scale",Vector2.ONE,.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		status.text="Treasure found    ·    "+s.NAMES[selected]

func _draw()->void:
	if not s:return
	for y in [70.,466.]:draw_line(Vector2(11,y),Vector2(963,y),LINE,1.)
	draw_line(Vector2(448,81),Vector2(448,449),LINE,1.)
	var divider:=212 if not itinerary.is_empty() and itinerary[0].visible else 148
	draw_line(Vector2(469,divider),Vector2(951,divider),LINE,1.)
	var c:=Vector2(221,255)
	for radius in [102.,117.,121.]:
		draw_arc(c,radius,0.,TAU,104,Color("#6b998944"),.93,true)
	for j in 36:
		var ray:=Vector2.from_angle(j*TAU/36.)
		draw_line(c+ray*111.,c+ray*(126. if j%3==0 else 116.),Color(GOLD,.33),1.,true)
	for i in 8:
		var start:=Vector2(92.+108.*i,555.)
		var t:=clampf(float(s.xp-s.MILESTONES[i])/(s.MILESTONES[i+1]-s.MILESTONES[i]),0.,1.)
		if panel==TRACK:t=clampf(float(s.moons.best-chapter*30-s.moons.SEALS[i])/(s.moons.SEALS[i+1]-s.moons.SEALS[i]),0.,1.)
		draw_line(start,start+Vector2(38,0),LINE,2.)
		if t>0.:draw_line(start,start+Vector2(38*t,0),GOLD,2.)
	for id in gear:
		if s.wearing(id):
			var p:Vector2=gear[id].position
			draw_rect(Rect2(p.x-5,p.y+5,3,54),SEA)

