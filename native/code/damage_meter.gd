extends Control

# Use a single canvas for all hits. A burst retains a world position, never
# the target node, so it remains visible when the final blow hides the mesh.
const LIFE:=.92
const LIMIT:=28
const BASE=preload("res://art/cinzel.ttf")
const PanelArt=preload("res://code/damage_panel.gd")
const INK:=Color("#110f25")
const GOLD:=Color("#ffd878")
const IVORY:=Color("#fff9e6")
const PEARL:=Color("#dffff9")
var game
var actors:Array=[]
var rows:Array=[]
var bursts:Array=[]
var elapsed:=0.
var restored:=0.
var _font:=FontVariation.new()
var _serial:=0
var _dirty:=false

func setup(g)->void:
	game=g
	name="CombatNumbers"
	mouse_filter=MOUSE_FILTER_IGNORE
	focus_mode=FOCUS_NONE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_font.base_font=BASE
	_font.variation_opentype={0x77676874:580}
	hide()

func reset()->void:
	hide()
	actors.clear()
	rows.clear()
	bursts.clear()
	_serial=0
	restored=0.
	elapsed=0.
	_dirty=false

func begin(pvp:bool)->void:
	reset()
	var count:int=game.arena.size_mode if pvp else game.companions.size()+1
	for i in count:
		var tag:String=game.profile.hero_name if i==0 else (game.arena.units[i].tag if pvp else game.companions[i-1].tag)
		var data:={"name":tag,"player":i==0,"slot":i,"damage":0.}
		actors.append(data)
		rows.append(data)
	show()
	queue_redraw()

func advance(seconds:float)->void:
	elapsed=seconds
	for i in range(bursts.size()-1,-1,-1):
		if elapsed-bursts[i].start>=LIFE:bursts.remove_at(i)
	visible=not game.town and not game.arena.choosing and (game.arena.state=="battle" or (game.arena.state=="" and game.hud.page=="" and not game.run_finished))
	if visible:queue_redraw()

func _more(a:Dictionary,b:Dictionary)->bool:
	return a.slot<b.slot if a.damage==b.damage else a.damage>b.damage

func rank_party()->void:
	if _dirty:
		rows.sort_custom(_more)
		_dirty=false

func record(index:int,target:Dictionary,amount:float,crit:=false)->void:
	if index<0 or index>=actors.size() or amount<=0.:return
	actors[index].damage+=amount
	_dirty=true
	if index!=0 or not is_instance_valid(target.get("node")):return
	var height:=clampf(float(target.get("plate_height",2.05))*.71,1.,3.55)
	var point:Vector3=target.node.global_position+Vector3.UP*height
	_serial+=1
	var strong:=crit or amount>=950.
	var text:="%.1f"%amount if amount<1. else str(roundi(amount))
	if crit:text+="!"
	var px:=35 if crit else 31 if strong else 23
	var w:=_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px).x
	if bursts.size()>=LIMIT:bursts.pop_front()
	bursts.append({"text":text,"width":w,"point":point,"size":px,"start":elapsed,"strong":strong,"side":1. if _serial%2 else -1.,"lane":0})

func summary()->String:
	if actors.is_empty():return ""
	rank_party()
	var total:float=actors[0].damage
	return "Your damage    %d      ·      %d DPS      ·      Party rank    %d / %d"%[roundi(total),roundi(total/maxf(elapsed,.001)),rows.find(actors[0])+1,rows.size()]

func _draw()->void:
	if not game or actors.is_empty() or not is_instance_valid(game.world.camera):return
	rank_party()
	var occupied:=PanelArt._avoid(game)
	var zoom:=1.
	if game.arena.state=="battle" and game.arena.size_mode>=10:
		zoom=clampf(game.arena.view._zoom,.01,1.)
	var box:=PanelArt._scaled_box(size,mini(5,rows.size()),occupied,zoom)
	if box.has_area():occupied.append(box)
	for b in bursts:
		var mark:=placement(b,occupied)
		if not mark.is_empty():_digits(b,mark)
	draw_set_transform(Vector2.ZERO)
	var arena:bool=game.arena.state=="battle"
	var healer:bool=(game.arena.units[0].school if arena else game.profile.school)==game.Schools.HEALER
	var healed:float=game.arena.units[0].healing if arena else restored
	if zoom!=1.:
		draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*zoom)
		box=Rect2(box.position/zoom,box.size/zoom)
	PanelArt.paint(self,game,rows,elapsed,box,healed if healer else -1.)

func placement(b:Dictionary,occupied:Array[Rect2])->Dictionary:
	var lens:Camera3D=game.world.camera
	if lens.is_position_behind(b.point):return {}
	var center:=lens.unproject_position(b.point)
	var safe:=Rect2(Vector2(17,77),size-Vector2(34,216))
	if not safe.grow(65.).has_point(center):return {}
	var t:=clampf((elapsed-b.start)/LIFE,0.,1.)
	var alpha:=1.-smoothstep(.68,1.,t)
	var scale:=clampf(size.x/1370.,.85,1.12)
	var half:=Vector2((b.width+16.)*.5,b.size*.47+5.)*scale
	center+=Vector2(b.side*(25.+32.*sin(t*1.72)),-8.-81.*(1.-pow(1.-t,1.85)))
	center=center.clamp(safe.position+half,safe.end-half)
	# Try the previous lane first to avoid lateral jitter after another
	# target's number expires. Bounds follow the actual camera each frame.
	var offsets:=[Vector2.ZERO,Vector2(0,-1),Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(1,-1),Vector2(-1,-1),Vector2(0,-2),Vector2(1,1),Vector2(-1,1),Vector2(2,0),Vector2(-2,0)]
	for i in range(-1,offsets.size()):
		var lane:int=b.lane if i<0 else i
		var point:Vector2=center+offsets[lane]*2.*half
		var rect:=Rect2(point-half,2.*half)
		if not safe.grow(1.).encloses(rect):continue
		var free:=true
		for other in occupied:
			if rect.intersects(other):
				free=false
				break
		if free:
			b.lane=lane
			occupied.append(rect)
			return {"center":point,"scale":scale,"alpha":alpha,"age":t}
	return {}

func _digits(b:Dictionary,pose:Dictionary)->void:
	var px:int=b.size
	var s:float=pose.scale
	var a:float=pose.alpha
	var bright:Color=GOLD if b.strong else PEARL
	var tint:Color=IVORY.lerp(bright,smoothstep(.04,.31,pose.age))
	# Upright cut numerals with a quiet shadow.
	draw_set_transform_matrix(Transform2D(Vector2(s,0),Vector2(0,s),pose.center))
	var pen:=Vector2(-b.width*.5-1.,px*.31)
	draw_string_outline(_font,pen+Vector2(0,2),b.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,7,Color(INK,a*.8))
	draw_string_outline(_font,pen,b.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,4,Color(INK,a))
	draw_string(_font,pen+Vector2(0,1.7),b.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,Color(bright.darkened(.44),a))
	draw_string(_font,pen,b.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,Color(tint,a))
