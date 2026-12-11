extends CanvasLayer
const CombatHud = preload("res://code/combat_hud.gd")
const HarborDock = preload("res://code/harbor_dock.gd")
var game
var base=Control.new()
var modal:PanelContainer
var harbor_dock
var fight_hud
var notice_label
var portrait=preload("res://art/grimoire.webp")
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
	fight_hud.visible=false
	notice_label=label("",17);notice_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;anchor(notice_label,.5,1,-580,-157,580,-123)
	harbor_dock=HarborDock.new()
	base.add_child(harbor_dock)
	harbor_dock.setup(game,letters,words,open)
func toast(text:String,seconds=3.0):
	notice_label.text=text;notice_clock=seconds
func apply_combat_scale():
	var factor:float=[.85,1.0,1.15][game.profile.hud_scale]
	fight_hud.scale=Vector2.ONE*factor
	fight_hud.size=base.size/factor

func set_combat_scale(index:int):
	game.profile.hud_scale=index
	apply_combat_scale()
	game.save()

func refresh(dt):
	notice_clock-=dt
	if notice_clock<=0:notice_label.text=""
	fight_hud.visible=not game.town and page==""
	harbor_dock.visible=game.town and page==""
	notice_label.visible=page==""
	if harbor_dock.visible:
		harbor_dock.refresh()
	elif fight_hud.visible:
		fight_hud.refresh()
func close():
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
		modal=null
	page=""
func paragraph(parent,text,size=18):
	var l=label(text,size);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l);return l
func open(which:String):
	close();page=which;game.walk_target=null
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
		"wizard","equipment","stable":character_menu(content,which)
		"settings":
			content.add_child(label("Graphics",31,true));paragraph(content,RenderingServer.get_video_adapter_name())
			var rt=game.world.rt_supported
			paragraph(content,"Hardware ray tracing uses Vulkan to trace shadows, reflections, and indirect light." if rt else "Hardware ray tracing is unavailable on the active rendering device.")
			var toggle=button("Hardware ray tracing   ·   "+("On" if game.world.rt_effect else "Off"),func():game.toggle_rt();open("settings"))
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
		"result":
			content.add_child(label("Expedition complete" if game.hp>0 else "The party has fallen",32,true))
			paragraph(content,game.route().name,26);paragraph(content,game.reward_note)
			content.add_child(button("Return to Lysmer",game.city));content.add_child(button("Enter again",func():game.join(game.site)));return
		"inspect":
			var a=game.inspected;content.add_child(label(a.tag,31,true));paragraph(content,"Level 80 Wizard");paragraph(content,game.MOUNTS[a.mount] if a.mount>=0 else "Traveling on foot")
		_:
			content.add_child(label("Aetheria",34,true));paragraph(content,"Dragonsong",22)
			paragraph(content,"1  Starbolt     2  Frostbind     3  Falling Star     4  Chain Lightning     5  Dragonsong")
			paragraph(content,"WASD or right-click to move. Hold 1 or the left mouse button to cast. Space for Mist Step. H for a tonic.")
			content.add_child(button("Graphics",func():open("settings")))
			if not game.town:content.add_child(button("Return to Lysmer",game.city))
			content.add_child(button("Quit to Desktop",func():game.end_session()))
	content.add_child(button("Back    Esc",close))
func finder(content):
	var journal=preload("res://code/expedition_journal.gd").new()
	content.add_child(journal)
	journal.setup(self)
func character_menu(content,which):
	var heading={"wizard":"The Wizard","equipment":"Arcane Foci","stable":"Stables"}[which]
	content.add_child(label(heading,29,true))
	var row=HBoxContainer.new();row.size_flags_vertical=Control.SIZE_EXPAND_FILL;row.add_theme_constant_override("separation",20);content.add_child(row)
	var art=TextureRect.new();var list=game.LOOKS if which=="wizard" else game.MOUNTS if which=="stable" else game.FOCI
	var selected=game.profile.look if which=="wizard" else game.profile.mount if which=="stable" else game.profile.focus
	art.texture=atlas(preload("res://art/wizards.webp") if which=="wizard" else preload("res://art/abyss.webp") if which=="stable" else portrait,selected if which!="equipment" else [7,2,0][selected],3 if which!="equipment" else 4,2)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;art.custom_minimum_size=Vector2(236,245);row.add_child(art)
	var choices=VBoxContainer.new();choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(choices)
	if which=="wizard":
		var field=LineEdit.new();field.text=game.profile.hero_name;field.placeholder_text="Wizard name";field.max_length=16;choices.add_child(field)
		field.text_changed.connect(func(value):game.profile.hero_name=value.strip_edges() if not value.strip_edges().is_empty() else "Aster";game.save())
	for j in list.size():
		var id=j;var owned=which=="wizard" or game.owns(which,j)
		var b=button(("◆  " if selected==j else "")+list[j],func():game.equip(which,id);open(which))
		b.disabled=not owned;choices.add_child(b)
	if which=="equipment":paragraph(choices,game.FOCUS_EFFECT[selected]+"\nRecover Bellkeeper’s Silver in the Drowned Belfry and The Last Star from Vaelora.",16)
	if which=="stable":choices.add_child(button("Dismount" if game.riding else "Ride",func():game.toggle_mount();close()))
