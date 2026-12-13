extends Control

# A read-only view of the five combat crests. It never routes input to a
# live spell and uses the same effects, gear, numbers and costs as the belt.
const Card=preload("res://code/spell_tooltip.gd")
const Art=preload("res://code/spell_art.gd")
const Metal=preload("res://code/mariner_ui.gd")
const STEP:=46
const EDGE:=41
var _anchor:Control
var _mat:=Control.new()
var _hint:Label
var _fight
var _words:Font
var _pad
var _cells:Array[BaseButton]=[]
var _card:=Card.new()
var _pinned:=-1
var _hover:=-1
var _pad_keys:=false
var _pages:Array[Dictionary]=[]
var _school:=""

func setup(hud,destinations:Control,hint:Label)->void:
	name="InstanceGrimoire"
	_fight=hud.fight_hud
	_words=hud.words
	_pad=hud.game.harbor_pad
	custom_minimum_size=Vector2(4*STEP+EDGE,EDGE)
	size_flags_vertical=SIZE_SHRINK_CENTER
	mouse_filter=MOUSE_FILTER_IGNORE
	for i in 5:
		var b:=BaseButton.new()
		b.name="InspectSpell%d"%(i+1)
		b.position=Vector2(STEP*i,0.)
		b.size=Vector2(EDGE,EDGE)
		b.focus_mode=FOCUS_NONE
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		b.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.mouse_entered.connect(_over.bind(i))
		b.mouse_exited.connect(_leave.bind(i))
		b.pressed.connect(toggle.bind(i))
		b.draw.connect(_crest.bind(i))
		add_child(b)
		_cells.append(b)
	_hint=hint
	add_child(_mat)
	_mat.mouse_filter=MOUSE_FILTER_IGNORE
	_mat.z_index=11
	_mat.draw.connect(_backing)
	_mat.hide()
	add_child(_card)
	_card.page_width=297.
	_card.setup(hud.letters,_words)
	_card.z_index=12
	_card.hide()
	_anchor=destinations
	_anchor.item_rect_changed.connect(_place)
	item_rect_changed.connect(_place)
	visibility_changed.connect(_visibility)

func _backing()->void:
	var area:=Rect2(Vector2.ZERO,_mat.size)
	Metal.plate(_mat,area,Color("#0c1a21"),Color("#0c181d"),Color("#92825e"),6.)
	var space:=_mat.size.y-_card.size.y
	if space<24.:return
	var mid:=Vector2(_mat.size.x*.5,_mat.size.y-space*.5)
	var radius:=minf(space*.32,34.)
	for d in [-1,1]:
		_mat.draw_line(mid+Vector2(d*(radius+12),0.),mid+Vector2(d*119,0.),Color("#ad935e84"),1.)
		Metal.gem(_mat,mid+Vector2(d*122,0.),2.5)
	if radius>15.:Metal.rose(_mat,mid,radius)
	else:Metal.gem(_mat,mid,radius*.7)

func _visibility()->void:
	if not is_visible_in_tree():clear()

func refresh()->void:
	var g=_fight.game
	_school=g.schools.title(g.profile.school)
	if g.profile.school==g.schools.HEALER and g.profile.healing_path>0:_school+=" healer"
	var keys:Array=_pad.bindings() if _pad_keys else _fight.BINDINGS
	_pages.clear()
	for i in 5:
		var page:Dictionary=_fight.journal_spell(i,keys)
		_pages.append(page)
		_fight.describe_spell(_cells[i],page)
		_cells[i].queue_redraw()
	_show()

func _crest(i:int)->void:
	var b:=_cells[i]
	var frame:=Rect2(Vector2.ZERO,b.size)
	b.draw_texture_rect(_fight.spells[i].art,frame.grow(-2.),false)
	Art.bezel(b,frame,i==_hover or i==_pinned,false)
	var key:String=_pages[i].binding
	var w:=maxf(14.,ceilf(_words.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)+5.)
	b.draw_rect(Rect2(1,EDGE-16,w,15),Color("#040c13ef"))
	b.draw_string(_words,Vector2(1,EDGE-4),key,HORIZONTAL_ALIGNMENT_CENTER,w,12,Color("#ffe5aa"))
	if i==_pinned:b.draw_line(Vector2(4,EDGE+2),Vector2(EDGE-4,EDGE+2),Color("#aaf0da"),2.)

func scheme(pad:bool)->void:
	if pad==_pad_keys and (not pad or (not _pages.is_empty() and _pages[0].binding==_pad.bindings()[0])):return
	_pad_keys=pad
	if _pad_keys:_hover=-1
	refresh()

func clear()->void:
	if _pinned<0 and _hover<0:return
	_pinned=-1
	_hover=-1
	_show()
	for cell in _cells:cell.queue_redraw()

func toggle(i:int)->void:
	var slot:=-1 if _pinned==i else i
	clear()
	if slot>=0:
		_pinned=slot
		_show()
		_cells[slot].queue_redraw()

func step(delta:int)->void:
	toggle(posmod(_pinned+delta,5) if _pinned>=0 else 0 if delta>0 else 4)

func _over(i:int)->void:
	if _pinned>=0 or _pad_keys:return
	_hover=i
	_cells[i].queue_redraw()
	_show()

func _leave(i:int)->void:
	if _hover==i:
		_hover=-1
		_cells[i].queue_redraw()
		_show()

func page_click(point:Vector2)->bool:
	# Drawing above a ScrollContainer does not change its GUI hit order.
	# Consume the press before the list or a route behind the page sees it.
	if _pinned<0 or not _mat.get_global_rect().has_point(point):return false
	clear()
	return true

func _place()->void:
	if not _card.visible or not is_inside_tree() or not _anchor.is_inside_tree():return
	if _pinned>=0:
		var area:=_anchor.get_global_rect().grow(2.)
		_card.global_position=Vector2(area.position.x-1.,minf(area.position.y,area.end.y-_card.size.y))
		_mat.global_position=_card.global_position
		_mat.size=Vector2(_card.size.x,maxf(area.size.y,_card.size.y))
		_mat.queue_redraw()
	else:
		_card.position=Vector2(_hover*STEP+EDGE*.5-_card.size.x*.5,EDGE+7.)

func _show()->void:
	_mat.visible=_pinned>=0
	_anchor.mouse_behavior_recursive=MOUSE_BEHAVIOR_DISABLED if _pinned>=0 else MOUSE_BEHAVIOR_INHERITED
	if _pinned>=0:
		_hint.text="B / Circle   Close spell" if _pad_keys else "Esc   Close spell     ·     1–5   Switch"
	else:
		_hint.text="L1 / R1   Tabs     ·     Cross / A   Select" if _pad_keys else "Double-click or press Enter to join."
	var i:=_pinned if _pinned>=0 else _hover
	if i<0:
		_card.hide()
		return
	var facts:Dictionary=_pages[i].duplicate()
	facts.ready=true
	facts.state=_school+"   ·   PvE"
	var live=_fight.spells[i]
	_card.display(facts,live.art,live.region)
	# A pinned page sits over the list, below the role tabs. In particular
	# all six healer paths and their function keys stay usable for comparison.
	_card.accessibility_name=_cells[i].accessibility_name
	_card.accessibility_description=_cells[i].accessibility_description
	_card.show()
	_place()
