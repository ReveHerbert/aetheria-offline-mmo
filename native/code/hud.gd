extends CanvasLayer
const CombatHud = preload("res://code/combat_hud.gd")
const HarborDock = preload("res://code/harbor_dock.gd")
const LayoutEditor = preload("res://code/hud_layout_editor.gd")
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
var silver=Color("#d4dfe8")
var gold=Color("#c1ab79")
var notice_clock=0.
var page=""
var category=0
var selection=0
var previous_focus
func label(text:String,size=17,heading=false,color=Color("#d4dfe8")):
	var l=Label.new();l.text=text;l.add_theme_font_override("font",letters if heading else words);l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",color);l.add_theme_color_override("font_shadow_color",Color("#07101c"));l.add_theme_constant_override("shadow_offset_y",2);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func style(bg:Color,edge:Color):
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=edge;s.set_border_width_all(1);s.set_content_margin_all(9);return s
func button(caption:String,callback):
	var b=Button.new();b.text=caption;b.add_theme_font_override("font",words);b.add_theme_font_size_override("font_size",18);b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_stylebox_override("normal",style(Color("#101924eb"),Color("#42515c")))
	b.add_theme_stylebox_override("hover",style(Color("#233644"),gold));b.add_theme_stylebox_override("pressed",style(Color("#334353"),gold));b.pressed.connect(callback);return b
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
	var vignette=Shader.new();vignette.code="shader_type canvas_item; void fragment(){vec2 p=(UV-.5)*vec2(1.11,1.0); float fall=smoothstep(.33,.75,length(p)); COLOR=vec4(.009,.017,.031,fall*.49);}"
	var shade_mat=ShaderMaterial.new();shade_mat.shader=vignette;shade.material=shade_mat
	fight_hud=CombatHud.new()
	base.add_child(fight_hud)
	fight_hud.setup(game,letters,words)
	base.resized.connect(apply_combat_scale)
	apply_combat_scale()
	fight_hud.set_layout(game.profile.hud_layout)
	fight_hud.visible=false
	notice_label=label("",17);notice_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;anchor(notice_label,.5,1,-580,-157,580,-123)
	harbor_dock=HarborDock.new()
	base.add_child(harbor_dock)
	harbor_dock.setup(game,letters,words,open)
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
	spell_tip.show()
	var to_base:Transform2D=base.get_global_transform_with_canvas().affine_inverse()*cell.get_global_transform_with_canvas()
	var key_rect:=to_base*Rect2(Vector2.ZERO,cell.size)
	var card_size:Vector2=spell_tip.size
	var top:=key_rect.position.y-card_size.y-9.
	if top<6.:top=key_rect.end.y+9.
	var corner:=Vector2(key_rect.get_center().x-card_size.x*.5,top)
	spell_tip.position=corner.clamp(Vector2(6.,6.),(base.size-card_size-Vector2(6.,6.)).max(Vector2(6.,6.))).round()
func toast(text:String,seconds=3.0):
	notice_label.text=text;notice_clock=seconds
	position_notice()

func position_notice():
	if not is_instance_valid(notice_label):return
	var center_x: float = base.size.x*.5
	var top: float = base.size.y-157.
	if not game.town and game.profile.hud_layout.has("belt"):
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

func refresh(dt):
	notice_clock-=dt
	if notice_clock<=0:notice_label.text=""
	fight_hud.visible=(not game.town and page=="") or page=="layout"
	harbor_dock.visible=game.town and page==""
	notice_label.visible=page==""
	if harbor_dock.visible:
		harbor_dock.refresh()
	elif fight_hud.visible and page!="layout":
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
	game.profile.hud_layout=CombatHud.sanitize_layout(draft)
	game.save()
	finish_layout()

func layout_button():
	var entry=button("Edit HUD Layout",func():open("layout"))
	entry.name="EditCombatLayout"
	return entry

func paragraph(parent,text,size=18):
	var l=label(text,size);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l);return l
func open(which:String):
	var previous: String = page
	var result:PanelContainer
	if previous=="result" and which=="finder":
		result=modal
		result.hide()
		modal=null
		selection=game.site
	if game.rally.mode=="preview" or which=="result":game.rally.clear()
	close();page=which;game.walk_target=null
	journal_result=result
	if which=="layout":
		layout_return_page=previous if previous in ["settings","pause"] else ""
		game.set_revive_held(false)
		game.primary_keys.clear()
		game.held_basic=false
		game.input_mouse=false
		fight_hud.set_layout_preview(true)
		refresh(0.)
		layout_editor=LayoutEditor.new()
		base.add_child(layout_editor)
		layout_editor.setup(self,fight_hud,game.profile.hud_layout.duplicate(true),save_layout,finish_layout)
		return
	refresh(0)
	modal=PanelContainer.new();anchor(modal,.5,.5,-415,-264,415,264)
	modal.add_theme_stylebox_override("panel",style(Color("#0c141ff5"),Color("#7d7a69")))
	var margin=MarginContainer.new();modal.add_child(margin)
	for side in ["top","left","bottom","right"]:margin.add_theme_constant_override("margin_"+side,17)
	var content=VBoxContainer.new();content.add_theme_constant_override("separation",8);margin.add_child(content)
	match which:
		"finder":
			finder(content)
			return
		"wizard":
			modal.offset_left=-515.
			modal.offset_right=515.
			modal.offset_top=-307.
			modal.offset_bottom=307.
			var atelier=preload("res://code/wizard_atelier.gd").new()
			content.add_child(atelier)
			atelier.setup(self)
			return
		"equipment","stable":character_menu(content,which)
		"settings":
			content.add_child(label("Graphics",31,true));paragraph(content,RenderingServer.get_video_adapter_name())
			var rt=game.world.rt_supported
			paragraph(content,"Hardware ray tracing uses Vulkan to trace shadows, reflections, and indirect light." if rt else "Hardware ray tracing is unavailable on the active rendering device.")
			var toggle=button("Hardware ray tracing   ·   "+("On" if game.world.raytracing_active() else "Off"),func():game.toggle_rt();open("settings"))
			toggle.disabled=not rt;content.add_child(toggle)
			content.add_child(button("Toggle Fullscreen",func():DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)))
			var sizes=HBoxContainer.new()
			content.add_child(sizes)
			sizes.add_child(label("Combat HUD size",18))
			var picker=OptionButton.new()
			picker.name="CombatHudSize"
			picker.add_theme_font_override("font",words)
			picker.add_theme_font_size_override("font_size",18)
			for caption in ["Compact   85%","Standard   100%","Large   115%"]:picker.add_item(caption)
			picker.select(game.profile.hud_scale)
			picker.item_selected.connect(set_combat_scale)
			sizes.add_child(picker)
			content.add_child(layout_button())
		"result":
			var debrief = preload("res://code/expedition_result.gd").new()
			content.add_child(debrief)
			debrief.setup(self)
			return
		"inspect":
			var a=game.inspected;content.add_child(label(a.tag,31,true));paragraph(content,"Level 80 Wizard");paragraph(content,game.MOUNTS[a.mount] if a.mount>=0 else "Traveling on foot")
		"pause":
			var pause_menu=preload("res://code/pause_menu.gd").new()
			content.add_child(pause_menu)
			pause_menu.setup(self)
			return
	content.add_child(button("Back    Esc",close))
func finder(content):
	var journal=preload("res://code/expedition_journal.gd").new()
	content.add_child(journal)
	journal.setup(self,is_instance_valid(journal_result) and game.high_tide)
func character_menu(content,which):
	if which=="equipment":
		var reliquary=preload("res://code/focus_menu.gd").new()
		content.add_child(reliquary)
		reliquary.setup(self)
		return
	content.add_child(label("Stables",29,true))
	var row=HBoxContainer.new();row.size_flags_vertical=Control.SIZE_EXPAND_FILL;row.add_theme_constant_override("separation",20);content.add_child(row)
	var art=TextureRect.new();var list=game.MOUNTS
	var selected=game.profile.mount
	art.texture=atlas(preload("res://art/abyss.webp"),selected,3,2)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;art.custom_minimum_size=Vector2(236,245);row.add_child(art)
	var choices=VBoxContainer.new();choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(choices)
	for j in list.size():
		var id=j;var owned=game.owns("stable",j)
		var b=button(("◆  " if selected==j else "")+list[j],func():game.equip(which,id);open(which))
		b.disabled=not owned;choices.add_child(b)
	choices.add_child(button("Dismount" if game.riding else "Ride",func():game.toggle_mount();close()))
