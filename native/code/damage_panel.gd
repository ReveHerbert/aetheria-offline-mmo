extends RefCounted

# Draw in logical viewport coordinates. No controls, timers or mouse regions.
const Vesper=preload("res://code/vesper_frames.gd")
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
			if arena.get("size_mode") in [10,20] or arena.get("elimination"):
				reserved[0]=view._strait_roster_box(0)
				reserved[1]=view._strait_roster_box(1)
				reserved[3]=view._strait_score_box()
				if arena.size_mode==20:
					var rival:Rect2=view._rival_box()
					if rival.has_area():reserved.append(rival)
			if arena.get("size_mode")==5:
				reserved[0].size.y=286.
				reserved[1].size.y=286.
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

# Use the arena's design units for layout on narrow screens. Return screen
# coordinates so world-space numbers also stay clear of the scaled panel.
static func _scaled_box(view:Vector2,count:int,blocked:Array[Rect2],zoom:float)->Rect2:
	if zoom==1.:return _box(view,count,blocked)
	var logical:Array[Rect2]=[]
	for rect in blocked:logical.append(Rect2(rect.position/zoom,rect.size/zoom))
	var box:=_box(view/zoom,count,logical)
	return Rect2(box.position*zoom,box.size*zoom)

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

static func paint(canvas: Control, g, rows: Array, elapsed: float, box:Rect2, healing:float=-1.) -> void:
	if rows.is_empty():return
	var words:Font=g.hud.words
	var letters:Font=g.hud.letters
	if not words or not letters:return
	var ranking:=_ranking(rows)
	var shown:Array=ranking.shown
	if not box.has_area():return
	var p:=box.position
	var personal:float=maxf(0.,rows[ranking.me].damage) if ranking.me>=0 else 0.
	var dps:=personal/elapsed if elapsed>0. else 0.
	# Letterpress on a feathered shadow. A healer gets one quiet couplet
	# of effective healing, with damage and group totals underneath.
	var care:=healing>=0.
	var count:=0 if care else shown.size()
	var h:=86. if care else 59.+STEP*count
	p.y=box.end.y-minf(box.size.y,h)
	var a:=Color("#03100d00")
	var b:=Color("#03100ddb")
	var end:=p+Vector2(W,h)
	canvas.draw_polygon(PackedVector2Array([p,Vector2(end.x,p.y),end,Vector2(p.x,end.y)]),PackedColorArray([Color(a,.45),b,b,Color(a,.45)]))
	var key:=Color("#aa935d")
	# Low-relief bars compare contributions to the leading combatant.
	# Lettering and its colour stay independent of the fill beneath.
	var line:=end-Vector2(7.,3.)
	canvas.draw_line(Vector2(p.x+8,line.y),line,Color(key,.51),1.)
	for corner in [p+Vector2(7,3),p+Vector2(W-8,3),line,Vector2(p.x+7,line.y)]:
		canvas.draw_circle(corner,2.,key)
	if care:
		Vesper.wash(canvas,Rect2(p+Vector2(8,6),Vector2(W-16.,23.)),Color("#285444c2"),Color("#0c261faf"))
	canvas.draw_line(p+Vector2(8,3),p+Vector2(W-9,3),Color(key,.58),1.)
	canvas.draw_string(letters,p+Vector2(12,25),"Healing" if care else "Party damage",LEFT,154.,17,PEARL)
	canvas.draw_string(letters,p+Vector2(166,25),_amount(healing if care else ranking.total),RIGHT,68.,17,SEA if care else GOLD)
	var second:=healing/maxf(.1,elapsed) if care else dps
	canvas.draw_string(words,p+Vector2(12,45),"Healing / sec" if care else "Your DPS",LEFT,166.,15,SILVER)
	canvas.draw_string(words,p+Vector2(170,45),_amount(second),RIGHT,64.,16,PEARL)
	canvas.draw_line(p+Vector2(9,53),p+Vector2(W-10,53),Color(key,.42),1.)
	if care:
		canvas.draw_string(words,p+Vector2(12,73),"Party damage",LEFT,128.,15,SILVER)
		canvas.draw_string(words,p+Vector2(155,73),_amount(ranking.total),RIGHT,79.,16,PEARL)
		return
	for i in count:
		var rank:int=shown[i]
		var row:Dictionary=rows[rank]
		var at:=p+Vector2(0,72.+i*STEP)
		var tone:=GOLD if row.player else SILVER
		var share:=clampf(float(row.damage)/maxf(1.,rows[0].damage),0.,1.)
		var brass:=Color("#856535dc") if row.player else Color("#24524ddc")
		if share>.003:Vesper.wash(canvas,Rect2(at+Vector2(8,-15),Vector2((W-16.)*share,20)),brass,brass.darkened(.62))
		canvas.draw_string(words,at+Vector2(7,0),str(rank+1),RIGHT,20.,14,tone)
		canvas.draw_string(words,at+Vector2(34,0),_name(words,str(row.name)),LEFT,124.,15,GOLD if row.player else PEARL)
		canvas.draw_string(words,at+Vector2(161,0),_amount(maxf(0.,row.damage)),RIGHT,71.,15,tone)
