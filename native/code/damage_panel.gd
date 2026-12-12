extends RefCounted

# Draw in logical viewport coordinates. No controls, timers or mouse regions.
const W := 244.
const STEP := 23.
const GOLD := Color("#ebcd92")
const PEARL := Color("#f0eee3")
const SEA := Color("#8be3d2")
const SILVER := Color("#b6cbd3")
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const LEFT := HORIZONTAL_ALIGNMENT_LEFT

static func _amount(n:float)->String:
	if n<9999.5:return str(roundi(n))
	if n<999950.:return "%.1fk"%(n*.001)
	if n<999950000.:return "%.1fM"%(n*.000001)
	return "%.1fB"%(n*.000000001)

static func _name(font:Font,s:String)->String:
	var clean:=s.replace("\n"," ").replace("\r"," ").strip_edges()
	if font.get_string_size(clean,LEFT,-1,15).x<=124.:return clean
	var last:=mini(20,clean.length()-1)
	while last>0 and font.get_string_size(clean.left(last)+"…",LEFT,-1,15).x>124.:last-=1
	return clean.left(last).strip_edges()+"…"

# Keep original raid ranks. The last visible row belongs to the player when
# they fall outside the five leaders, including before their first hit.
static func _ranking(rows:Array)->Dictionary:
	var shown:=range(mini(5,rows.size()))
	var total:=0.
	var me:=-1
	for i in rows.size():
		total+=maxf(0.,rows[i].damage)
		if rows[i].player:me=i
	if me>=shown.size():shown[-1]=me
	return {"shown":shown,"me":me,"total":total}

static func _avoid(g)->Array[Rect2]:
	var areas:Array[Rect2]=[]
	var arena=g.get("arena")
	if arena!=null and arena.state!="":
		var view=arena.view
		if is_instance_valid(view):
			var z:float=view._zoom
			var origin:Vector2=view._origin
			var reserved:=[Rect2(24,0,226,194),Rect2(1190,0,226,194),Rect2(298,610,848,190),Rect2(568,0,304,87)]
			if arena.get("team_count")==3:
				reserved[0].size.y=148.
				reserved[1].size.y=148.+view.MOON_OFFSET
				reserved[3]=view.TRIO_CLOCK
			for rect:Rect2 in reserved:
				areas.append(Rect2(origin+rect.position*z,rect.size*z))
			for rect:Rect2 in view._plates.values():
				areas.append(Rect2(origin+rect.position*z,rect.size*z).grow(6.))
		return areas
	var fight=g.hud.get("fight_hud")
	if is_instance_valid(fight) and fight.visible:
		for id in ["party","boss","objective","belt"]:
			areas.append(fight.get_global_transform()*fight.region_rect(id))
		var mend=fight.party_frames.mend_tip
		if is_instance_valid(mend) and mend.is_visible_in_tree():areas.append(mend.get_global_rect())
	var target=g.get("target_plate")
	if is_instance_valid(target):
		for face in [target.face,target.order_face]:
			if is_instance_valid(face) and face.visible and face.panel_rect.has_area():areas.append(face.panel_rect)
	var tip=g.hud.get("spell_tip")
	if is_instance_valid(tip) and tip.visible:areas.append(tip.get_global_rect())
	var notice=g.hud.get("notice_label")
	if is_instance_valid(notice) and notice.visible and not notice.text.is_empty():areas.append(notice.get_global_rect())
	return areas

static func _box(view:Vector2,count:int,blocked:Array[Rect2])->Rect2:
	var extent:=Vector2(W,63.+count*STEP)
	if view.x<W+16. or view.y<extent.y+16.:return Rect2()
	var margin:=minf(24.,(view.x-W)*.5)
	for x in [view.x-W-margin,margin]:
		var y:=floorf(view.y-20.-extent.y)
		# Slide up only when necessary, preferring the outer right corner.
		for pass_index in blocked.size()+1:
			if y<8.:break
			var candidate:=Rect2(Vector2(x,y),extent)
			var next_y:=y
			for other in blocked:
				if candidate.intersects(other.grow(8.)):
					next_y=minf(next_y,floorf(other.position.y-8.-extent.y))
			if y==next_y:return candidate
			y=next_y
	return Rect2()

static func paint(canvas: Control, g, rows: Array, elapsed: float, box:Rect2) -> void:
	if rows.is_empty():return
	var words:Font=g.hud.words
	var letters:Font=g.hud.letters
	if not words or not letters:return
	var ranking:=_ranking(rows)
	var shown:Array=ranking.shown
	if not box.has_area():return
	var p:=box.position
	var peak:=maxf(1.,rows[0].damage)
	var personal:float=maxf(0.,rows[ranking.me].damage) if ranking.me>=0 else 0.
	var dps:=personal/elapsed if elapsed>0. else 0.
	canvas.draw_rect(box.grow(1.),Color("#020910a6"))
	canvas.draw_rect(box,Color("#081620eb"))
	canvas.draw_rect(box,Color("#51717399"),false,1.)
	canvas.draw_line(p,p+Vector2(W,0),Color("#c8ab76"),1.)
	# A small brass compass rose matches the college's tide instruments.
	var center:=p+Vector2(17,17)
	canvas.draw_arc(center,5.,0.,TAU,20,Color("#9c946e"),1.,true)
	canvas.draw_colored_polygon(PackedVector2Array([center+Vector2.UP*9.,center+Vector2(2,0),center+Vector2.DOWN*9.,center-Vector2(2,0)]),GOLD)
	canvas.draw_line(center-Vector2(8,0),center+Vector2(8,0),GOLD,1.)
	canvas.draw_string(letters,p+Vector2(32,23),"Team damage",LEFT,127.,17,PEARL)
	canvas.draw_string(words,p+Vector2(160,23),_amount(ranking.total),RIGHT,72.,16,PEARL)
	canvas.draw_string(words,p+Vector2(12,46),"Your DPS",LEFT,121.,16,GOLD)
	canvas.draw_string(words,p+Vector2(137,46),_amount(dps),RIGHT,95.,18,GOLD)
	canvas.draw_line(p+Vector2(11,54),p+Vector2(W-11,54),Color("#567477"),1.)
	for i in shown.size():
		var rank:int=shown[i]
		var row:Dictionary=rows[rank]
		var at:=p+Vector2(0,57.+i*STEP)
		var tone:=GOLD if row.player else SILVER
		var damage:=maxf(0.,row.damage)
		var fill:=roundf((W-20.)*damage/peak)
		if row.player:
			canvas.draw_rect(Rect2(at+Vector2(2,0),Vector2(W-4.,22)),Color("#c2974620"))
			canvas.draw_rect(Rect2(at+Vector2(1,1),Vector2(3,20)),GOLD)
		if fill>0.:
			canvas.draw_rect(Rect2(at+Vector2(10,20),Vector2(fill,1.5)),GOLD if row.player else Color(SEA,.64))
		canvas.draw_string(words,at+Vector2(7,16),str(rank+1),RIGHT,20.,14,tone)
		canvas.draw_string(words,at+Vector2(34,16),_name(words,str(row.name)),LEFT,124.,15,GOLD if row.player else PEARL)
		canvas.draw_string(words,at+Vector2(161,16),_amount(damage),RIGHT,71.,15,tone)
