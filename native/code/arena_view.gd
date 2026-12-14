extends Control
const Vesper=preload("res://code/vesper_frames.gd")
const NacreTable=preload("res://code/nacre_table.gd")

# Everything here is measured on the same canvas, including camera projections
# and hit testing. The surplus width of an ultrawide stays open to the scene.
const Schools = preload("res://code/wizard_schools.gd")
const Fieldbook=preload("res://code/arena_fieldbook.gd")
const SpellArt=preload("res://code/spell_art.gd")
const DESIGN := Vector2(1440,810)
const INK := Color("#07121c")
const PAPER := Color("#e8e5da")
const SILVER := Color("#b5c7ce")
const MUTED := Color("#8da5b3")
const GOLD := Color("#d0bd93")
const SEA := Color("#a3e1cf")
const ICE := Color("#bbcffa")
const RULE := Color("#89a9b458")
const SHADE := Color("#040d15de")
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const MID := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const KEY_STEP := 57.
const BAR_Y := 726.
const SPELL_BAR := Rect2(543,BAR_Y-5.,354,66)
const PLATE := Vector2(99,28)
const ROW := Vector2(211,43)
const ROW_STEP := 46.
const STRAIT_SCORE := Rect2(490,0,460,116)
const STRAIT_TIP := Rect2(400,655,640,40)
const STRAIT_NOTICE := Rect2(392,615,656,39)
const CUE := Rect2(361,695,718,24)
const SIDES := ["Allies","Rivals"]
const TEAM_COLORS := [SEA,Color("#ffc077"),Color("#cba4ff")]
const FORMATS := [2,3,5,222]
const MOON_OFFSET := 132.
const TRIO_CLOCK := Rect2(553,0,334,112)
const PATH_NOTES := ["Direct heals and group wards","Regrow health over time","Rescue allies below half health","Echo heals to a second ally","Grow three buds for a burst","Heal again as the tide turns"]
const PATH_INKS := [Color("#e4eccb"),Color("#acd590"),Color("#ffdb91"),Color("#abcff1"),Color("#edbaba"),Color("#80ddd7")]

var arena
var _heading: Font
var _body: Font
var _origin := Vector2.ZERO
var _zoom := 1.
var _canvas := Rect2()
var _page := ""
var _boxes := {}
var _plates := {}
var _hover := ""
var _town_hint := false
var _menu_size:=Vector2.ZERO
var _pad_hints:=false

func setup(a) -> void:
	arena = a
	_heading = arena.game.hud.letters
	_body = arena.game.hud.words
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()

func _process(_delta: float) -> void:
	# The arena clock stops at Stillwater College. Invalidate the hint when another HUD
	# page opens or an expedition begins, without repainting every frame.
	if arena == null: return
	if (arena.choosing or arena.state in ["lobby","paused","result"]) and _pad_hints!=_controller():queue_redraw()
	var show_hint: bool = arena.state == "" and not arena.choosing and arena.game.town and arena.game.hud.page == "" and arena.game.hud.visible
	if arena.state=="" and not arena.choosing and arena.game.companions.size()>=19:queue_redraw()
	if show_hint != _town_hint:
		_town_hint = show_hint
		queue_redraw()

func _layout() -> void:
	_zoom = maxf(.01,minf(size.x/DESIGN.x,size.y/DESIGN.y))
	_origin = (size-DESIGN*_zoom)*.5
	_canvas = Rect2(-_origin/_zoom,size/_zoom)
	_boxes.clear()
	_plates.clear()
	_page = "schools" if arena.choosing else arena.state
	match _page:
		"schools","lobby":
			_menu_size=size
			for i in Schools.NAMES.size():
				_boxes["school%d" % i] = Rect2(61,201+34*i,166,32)
			for i in range(1,Schools.ASPECTS.size()):
				_boxes["class%d" % i] = Rect2(61,445+34*(i-1),166,32)
			_boxes.nacre = Rect2(61,445+34*(Schools.ASPECTS.size()-1),166,32)
			for i in PATH_NOTES.size():
				_boxes["path%d" % i] = Rect2(1030,187+70*i,349,67)
			_boxes.close = Rect2(61,660,214,44)
			if _page == "lobby":
				for i in PATH_NOTES.size():
					_boxes["path%d" % i] = Rect2(1022+184*(i%2),557+50*floori(i/2.),179,45)
				for i in FORMATS.size():
					_boxes["mode%d"%FORMATS[i]] = Rect2(259+i*103,72,98,42)
				_boxes.start = Rect2(284,660,383,44)
				for i in 3:
					_boxes["watch%d"%[5,10,20][i]]=Rect2(259+i*137,714,133,44)
				_boxes.beacons = Rect2(1022,727,179,43)
				_boxes.strait = Rect2(1206,727,179,43)
		"paused":
			_boxes.attune=Rect2(547,300,346,45)
			_boxes.resume = Rect2(547,353,346,45)
			_boxes.lobby = Rect2(547,406,346,45)
			_boxes.camera = Rect2(547,459,346,45)
			_boxes.close = Rect2(547,512,346,45)
		"result":
			_boxes.again = Rect2(359,627,211,45)
			_boxes.lobby = Rect2(617,627,196,45)
			_boxes.close = Rect2(865,627,216,45)
		"battle":
			for i in 6:
				_boxes["spell%d" % (i+1)] = Rect2(550+i*KEY_STEP,BAR_Y,KEY_STEP-3.,56)
			_position_units()

func _logical(pos: Vector2) -> Vector2:
	return (get_global_transform_with_canvas().affine_inverse()*pos-_origin)/_zoom

func pick(pos: Vector2) -> String:
	if arena == null: return ""
	var page:String="schools" if arena.choosing else arena.state
	if page not in ["schools","lobby"] or page!=_page or size!=_menu_size:_layout()
	return _at(_logical(pos))

func _at(point: Vector2) -> String:
	for key in _boxes:
		if _boxes[key].has_point(point):
			if key.begins_with("unit") and arena.units[key.substr(4).to_int()].hp <= 0.:
				return "hud"
			return key
	if _page=="battle" and SPELL_BAR.has_point(point):return "hud"
	if _page=="battle" and (arena.size_mode>=10 or arena.elimination):
		if _strait_score_box().has_point(point) or _rival_box().has_point(point):return "hud"
		for side in 2:
			if _strait_roster_box(side).has_point(point):return "hud"
		if arena.notice!="" and STRAIT_NOTICE.has_point(point):return "hud"
	if _page=="battle" and arena.crown.active and Rect2(498,0,444,110).has_point(point):return "hud"
	for index in _plates:
		if _plates[index].has_point(point): return "unit%d" % index
	if _page=="battle" and arena.size_mode==5:
		for side in 2:
			if Rect2(_team_origin(side)-Vector2(0,37),Vector2(ROW.x,266)).has_point(point):return "hud"
	if _page=="battle" and arena.team_count==3:
		if TRIO_CLOCK.has_point(point):return "hud"
		for side in 3:
			if Rect2(_team_origin(side)-Vector2(0,37),Vector2(ROW.x,126)).has_point(point):return "hud"
	return ""

func _team_origin(side:int)->Vector2:
	return Vector2(32. if side==0 else 1197.,52.+(MOON_OFFSET if side==2 else 0.))

func _strait_roster_box(side:int) -> Rect2:
	# Include space between companies and the whole clickable area.
	var height:float=arena.size_mode*ROW_STEP
	if arena.size_mode==20:height=20.*26.+3.*5.
	return Rect2(_team_origin(side)-Vector2(8,40),Vector2(ROW.x+16,44+height))

func _strait_score_box() -> Rect2:
	if not arena.units.is_empty() and arena.units[0].hp<=0.:
		return STRAIT_SCORE.grow_side(SIDE_BOTTOM,24.)
	return STRAIT_SCORE

func _team_color(side:int)->Color:
	if arena.team_count==3 or arena.size_mode>=10 or arena.elimination:return TEAM_COLORS[side]
	return SEA if side==0 else ICE

func _team_name(side:int)->String:
	return arena.TEAM_NAMES[side] if arena.team_count==3 or arena.size_mode>=10 or arena.elimination else SIDES[side]

func _position_units() -> void:
	var camera: Camera3D = arena.game.world.camera
	var rows := [0,0,0]
	var occupied: Array[Rect2] = [Rect2(302,690,840,106), Rect2(568,0,304,87),
		Rect2(24,0,226,194), Rect2(1190,0,226,194)]
	if arena.crown.active:occupied[1]=Rect2(490,0,460,116)
	if arena.size_mode==5:
		occupied[2].size.y=286.
		occupied[3].size.y=286.
	if arena.size_mode>=10 or arena.elimination:
		occupied[1]=_strait_score_box()
		occupied[2]=_strait_roster_box(0)
		occupied[3]=_strait_roster_box(1)
		occupied.append(STRAIT_TIP)
		var rival:=_rival_box()
		if rival.has_area():occupied.append(rival.grow(6.))
	if arena.team_count==3:
		occupied[1]=TRIO_CLOCK
		occupied[2]=Rect2(24,0,226,148)
		occupied[3]=Rect2(1190,0,226,148+MOON_OFFSET)
	if arena.size_mode<10 and not arena.elimination and SPELL_BAR.has_point(_logical(get_viewport().get_mouse_position())):
		occupied.append(STRAIT_TIP)
	if arena.notice!="":occupied.append(STRAIT_NOTICE)
	var faces: Dictionary = {}
	# One projection frame for the whole roster, including the sixteen
	# corners of the two animated fittings on each visible wizard.
	var to_ui:=get_global_transform_with_canvas().affine_inverse()
	var to_eye:=camera.global_transform.affine_inverse() if is_instance_valid(camera) else Transform3D.IDENTITY
	for index in arena.units.size():
		var unit: Dictionary = arena.units[index]
		var side: int = unit.team
		var row:int=rows[side]
		var dense:bool=arena.size_mode==20
		var y:=row*26.+floorf(row/5.)*5. if dense else row*ROW_STEP
		_boxes["unit%d" % index] = Rect2(_team_origin(side)+Vector2(0,y),Vector2(ROW.x,25.) if dense else ROW)
		rows[side] += 1
		if unit.hp <= 0. or not is_instance_valid(unit.node) or not is_instance_valid(camera): continue
		var point: Vector3 = unit.node.global_position + Vector3.UP*1.94
		if (to_eye*point).z>=-camera.near:continue
		var pos := (to_ui*camera.unproject_position(point)-_origin)/_zoom
		if arena.size_mode==20 and not _canvas.grow(65.).has_point(pos):continue
		var face := Rect2(pos-Vector2(29,22),Vector2(58,44))
		# Protect the actual animated fittings. The shoulder piece changes with the school.
		for path in [^"Joint0/Joint1/Joint2/Joint10/Headpiece", ^"Joint0/Joint1/Joint2/ShoulderRelic"]:
			var part := unit.figure.get_node_or_null(path) as MeshInstance3D
			if not is_instance_valid(part) or not part.visible: continue
			var box:=part.get_aabb()
			var world:=part.global_transform
			for i in 8:
				var corner:=world*box.get_endpoint(i)
				if (to_eye*corner).z>=-camera.near:continue
				face=face.expand((to_ui*camera.unproject_position(corner)-_origin)/_zoom)
		occupied.append(face.grow(3.))
		if _canvas.has_point(pos): faces[index]=Vector2(pos.x,minf(face.position.y,pos.y-31.))
	# Reserve the first free space above a cluster for the active rival.
	var order:=faces.keys()
	if faces.has(arena.target):
		order.erase(arena.target)
		order.push_front(arena.target)
	if arena.size_mode>=10 and faces.has(arena.heal_target):
		order.erase(arena.heal_target)
		order.push_front(arena.heal_target)
	if arena.size_mode==20:
		# Keep the focus pair and nearby combatants legible. Never displace
		# a label across the field just to squeeze in all forty names.
		var eye:=_canvas.get_center()
		order.sort_custom(func(i:int,j:int):
			var a:Vector2=faces[i]
			var b:Vector2=faces[j]
			return eye.distance_squared_to(a)<eye.distance_squared_to(b))
		for id:int in [arena.spectator,arena.target,arena.heal_target]:
			if order.has(id):
				order.erase(id)
				order.push_front(id)
	for index in order:
		if arena.size_mode==20 and _plates.size()>=8:break
		var near:Vector2=faces[index]
		var plate:=_fit_plate(near,occupied)
		if arena.size_mode==20 and near.distance_squared_to(plate.get_center())>115.*115.:continue
		if plate.has_area():
			_plates[index]=plate
			occupied.append(plate.grow(7. if arena.size_mode>=10 else 4.))

func _fit_plate(near:Vector2,occupied:Array[Rect2]) -> Rect2:
	var upper:=_canvas.position+Vector2(6,9)
	var lower:=_canvas.end-PLATE-Vector2(6,8)
	var home:=(near-Vector2(PLATE.x*.5,PLATE.y+6.)).round().clamp(upper,lower)
	# Search upward and to either side first. Fixed team rows remain available
	# even for a wizard outside the viewport.
	var best:=Rect2()
	var cost:=INF
	for step in (7 if arena.size_mode==20 else 19):
		var y:=home.y+ceilf(step*.5)*(PLATE.y+6.)*(-1. if step%2==1 else 1.)
		if y<upper.y or y>lower.y:continue
		var delta:=absf(y-home.y)*(1.25 if y>home.y else 1.)
		if delta>=cost:continue
		for side in [-1,1]:
			var candidate:=Rect2(Vector2(home.x,y),PLATE)
			for attempt in occupied.size()+1:
				if candidate.position.x<upper.x or candidate.position.x>lower.x:break
				var distance:=delta+absf(candidate.position.x-home.x)*.83
				if distance>=cost:break
				var free:=true
				for obstacle in occupied:
					if candidate.intersects(obstacle):
						candidate.position.x=floorf(obstacle.position.x-PLATE.x) if side<0 else ceilf(obstacle.end.x)
						free=false
						break
				if free:
					if distance<1.:return candidate
					best=candidate
					cost=distance
					break
	return best

func _draw() -> void:
	if arena == null or size.x < 1.: return
	_layout()
	# A quick entry can happen before the first idle process. Track the
	# actual draw, so the college hint never remains over party portraits.
	_town_hint=_page=="" and arena.game.town and arena.game.hud.page=="" and arena.game.hud.visible
	_pad_hints=_controller()
	_hover = "" if _pad_hints and _page in ["schools","lobby"] else _at(_logical(get_viewport().get_mouse_position()))
	draw_set_transform(_origin,0.,Vector2.ONE*_zoom)
	match _page:
		"lobby","schools": _school_list()
		"battle": _match_hud()
		"paused": _pause()
		"result": _result()
		"":
			if not _town_hint and arena.game.companions.size()>=19 and arena.game.hud.page=="" and arena.game.hp>0.:
				var camera:Camera3D=arena.game.world.camera
				var tip:=_logical(camera.unproject_position(arena.game.player.position+Vector3.UP*2.82))
				var hook:=PackedVector2Array([tip+Vector2(-9,-5),tip,tip+Vector2(9,-5)])
				draw_polyline(hook,SHADE,5.,true)
				draw_polyline(hook,PAPER,2.,true)
				draw_circle(tip+Vector2(0,-7),2.6,SEA,true,-1.,true)

func _text(x: float,y: float,w: float,caption: String,px: int,tint: Color,align := LEFT,large := false) -> void:
	var font: Font = _heading if large else _body
	var at := Vector2(x,y)
	draw_string_outline(font,at,caption,align,w,px,2,SHADE)
	draw_string(font,at,caption,align,w,px,tint)

func _fade(box: Rect2,first: Color,last: Color,down := false) -> void:
	var p := box.position
	var q := box.end
	var colors := PackedColorArray([first,first,last,last] if down else [first,last,last,first])
	draw_polygon(PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y)]),colors)

func _line(x: float,y: float,w: float,ink := RULE) -> void:
	draw_line(Vector2(x,y),Vector2(x+w,y),ink,1.)

func _action(action: String,binding: String,caption: String,primary := false) -> void:
	var box: Rect2 = _boxes[action]
	var over := _hover == action
	var tint := SEA if over else GOLD if primary else SILVER
	var p := box.position
	if over or primary:
		_fade(box,Color(tint,.16 if over else .095),Color(tint,.03))
	_line(p.x,box.end.y,box.size.x,Color(tint,.8 if over else .44))
	var inset:=maxf(62.,ceilf(_body.get_string_size(binding,LEFT,-1,16).x)+21.)
	_text(p.x+13,p.y+28,inset-19.,binding,16,tint)
	_text(p.x+inset,p.y+29,box.size.x-inset-8.,caption,19,PAPER if primary or over else SILVER)

func _controller()->bool:
	var pad=arena.game.get("harbor_pad")
	return pad!=null and pad.using_pad

func _keys()->Array:
	return arena.game.harbor_pad.bindings() if _controller() else ["1","2","3","4","5","6"]

func _tactic(page:Array,labels:Array,ink:Color)->void:
	# Use the live spell bindings, including Mist Step for the Silkblade.
	var x:=248.
	for slot in page[5]:
		var legend:String=labels[slot-1]
		var span:=maxf(23.,ceilf(_body.get_string_size(legend,LEFT,-1,15).x)+9.)
		var cell:=Rect2(x,621,span,23)
		draw_rect(cell,Color(ink,.11))
		draw_rect(cell,Color(ink,.48),false,1.)
		_text(x,638,span,legend,15,PAPER,MID)
		x+=span+6.
	var tip:String=page[6]
	var px:=16
	while px>13 and _body.get_string_size(tip,LEFT,-1,px).x>663.-x:px-=1
	_text(x+4,638,663.-x,tip,px,ink)

func _school_list() -> void:
	var lobby := _page == "lobby"
	var chosen: int = arena.game.profile.school
	var current:int=arena.game.schools.aspect_for(chosen)
	var aspect:int=arena.preview_aspect
	var shown: int = clampi(arena.preview,0,Schools.NAMES.size()-1)
	var path: int = arena.preview_path if arena.preview_path>=0 else arena.game.profile.healing_path
	var tone: Color = PATH_INKS[path] if shown==Schools.HEALER else Schools.aspect_color(shown,aspect)
	var nacre:bool=arena.preview_nacre
	var frost:bool=shown==1 and aspect==0
	var spells:Array=arena.game.nacre_spells.BOOK if nacre else Schools.BOOK[1] if frost else arena.game.schools.book(shown,path,aspect)
	var timed:bool=arena.state!=""
	var page:=Fieldbook.page(shown,path,aspect,nacre) if timed else []
	var pad:=_controller()
	var labels:=_keys()
	if not lobby: draw_rect(_canvas,Color("#030b158c"))
	# The veil ends before the living wizard on the right.
	draw_rect(Rect2(_canvas.position,Vector2(634.-_canvas.position.x,_canvas.size.y)),Color("#06111af1"))
	_fade(Rect2(634,_canvas.position.y,247,_canvas.size.y),Color("#06111af1"),Color("#06111a00"))
	_text(62,49,595,"Local AI    ·    90 s    ·    Final spell opens after 7 s" if lobby else "Wizard    /    "+str(arena.game.profile.hero_name),17,MUTED)
	_text(60,109,400,"Arena" if lobby else "Schools",46,PAPER,LEFT,true)
	if lobby:
		for mode in FORMATS:
			var key := "mode%d" % mode
			var area: Rect2 = _boxes[key]
			var active: bool = arena.watch_size==0 and arena.format_id() == mode
			var ink := SEA if _hover == key else GOLD if active else MUTED
			if active or _hover==key:_fade(area,Color(ink,.14),Color(ink,.02),true)
			_text(area.position.x,101,area.size.x,"2v2v2" if mode==222 else "%d v %d" % [mode,mode],23,ink,MID,true)
			_line(area.position.x,area.end.y,area.size.x,ink if active or _hover == key else RULE)
		_text(467,67,200,"Left / right    Format" if pad else "Tab    Change format",15,MUTED,RIGHT)
	_line(61,137,606)
	_text(69,181,160,"School & class",18,SILVER,LEFT,true)
	var title:String="Nacrewing" if nacre else Schools.NAMES[1] if frost else arena.game.schools.title(shown,path,aspect)
	var role:String="Flight and control" if nacre else arena.CLASS_ROLE[aspect] if aspect else Schools.ROLES[shown]
	var name_w:=ceilf(_heading.get_string_size(title,LEFT,-1,23).x)+3.
	_text(249,182,name_w,title,23,tone,LEFT,true)
	_text(261+name_w,181,406.-name_w,role,17,SILVER,RIGHT)
	for i in Schools.NAMES.size():
		var box: Rect2 = _boxes["school%d" % i]
		var p := box.position
		var active := i == shown and aspect==0 and not nacre
		var equipped_school:bool=i==chosen and current==0 and not arena.game.profile.nacrewing
		if active:
			_fade(box,Color(tone,.14),Color(tone,0.))
			draw_line(p+Vector2(0,4),p+Vector2(0,31),tone,2.)
		_text(p.x+13,p.y+23,21,str(i+1),16,tone if active else MUTED)
		_text(p.x+42,p.y+24,107,Schools.NAMES[i],17,PAPER if active or equipped_school else SILVER)
		if equipped_school:
			_mark(p+Vector2(151,18),0,GOLD)
	_line(61,441,166,Color(GOLD,.56))
	for i in range(1,Schools.ASPECTS.size()+1):
		var wyvern:=i==Schools.ASPECTS.size()
		var box:Rect2=_boxes["nacre" if wyvern else "class%d"%i]
		var p:=box.position
		var active:=nacre if wyvern else aspect==i
		var worn:bool=arena.game.profile.nacrewing if wyvern else current==i
		var ink:Color=Schools.COLORS[1] if wyvern else Schools.aspect_color(arena.CLASS_SCHOOL[i],i)
		var label:String="Nacrewing" if wyvern else Schools.ASPECTS[i]
		_fade(box,Color(ink,.23 if active else .09),Color(ink,.014))
		if active:draw_line(p+Vector2(0,4),p+Vector2(0,31),ink,2.)
		_text(p.x+10,p.y+24,25,"F9" if wyvern else Schools.CLASS_KEYS[i],15,ink)
		_text(p.x+37,p.y+24,109,label,17,PAPER if active else ink)
		if worn:_mark(p+Vector2(151,18),0,GOLD)
	draw_line(Vector2(237,164),Vector2(237,650),RULE,1.)
	for i in 5:
		var spell: Dictionary = spells[i]
		var y := 228.+i*65.
		var crest:=Rect2(249,y-20,48,48)
		draw_texture_rect(_preview_icon(shown,path,i+1,aspect),crest,false)
		SpellArt.bezel(self,crest.grow(2.),false,false)
		var key:String=labels[i]
		var label_w:=maxf(17.,ceilf(_body.get_string_size(key,LEFT,-1,14).x)+6.)
		draw_rect(Rect2(crest.end.x-label_w,y+12,label_w,17),Color("#040909ed"))
		_text(crest.end.x-label_w,y+25,label_w,key,14,PAPER,MID)
		_text(307,y,253,spell.title,19,PAPER)
		var timing:String="100% charge" if i==4 and not timed else _seconds(spell.cd)
		_text(562,y,105,timing,16,MUTED,RIGHT)
		var desc:String=page[i] if timed else spell.text
		if not timed and aspect==Schools.SILKBLADE and i==4:
			desc="Dash to empower %s or %s once for 3 s."%[labels[2],labels[4]]
		if not timed and shown==Schools.HEALER and path==0:
			if i==0:desc="Hold %s to mend your ally or the most wounded."%labels[0]
			if i==1:desc="Cycle allies with up / down, then press %s."%labels[1] if pad else "Click an ally or portrait, then press 2 to heal."
		if _body.get_string_size(desc,LEFT,-1,16).x<=360.:
			_text(307,y+23,360,desc,16,SILVER)
		else:
			draw_multiline_string(_body,Vector2(307,y+16),desc,LEFT,360.,14,2,SILVER)
		if i < 4: _line(304,y+37,363,Color("#809da82f"))
	_line(256,550,411)
	var help:="Up / down   Class      %s / %s   Path      %s   Equip"%[labels[3],labels[4],labels[5]] if pad else "1–7   Schools       ·       8, 9, 0, F7–F9   Classes"
	_text(249,578,418,help,17,SILVER)
	_mark(Vector2(267,603),0,GOLD)
	var equipped:String="Healer    ·    "+_path_name(arena.game.profile.healing_path) if chosen==Schools.HEALER else arena.game.schools.title(chosen)
	_text(283,609,384,"Equipped    ·    "+equipped,16,GOLD)
	if timed:_tactic(page,labels,tone)
	if lobby:_leaderboard(chosen,shown,path)
	else:_healing_paths(chosen,shown,path)
	if lobby:
		var size_label:String=arena.format_label() if not arena.watch_size else "%dv%d"%[arena.watch_size,arena.watch_size]
		_action("start",labels[0] if pad else "Enter","Start "+size_label+"    ·    "+arena.game.schools.title(chosen),true)
		_action("close",labels[1] if pad else "Esc","Return to College")
		var binding:String=arena.game.harbor_pad.bindings()[6] if pad else arena.game.key_label(KEY_L)
		_text(74,742,48,binding,16,GOLD)
		_text(116,743,140,"Last Watch",19,PAPER,LEFT,true)
		for count in [5,10,20]:
			var id:="watch%d"%count
			var rect:Rect2=_boxes[id]
			var on:bool=count==arena.watch_size
			var ink:=GOLD if on else SEA if _hover==id else SILVER
			if on or _hover==id:_fade(rect,Color(ink,.16),Color(ink,.03))
			_text(rect.position.x,743,rect.size.x,"%d v %d"%[count,count],21,ink,MID,true)
			_line(rect.position.x,rect.end.y,rect.size.x,Color(ink,.8 if on else .32))
		_action("beacons",labels[2] if pad else arena.game.key_label(KEY_N),"Beacons 5v5")
		_action("strait","R3" if pad else arena.game.key_label(KEY_G),"Strait 10v10")
		_text(1022,794,363,"Capture points    ·    Respawn in 6 s",15,MUTED,MID)
		if arena.notice.is_empty() and not arena.book_error:
			_text(62,784,605,"Elimination    ·    One life per wizard    ·    Unranked",16,GOLD if arena.watch_size else SILVER,MID)
	else:
		_action("close",labels[1] if pad else "Esc","Cancel")
	if arena.book_error:
		_text(62,784 if lobby else 746,606,"Could not save. Choose again to retry.",17,GOLD)
	elif not arena.notice.is_empty():
		_text(62,784 if lobby else 746,606,arena.notice,17,SEA)

func _path_name(index:int) -> String:
	return "Classic" if index==0 else arena.game.schools.title(Schools.HEALER,index)

func _fit_name(label:String,span:float,pt:int) -> String:
	if _body.get_string_size(label,LEFT,-1,pt).x<=span:return label
	while not label.is_empty() and _body.get_string_size(label+"…",LEFT,-1,pt).x>span:
		label=label.left(-1)
	return label+"…"

func _leaderboard(chosen:int,shown:int,path:int) -> void:
	var mode:int=arena.format_id()
	var trio:=mode==222
	var rows:Array=arena.game.profile.arena_ladder[str(mode)]
	var order:Array=arena.Ladder.standings(rows)
	var mine:Dictionary=rows[0]
	_fade(Rect2(912,_canvas.position.y,103,_canvas.size.y),Color("#06111a00"),Color("#06111af6"))
	draw_rect(Rect2(1015,_canvas.position.y,_canvas.end.x-1015.,_canvas.size.y),Color("#06111af6"))
	if arena.watch_size:_watch_chart(arena.watch_size)
	else:_standings(mode,trio,rows,order,mine)
	_path_buttons(chosen,shown,path)

func _standings(mode:int,trio:bool,rows:Array,order:Array,mine:Dictionary)->void:
	_text(1030,48,350,"LOCAL ARENA    /    %s    /    VS AI"%arena.format_label(),15,SEA)
	_text(1028,92,360,"Leaderboard",35,PAPER,LEFT,true)
	_line(1030,108,350,GOLD)
	_text(1030,138,353,"Your rating    %d      ·      Peak    %d"%[mine.rating,mine.peak],18,GOLD)
	_text(1030,166,350,"%d wins     %d losses     %d draws"%[mine.wins,mine.losses,mine.draws],15,SILVER)
	_line(1030,182,350)
	_text(1030,206,31,"#",15,MUTED)
	_text(1065,206,140,"Wizard",15,MUTED)
	if trio:_text(1170,206,72,"Team",15,MUTED)
	_text(1240 if trio else 1206,206,53 if trio else 87,"Wins",15,MUTED,RIGHT)
	_text(1300,206,80,"Rating",15,MUTED,RIGHT)
	for idx in order.size():
		var id:int=order[idx]
		var data:Dictionary=rows[id]
		var y:=(228.+idx*19.) if mode==5 else 235.+idx*32.
		var color:=PAPER if id else SEA
		var nameplate:String=arena.TITLES[id] if id else arena.game.profile.hero_name
		if id==0:
			_fade(Rect2(1022,y-15,367,18) if mode==5 else Rect2(1022,y-22,367,30),Color(SEA,.19),Color(SEA,.04))
			draw_line(Vector2(1022,y-(15 if mode==5 else 22)),Vector2(1022,y+(3 if mode==5 else 8)),SEA,2.)
		_text(1030,y,31,str(arena.Ladder.place(rows,id)),16,GOLD if data.rating==rows[order[0]].rating else MUTED)
		var span:=100. if trio else 144.
		_text(1065,y,span,_fit_name(nameplate,span,17),17,color)
		if trio:
			var side:=floori(id/2.)
			_mark(Vector2(1176,y-5),side,_team_color(side))
			_text(1189,y,56,_team_name(side),15,_team_color(side))
		_text(1240 if trio else 1210,y,53 if trio else 83,str(data.wins),16,SILVER,RIGHT)
		_text(1300,y,80,str(data.rating),16 if mode==5 else 18,color,RIGHT,true)
	_line(1030,412,350)
	_text(1030,438,355,"Win +25     ·     Loss −15     ·     Draw 0",16,SILVER)
	_text(1030,463,355,"+5 to the winning damage + healing leader",15,MUTED)

func _watch_chart(count:int)->void:
	_text(1030,48,350,"ELIMINATION    /    %dv%d    /    VS AI"%[count,count],15,SEA)
	_text(1028,92,360,"The Last Watch",32,PAPER,LEFT,true)
	_line(1030,108,350,GOLD)
	_text(1030,139,350,"Defeat every rival. No respawns.",18,GOLD)
	_text(1030,165,350,"90 s    ·    Most survivors, then most health",16,SILVER)
	# The chart and the playable field share cover and formation coordinates.
	var center:=Vector2(1205,293)
	var scale_xz:=Vector2(9.,8.) if count>=10 else Vector2(14.,12.)
	var rocks:Array=arena.Strait.PILLARS if count>=10 else arena.crown.PILLARS
	_fade(Rect2(1030,180,350,230),Color("#142d36"),Color("#0c1a21"),true)
	for i in range(-4,5):
		_line(1031,center.y+i*24.,348,Color(SEA,.058))
		draw_line(center+Vector2(i*36.,-112.),center+Vector2(i*36.,115.),Color(SEA,.15 if i==0 else .058))
	for rock:Vector3 in rocks:
		var at:=center+Vector2(rock.x,rock.z)*scale_xz
		var seal:=PackedVector2Array([at+Vector2(-7,-6),at+Vector2(2,-10),at+Vector2(9,0),at+Vector2(3,8),at+Vector2(-8,7)])
		draw_colored_polygon(seal,Color("#526267"))
		draw_polyline(seal,Color("#b09e72"),1.,true)
	for side in 2:
		var tint:Color=TEAM_COLORS[side]
		for slot in count:
			var spot:Vector3=arena.LastWatch.spawn(side,slot) if count>=10 else arena.LastWatch.chevron(side,slot)
			var mark:=center+Vector2(spot.x,spot.z)*scale_xz
			if side==0 and slot==0:
				draw_colored_polygon(PackedVector2Array([mark+Vector2(-5,-6),mark+Vector2(7,0),mark+Vector2(-5,6)]),GOLD)
			else:_mark(mark,side,tint)
		_text(1042+side*193,402,136,arena.TEAM_NAMES[side],16,tint,LEFT if side==0 else RIGHT,true)
	_text(1030,440,350,"You and %d allies    ·    %d rivals"%[count-1,count],17,PAPER)
	_text(1030,464,350,"+%d XP per team kill    ·    No rating change"%arena.game.season.KILL_XP,16,MUTED)

func _path_buttons(chosen:int,shown:int,path:int)->void:
	_text(1030,503,350,"Healer paths",23,PAPER,LEFT,true)
	var controls:="Shoulder buttons to preview a path." if _controller() else "Click a path or press F1–F6."
	_text(1030,532,354,_fit_name(PATH_NOTES[path] if shown==Schools.HEALER else controls,354,16),16,SILVER)
	for i in PATH_NOTES.size():
		var box:Rect2=_boxes["path%d"%i]
		var p:=box.position
		var active:=shown==Schools.HEALER and path==i
		var worn:bool=chosen==Schools.HEALER and arena.game.profile.healing_path==i
		var ink:Color=PATH_INKS[i]
		_fade(box,Color(ink,.18 if active else .06),Color(ink,.015))
		if worn:_line(p.x,box.end.y,box.size.x,ink)
		draw_texture_rect(_preview_icon(Schools.HEALER,i,4),Rect2(p+Vector2(4,6),Vector2(33,33)),false)
		_text(p.x+43,p.y+28,28,"F%d"%(i+1),14,ink)
		_text(p.x+71,p.y+28,106,_fit_name(_path_name(i),105,16),16,ink if active or worn else PAPER)

func _healing_paths(chosen:int,shown:int,path:int) -> void:
	# Keep the middle of the canvas open for the live wizard in the lobby.
	_fade(Rect2(927,_canvas.position.y,112,_canvas.size.y),Color("#06111a00"),Color("#06111af1"))
	draw_rect(Rect2(1039,_canvas.position.y,_canvas.end.x-1039.,_canvas.size.y),Color("#06111af1"))
	_text(1039,109,343,"Healer paths",34,PAPER,LEFT,true)
	_line(1039,137,340)
	_text(1039,165,340,"Choose a path to equip Healer.",17,SILVER)
	for i in PATH_NOTES.size():
		var box:Rect2=_boxes["path%d"%i]
		var p:=box.position
		var ink:Color=PATH_INKS[i]
		var worn:bool=chosen==Schools.HEALER and arena.game.profile.healing_path==i
		var active:=shown==Schools.HEALER and path==i
		if active or worn:
			_fade(box,Color(ink,.16 if active else .07),Color(ink,.015))
			draw_line(p+Vector2(0,4),p+Vector2(0,63),ink if active else GOLD,2.)
		_text(p.x+10,p.y+39,31,"F%d"%(i+1),16,ink if active or worn else MUTED)
		var emblem:=Rect2(p+Vector2(41,12),Vector2(42,42))
		draw_texture_rect(_preview_icon(Schools.HEALER,i,4),emblem,false)
		draw_rect(emblem,Color(ink,.85),false,1.)
		_text(p.x+91,p.y+29,218,_path_name(i),21,ink if active else PAPER,LEFT,true)
		_text(p.x+91,p.y+51,252,PATH_NOTES[i],15,SILVER)
		if worn:_mark(p+Vector2(331,22),0,GOLD)
		if i<PATH_NOTES.size()-1:_line(p.x+91,box.end.y+1.,252,Color("#809da82f"))
	_line(1039,619,340)
	_text(1039,651,340,"Use the shoulders to preview paths." if _controller() else "Hover to preview the five spells.",16,MUTED)
	_text(1039,677,340,"Press %s to equip."%_keys()[0] if _controller() else "Click a path or press F1–F6.",16,SILVER)

func _path_crest(at:Vector2,index:int,ink:Color) -> void:
	draw_circle(at,18.,Color(ink,.07),true,-1.,true)
	draw_arc(at,18.,-.76*PI,.76*PI,31,Color(ink,.54),1.,true)
	match index:
		0:
			for v in [Vector2.UP,Vector2.RIGHT]:
				draw_line(at-9.*v,at+9.*v,ink,3.,true)
			draw_circle(at,3.,PAPER,true,-1.,true)
		1:
			var leaf:=PackedVector2Array([at+Vector2(-7,8),at+Vector2(-7,-2),at+Vector2(-3,-7),at+Vector2(9,-10),at+Vector2(7,2),at+Vector2(2,7),at+Vector2(-7,8)])
			draw_polyline(leaf,ink,1.6,true)
			draw_line(at+Vector2(-10,11),at+Vector2(4,-4),ink,1.7,true)
		2:
			draw_circle(at,4.,ink,true,-1.,true)
			for j in 8:
				var ray:=Vector2.from_angle(j*PI*.25)
				draw_line(at+ray*7.,at+ray*(12. if j%2==0 else 9.),ink,1.55,true)
		3:
			for j in [-1,1]:
				draw_arc(at+Vector2(0,4*j),7.,-.28*PI if j<0 else .72*PI,1.03*PI if j<0 else 2.03*PI,18,ink,1.6,true)
			draw_circle(at,1.6,ink,true,-1.,true)
		4:
			for j in 5:
				var petal:=Vector2.UP.rotated(j*TAU/5.)
				draw_circle(at+petal*7.,3.7,ink,false,1.5,true)
			draw_circle(at,2.,GOLD,true,-1.,true)
		5:
			for j in [-1,0,1]:
				var wave:=PackedVector2Array()
				for k in 17:
					wave.append(at+Vector2(k*1.25-10.,j*6.+1.8*sin(k*PI/8.)))
				draw_polyline(wave,ink,1.65,true)

func _seconds(value: float) -> String:
	return str(value).trim_suffix(".0")+" s"

func _mark(center: Vector2,team: int,tint: Color) -> void:
	if team == 0:
		draw_arc(center,6.,-.27,PI*1.63,19,tint,1.55,true)
		draw_circle(center,1.85,tint,true,-1.,true)
	elif team == 2:
		draw_arc(center,6.,-.38*PI,1.38*PI,24,tint,1.6,true)
		draw_arc(center+Vector2(3.2,0),5.8,.56*PI,1.44*PI,15,tint,1.5,true)
		draw_circle(center+Vector2(4,0),1.25,tint,true,-1.,true)
	else:
		draw_polyline(PackedVector2Array([center+Vector2(-6,-4),center+Vector2(0,4),center+Vector2(6,-4)]),tint,1.8,true)
		draw_line(center+Vector2(0,-6),center+Vector2(0,-2),tint,1.6,true)

func _burst(unit:Dictionary)->String:
	if unit.hp<=0. or unit.get("proc_until",0.)<=arena.game.clock:return ""
	return ("+" if unit.proc_heal else "")+str(unit.proc_multiplier)+"×"

func _match_hud() -> void:
	var remaining := maxi(0,ceili(arena.time_left))
	var trio:bool=arena.team_count==3
	var strait:bool=arena.size_mode>=10
	var tally:=TRIO_CLOCK if trio else Rect2(581,0,278,86)
	if arena.crown.active or arena.elimination:tally=Rect2(490,0,460,114)
	_fade(tally,Color("#040c0df2"),Color("#081411b9"),true)
	_line(tally.position.x,tally.end.y,tally.size.x,Color("#cba86c6d"))
	_text(589,20,262,"Crown of Beacons" if arena.crown.active and not strait else arena.map_name(),17,SILVER,MID,true)
	_text(590,47,75,arena.format_label() if trio else "%d v %d" % [arena.size_mode,arena.size_mode],16,SILVER,RIGHT)
	_text(672,50,96,"%d:%02d" % [floori(remaining/60.),remaining%60],27,GOLD if remaining <= 15 else PAPER,MID,true)
	_text(775,47,86,"Start   Pause" if arena.game.get("harbor_pad") and arena.game.harbor_pad.using_pad else "Esc   Pause",15,SILVER)
	if trio:
		var up:=[0,0,0]
		for unit in arena.units:
			if unit.hp>0.:up[unit.team]+=1
		for side in 3:
			var x:=565.+side*105.
			var hue:=_team_color(side) if up[side]>0 else MUTED
			_fade(Rect2(x,57,100,24),Color(INK,.81),Color(INK,.39))
			_mark(Vector2(x+12,69),side,hue)
			_text(x+25,74,55,_team_name(side),15,hue)
			_text(x+78,74,14,str(up[side]),15,PAPER if up[side] else MUTED,RIGHT)
	if arena.elimination:
		var count:=[0,0]
		for unit in arena.units:
			if unit.hp>0.:count[unit.team]+=1
		_text(509,74,422,"Tide   %d       ·       Standing       ·       %d   Ember"%count,18,GOLD,MID)
		_text(509,100,422,"One life each     ·     Full healing and shields",16,SEA,MID)
	elif arena.crown.active:
		var field=arena.crown
		var banner:="Tide  %d   /   95      ·      Ember  %d   /   95"%[field.points[0],field.points[1]]
		_text(508,74,424,banner,18,GOLD,MID)
		for i in 3:
			var x:=498.+i*149.
			var owner:int=field.owners[i]
			var color:=Color(field.HUES[owner if owner>=0 else 2])
			draw_rect(Rect2(x,82,145,27),Color("#06151aec"))
			_text(x,100,145,field.NAMES[i]+"   "+field.label(i),15,color,MID)
			draw_rect(Rect2(x,107,145.*absf(field.pull[i]),2.),color)
		if arena.units[0].hp<=0.:_text(528,132,384,"Return in %d s"%ceili(arena.units[0].revive),18,GOLD,MID)
	for team in arena.team_count:
		var tint:=_team_color(team)
		var pos:=_team_origin(team)
		_fade(Rect2(pos-Vector2(0,36),Vector2(ROW.x,29)),Color(INK,.91),Color(INK,.73))
		_mark(pos+Vector2(10,-23),team,tint)
		_text(pos.x+28,pos.y-16,178,_team_name(team),17,tint if trio or strait else PAPER,LEFT,true)
		if trio and team==0:_text(pos.x+104,pos.y-16,100,"Your team",14,SILVER,RIGHT)
		if strait:_text(pos.x+104,pos.y-16,100,"You + %d AI"%(arena.size_mode-1) if team==0 else "%d AI"%arena.size_mode,15,SILVER,RIGHT)
		_line(pos.x,pos.y-7,ROW.x,Color(tint,.41))
	for index in arena.units.size():
		var unit: Dictionary = arena.units[index]
		var key := "unit%d" % index
		var tint := _team_color(unit.team)
		var selected: bool = (arena.target == index or arena.heal_target == index) and unit.hp > 0.
		var over := _hover == key
		var box: Rect2 = _boxes[key]
		var p := box.position
		var live:bool=unit.hp>0.
		var tone:=PAPER if live else MUTED
		var hue:Color=[Vesper.VERDIGRIS,Vesper.ENEMY,Vesper.PLUM][unit.team]
		if arena.size_mode==20:
			_company_row(index,unit,box,tint,hue,selected,over)
			if _plates.has(index):_plate(index,unit,_plates[index],selected,over,tint)
			continue
		_fade(Rect2(p+Vector2(20,0),Vector2(191,42)),Color("#060c0ae6"),Color("#121610ad"))
		var span:=clampf(ceilf(_body.get_string_size(_unit_school(unit),LEFT,-1,13).x)+2.,48.,104.)
		_text(p.x+44,p.y+16,158.-span,_fit_name(unit.tag,158.-span,15),15,GOLD if index==0 else tone)
		_text(p.x+207.-span,p.y+16,span,_unit_school(unit),13,Schools.COLORS[unit.school] if live else MUTED,RIGHT)
		Vesper.rail(self,Rect2(p+Vector2(34,21),Vector2(173,16)),unit.hp/maxf(unit.max_hp,1.),hue)
		if unit.shield>0.:_line(p.x+41,p.y+19,165.,GOLD)
		var status:String=str(ceili(unit.hp)) if live else "Out"
		var burst:=_burst(unit)
		if strait:
			if not live and arena.crown.active:status="Return in %d s"%ceili(unit.revive)
			_text(p.x+46,p.y+34,31,"You" if index==0 else "AI",13,GOLD if index==0 else SILVER)
			_text(p.x+80,p.y+34,118 if burst.is_empty() else 76,status,15,tone,MID)
		else:
			_text(p.x+41,p.y+34,164,status,15,tone,MID)
		if not burst.is_empty():_text(p.x+159,p.y+34,44,burst,17,SEA if unit.proc_heal else GOLD,RIGHT)
		var center:=p+Vector2(21 if strait else 19,21)
		if index==0 and unit.get("nacrewing",false):
			var radius:=18. if strait else 21.
			NacreTable.crest(self,center,radius,not live)
			if selected or over:draw_arc(center,radius,0.,TAU,44,GOLD,1.4,true)
		else:
			var look:int=arena.game.profile.look if index==0 else index%arena.game.LOOKS.size()
			Vesper.cameo(self,center,42. if strait else 49.,look,live,selected or over)
		if selected:
			_line(p.x+40,p.y+39,168.,SEA if arena.heal_target==index else GOLD)
			_mark(p+Vector2(210,29),unit.team,GOLD)
		if _plates.has(index): _plate(index,unit,_plates[index],selected,over,tint)
	var rival:=_rival_box()
	if rival.has_area():_draw_rival(rival,arena.units[arena.target])
	if not arena.units.is_empty(): _spell_bar(arena.units[0])
	if not arena.notice.is_empty():
		_inscription(STRAIT_NOTICE,arena.notice,PAPER,18)

# Only show 100% when the direct heal really would refuse this ally.
static func _percent(unit:Dictionary)->int:
	if unit.hp>=unit.max_hp:return 100
	return clampi(ceili(100.*unit.hp/unit.max_hp),0,99)

# A single pinned rival between the clock and the Ember roster. This
# remains readable when the field is too crowded to fit a floating name.
func _rival_box()->Rect2:
	if arena.size_mode!=20 or arena.state!="battle" or arena.choosing:return Rect2()
	if arena.units.is_empty() or arena.units[0].hp<=0. or not arena._enemy(0,arena.target):return Rect2()
	return Rect2(959,14,221,99 if arena.units[arena.target].has("last_spell") else 55)

func _rival_status(u:Dictionary)->String:
	if u.immune>0.:return "Immune"
	if u.stun>0.:return "Stunned"
	if u.rooted>0.:return "Rooted"
	if u.shield>0.:return "Shielded"
	var start:Vector3=arena.units[0].node.position
	var finish:Vector3=u.node.position
	if start.distance_to(finish)>arena.RANGE:return "Out of range"
	return "Behind cover" if arena._blocked(start,finish) else "In reach"

func _last_spell_label(u:Dictionary)->String:
	var age:=floori(u.cast_at-arena.time_left)
	return "Last spell" if age<2 else "Last spell   ·   %d s ago"%age

func _draw_rival(box:Rect2,u:Dictionary)->void:
	var p:=box.position
	_fade(box,Color("#060f10fa"),Color("#0d1919e6"),true)
	_line(p.x,p.y,box.size.x,Color(GOLD,.55))
	_line(p.x,box.end.y,box.size.x,Color(GOLD,.38))
	_mark(p+Vector2(15,13),u.team,TEAM_COLORS[1])
	_text(p.x+29,p.y+19,128,u.tag,18,PAPER)
	_text(p.x+159,p.y+19,52,"%d%%"%_percent(u),16,GOLD,RIGHT)
	Vesper.rail(self,Rect2(p+Vector2(11,25),Vector2(199,5)),u.hp/u.max_hp,Vesper.ENEMY)
	if u.shield>0.:_line(p.x+11,p.y+23,199,GOLD)
	_text(p.x+10,p.y+49,100,_unit_school(u),15,Schools.aspect_color(u.school,u.aspect))
	_text(p.x+111,p.y+49,100,_rival_status(u),15,SILVER,RIGHT)
	if not u.has("last_spell"):return
	var slot:int=u.last_spell
	var spell:Dictionary=_unit_book(u)[slot-1]
	draw_texture_rect(_ability_icon(u,slot),Rect2(p+Vector2(9,55),Vector2(39,39)),false)
	_text(p.x+56,p.y+69,156,_last_spell_label(u),14,GOLD)
	_text(p.x+56,p.y+89,156,spell.title,17,PAPER)

func _company_row(index:int,u:Dictionary,box:Rect2,tint:Color,hue:Color,selected:bool,over:bool)->void:
	var p:=box.position
	var live:bool=u.hp>0.
	var watched:bool=index==arena.spectator and index!=0
	var focus:=selected or watched
	var edge:=SEA if u.team==0 else GOLD
	var end:=INK.lerp(edge,.18) if over or focus else Color("#0a1115e6")
	_fade(box,Color("#040c0df4"),end)
	if index==0 and u.get("nacrewing",false):
		NacreTable.crest(self,p+Vector2(13,12),11.,not live)
	else:
		var look:int=arena.game.profile.look if index==0 else index%arena.game.LOOKS.size()
		Vesper.cameo(self,p+Vector2(13,12),24.,look,live,focus or over)
	var tone:=PAPER if live else MUTED
	# Unchanging names are measured only on the first frame of the round.
	if not u.has("row_name"):u.row_name=_fit_name(u.tag,61.,15)
	_text(p.x+29,p.y+15,61,u.row_name,15,GOLD if index==0 else tone)
	var school:=_unit_school(u)
	var burst:=_burst(u)
	if burst.is_empty():_text(p.x+92,p.y+15,78,school,13,Schools.COLORS[u.school] if live else MUTED)
	else:_text(p.x+92,p.y+15,78,burst,15,SEA if u.proc_heal else GOLD)
	var ratio:=clampf(float(u.hp)/u.max_hp,0.,1.)
	_text(p.x+170,p.y+15,38,"%d%%"%_percent(u) if live else "Out",14,tone,RIGHT)
	draw_rect(Rect2(p+Vector2(29,18),Vector2(178.,4.)),Color("#233238"))
	if live:
		draw_rect(Rect2(p+Vector2(29,18),Vector2(178.*ratio,4.)),hue)
		if u.shield>0.:_line(p.x+29,p.y+17,178.,GOLD)
	if focus:
		draw_rect(box,edge,false,1.)
		_mark(p+Vector2(-10,12),u.team,tint)

func _health(rect: Rect2,unit: Dictionary,tint: Color) -> void:
	var ratio := clampf(unit.hp/maxf(unit.max_hp,1.),0.,1.)
	draw_rect(rect.grow(1.),Color("#52626b97"))
	draw_rect(rect,INK)
	var w := ratio*rect.size.x
	if w <= 0.: return
	draw_rect(Rect2(rect.position,Vector2(w,rect.size.y)),tint.darkened(.37))
	_line(rect.position.x,rect.position.y,w,tint)
	if unit.shield > 0.:
		_line(rect.position.x,rect.position.y-2.5,rect.size.x,GOLD)

func _plate(index: int,unit: Dictionary,box: Rect2,selected: bool,over: bool,tint: Color) -> void:
	var p := box.position
	_fade(box,Color("#05101ac4"),Color("#05101af0"),true)
	_mark(p+Vector2(9,11),unit.team,tint)
	var trio:bool=arena.team_count==3
	_text(p.x+21,p.y+16,77,_fit_name(unit.tag,77,14),14,GOLD if index == 0 else tint if trio else PAPER)
	_health(Rect2(p+Vector2(4,21),Vector2(91,4)),unit,tint)
	if over or selected:
		var edge := GOLD if selected else tint
		var tip := p+Vector2(50,-1)
		draw_polyline(PackedVector2Array([tip+Vector2(-6,-5),tip,tip+Vector2(6,-5)]),edge,2.,true)
		draw_line(p+Vector2(0,18),p+Vector2(0,27),edge,2.)
		draw_line(p+Vector2(99,18),p+Vector2(99,27),edge,2.)

func _unit_school(unit:Dictionary)->String:
	if unit.get("nacrewing",false):return "Nacrewing"
	if arena.elimination and unit.school==Schools.HEALER and is_same(unit,arena.units[0]):
		var active:int=unit.get("fallen_path",arena.game.profile.healing_path)
		return "Healer" if active==0 else _path_name(active)
	if unit.get("healing_path",0)==2:return "Holy"
	if unit.get("healing_path",0)==5:return "Tidecaller"
	if unit.get("aspect",0)>0:return arena.game.schools.title(unit.school,-1,unit.aspect)
	return Schools.NAMES[unit.school]

func _spectator_label()->String:
	var id:int=arena.spectator
	var arrows:="Left / right" if _controller() else "Tab"
	if id<=0 or id>=arena.units.size() or arena.units[id].hp<=0.:
		return "Fallen    ·    Watching your team"
	var unit:Dictionary=arena.units[id]
	var tag:=_fit_name(unit.tag,120,17)
	var watching:="Watching %s   ·   %d%%"%[tag,_percent(unit)]
	if arena.elimination:
		for i in range(1,arena.size_mode):
			if i!=id and arena.units[i].hp>0.:return watching+"   ·   "+arrows+"   Switch ally"
		return watching+"   ·   Last ally"
	if arena.team_count==3:
		return watching+"   ·   "+_team_name(unit.team)+("   ·   "+arrows+"   Switch" if unit.team!=0 else "")
	return watching

func _preview_icon(shown:int,path:int,slot:int,aspect:int=0)->Texture2D:
	if shown==1 and aspect==0 and arena.preview_nacre and slot in range(1,6):return preload("res://code/nacre_icons.gd").icon(slot)
	return SpellArt.icon(shown,slot,path,aspect)

# Rival spells must use the caster's training even when the player is
# Nacrewing or is browsing another healing path while spectating.
func _unit_book(unit:Dictionary)->Array:
	if unit.get("nacrewing",false):return arena.game.nacre_spells.BOOK
	if unit.school==1 and unit.aspect==0:return Schools.BOOK[1]
	return arena.game.schools.book(unit.school,unit.get("fallen_path",unit.get("healing_path",-1)),unit.aspect)

func _ability_icon(unit:Dictionary,slot:int)->Texture2D:
	if unit.get("nacrewing",false) and slot in range(1,6):return preload("res://code/nacre_icons.gd").icon(slot)
	var path:int=unit.get("fallen_path",unit.get("healing_path",-1))
	return SpellArt.icon(unit.school,slot,arena.game.profile.healing_path if path<0 else path,unit.get("aspect",0))

# Only the direct heal stays locked to a healthy ally. Other cures
# fall back to the weakest reachable ally, even with a portrait pinned.
func _patient_note()->String:
	var i:int=arena.heal_target
	if i<0 or i>=arena.size_mode:return ""
	var unit:Dictionary=arena.units[i]
	if unit.hp<=0.:return ""
	if unit.hp>=arena.VITALITY:return "Full health"
	var origin:Vector3=arena.units[0].node.position
	var dest:Vector3=unit.node.position
	if origin.distance_to(dest)>arena.RANGE:return "Move closer"
	if arena._blocked(origin,dest):return "Behind cover"
	return ""

func _combo_slot(player:Dictionary,aspect:int)->int:
	if player.hp<=0. or player.school==Schools.HEALER or player.get("nacrewing",false):return 0
	if not arena._enemy(0,arena.target):return 0
	var foe:Dictionary=arena.units[arena.target]
	if foe.immune>0. or foe.mark_time<=0. or foe.mark!=player.school:return 0
	var slot:=3
	if player.cd[3]>0.:
		if aspect!=3 or player.cd[5]>0.:return 0
		slot=5
	var origin:Vector3=player.node.position
	var dest:Vector3=foe.node.position
	if origin.distance_to(dest)>arena.RANGE or arena._blocked(origin,dest):return 0
	return slot

func _field_tip(nameplate:String,description:String,cd:float)->String:
	return "%s    ·    %s    ·    %s" % [nameplate,description,_seconds(cd)]

# Keep prompts above the cornice. End the opaque part of the wash beyond
# the first and last glyphs, including when a name or key label is long.
func _inscription(region:Rect2,caption:String,ink:Color,pt:int=17)->void:
	if caption.is_empty():return
	var room:=region.size.x-192.
	var span:=ceilf(_body.get_string_size(caption,LEFT,-1,pt).x)
	while span>room and pt>14:
		pt-=1
		span=ceilf(_body.get_string_size(caption,LEFT,-1,pt).x)
	var band:=minf(region.size.x,maxf(312.,span+192.))
	Vesper.inscription(self,Rect2(region.get_center().x-band*.5,region.position.y,band,region.size.y))
	_text(region.position.x+96.,floorf(region.get_center().y)+6.,room,caption,pt,ink,MID)

func _cue_text(player:Dictionary,patient:String,labels:Array,controller:bool)->String:
	if player.hp<=0.:return _spectator_label()
	if player.stun>0.:return "Stunned"
	if player.rooted>0.:
		return "Rooted   ·   %s to break free"%labels[5] if arena.dash_cd<=0. else "Rooted"
	if player.get("nacrewing",false):
		var active:Dictionary=arena.game.nacre_spells.readout()
		if not active.is_empty():
			var caption:=_fit_name(active.label,358.,17)
			return "%s   ·   %.1f s"%[caption,maxf(.1,ceilf(active.left*10.)/10.)]
	var heals:bool=player.school==Schools.HEALER
	if heals and arena.heal_target>=0 and arena.heal_target<arena.size_mode:
		var ally:Dictionary=arena.units[arena.heal_target]
		if ally.hp>0.:
			var tag:=_fit_name(ally.tag,124.,17)
			var action:=patient
			if action.is_empty():
				action="Heal in %.1f s"%(ceilf(player.cd[2]*10.)/10.) if player.cd[2]>0. else "[%s] Heal"%labels[1]
			var change:="Up / down" if controller else "Click again for Auto"
			return "%s   %d%%   ·   %s   ·   %s"%[tag,_percent(ally),action,change]
	if not controller:return "Space to jump" if arena.dash_cd>0. else ""
	var move:String=labels[5]+(" to jump" if arena.dash_cd>0. else " to dash")
	return move+("   ·   Up / down then "+labels[1]+" to heal" if heals else "   ·   Left / right to target")

func _spell_bar(player: Dictionary) -> void:
	var controller:=_controller()
	var labels:=_keys()
	var tone: Color = Schools.COLORS[player.school]
	Vesper.cornice(self,SPELL_BAR)
	var path:int=player.get("fallen_path",-1)
	var aspect:int=player.get("aspect",0)
	var nacre:bool=player.get("nacrewing",false)
	var frost:bool=player.school==1 and aspect==0
	var spells:=_unit_book(player)
	var page:=Fieldbook.page(player.school,arena.game.profile.healing_path if path<0 else path,aspect,nacre)
	var healer:bool=player.school==Schools.HEALER and player.hp>0.
	var patient:=_patient_note() if healer else ""
	var healthy:bool=healer and arena.units[arena._lowest(0)].hp>=arena.VITALITY
	var combo:=_combo_slot(player,aspect)
	var title:String="Nacrewing" if nacre else Schools.NAMES[1] if frost else arena.game.schools.title(player.school,path,aspect)
	var change:String=arena.game.harbor_pad.menu_keys()[4] if controller else arena.game.key_label(KEY_T)
	var caption:=title+"    [%s]"%change
	var w:=clampf(ceilf(_heading.get_string_size(caption,LEFT,-1,16).x)+24.,110.,239.)
	draw_rect(Rect2(533.-w,BAR_Y+8,w,28),Color(INK,.86))
	_fade(Rect2(493.-w,BAR_Y+8,40,28),Color(INK,0.),Color(INK,.86))
	_text(270,BAR_Y+28,239,caption,16,GOLD,RIGHT,true)
	if arena.auto and player.hp>0.:
		draw_rect(Rect2(907,BAR_Y+8,118,28),Color(INK,.86))
		_fade(Rect2(1025,BAR_Y+8,40,28),Color(INK,.86),Color(INK,0.))
		_text(937,BAR_Y+28,130,"Auto heal" if healer else "Auto attack",15,SEA,LEFT)
	for index in 5:
		var spell: Dictionary = spells[index]
		var slot := index+1
		var key := "spell%d" % slot
		var area: Rect2 = _boxes[key]
		var over := _hover == key
		var unavailable:bool=(healthy and slot!=4) or (slot==2 and not patient.is_empty())
		var echo:bool=aspect==Schools.SILKBLADE and slot in [3,5] and player.cd[slot]<=0. and arena.game.schools.echo_ready()
		_ability(area,labels[index],slot,player.cd[slot],tone,over,_ability_icon(player,slot),spell.cd,unavailable,combo==slot or echo)
		if over:
			draw_rect(Rect2(404,657,632,37),Color("#06111aed"))
			var detail:String=page[index]
			if unavailable and player.cd[slot]<=0.:
				detail="Target at full health. Click again for Auto." if slot==2 and patient=="Full health" else patient if slot==2 and patient!="" else "No wounded ally in reach and sight."
			var tip:=_field_tip(spell.title,detail,spell.cd)
			var px:=17
			while px>13 and _body.get_string_size(tip,LEFT,-1,px).x>615.:px-=1
			_text(413,681,615,tip,px,PAPER,MID)
	_ability(_boxes.spell6,labels[5],6,arena.dash_cd,SILVER,_hover=="spell6",_ability_icon(player,6),4.)
	if _hover=="spell6":_inscription(STRAIT_TIP,"Mist Step    ·    Dash    ·    4 s",PAPER)
	var ink:=PAPER
	if player.hp>0.:
		if player.stun>0. or player.rooted>0.:ink=GOLD
		elif healer and arena.heal_target>=0:ink=SEA if patient.is_empty() else PAPER
	_inscription(CUE,_cue_text(player,patient,labels,controller),ink)

func _ability(box: Rect2,key: String,slot: int,left: float,_tint: Color,over: bool,icon:Texture2D,period:float,unavailable:=false,primed:=false) -> void:
	var crest:=box.grow(-3.)
	crest.size.y=crest.size.x
	var depth:=SpellArt.press_depth(arena.game.magic.press_age(slot))
	draw_texture_rect(icon,SpellArt.pressed_face(crest,depth),false,Color.WHITE if left<=0. and not unavailable else Color("#768393"))
	if left>0.:SpellArt.recharge(self,crest,left/maxf(.01,period))
	SpellArt.pearl(self,crest,depth)
	SpellArt.bezel(self,crest.grow(2.),over,left>0. or unavailable,primed)
	if left>0.:_text(crest.position.x,crest.position.y+32,crest.size.x,"%.1f"%(ceilf(left*10.)/10.),17,PAPER,MID)
	var font_size:=14 if key.length()>2 else 16
	var w:=maxf(17.,_body.get_string_size(key,LEFT,-1,font_size).x+5.)
	draw_rect(Rect2(crest.end.x-w,crest.position.y-2,w,17),Color("#060b0bed"))
	_text(crest.end.x-w,crest.position.y+12,w,key,font_size,PAPER,MID)

func _sheet(box: Rect2) -> void:
	draw_rect(_canvas,Color("#020910a8"))
	_fade(box,Color("#0c1c28ee"),Color("#06111af5"),true)
	_line(box.position.x,box.position.y,box.size.x,Color("#94adb58c"))
	_line(box.position.x,box.end.y,box.size.x,Color("#94adb55c"))

func _pause() -> void:
	var pad:=_controller()
	var labels:=_keys()
	_sheet(Rect2(500,195,440,402))
	_text(526,245,388,arena.map_name(),25,PAPER,MID,true)
	_text(540,276,360,"Match paused",18,SILVER,MID)
	_action("attune",labels[5] if pad else arena.game.key_label(KEY_T),"School & class")
	_action("resume",labels[0] if pad else "Esc","Resume",true)
	_action("lobby","Back" if pad else arena.game.key_label(KEY_K),"Arena lobby")
	_action("camera",labels[2] if pad else "","Camera View    "+("MMO" if arena.game.world.mmo else "ARPG"))
	_action("close",labels[1] if pad else "","Return to College")

func _result() -> void:
	var trio:bool=arena.team_count==3
	var outcome := "Victory" if arena.winner == 0 else "Defeat" if arena.winner > 0 else "Draw"
	if arena.size_mode>=10 or arena.elimination:
		_strait_result(outcome)
		return
	_sheet(Rect2(312,94,816,624))
	_text(350,158,740,outcome,39,PAPER,MID,true)
	if trio:
		var winner:=_team_name(arena.winner)+" wins" if arena.winner>=0 else "No winner"
		_text(350,190,740,"%s     ·     %s     ·     %s" % [arena.format_label(),arena.map_name(),winner],17,_team_color(arena.winner) if arena.winner>=0 else SILVER,MID)
	else:
		_text(350,190,740,"%d v %d     ·     %s     ·     Match results" % [arena.size_mode,arena.size_mode,arena.map_name()],17,SILVER,MID)
	_text(390,239,181,"Wizard",16,MUTED)
	_text(580,239,130,"School",16,MUTED)
	_text(708,239,96,"Kills",16,MUTED,RIGHT)
	_text(815,239,121,"Damage",16,MUTED,RIGHT)
	_text(956,239,118,"Healing",16,MUTED,RIGHT)
	_line(359,251,722)
	for side in arena.team_count:
		var count := 0
		var tint:=_team_color(side)
		var y:float=269.+side*151. if arena.size_mode==5 else 273.+side*105. if trio else 282.+side*166.
		if trio:
			_fade(Rect2(359,y-18,722,24),Color(tint,.19 if arena.winner==side else .085),Color(tint,.005))
			if arena.winner==side:_text(944,y,130,"Winner",15,tint,RIGHT)
		_mark(Vector2(369,y-5),side,tint)
		_text(390,y,205,_team_name(side),16,tint,LEFT,true)
		for index in arena.units.size():
			var unit: Dictionary = arena.units[index]
			if unit.team != side: continue
			count += 1
			var baseline:float=y+count*(24. if arena.size_mode==5 else 30. if trio else 35.)
			_text(390,baseline,181,_fit_name(unit.tag,181,18),18,GOLD if index == 0 else PAPER)
			_text(580,baseline,130,_unit_school(unit),17,Schools.COLORS[unit.school])
			_text(708,baseline,96,str(unit.kills),17,PAPER,RIGHT)
			_text(815,baseline,121,str(roundi(unit.damage)),17,PAPER,RIGHT)
			_text(956,baseline,118,str(roundi(unit.healing)),17,PAPER,RIGHT)
		_line(359,y+(129. if arena.size_mode==5 else 75. if trio else 128.),722)
	var reward:String=arena.game.season.notice
	if arena.crown.active:
		_text(345,584,750,"Crown of Beacons    ·    Tide  %d   /   Ember  %d    ·    Unranked"%[arena.crown.points[0],arena.crown.points[1]],17,SEA,MID)
	elif not arena.receipt.is_empty():
		var r:Dictionary=arena.receipt
		_text(345,584,750,"Rating   %d  (%+d)      ·      Rank   #%d%s"%[r.rating,r.delta,r.rank,"      ·      MVP  +5 included" if r.lead else ""],17,SEA,MID)
	_text(345,610,750,reward,16,GOLD if arena.winner==0 else SILVER,MID)
	_result_actions()

func _strait_result(outcome:String) -> void:
	# Each side gets a full-height table so the player can compare both teams
	# without scrolling, including while using a controller.
	var dense:bool=arena.size_mode==20
	var dy:=-88. if dense else 0.
	_sheet(Rect2(120,12,1200,706) if dense else Rect2(120,76,1200,642))
	_text(300,57 if dense else 137,840,outcome,39,PAPER,MID,true)
	var field:String=arena.map_name()+" "+arena.format_label()
	if arena.elimination:field+="    ·    One life"
	_text(300,171+dy,840,field+"    ·    Local AI    ·    Unranked",18,SILVER,MID)
	draw_line(Vector2(720,192+dy),Vector2(720,573),RULE,1.)
	for side in 2:
		var x:=147.+side*594.
		var tint:=_team_color(side)
		var winner:bool=arena.winner==side
		_fade(Rect2(x,192+dy,552,35),Color(tint,.21 if winner else .1),Color(tint,.02))
		_mark(Vector2(x+13,209+dy),side,tint)
		_text(x+31,216+dy,185,_team_name(side),20,tint,LEFT,true)
		if winner:_text(x+226,215+dy,112,"Winner",16,GOLD,MID)
		var score:=""
		if arena.elimination:
			var alive:=0
			for member in arena.units:
				if member.team==side and member.hp>0.:alive+=1
			score="%d / %d standing"%[alive,arena.size_mode]
		else:score="%d points"%arena.crown.points[side]
		_text(x+352,216+dy,191,score,19,tint,RIGHT)
		_text(x+43,250+dy,138,"Wizard",16,MUTED)
		_text(x+190,250+dy,113,"School",16,MUTED)
		_text(x+310,250+dy,45,"Kills",16,MUTED,RIGHT)
		_text(x+365,250+dy,85,"Damage",16,MUTED,RIGHT)
		_text(x+461,250+dy,83,"Healing",16,MUTED,RIGHT)
		_line(x,258+dy,552)
		var row:=0
		for index in arena.units.size():
			var unit:Dictionary=arena.units[index]
			if unit.team!=side:continue
			var y:=190.+row*19.5 if dense else 280.+row*30.
			var band:=Rect2(x,y-15.,552,19.) if dense else Rect2(x,y-20,552,28)
			if index==0:
				_fade(band,Color(GOLD,.19),Color(GOLD,.025))
			elif row%2==1:
				draw_rect(band,Color(tint,.045))
			_text(x+5,y,34,"You" if index==0 else "AI",14,GOLD if index==0 else MUTED)
			_text(x+43,y,138,_fit_name(unit.tag,138,17),17,GOLD if index==0 else PAPER)
			_text(x+190,y,113,_fit_name(_unit_school(unit),113,16),16,Schools.COLORS[unit.school])
			_text(x+310,y,45,str(unit.kills),17,PAPER,RIGHT)
			_text(x+365,y,85,str(roundi(unit.damage)),17,PAPER,RIGHT)
			_text(x+461,y,83,str(roundi(unit.healing)),17,PAPER,RIGHT)
			row+=1
		_line(x,573,552,Color(tint,.52))
	_text(150,601,1140,arena.game.season.notice,16,GOLD if arena.winner==0 else SILVER,MID)
	_result_actions()

func _result_actions() -> void:
	var pad:=_controller()
	var labels:=_keys()
	_action("again",labels[0] if pad else arena.game.key_label(KEY_R),"Rematch",true)
	_action("lobby","Back" if pad else arena.game.key_label(KEY_K),"Arena lobby")
	_action("close",labels[1] if pad else "Esc","Return to College")
