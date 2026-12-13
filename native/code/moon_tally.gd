extends CanvasLayer

# A single, click-through counter sits outside the layers the arena, the
# town and the raid alternately hide. No per-frame formatting or redraw.
var _game
var _panel:=Control.new()
var _font:Font
var _value:=-1
var _valid:=true
var _label:=""
var _burst:=0
var _until:=0

func setup(g,font:Font)->void:
	_game=g
	_font=font
	layer=26
	name="MoonTally"
	add_child(_panel)
	_panel.name="Reading"
	_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_panel.anchor_top=1.
	_panel.anchor_bottom=1.
	_panel.offset_left=10.
	_panel.offset_top=-23.
	_panel.offset_bottom=-1.
	_panel.offset_right=250.
	_panel.draw.connect(_paint)
	refresh()

func _process(_dt:float)->void:
	refresh()

func refresh()->void:
	if not is_instance_valid(_game):return
	var s=_game.season
	var now:=Time.get_ticks_msec()
	if _burst>0 and now>=_until:
		_burst=0
		_panel.queue_redraw()
	if _value==s.xp and _valid==s.saved:return
	if _value>=0 and s.xp>_value:
		_burst+=s.xp-_value
		_until=now+1800
	_valid=s.saved
	_value=s.xp
	_label=str(_value)+" seasonal XP"
	_panel.accessibility_name=_label+("" if _valid else " · Save failed")
	_panel.queue_redraw()

func _paint()->void:
	var note:="  +"+str(_burst) if _burst>0 else ""
	if not _valid:note="  !"
	var px:=16
	while px>11 and _font.get_string_size(_label+note,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>216:px-=1
	var span:=_font.get_string_size(_label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var edge:=span+_font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+32.
	var brass:=Color("d8b27b")
	var mint:=Color("a7e4d7")
	var ink:=Color("04141ce8")
	_panel.draw_colored_polygon(PackedVector2Array([Vector2(1,11),Vector2(11,1),Vector2(edge,1),Vector2(edge+8,11),Vector2(edge,21),Vector2(11,21)]),ink)
	_panel.draw_line(Vector2(11,1),Vector2(edge-6.,1),Color(brass,.45),1.)
	_panel.draw_circle(Vector2(12,11),6.,brass,true,-1,true)
	_panel.draw_circle(Vector2(14,9),5.,Color("112c33"),true,-1,true)
	_panel.draw_circle(Vector2(16,10),1.,mint)
	_panel.draw_string(_font,Vector2(25,16),_label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("eeddbb"))
	if note!="":_panel.draw_string(_font,Vector2(25+span,16),note,HORIZONTAL_ALIGNMENT_LEFT,-1,px,mint if _valid else Color("ffac73"))
