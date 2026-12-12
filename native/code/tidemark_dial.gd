extends Control
## Six small enamel seals. The mounting plate is click-through. Only the
## round face of each seal participates in the viewport's normal GUI picking.
signal selected(gate:int)

const WIDTH:=330.
const HEIGHT:=55.
const BIOMES:=["Frost Pilgrimage","The Wild Sanctuary","High Peak","The Mirror Lakes",
        "River of Tempests","Canopy City"]
const ENAMEL:=[Color("#a4d5fb"),Color("#acd887"),Color("#ebb87d"),
        Color("#8dd6e7"),Color("#68d6c6"),Color("#e4c476")]
const INK:=Color("#0c151b")
const BRASS:=Color("#cba869")
const SILVER:=Color("#dfdfcf")
const VERDIGRIS:=Color("#87daca")
var _seals:Array[Seal]=[]
var _titles:=PackedStringArray(BIOMES)
var _notes:=PackedStringArray(["","","","","",""])
var _mask:=0
var _equipped:=-1
var _current:=-1

func _init() -> void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    focus_mode=Control.FOCUS_NONE

func _ready() -> void:
    set_anchors_preset(Control.PRESET_CENTER_TOP)
    for i in 6:
        var seal:=Seal.new()
        seal.name="Tidemark%d"%(i+3)
        seal.index=i
        seal.pressed.connect(_pick.bind(i))
        _seals.append(seal)
        add_child(seal)
    var host:=get_parent_control()
    if host!=null:host.resized.connect(_fit)
    else:get_viewport().size_changed.connect(_fit)
    _fit()
    _sync()

func configure(names:Array,descriptions:Array) -> void:
    for i in 6:
        var title:=str(names[i]).strip_edges() if i<names.size() else ""
        _titles[i]=BIOMES[i] if title.is_empty() else title
        _notes[i]=str(descriptions[i]).strip_edges() if i<descriptions.size() else ""
    _sync()

func refresh(mask:int,equipped:int,current:int) -> void:
    mask=mask&63
    if mask==_mask and equipped==_equipped and current==_current:return
    _mask=mask
    _equipped=equipped
    _current=current
    _sync()

func _sync() -> void:
    for i in _seals.size():
        var owned:=bool(_mask&(1<<i))
        _seals[i].update_state(_titles[i],_notes[i],owned,
            owned and _equipped==i+3,_current==i+3)

func _pick(index:int) -> void:
    if _mask&(1<<index):selected.emit(index+3)

func _fit() -> void:
    var span:=get_parent_area_size()
    var unit:=minf(1.,maxf(1.,span.x-12.)/WIDTH)
    offset_left=-WIDTH*.5*unit
    offset_right=WIDTH*.5*unit
    offset_top=22.
    offset_bottom=offset_top+HEIGHT*unit
    for i in _seals.size():
        _seals[i].position=Vector2(15.+50.*i,0.)*unit
        _seals[i].size=Vector2(50.,HEIGHT)*unit
        _seals[i].queue_redraw()
    queue_redraw()

func _draw() -> void:
    var unit:=minf(size.x/WIDTH,size.y/HEIGHT)
    if unit<=0.:return
    draw_set_transform(Vector2(WIDTH,HEIGHT)*.5*unit,0.,Vector2.ONE*unit)
    # Fitted dark stone with a fine brass wire, split tips and two rivets.
    var hull:=PackedVector2Array([Vector2(-164,0),Vector2(-151,-10),Vector2(-143,-17),
        Vector2(-131,-20),Vector2(131,-20),Vector2(143,-17),Vector2(151,-10),
        Vector2(164,0),Vector2(151,10),Vector2(143,17),Vector2(131,20),
        Vector2(-131,20),Vector2(-143,17),Vector2(-151,10),Vector2(-164,0)])
    draw_colored_polygon(hull,Color("#0b1319eb"))
    draw_polyline(hull,Color("#64563e"),1.45,true)
    for h:float in [-1.,1.]:
        var y:=h*17.4
        draw_line(Vector2(-129,y),Vector2(129,y),Color("#776848"),1.,true)
        draw_line(Vector2(-126,h*15.3),Vector2(126,h*15.3),Color("#324048"),1.,true)
        var x:=h*154.
        draw_polyline(PackedVector2Array([Vector2(x-5*h,-7),Vector2(x+6*h,0),Vector2(x-5*h,7)]),
                BRASS,1.,true)
        draw_circle(Vector2(x,0),1.85,BRASS,true,-1.,true)
    for gap in 5:
        var x:=-100.+50.*gap
        draw_polyline(PackedVector2Array([Vector2(x,-7),Vector2(x+2,0),Vector2(x,7),
            Vector2(x-2,0),Vector2(x,-7)]),Color("#756449"),1.,true)
        draw_circle(Vector2(x,-1),.94,SILVER,true,-1.,true)

class Seal extends BaseButton:
    var index:=0
    var owned:=false
    var worn:=false
    var here:=false
    var title:=""
    var note:=""
    var _hot:=false
    var _down:=false
    var _dye:Color
    var _edge:Color
    var _face:Color

    func _init() -> void:
        focus_mode=Control.FOCUS_NONE
        mouse_filter=Control.MOUSE_FILTER_STOP
        mouse_force_pass_scroll_events=true
        button_mask=MOUSE_BUTTON_MASK_LEFT
        mouse_entered.connect(_hover.bind(true))
        mouse_exited.connect(_hover.bind(false))
        button_down.connect(_press.bind(true))
        button_up.connect(_press.bind(false))
        visibility_changed.connect(_reset)

    func update_state(caption:String,description:String,found:bool,active:bool,local:bool) -> void:
        title=caption
        note=description
        owned=found
        worn=active
        here=local
        mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if owned else Control.CURSOR_ARROW
        var state:="Equipped" if worn else ("Collected" if owned else "Undiscovered")
        var region:String=BIOMES[index]
        if here:region+="   ·   You are here"
        tooltip_text=title+"   ·   "+state
        if title!=BIOMES[index] or here:tooltip_text+="\n"+region
        if not note.is_empty():tooltip_text+="\n"+note
        if owned and not worn:tooltip_text+="\nClick to equip"
        queue_redraw()

    func _has_point(point:Vector2) -> bool:
        var radius:=size.x*.428
        return point.distance_squared_to(size*.5)<=radius*radius

    func _hover(on:bool) -> void:
        _hot=on
        queue_redraw()

    func _press(on:bool) -> void:
        _down=on
        queue_redraw()

    func _reset() -> void:
        if not is_visible_in_tree():
            _hot=false
            _down=false

    # Godot owns the temporary tooltip popup. No overlay or extra input
    # handler is installed in the HUD, and long lore wraps inside the viewport.
    func _make_custom_tooltip(_for_text:String) -> Object:
        var card:=PanelContainer.new()
        var style:=StyleBoxFlat.new()
        style.bg_color=Color("#101b22")
        style.border_color=BRASS if owned else Color("#52636a")
        style.set_border_width_all(1)
        style.set_content_margin_all(12.)
        card.add_theme_stylebox_override("panel",style)
        var list:=VBoxContainer.new()
        card.add_child(list)
        list.add_theme_constant_override("separation",5)
        var width:=clampf(get_viewport_rect().size.x-64.,72.,274.)
        _label(list,title,18,SILVER,width)
        var region:String=BIOMES[index]
        if here:region+="   ·   You are here"
        if title!=BIOMES[index] or here:_label(list,region,13,VERDIGRIS,width)
        if not note.is_empty():_label(list,note,14,Color("#bac6c8"),width)
        var state:="Equipped" if worn else ("Collected   ·   Click to equip" if owned else "Undiscovered")
        _label(list,state,14,BRASS if owned else Color("#9cabad"),width)
        return card

    func _label(parent:VBoxContainer,caption:String,pt:int,dye:Color,width:float) -> void:
        var l:=Label.new()
        l.text=caption
        l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        l.custom_minimum_size.x=width
        l.add_theme_font_size_override("font_size",pt)
        l.add_theme_color_override("font_color",dye)
        parent.add_child(l)

    func _draw() -> void:
        var unit:=size.x/50.
        if unit<=0.:return
        draw_set_transform(size*.5,0.,Vector2.ONE*unit)
        var accent:Color=ENAMEL[index]
        var bezel:=BRASS if owned else Color("#576469")
        _face=Color("#1a2930") if owned else Color("#131e24")
        _dye=accent if owned else Color("#798689")
        _edge=Color("#f3ddae") if owned else Color("#929e9d")
        if _hot:
            _face=_face.lerp(accent,.118)
            bezel=bezel.lerp(SILVER,.66)
            _dye=_dye.lerp(accent.lightened(.3),.49)
            _edge=_edge.lerp(SILVER,.48)
        # Bevel, an inset enamel field and reflected light on the upper rim.
        draw_circle(Vector2(0,1.3),22.2,Color("#050b10b8"),true,-1.,true)
        draw_circle(Vector2.ZERO,21.8,INK,true,-1.,true)
        draw_circle(Vector2.ZERO,20.6,bezel,false,1.4,true)
        draw_circle(Vector2.ZERO,18.55,_face,true,-1.,true)
        draw_circle(Vector2.ZERO,17.74,bezel.darkened(.41),false,1.,true)
        draw_arc(Vector2.ZERO,19.65,-2.85,-1.2,23,_edge,1.,true)
        draw_arc(Vector2.ZERO,18.15,.42,1.69,18,bezel,1.,true)
        if worn:
            draw_circle(Vector2.ZERO,22.17,Color("#f4ca78"),false,1.45,true)
            _facet([0,17,5,21,0,26,-5,21],INK)
            _facet([0,18,3.8,21,0,25,-3.8,21],BRASS)
            _facet([0,18,0,25,-3.8,21],Color("#fff0b5"))
        if here:
            _facet([-6,-26,6,-26,0,-18],INK)
            _facet([-4.4,-25,4.4,-25,0,-19.5],VERDIGRIS)
            _stroke([-4,-25,4,-25],SILVER,1.)
        if not owned:
            draw_circle(Vector2(0,20.),2.75,INK,true,-1.,true)
            draw_circle(Vector2(0,20.),1.92,bezel,false,1.,true)
        var press:=_down and owned and _hot
        draw_set_transform(size*.5+Vector2.DOWN*unit*(1. if press else 0.),0.,
                Vector2.ONE*unit*(.94 if press else 1.))
        match index:
            0:_frost()
            1:_bloom()
            2:_summit()
            3:_lake()
            4:_tempest()
            5:_canopy()

    func _path(xy:Array) -> PackedVector2Array:
        var points:=PackedVector2Array()
        for i in range(0,xy.size(),2):points.append(Vector2(xy[i],xy[i+1]))
        return points

    func _stroke(xy:Array,dye:Color,weight:=1.4) -> void:
        draw_polyline(_path(xy),dye,weight,true)

    func _facet(xy:Array,dye:Color) -> void:
        draw_colored_polygon(_path(xy),dye)

    func _frost() -> void:
        for i in 6:
            var u:=Vector2.UP.rotated(TAU*i/6.)
            var tangent:=u.orthogonal()
            draw_line(u*2.,u*13.4,_dye,1.78,true)
            draw_polyline(PackedVector2Array([u*10.+tangent*3.,u*7.1,u*10.-tangent*3.]),_edge,1.25,true)
            draw_line(u*4.,u.rotated(PI/3.)*4.,_dye,1.18,true)
        _facet([0,-3.1,2.4,0,0,3.1,-2.4,0],_edge)

    func _bloom() -> void:
        _stroke([-2,12,1,7,0,1],_edge,1.5)
        _facet([0,6,-4,2,-11,2,-8,6,-2,8],_dye)
        _facet([1,9,4,4,11,1,9,6,5,9],_dye)
        _stroke([-9,3,-4,6,0,7,6,7,9,3],_face,1.)
        _facet([-1,1,-7,-2,-10,-9,-5,-7,-1,-3],_dye)
        _facet([1,1,7,-2,10,-9,5,-7,1,-3],_dye)
        _facet([0,-13,-3.8,-7,0,.4,3.8,-7],_edge)
        _stroke([0,-10,0,-4],_face,1.)

    func _summit() -> void:
        _facet([-13,7,-7,-4,-4,-2,1,-11,11,7],_dye.darkened(.38))
        _facet([-4,6,1,-11,4,0,8,7],_dye)
        _stroke([-13,7,-7,-4,-4,-1,1,-11,6,-2,8,-4,13,7],_edge,1.5)
        _stroke([-8,6,-4,-1,-2,1,2,-3,4,-1],_face,1.15)
        _stroke([-2,-5,0,-4,1,-6,4,-4],_edge,1.25)
        _stroke([-10,9,-3,8,4,9,10,8],_edge,1.1)

    func _lake() -> void:
        draw_circle(Vector2(-2,-5),6.3,_edge,true,-1.,true)
        draw_circle(Vector2(.6,-7.2),5.65,_face,true,-1.,true)
        _stroke([-12,2,-6,1,0,3,7,1,12,2],_dye,1.8)
        _stroke([-10,6,-4,5,2,7,10,5],_dye,1.35)
        _stroke([-6,9,0,10,5,9],_edge,1.1)
        _facet([7,-9,8,-6,10,-5,8,-4,7,-2,6,-4,4,-5,6,-6],_dye)

    func _tempest() -> void:
        _stroke([-12,-1,-9,-5,-5,-6,-2,-4],_dye,1.85)
        _stroke([-13,4,-8,0,-5,0,-2,2],_dye,1.5)
        _stroke([2,4,6,5,10,4,13,1],_dye,1.65)
        _stroke([1,9,5,10,9,8],_dye,1.2)
        _facet([2,-12,8,-12,2,-2,7,-2,-5,12,-1,2,-6,2],_edge)
        _stroke([5,-11,-2,0,1,0],_dye,1.)

    func _canopy() -> void:
        _stroke([-12,0,-10,-5,-4,-8,-2,-12,0,-9,5,-10,10,-5,12,0],_dye,1.45)
        _stroke([-10,1,-10,4,-4,6,-2,10,-4,12,0,11,4,12,2,10,4,6,10,4,10,1],_dye,1.64)
        _facet([-9,0,-5,-2,0,-7,5,-2,9,0],_edge)
        _stroke([-6,0,-6,4,6,4,6,0],_edge,1.28)
        _stroke([-2,4,-2,1,0,0,2,1,2,4],_dye,1.32)
