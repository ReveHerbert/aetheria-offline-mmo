extends CanvasLayer
const Enamel=preload("res://code/mariner_ui.gd")
const CombatHud = preload("res://code/combat_hud.gd")
const HarborDock = preload("res://code/harbor_dock.gd")
const SpellTooltip = preload("res://code/spell_tooltip.gd")
var game
var base=Control.new()
var modal:PanelContainer
var journal_result:PanelContainer
var harbor_dock
var fight_hud
var spell_tip
var tip_slot := -1
var _hover_slot := -1
var _hover_time := 0.
var _last_detail := {}
var layout_editor
var layout_return_page := ""
var notice_label
var letters=preload("res://art/cinzel.ttf")
var words=preload("res://art/sourcesans3.ttf")
var silver=Enamel.IVORY
var gold=Enamel.LIGHT
var notice_clock=0.
var _life_notice:=0
var _notice_gain:=0.
var _vignette:=ShaderMaterial.new()
var _soothing:=false
var _flight_tip:=false
var _flight_intro:=false
var _on_foot_tip:=""
var _flight_control:=""
var page=""
var category=0
var selection=0
var previous_focus
func label(text:String,size=17,heading=false,color=Enamel.IVORY):
	var l=Label.new();l.text=text;l.add_theme_font_override("font",letters if heading else words);l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",color);l.add_theme_color_override("font_shadow_color",Color("#07101c"));l.add_theme_constant_override("shadow_offset_y",2);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func style(bg:Color,edge:Color):
	return Enamel.style(bg,edge)
func button(caption:String,callback):
	var b=Button.new();b.text=caption;b.add_theme_font_override("font",words);b.add_theme_font_size_override("font_size",18);b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	Enamel.skin(b);b.pressed.connect(callback);return b
func anchor(c:Control,x:float,y:float,l:float,t:float,r:float,b:float):
	base.add_child(c);c.anchor_left=x;c.anchor_right=x;c.anchor_top=y;c.anchor_bottom=y;c.offset_left=l;c.offset_top=t;c.offset_right=r;c.offset_bottom=b
func atlas(texture:Texture2D,index:int,cols:int,rows:int):
	var a=AtlasTexture.new();a.atlas=texture;var w=texture.get_width()/cols;var h=texture.get_height()/rows
	a.region=Rect2(index%cols*w,floori(float(index)/cols)*h,w,h);a.filter_clip=true;return a
func setup(owner_game):
	var text_weight=FontVariation.new();text_weight.base_font=words;text_weight.variation_opentype={0x77676874:560};words=text_weight
	var title_weight=FontVariation.new();title_weight.base_font=letters;title_weight.variation_opentype={0x77676874:600};letters=title_weight
	game=owner_game;add_child(base);base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);base.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shade=ColorRect.new();base.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var vignette=Shader.new();vignette.code="shader_type canvas_item; uniform float edge=.49; void fragment(){vec2 p=(UV-.5)*vec2(1.11,1.0); float fall=smoothstep(.33,.75,length(p)); COLOR=vec4(.009,.017,.031,fall*edge);}"
	_vignette.shader=vignette;shade.material=_vignette
	fight_hud=CombatHud.new()
	base.add_child(fight_hud)
	fight_hud.setup(game,letters,words)
	base.resized.connect(apply_combat_scale)
	apply_combat_scale()
	fight_hud.set_layout(game.profile.hud_layout)
	fight_hud.visible=false
	notice_label=label("",17);notice_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;anchor(notice_label,.5,1,-580,-157,580,-123)
	notice_label.add_theme_color_override("font_outline_color",Color("#07101c"))
	notice_label.add_theme_constant_override("outline_size",3)
	notice_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	# Label draw signals run after the text. Paint the plaque with its normal style.
	var plaque:=Enamel.style(Color("#071e24e0"),Color("#ad976981"),0.)
	plaque.set_corner_radius_all(8)
	notice_label.add_theme_stylebox_override("normal",plaque)
	notice_label.hide()
	_refresh_comfort(0.)
	harbor_dock=HarborDock.new()
	base.add_child(harbor_dock)
	harbor_dock.setup(game,letters,words,open)
	var tally=preload("res://code/moon_tally.gd").new()
	game.add_child(tally)
	tally.setup(game,words)
	spell_tip=SpellTooltip.new()
	base.add_child(spell_tip)
	spell_tip.setup(letters,words)
	spell_tip.hide()

func clear_spell_tip():
	tip_slot=-1
	_hover_slot=-1
	_hover_time=0.
	_last_detail.clear()
	if is_instance_valid(spell_tip):spell_tip.hide()

func refresh_spell_tip(dt:float):
	if not fight_hud.belt.visible:
		clear_spell_tip()
		return
	var hovered:=get_viewport().gui_get_hovered_control()
	var slot:int=fight_hud.spells.find(hovered) if hovered!=null else -1
	if slot!=_hover_slot:
		clear_spell_tip()
		_hover_slot=slot
	if slot<0:return
	_hover_time+=dt
	if _hover_time<.18:return
	var cell = fight_hud.spells[slot]
	var detail: Dictionary=fight_hud.spell_detail(slot)
	if detail!=_last_detail:
		spell_tip.display(detail,cell.art,cell.region)
		_last_detail=detail
	tip_slot=slot
	spell_tip.modulate.a=smoothstep(.18,.28,_hover_time) if _soothing else 1.
	spell_tip.show()
	var to_base:Transform2D=base.get_global_transform_with_canvas().affine_inverse()*cell.get_global_transform_with_canvas()
	var key_rect:=to_base*Rect2(Vector2.ZERO,cell.size)
	var card_size:Vector2=spell_tip.size
	var top:=key_rect.position.y-card_size.y-9.
	if top<6.:top=key_rect.end.y+9.
	var corner:=Vector2(key_rect.get_center().x-card_size.x*.5,top)
	spell_tip.position=corner.clamp(Vector2(6.,6.),(base.size-card_size-Vector2(6.,6.)).max(Vector2(6.,6.))).round()
func welcome(text:String):
	toast(text,7.)
	_on_foot_tip=text

func flight_tip(intro:=false):
	_life_notice=0
	_on_foot_tip=""
	_flight_intro=intro
	_flight_tip=true
	_flight_control=""
	notice_clock=7. if intro else 3.
	_refresh_flight_tip()

func _refresh_flight_tip():
	if not game.riding or not game.town:
		notice_clock=0.
		_flight_tip=false
		return
	var pad=game.harbor_pad
	var keys:Array=pad.flight_keys() if pad.using_pad else ["Space","Ctrl",game.key_label(KEY_M)]
	if _flight_control==keys[0]:return
	_flight_control=keys[0]
	if _flight_intro:
		var hint:="Free Flight   ·   %s to climb   ·   %s to descend"%[keys[0],keys[1]] if pad.using_pad else "Free Flight   ·   Space to climb   ·   F7 mount   ·   F8 livery"
		notice_label.text=hint+"   ·   Progress is temporary"
	else:
		notice_label.text="%s to climb   ·   %s to descend   ·   %s to land and dismount"%keys
	notice_label.visible=page==""
	position_notice()

# A death or revival message is only true for the current life.
# A newer warning owns its own time and must survive the transition.
func life_notice(text:String,seconds:float)->void:
	toast(text,seconds)
	_life_notice=1 if game.hp>0. else -1

func toast(text:String,seconds=3.0):
	_life_notice=0
	_on_foot_tip=""
	_flight_tip=false
	notice_label.text=text;notice_clock=seconds;notice_label.visible=page==""
	position_notice()

func position_notice():
	if not is_instance_valid(notice_label):return
	var center_x: float = base.size.x*.5
	# Leave the MMO steering hints and the movable globe caps uncovered.
	var top: float = base.size.y-169.
	if not game.town:
		var belt_box: Rect2 = fight_hud.get_transform() * fight_hud.region_rect("belt")
		center_x=belt_box.get_center().x
		top=belt_box.position.y-36. if belt_box.position.y>=36. else belt_box.end.y+2.
	var width := minf(base.size.x, maxf(120., words.get_string_size(notice_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+20.))
	notice_label.size=Vector2(width,34.)
	notice_label.position=Vector2(clampf(center_x-width*.5,0.,maxf(0.,base.size.x-width)),clampf(top,0.,maxf(0.,base.size.y-34.)))

func apply_combat_scale():
	var factor:float=[.85,1.0,1.15][game.profile.hud_scale]
	fight_hud.scale=Vector2.ONE*factor
	fight_hud.size=base.size/factor
	position_notice()

func set_combat_scale(index:int):
	game.profile.hud_scale=index
	apply_combat_scale()
	game.save()

func _refresh_comfort(dt:float):
	var calm:bool=game.profile.get("soothing",true)
	if _soothing!=calm:
		_soothing=calm
		_vignette.set_shader_parameter("edge",.27 if calm else .49)
		if not calm:notice_label.modulate.a=1.
	if not calm:return
	# Keep repeated notices at full strength. Fade only when the plaque
	# enters or leaves, independent of the expiry of individual messages.
	if not notice_label.visible:
		_notice_gain=0.
	else:
		_notice_gain=clampf(minf(_notice_gain+dt/.10,notice_clock/.18),0.,1.)
	notice_label.modulate.a=smoothstep(0.,1.,_notice_gain)

func refresh(dt):
	notice_clock-=dt
	if _life_notice!=0 and (game.town or (_life_notice>0)!=(game.hp>0.) or notice_clock<=.00001):
		notice_clock=0.
		_life_notice=0
	if not _on_foot_tip.is_empty() and notice_clock>0.:
		var caption:=_on_foot_tip
		if game.harbor_pad.using_pad:
			var pad_keys:Array=game.harbor_pad.menu_keys()
			caption="%s   Dash / jump    ·    %s   Mount    ·    D-pad left   Portals    ·    D-pad up   Commands"%[pad_keys[3],pad_keys[2]]
		if caption!=notice_label.text:
			notice_label.text=caption
			position_notice()
	if _flight_tip and notice_clock>0.:_refresh_flight_tip()
	if notice_clock<=0:
		_flight_tip=false
		notice_label.text=""
	fight_hud.visible=(not game.town and page=="") or page=="layout"
	harbor_dock.visible=game.town and page==""
	harbor_dock.refresh(dt)
	notice_label.visible=page=="" and notice_clock>0.
	_refresh_comfort(dt)
	if fight_hud.visible and page!="layout":
		fight_hud.refresh()
		refresh_spell_tip(dt)
func close():
	clear_spell_tip()
	if is_instance_valid(journal_result):
		journal_result.queue_free()
		journal_result=null
	if is_instance_valid(layout_editor):
		layout_editor.hide()
		base.remove_child(layout_editor)
		layout_editor.queue_free()
		layout_editor=null
		fight_hud.set_layout(game.profile.hud_layout)
		fight_hud.set_layout_preview(false)
		position_notice()
		layout_return_page=""
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
		modal=null
	page=""

func open_result_journal():
	if page=="result":
		open("finder")

func close_journal():
	if page!="finder":return
	if not is_instance_valid(journal_result):
		close()
		refresh(0.)
		return
	var result:=journal_result
	journal_result=null
	close()
	modal=result
	page="result"
	modal.show()
	refresh(0.)
	var entry:=modal.find_child("ResultJournal",true,false) as Button
	if entry:entry.grab_focus()

func finish_layout():
	var previous := layout_return_page
	close()
	if previous.is_empty():
		refresh(0.)
	else:
		open(previous)
		var entry = modal.find_child("EditCombatLayout",true,false)
		if entry:entry.grab_focus()

func save_layout(draft: Dictionary):
	var previous=game.profile.hud_layout
	game.profile.hud_layout=CombatHud.sanitize_layout(draft)
	var error=game.save()
	if error is int and error!=OK:
		game.profile.hud_layout=previous
		return false
	finish_layout()
	return true

func layout_button():
	var entry=button("Edit HUD Layout",func():open("layout"))
	entry.name="EditCombatLayout"
	return entry

func paragraph(parent,text,size=18):
	var l=label(text,size);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l);return l
func open(which:String):
	# A paused recenter should never drift after both sticks are locked.
	if which=="pause":game.world.view.release()
	if game.get("harbor_pad")!=null:game.harbor_pad.suspend()
	game.leap.release(true)
	game.meter.hide()
	var previous: String = page
	var result:PanelContainer
	if previous=="result" and which=="finder":
		result=modal
		result.hide()
		modal=null
		selection=game.site
	if game.rally.mode=="preview" or which=="result":game.rally.clear()
	close();page=which;game.walk_target=null
	game.auto_attack=false
	journal_result=result
	if which=="layout":
		layout_return_page=previous if previous in ["settings","pause"] else ""
		game.set_revive_held(false)
		game.primary_keys.clear()
		game.held_basic=false
		fight_hud.set_layout_preview(true)
		refresh(0.)
		layout_editor=load("res://code/hud_layout_editor.gd").new()
		base.add_child(layout_editor)
		layout_editor.setup(self,fight_hud,game.profile.hud_layout.duplicate(true),save_layout,finish_layout)
		return
	refresh(0)
	modal=PanelContainer.new();anchor(modal,.5,.5,-415,-264,415,264)
	var panel:=style(Enamel.NIGHT,Enamel.BRASS) as StyleBoxFlat
	panel.shadow_color=Color("#02090cbd")
	panel.shadow_size=20
	panel.shadow_offset=Vector2(0,6)
	modal.add_theme_stylebox_override("panel",panel)
	modal.draw.connect(Enamel.frame.bind(modal))
	var margin=MarginContainer.new();modal.add_child(margin)
	for side in ["top","left","bottom","right"]:margin.add_theme_constant_override("margin_"+side,17)
	var content=VBoxContainer.new();content.add_theme_constant_override("separation",8);margin.add_child(content)
	match which:
		"orders":
			modal.offset_left=-470.
			modal.offset_right=470.
			modal.offset_top=-337.
			modal.offset_bottom=337.
			preload("res://code/salt_codex.gd").new().build(self,content)
			return
		"portals","time_guide","library","orrery":
			preload("res://code/college_codex.gd").build(self,content,which)
			return
		"finder":
			finder(content)
			return
		"wizard","transmog","mount_style":
			modal.offset_left=-515.
			modal.offset_right=515.
			modal.offset_top=-307.
			modal.offset_bottom=307.
			var atelier=load("res://code/wizard_atelier.gd").new()
			content.add_child(atelier)
			atelier.setup(self,which)
			return
		"equipment":
			modal.offset_left=-514.
			modal.offset_right=514.
			modal.offset_top=-348.
			modal.offset_bottom=348.
			var sheet=preload("res://code/moonwake_sheet.gd").new()
			content.add_child(sheet)
			sheet.setup(self)
			return
		"focuses":
			character_menu(content,"equipment")
			content.add_child(button("Back to equipment",func():open("equipment")))
			return
		"stable":
			character_menu(content,which)
			return
		"settings":
			modal.offset_top=-334.
			modal.offset_bottom=334.
			var graphics_menu = load("res://code/graphics_menu.gd").new()
			content.add_child(graphics_menu)
			graphics_menu.setup(self)
			if game.get("harbor_pad")!=null and game.harbor_pad.using_pad:
				graphics_menu.presets[0].grab_focus()
		"result":
			var debrief = load("res://code/expedition_result.gd").new()
			content.add_child(debrief)
			debrief.setup(self)
			return
		"inspect":
			var table=load("res://code/usual_table.gd").new()
			content.add_child(table)
			table.setup(self)
			return
		"pause":
			modal.offset_left=-447.
			modal.offset_right=447.
			modal.offset_top=-327.
			modal.offset_bottom=327.
			var pause_menu=load("res://code/pause_menu.gd").new()
			content.add_child(pause_menu)
			pause_menu.setup(self)
			return
	content.add_child(button("Back    Esc",close))
func finder(content):
	var journal=load("res://code/expedition_journal.gd").new()
	content.add_child(journal)
	journal.setup(self,is_instance_valid(journal_result) and game.high_tide)
func character_menu(content,which):
	if which=="equipment":
		var reliquary=load("res://code/focus_menu.gd").new()
		content.add_child(reliquary)
		reliquary.setup(self)
		return
	modal.offset_left=-525.
	modal.offset_right=525.
	modal.offset_top=-328.
	modal.offset_bottom=328.
	var stable=preload("res://code/tide_stables.gd").new()
	content.add_child(stable)
	stable.setup(self)
