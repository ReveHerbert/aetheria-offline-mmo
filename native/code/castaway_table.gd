extends CanvasLayer
## The Castaway Table. One instance per match, three drafts, one settlement.
## The host owns XP, persistence and menu transitions. No autoload or InputMap edits.
signal finished(won:bool)
signal closed
signal defeated(count:int)

var board:Control
var kills:=0
var seed_value:=0
var season_xp:=-1
var nacrewing:=false
var _leaving:=false
var _old_mouse:int
var _was_paused:=false
var _restore:=false
var pause_world:=true
const SEAT:=&"_castaway_session_v1"

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=108
	_old_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_was_paused=get_tree().paused
	if pause_world: get_tree().paused=true
	_restore=true
	var mat:=ColorRect.new()
	mat.color=Color("#081313")
	mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mat)
	board=TableView.new()
	board.host=self
	# The saved crew below takes precedence over a later change of form.
	if nacrewing:board.friendly[1]=6
	if seed_value!=0: board.dice.seed=seed_value
	else: board.dice.randomize()
	add_child(board)
	# Consume the suspended match once, only for this host and this session.
	var parent:=get_parent()
	if parent.has_meta(SEAT):
		var seat:Dictionary=parent.get_meta(SEAT)
		parent.remove_meta(SEAT)
		board.resume_seat(seat)
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit()->void:
	var view:=get_viewport().get_visible_rect().size
	var zoom:=minf(view.x/1440.,view.y/810.)
	board.size=Vector2(1440,810)
	board.scale=Vector2.ONE*zoom
	board.position=((view-board.size*zoom)*.5).round()

func _release()->void:
	if not _restore: return
	_restore=false
	if pause_world: get_tree().paused=_was_paused
	Input.mouse_mode=_old_mouse as Input.MouseMode

func _exit_tree()->void:
	_release()

func close()->void:
	if _leaving:return
	_leaving=true
	_release()
	hide()
	queue_free()
	closed.emit()

func suspend()->void:
	if _leaving:return
	if not board.settled:
		get_parent().set_meta(SEAT,board.seat())
	close()

class TableView extends Control:
	const UI=preload("res://code/mariner_ui.gd")
	const Nacre=preload("res://code/nacre_table.gd")
	const FACE=preload("res://art/cinzel.ttf")
	var body_font:=FontVariation.new()
	const ROOM=preload("res://art/the_usual_table.png")
	const TILE=preload("res://art/slate.webp")
	const HIDE=preload("res://art/scales.webp")
	const NAMES=["Warden","Corsair","Tempest","Seer","Mender","Archer","Nacrewing"]
	const HOUSES=["Ironwake","Nightglass","Tidebloom"]
	const HOUSE_COLORS=[Color("#92c6ff"),Color("#cdb1ff"),Color("#87e3bd")]
	const TRAITS=["Guards the rear rank.","Strikes harder up front.","Bolts arc to a neighbour.","Hunts hidden healers.","Restores up to 5 health.","Stronger behind a guard.","Frost breath pierces a column."]
	const PLACEMENT=["Front rank","Front rank","Rear rank","Either rank","Rear rank","Rear rank","Either rank"]
	const GOLD=Color("#f5d69c")
	const INK=Color("#101b1d")
	const CREAM=Color("#fff2db")
	const SILVER=Color("#ccdbd6")
	const TEAL=Color("#85efd6")
	const COPPER=Color("#ffbc84")
	const RIM=Color("#a98755")
	const DIM=Color("#45605a")
	const BEAT:=.52
	var host
	var dice:=RandomNumberGenerator.new()
	var phase:="draft"
	var round_no:=1
	var wins:=0
	var kills:=0
	var friendly:Array=[-1,5,-1,-1,-1,0,-1,-1]
	var foes:Array=[]
	var choices:Array=[]
	var events:Array=[]
	var maximum:Array=[]
	var cursor:=0
	var lifted:=-1
	var focus_id:=10
	var last_win:=false
	var settled:=false
	var tick:=0.
	var pace:=1.
	var dialog:=""
	var previous_focus:=10
	var using_pad:=false
	var results:Array=[]
	var _stick_down:=false
	var _pointing:=false
	var _hover:=-1
	var _selected_kind:=-1
	var _frame_time:=0.

	# A replay contains immutable HP snapshots. Only live playback advances kills.
	func seat()->Dictionary:
		var save:={"rng":dice.state}
		for key in ["phase","round_no","wins","kills","friendly","foes","choices","events","maximum","cursor","last_win","results","pace","tick","_selected_kind"]:
			save[key]=get(key)
		return save.duplicate(true)

	func resume_seat(data:Dictionary)->void:
		for key in data:
			if key!="rng":set(key,data[key])
		dice.state=data.rng
		host.kills=kills
		_focus(10 if phase=="draft" else (24 if phase=="battle" else 20))

	func _ready()->void:
		body_font.base_font=preload("res://art/sourcesans3.ttf")
		body_font.variation_opentype={0x77676874:535}
		mouse_filter=Control.MOUSE_FILTER_STOP
		_deal()

	func _deal()->void:
		foes=CastawaySim.squad(round_no)
		choices.clear()
		# One choice from each house, rotating the order of offers.
		var offset:=dice.randi_range(0,2)
		for i in 3:choices.append(2*((offset+i)%3)+dice.randi_range(0,1))
		phase="draft"
		events=[]
		maximum=[]
		_selected_kind=-1
		cursor=0
		lifted=-1
		_focus(10)

	func _deploy(kind:int)->void:
		for slot in ([6,4,7,5,2,0,3,1] if kind<=1 else [3,0,2,1,7,4,6,5]):
			if friendly[slot]<0:
				friendly[slot]=kind
				break
		_selected_kind=kind
		phase="deploy"
		_focus(20)

	func _fight()->void:
		var outcome:=CastawaySim.resolve(friendly,foes,dice.randi())
		events=outcome.events
		maximum=outcome.hp
		last_win=outcome.win
		lifted=-1
		cursor=0
		tick=0.
		phase="battle"
		_focus(24)

	func _advance(to:int)->void:
		if phase!="battle" or host._leaving:return
		var fallen:=0
		while cursor<mini(to,events.size()):
			var hit:Dictionary=events[cursor]
			cursor+=1
			if hit.target>=8 and hit.hp[hit.target]==0: fallen+=1
		kills+=fallen
		host.kills=kills
		if fallen>0: host.defeated.emit(fallen)
		if cursor==events.size():
			wins+=int(last_win)
			results.append(last_win)
			phase="over" if round_no==3 else "review"
			_focus(20)
			if phase=="over" and not settled:
				settled=true
				host.finished.emit(wins>=2)
		queue_redraw()

	func _process(delta:float)->void:
		if phase!="battle" or dialog!="" or host._leaving:return
		tick+=minf(delta,.25)*pace
		if tick>=BEAT:
			tick-=BEAT
			_advance(cursor+1)
		_frame_time+=delta
		if _frame_time>=1./30.:
			_frame_time=fmod(_frame_time,1./30.)
			queue_redraw()

	func quit_table()->void:
		host.close()

	func _focus(id:int)->void:
		focus_id=id
		_hover=-1
		_pointing=false
		queue_redraw()

	func _modal(mode:String)->void:
		if mode=="":
			dialog=""
			_focus(previous_focus)
			return
		previous_focus=focus_id
		dialog=mode
		_focus(32)

	func _back()->void:
		if dialog!="": _modal("")
		elif lifted!=-1:
			lifted=-1
			queue_redraw()
		else:host.suspend()

	func act(id:int)->void:
		if host._leaving:return
		if dialog!="":
			if id==32:_modal("")
			elif id==33 and dialog=="leave":quit_table()
			elif id==34 and dialog=="leave":host.suspend()
			return
		if id==30:_modal("rules")
		elif id==31:
			if phase=="over":quit_table()
			else:_modal("leave")
		elif phase=="draft" and id>=10 and id<=12:_deploy(choices[id-10])
		elif phase=="deploy" and id>=0 and id<8:
			if lifted>=0:
				var old:int=friendly[id]
				friendly[id]=friendly[lifted]
				friendly[lifted]=old
				lifted=-1
			elif friendly[id]>=0:lifted=id
			_focus(id)
		elif phase=="battle":
			if id==21:_advance(events.size())
			elif id==24:pace=2. if pace==1. else 1.
		elif id==20:
			match phase:
				"deploy":_fight()
				"review":
					round_no+=1
					_deal()
				"over":quit_table()
		elif (phase=="review" or phase=="over") and (id==22 or id==23):
			cursor=clampi(cursor+(-1 if id==22 else 1),0,events.size())
			_focus(id)
		queue_redraw()

	func _cell(i:int)->Rect2:
		var row:=int(i/4)
		var line:int=[3,2,0,1][row]
		return Rect2(442+(i%4)*140,146+line*128+(21 if line>=2 else 0),136,124)

	func _zones(include_dialog:=true)->Dictionary:
		if include_dialog and dialog=="leave":return {32:Rect2(422,464,178,52),34:Rect2(614,464,212,52),33:Rect2(840,464,178,52)}
		if include_dialog and dialog=="rules":return {32:Rect2(560,645,320,49)}
		var z:={30:Rect2(1111,41,134,45),31:Rect2(1256,41,134,45)}
		match phase:
			"draft":
				for i in 3:z[10+i]=Rect2(1045,222+i*148,350,137)
			"deploy":
				for i in 8:z[i]=_cell(i)
				z[20]=Rect2(1045,614,350,61)
			"battle":
				z[24]=Rect2(1045,614,163,61)
				z[21]=Rect2(1220,614,175,61)
			_:
				z[22]=Rect2(1045,550,163,49)
				z[23]=Rect2(1220,550,175,49)
				z[20]=Rect2(1045,614,350,61)
		return z

	func _at(p:Vector2)->int:
		var z:=_zones()
		for k in z:
			if z[k].has_point(p):return k
		return -1

	func _move(dir:Vector2)->void:
		var z:=_zones()
		if not z.has(focus_id):return
		var start:Vector2=z[focus_id].get_center()
		var best:=-1
		var limit:=INF
		for k in z:
			var d:Vector2=z[k].get_center()-start
			var forward:=dir.dot(d)
			if forward<1.:continue
			var cost:=forward+absf(dir.cross(d))*2.35
			if cost<limit:
				limit=cost
				best=k
		if best>=0:_focus(best)

	func _key(code:int)->void:
		match code:
			KEY_ESCAPE,KEY_BACKSPACE:_back()
			KEY_F1,KEY_H:
				if dialog=="rules":_modal("")
				elif dialog=="":act(30)
			KEY_UP,KEY_W:_move(Vector2.UP)
			KEY_DOWN,KEY_S:_move(Vector2.DOWN)
			KEY_LEFT,KEY_A:_move(Vector2.LEFT)
			KEY_RIGHT,KEY_D:_move(Vector2.RIGHT)
			KEY_ENTER,KEY_KP_ENTER:act(focus_id)
			KEY_1,KEY_2,KEY_3:act(10+code-KEY_1)
			KEY_SPACE:act(21 if phase=="battle" else 20)
			KEY_TAB:
				var ids:=_zones().keys()
				_focus(ids[(ids.find(focus_id)+1)%ids.size()])
			KEY_BRACKETLEFT:act(22)
			KEY_BRACKETRIGHT:act(23)

	func _input(e:InputEvent)->void:
		if host._leaving or not host.visible:return
		get_viewport().set_input_as_handled()
		if e is InputEventMouseMotion or e is InputEventMouseButton or e is InputEventScreenTouch:
			var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
			var id:=_at(p)
			if e is InputEventMouseMotion:
				if e.relative.is_zero_approx():return
				if not using_pad and _pointing and _hover==id:return
				_pointing=true
				using_pad=false
				_hover=id
				if id>=0:focus_id=id
				mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if id!=-1 else Control.CURSOR_ARROW
				queue_redraw()
			elif e.pressed:
				using_pad=false
				if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:_back()
				elif id>=0 and (e is InputEventScreenTouch or e.button_index==MOUSE_BUTTON_LEFT):act(id)
		elif e is InputEventKey and e.pressed and not e.echo:
			using_pad=false
			_pointing=false
			_key(e.keycode if e.keycode!=0 else e.physical_keycode)
		elif e is InputEventJoypadButton and e.pressed:
			using_pad=true
			_pointing=false
			match e.button_index:
				JOY_BUTTON_A:act(focus_id)
				JOY_BUTTON_B:_back()
				JOY_BUTTON_X:_key(KEY_H)
				JOY_BUTTON_Y:_key(KEY_SPACE)
				JOY_BUTTON_DPAD_UP:_move(Vector2.UP)
				JOY_BUTTON_DPAD_DOWN:_move(Vector2.DOWN)
				JOY_BUTTON_DPAD_LEFT:_move(Vector2.LEFT)
				JOY_BUTTON_DPAD_RIGHT:_move(Vector2.RIGHT)
				JOY_BUTTON_LEFT_SHOULDER:act(22)
				JOY_BUTTON_RIGHT_SHOULDER:act(23)
			queue_redraw()
		elif e is InputEventJoypadMotion and (e.axis==JOY_AXIS_LEFT_X or e.axis==JOY_AXIS_LEFT_Y):
			var v:=Vector2(Input.get_joy_axis(e.device,JOY_AXIS_LEFT_X),Input.get_joy_axis(e.device,JOY_AXIS_LEFT_Y))
			v[e.axis]=e.axis_value
			if v.length()<.32:_stick_down=false
			elif v.length()>.65 and not _stick_down:
				using_pad=true
				_stick_down=true
				_move(Vector2(signf(v.x),0) if absf(v.x)>absf(v.y) else Vector2(0,signf(v.y)))

	func _label(s:String,x:float,y:float,pt:int,color:Color=CREAM,span:=0.,center:=false,title:=false)->void:
		var f:Font=FACE if title else body_font
		var size_pt:=pt
		var length:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_pt).x
		while span>0. and size_pt>13 and length>span:
			size_pt-=1
			length=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_pt).x
		var at:=Vector2(x+(span-length)*.5 if center else x,y).round()
		draw_string(f,at+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_pt,Color("#060904bb"))
		draw_string(f,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_pt,color)

	func _rule(x:float,y:float,w:float)->void:
		UI.meridian(self,Vector2(x+w*.5,y),w*.5)

	func _plate(r:Rect2,on:=false,primary:=false)->void:
		var edge:=GOLD if on else RIM
		var top:=Color("#24655a") if primary else Color("#183932")
		if on:top=top.lightened(.13)
		draw_rect(Rect2(r.position+Vector2(2,5),r.size).grow(-2.),Color("#020a09ae"))
		UI.plate(self,r,edge.darkened(.19),Color("#442c1d"),edge,9.)
		UI.plate(self,r.grow(-3.),top,Color("#123c36") if primary else Color("#071210"),Color("#0a100f"),7.)
		if r.size.y>80.:
			draw_texture_rect(HIDE,r.grow(-6.),false,Color("#bdd9ac21"))
			draw_rect(r.grow(-6.),Color(edge,.42),false,1.)
			Nacre.binding(self,r,TEAL if on else RIM)
		if on:
			UI.plate(self,r.grow(-4.),Color("#f0deaa10"),Color.TRANSPARENT,Color("#dbc796ba"),6.)

	func _hot(id:int)->bool:
		return (_hover if _pointing else focus_id)==id

	func _button(id:int,s:String,main:=false)->void:
		var boxes:=_zones(id>=32)
		if not boxes.has(id):return
		var r:Rect2=boxes[id]
		_plate(r,_hot(id),main)
		_label(s,r.position.x+9,r.get_center().y+7,23 if main else 20,GOLD if _hot(id) else CREAM,r.size.x-18,true,main)

	func _veil(r:Rect2,top:Color,low:Color)->void:
		draw_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),PackedColorArray([top,top,low,low]))

	func _draw()->void:
		draw_texture_rect(ROOM,Rect2(0,0,1440,810),false)
		draw_rect(Rect2(0,0,1440,810),Color("#04141c3a"))
		_veil(Rect2(0,0,1440,265),Color("#061217ee"),Color("#05192100"))
		_veil(Rect2(0,340,1440,470),Color("#06151700"),Color("#051214fb"))
		_veil(Rect2(1022,0,418,810),Color("#0e261fda"),Color("#04100ffa"))
		draw_texture_rect(HIDE,Rect2(1027,106,389,624),false,Color("#d5be9230"))
		draw_line(Vector2(1031,107),Vector2(1031,728),Color("#c79a5b88"),1.,true)
		UI.filigree(self,14.)
		UI.rose(self,Vector2(71,64),26.)
		_label("The Castaway Table",114,74,37,GOLD,510,false,true)
		_label("ROUND   %d  /  3"%round_no,627,69,21,CREAM,187,true)
		if host.season_xp>=0:_label("%d  SEASON XP"%host.season_xp,838,69,19,TEAL,245,true)
		_rule(44,103,1352)
		_left()
		_board()
		if phase=="draft":_offers()
		elif phase=="deploy":_positioning()
		else:_ledger()
		_rule(44,733,1352)
		var keys:="Arrows   Move       Enter   Select       Space   Advance       H   Rules       Esc   Back"
		if using_pad:keys="D-pad   Move       A   Select       Y   Advance       X   Rules       B   Back       LB / RB   Replay"
		elif phase=="review" or phase=="over":keys="[    ]   Replay       Arrows   Move       Enter   Select       Space   Advance       Esc   Back"
		_label(keys,50,774,20,SILVER,1340,true)
		if dialog=="":
			_button(30,"Rules")
			_button(31,"Leave")
		else:_dialog()

	func _left()->void:
		if 6 in friendly:
			_plate(Rect2(45,133,342,274))
			Nacre.crest(self,Vector2(216,207),57.)
			_label("Nacrewing",63,297,24,Nacre.FROST,306,true,true)
			_label("Position her opposite two foes.",62,331,20,CREAM,308,true)
			_label("Frost breath hits the front for 4",62,358,19,SILVER,308,true)
			_label("and the foe behind it for 3.",62,383,19,SILVER,308,true)
		elif host.nacrewing:
			_label("Nacrewing joins your next crew.",60,391,20,Nacre.FROST,310,true)
		_plate(Rect2(45,434,342,274))
		_label("Your crew",66,475,25,GOLD,300,false,true)
		_label("Rounds won   %d     /     Foes down   %d"%[wins,kills],67,508,21,CREAM,296)
		_rule(67,526,296)
		for i in 3:
			var count:=friendly.count(2*i)+friendly.count(2*i+1)
			if i==2:count+=friendly.count(6)
			var y:=559+i*36
			_house_mark(Vector2(78,y-7),i)
			_label(HOUSES[i],97,y,21,HOUSE_COLORS[i],136)
			_label("%d  ·  +2 HP"%count if count>=2 else str(count)+" / 2",241,y,20,TEAL if count>=2 else SILVER,113,true)
		_label("Pair a house for +2 health each.",66,677,20,SILVER,300)
		for i in 3:
			var p:=Vector2(289+i*32,467)
			draw_circle(p,10.,Color("#071316"))
			draw_arc(p,10.,0.,TAU,32,RIM,1.,true)
			if i<results.size():
				if results[i]:UI.gem(self,p,8.,TEAL)
				else:
					draw_line(p-Vector2(4,4),p+Vector2(4,4),COPPER,2.,true)
					draw_line(p-Vector2(4,-4),p+Vector2(4,-4),COPPER,2.,true)

	func _offers()->void:
		_label("Recruit one",1045,158,29,GOLD,350,false,true)
		_label("Win two of three rounds.",1045,191,22,CREAM,350)
		var z:=_zones(false)
		for i in 3:
			var r:Rect2=z[10+i]
			var k:int=choices[i]
			var y:=r.position.y
			var on:=_hot(10+i)
			_plate(r,on)
			var coin:=Vector2(1106,y+68)
			var house:Color=HOUSE_COLORS[k>>1]
			draw_circle(coin,51.,Color("#061310"),true,-1.,true)
			draw_arc(coin,51.,0.,TAU,56,RIM,1.8,true)
			draw_arc(coin,47.,0.,TAU,56,house,1.,true)
			for j in 24:
				var ray:=Vector2.from_angle(j*TAU/24.)
				draw_line(coin+ray*48.,coin+ray*50.,GOLD if j%3==0 else RIM,1.,true)
			_piece(Vector2(1106,y+66),44.,k,false,false)
			_label(str(i+1),1055,y+26,17,GOLD,18,true)
			_label(NAMES[k],1169,y+37,23,GOLD if on else CREAM,210,false,true)
			_label("%s   ·   %d HP"%[HOUSES[k>>1],CastawaySim.VITALITY[k]],1169,y+64,19,HOUSE_COLORS[k>>1],210)
			_label(TRAITS[k],1169,y+91,19,CREAM,210)
			_label(PLACEMENT[k],1169,y+115,18,SILVER,210)
		_label("Click a piece or press 1, 2, 3." if not using_pad else "Choose with the D-pad and A.",1045,697,19,SILVER,350,true)

	func _positioning()->void:
		_label("Set your ranks",1045,158,28,GOLD,350,false,true)
		_label("Move or swap any two pieces.",1045,192,22,CREAM,350)
		var k:=_selected_kind
		if lifted>=0:k=friendly[lifted]
		elif focus_id>=0 and focus_id<8 and friendly[focus_id]>=0:k=friendly[focus_id]
		_plate(Rect2(1045,222,350,240))
		_piece(Vector2(1220,293),62.,k,false,false)
		_label(NAMES[k],1056,384,26,GOLD,328,true,true)
		_label(TRAITS[k],1056,415,21,CREAM,328,true)
		_label("%s   ·   %d base damage"%[PLACEMENT[k],CastawaySim.POWER[k]],1056,444,20,HOUSE_COLORS[mini(2,k>>1)],328,true)
		_label("Choose a destination." if lifted>=0 else "Select a piece to move it.",1045,509,22,TEAL,350,true)
		_label("The front shields your rear rank.",1045,543,21,CREAM,350,true)
		_label("Each crew fights automatically.",1045,572,21,SILVER,350,true)
		_button(20,"Ring the bell",true)

	func _kind(i:int)->int:
		return friendly[i] if i<8 else foes[i-8]

	# Three house stamps differ by silhouette as well as by stone.
	func _house_mark(p:Vector2,family:int)->void:
		var ink:Color=HOUSE_COLORS[family]
		draw_circle(p,12.,Color("#06120f"),true,-1.,true)
		draw_arc(p,11.5,0.,TAU,24,RIM,1.,true)
		match family:
			0:
				draw_polyline(PackedVector2Array([p+Vector2(-7,-6),p+Vector2(-6,3),p+Vector2(0,8),p+Vector2(6,3),p+Vector2(7,-6)]),ink,1.6,true)
				Nacre.jewel(self,p+Vector2.UP,5.,ink)
			1:
				draw_circle(p,7.7,ink,true,-1.,true)
				draw_circle(p+Vector2(2.,-2.),6.7,Color("#06120f"),true,-1.,true)
				Nacre.jewel(self,p+Vector2(3.,-2.),3.8,ink)
			2:
				for i in 5:
					var v:=Vector2.UP.rotated(TAU*i/5.)
					var root:=p+v*1.7
					var width:=v.orthogonal()*2.9
					draw_colored_polygon(PackedVector2Array([root-width,p+v*9.,root+width]),ink)
				draw_circle(p,2.4,GOLD,true,-1.,true)

	func _stone_cell(r:Rect2,i:int,team:Color,empty:bool)->void:
		# Each tile is cut from a different quadrant of the same slab.
		var step:=TILE.get_size()*.25
		var offset:=Vector2(i%4,i>>2)*step
		draw_texture_rect_region(TILE,r.grow(-3.),Rect2(offset,step),Color("#dfdfc753"))
		var p:=r.position
		var q:=r.end
		draw_polyline(PackedVector2Array([p+Vector2(3,18),p+Vector2(3,7),p+Vector2(7,3),Vector2(q.x-7.,p.y+3.)]),Color("#f7d7a065"),1.4,true)
		draw_polyline(PackedVector2Array([Vector2(p.x+5.,q.y-3.),q-Vector2(7,3),q-Vector2(3,7),Vector2(q.x-3.,p.y+7.)]),Color("#040a0ba6"),2.,true)
		var c:=r.get_center()
		if empty:
			for radius:float in [27.,32.]:
				draw_arc(c,radius,0.,TAU,44,Color(team,.15),1.,true)
			for j in 4:
				var v:=Vector2.UP.rotated(j*PI*.5)
				var wing:=v.orthogonal()*3.
				draw_colored_polygon(PackedVector2Array([c+v*17.,c+v*28.-wing,c+v*36.,c+v*28.+wing]),Color(team,.29))
		else:
			var footing:=c-Vector2(0,9)
			draw_circle(footing,46.,Color("#03100d40"),true,-1.,true)
			draw_arc(footing,46.,PI*.98,PI*2.02,52,Color(team,.37),1.,true)
			_veil(Rect2(p.x+5.,q.y-31.,r.size.x-10.,26.),Color("#030b0800"),Color("#030b08d1"))

	func _board()->void:
		var frame:=Rect2(414,114,612,606)
		UI.plate(self,frame,Color("#946c3c"),Color("#2b1912"),GOLD,21.)
		draw_texture_rect(preload("res://art/etching.webp"),frame.grow(-8.),false,Color("#f6ce8b8b"))
		draw_rect(frame.grow(-11.),Color("#412918"),false,2.)
		draw_rect(frame.grow(-12.5),Color("#ffde9688"),false,1.)
		UI.plate(self,frame.grow(-15.),Color("#191c1d"),Color("#0e1616"),RIM,10.)
		for x:float in [422.,1018.]:
			for n in 13:
				var at:=Vector2(x,165.+n*42.)
				var v:=Vector2(0.,15.)
				var d:=Vector2(3.,0)
				draw_polyline(PackedVector2Array([at-v,at-d,at+v]),Color("#ffd99c9e"),1.,true)
				draw_polyline(PackedVector2Array([at-v,at+d,at+v]),Color("#392016cc"),1.4,true)
		for x in [427.,1013.]:
			for y in [128.,705.]:UI.gem(self,Vector2(x,y),6.,TEAL if y>400 else COPPER)
		_label("R I V A L S",545,143,15,COPPER,350,true)
		_label("Y O U R   C R E W",545,699,15,TEAL,350,true)
		_rule(442,410,178)
		_rule(820,410,178)
		_label("F R O N T    R A N K S",622,415,15,GOLD,196,true)
		var hp:Array=events[cursor-1].hp if cursor>0 else maximum
		var beat:=clampf(tick/BEAT,0.,1.)
		var pulse:=sin(beat*PI) if phase=="battle" else 0.
		var e:Dictionary=events[cursor-1] if cursor>0 else {}
		for i in 16:
			var r:=_cell(i)
			var c:=r.get_center()
			var k:=_kind(i)
			var foe:=i>=8
			var team:=COPPER if foe else TEAL
			var selectable:=phase=="deploy" and not foe
			var active:=selectable and (_hot(i) or lifted==i)
			var actor:bool=not e.is_empty() and e.actor==i
			var target:bool=not e.is_empty() and e.target==i
			var tile:=Color("#544031") if foe else Color("#215049")
			if (i+int(i/4))%2==0:tile=tile.darkened(.17)
			if actor:tile=tile.lightened(.12)
			if active:tile=Color("#796635")
			UI.plate(self,r,tile,tile.darkened(.43),GOLD if active else (team if actor or target else Color("#8d745490")),6.)
			_stone_cell(r,i,team,k<0)
			if active:draw_rect(r.grow(-4.),CREAM,false,1.6)
			if k<0:
				UI.gem(self,c,6. if lifted>=0 and selectable else 3.6,TEAL if lifted>=0 and selectable else DIM)
				continue
			var down:bool=not hp.is_empty() and hp[i]<=0
			var centre:=c-Vector2(0,10)
			if actor and e.tag!="Chain":centre+=centre.direction_to(_cell(e.target).get_center())*pulse*11.
			if target and e.amount>0:centre.x+=sin(beat*TAU*2.)*pulse*4.
			if lifted==i:centre.y-=6.
			_piece(centre,47. if lifted==i else 44.,k,foe,down)
			if hp.is_empty():_label(NAMES[k],r.position.x+4,r.end.y-9,18,CREAM,r.size.x-8,true)
			else:
				draw_rect(Rect2(c.x-53,r.end.y-20,79,8),Color("#0c0b09"))
				draw_rect(Rect2(c.x-52,r.end.y-19,77.*float(hp[i])/maximum[i],6),team)
				_label(str(hp[i]),c.x+27,r.end.y-10,17,CREAM,32,true)
		if not e.is_empty():_strike(e,beat)

	func _strike(e:Dictionary,t:float)->void:
		var a:=_cell(e.actor).get_center()-Vector2(0,12)
		if e.tag=="Chain" and cursor>=2:
			a=_cell(events[cursor-2].target).get_center()-Vector2(0,12)
		var b:=_cell(e.target).get_center()-Vector2(0,12)
		var frost:bool=e.tag in ["Frost breath","Ice shard"]
		var glow:=Nacre.FROST if frost else TEAL if e.amount<0 else (Color("#bed4ff") if e.tag in ["Chain","Bolt"] else GOLD)
		if phase=="battle":
			var pts:=PackedVector2Array([a])
			for j in range(1,10):
				var f:=float(j)/10.
				var pos:=a.lerp(b,f)
				if frost:pos.x+=sin(j*1.73+t*9.)*4.
				elif e.tag in ["Chain","Bolt"]:pos.x+=sin(j*3.48+t*20.)*12.
				else:pos.y-=sin(f*PI)*23.
				pts.append(pos)
			pts.append(b)
			draw_polyline(pts,Color(glow,.22*(1.-t)),8.,true)
			draw_polyline(pts,Color(glow,.94*(1.-t)),2.,true)
			if frost:
				for i in 6:
					var ray:=Vector2.UP.rotated(TAU*i/6.)
					var side:=ray.orthogonal()*4.
					var root:=b+ray*(7.+t*22.)
					draw_colored_polygon(PackedVector2Array([root+side,root+ray*17.,root-side]),Color(glow,1.-t))
			draw_arc(b,21.+t*39.,0.,TAU,36,Color(glow,1.-t),2.,true)
			for j in 8:
				var at:=b+Vector2.from_angle(j*PI*.25)*(20.+t*30.)
				draw_circle(at,3.*(1.-t),glow)
		var spot:=b+Vector2(43,-15-(t*17. if phase=="battle" else 0.))
		draw_circle(spot,18.,INK)
		draw_arc(spot,18.,0,TAU,30,glow,1.,true)
		_label("%+d"%(-e.amount),spot.x-18,spot.y+7,20,glow,36,true)

	func _ledger()->void:
		var heading:="The clash"
		if phase=="review":heading="Round won" if last_win else "Round lost"
		if phase=="over":heading="Victory" if wins>=2 else "Defeat"
		_label(heading,1045,158,31,GOLD,350,false,true)
		var info:="Fighting at %d× speed"%int(pace)
		if phase=="review":info="Your crew returns at full health."
		if phase=="over":info="Final score   %d  –  %d"%[wins,3-wins]
		_label(info,1045,192,21,CREAM,350)
		_plate(Rect2(1045,222,350,311))
		_label("Battle log",1064,258,21,GOLD,172,false,true)
		_label("%d / %d"%[cursor,events.size()],1265,258,20,SILVER,110,true)
		_rule(1064,273,310)
		if cursor==0:_label("The bell rings.",1065,313,22,CREAM)
		for j in range(maxi(0,cursor-4),cursor):
			var h:Dictionary=events[j]
			var y:=303+(j-maxi(0,cursor-4))*58
			var color:=TEAL if h.actor<8 else COPPER
			var title:="%s   ·   %s"%[NAMES[_kind(h.actor)],h.tag]
			_label(title,1065,y,20,color,305)
			var detail:="%s %s"%["Allied" if h.target<8 else "Rival",NAMES[_kind(h.target)]]
			if h.hp[h.target]==0:detail+=" fell"
			_label(detail,1065,y+24,18,CREAM,230)
			_label("%+d HP"%(-h.amount),1305,y+24,18,TEAL if h.amount<0 else CREAM,72,true)
		if phase=="battle":
			_label("Watch the crews trade blows.",1045,581,21,SILVER,350,true)
			_button(24,"Speed   %d×"%int(pace))
			_button(21,"Skip")
		else:
			_button(22,"‹   Previous")
			_button(23,"Next   ›")
			_button(20,"Next round" if phase=="review" else "Return",true)

	func _dialog()->void:
		draw_rect(Rect2(0,0,1440,810),Color("#030b10db"))
		if dialog=="leave":
			_plate(Rect2(384,279,672,280))
			_label("Leave the table?",445,352,32,GOLD,550,true,true)
			_label("Keep your seat to resume this match during this session.",405,405,23,CREAM,630,true)
			_button(32,"Keep playing",true)
			_button(34,"Keep seat and leave")
			_button(33,"Forfeit")
			return
		_plate(Rect2(279,76,882,656))
		_label("How to play",315,136,35,GOLD,810,true,true)
		_rule(329,162,782)
		var rows:=[
			["Three rounds","Win two. Recruit once each round. Your crew heals between rounds."],
			["Formation","Choose a piece and a destination to swap or move. Ring the bell."],
			["Front rank","Shields the rear. Wardens and Corsairs deal +1 damage here."],
			["Rear rank","Archers and Tempests gain +1 damage behind a living front."],
			["House bond","Two of one colour grant +2 health to all pieces of that house."],
			["Tempest","Lightning arcs for 3 damage to one adjacent enemy. Spread out."],
			["Seer","Targets Menders first, then the rear, even behind guards."],
			["High tide","After four cycles, healing stops and damage grows each cycle."],
			["Replay","Use Previous and Next after a round to inspect each strike."]
		]
		for i in rows.size():
			var y:=205+i*48
			_label(rows[i][0],329,y,21,TEAL,154)
			_label(rows[i][1],497,y,21,CREAM,614)
		_button(32,"Back to table",true)


	# The six carved crews. Model coordinates are in a local 80-unit square.
	# Keep the enclosing Control's canvas transform intact, even during replays.
	const CP_INK := Color("100f18")
	const CP_WOOD := Color("492a26")
	const CP_LO := Color("955332")
	const CP_AU := Color("daa055")
	const CP_GL := Color("ffdb83")
	const CP_IV := Color("fff3c9")
	const CP_EC := Color("ccb182")
	const CP_ST := Color("597786")
	const CP_SKY := Color("ade8fa")
	const CP_DEEP := [Color("081831"),Color("200f33"),Color("071f21")]
	const CP_BASE := [Color("194479"),Color("563978"),Color("13604e")]
	const CP_LIGHT := [Color("67afeb"),Color("c49bea"),Color("69dfb0")]
	const CP_GEM := [Color("b1edff"),Color("efd4ff"),Color("c4ffe0")]
	var _cp_o := Vector2.ZERO
	var _cp_s := 1.0
	var _cp_dim := false

	func _cp_tone(ink:Color) -> Color:
		if not _cp_dim:
			return ink
		var v := ink.get_luminance()
		return Color(ink.r*.18 + v*.23, ink.g*.19 + v*.24, ink.b*.2 + v*.26, ink.a*.91)

	func _cp_path(coords:Array) -> PackedVector2Array:
		var pts := PackedVector2Array()
		pts.resize(coords.size() >> 1)
		for i in pts.size():
			pts[i] = _cp_o + Vector2(coords[2*i],coords[2*i+1]) * _cp_s
		return pts

	func _cp_p(coords:Array, ink:Color, edge:float = 0.0, trim:Color = CP_INK) -> void:
		var pts := _cp_path(coords)
		draw_colored_polygon(pts,_cp_tone(ink))
		if edge > 0.0:
			pts.append(pts[0])
			draw_polyline(pts,_cp_tone(trim),_cp_s*edge,true)

	func _cp_l(coords:Array, ink:Color, weight:float) -> void:
		draw_polyline(_cp_path(coords),_cp_tone(ink),_cp_s*weight,true)

	func _cp_dot(x:float,y:float,r:float,ink:Color) -> void:
		draw_circle(_cp_o + Vector2(x,y)*_cp_s,r*_cp_s,_cp_tone(ink),true,-1.0,true)

	func _cp_plinth(foe:bool) -> void:
		var enamel := Color("bd501b") if foe else Color("068e98")
		var glint := Color("ffb44c") if foe else Color("59f4eb")
		_cp_p([-27,22,-22,16,22,16,27,22,28,30,22,34,10,37,-10,37,-22,34,-28,30],CP_WOOD,2.4)
		_cp_p([-27,24,-15,29,5,30,5,36,-10,36,-22,33,-27,30],CP_LO)
		_cp_p([-21,27,-14,29,-14,35,-20,33],CP_AU)
		_cp_p([-26,23,-15,26,0,27,15,26,26,23,26,29,15,33,0,34,-15,33,-26,29],enamel,1.3)
		_cp_l([-25,28,-15,31.5,-4,32.5],glint,2.3)
		_cp_l([-25,31,-12,35,3,36],CP_GL,1.1)
		_cp_p([-28,21,-20,16,0,14,20,16,28,21,26,25,15,28,0,30,-15,28,-26,25],CP_AU,1.5)
		_cp_l([-26,24,-14,27,-3,28],CP_IV,1.7)
		_cp_p([-25,21,-17,17,0,16,19,17,25,21,14,25,0,27,-14,25],CP_WOOD)
		_cp_p([-7,29,0,25,7,29,0,37],CP_AU,1.3)
		_cp_p([-4,30,0,27,4,30,0,34],glint,1.0)
		_cp_p([0,27,4,30,0,34],enamel)
		_cp_dot(-1,29,1,CP_IV)
		for side:float in [-1.,1.]:
			for j in 3:
				var x:=side*(10.+5.*j)
				var y:=31.-j*.9
				_cp_p([x-1.6,y,x,y-2.,x+1.6,y,x,y+1.2],CP_GL)
				_cp_l([x-1.6,y,x,y+1.2,x+1.6,y],CP_WOOD,.8)

	func _cp_bust(kind:int,shade:Color,cloth:Color,lit:Color,gem:Color) -> void:
		# Two turned shoulders, a high collar and an enamel front panel.
		_cp_p([-23,20,-28,12,-24,5,-11,-1,-9,-8,9,-8,11,-1,24,5,28,12,23,20,11,24,0,25,-11,24],shade,2.6)
		_cp_p([-22,19,-27,12,-23,6,-12,0,-8,13,-12,22],cloth)
		_cp_p([-27,11,-23,5,-14,1,-17,8,-23,10,-22,18],lit)
		_cp_p([11,1,23,6,26,12,19,11,15,20,12,10],cloth)
		_cp_p([-13,1,0,7,13,1,10,21,0,25,-10,21],cloth,1.2)
		_cp_p([-11,4,0,10,0,24,-9,21],lit)
		_cp_p([10,8,7,20,0,24,2,14],shade)
		_cp_l([-22,20,-11,23,0,25,10,23,20,20],CP_AU,1.7)
		_cp_p([-25,9,-21,6,-23,10,-22,14],gem)
		_cp_p([-22,16,-14,19,-18,12,-14,13,-11,21,-21,19],shade)
		_cp_l([-23,13,-20,17,-15,19],CP_AU,1.35)
		_cp_l([17,15,22,12,24,9],CP_AU,1.55)
		if kind == 0:
			for side in [-1,1]:
				var s := float(side)
				_cp_p([s*11,2,s*20,-1,s*27,1,s*32,9,s*27,18,s*18,16],CP_ST,2.2)
				_cp_p([s*13,3,s*20,0,s*26,2,s*30,8,s*21,6],cloth)
				_cp_l([s*14,3,s*21,0,s*26,2,s*30,8],CP_GL,2.2)
				_cp_l([s*18,12,s*26,14,s*31,9],CP_AU,2.4)
				_cp_p([s*18,6,s*23,5,s*27,8,s*23,12],CP_LO,1)
				_cp_dot(s*23,8,2.1,CP_GL)
				_cp_dot(s*22,7,1.05,CP_IV)
			_cp_l([-10,3,-13,13,-11,20],CP_GL,2.0)
			_cp_l([10,3,13,13,11,20],CP_AU,2.0)
			return
		_cp_p([-12,2,-1,10,13,0,7,11,0,17,-8,11],shade,1.3)
		_cp_l([-17,0,-9,9,0,15,10,8,16,0],CP_AU,2.4)
		_cp_l([-14,1,-8,8,0,13],CP_GL,1.3)
		_cp_p([-4,15,0,11,4,15,0,20],gem,1.4)

	func _cp_glove(x:float,y:float) -> void:
		_cp_p([x-4,y-2,x-1,y-5,x+4,y-3,x+4,y+2,x+1,y+5,x-4,y+4],CP_LO,1.5)
		_cp_p([x-3,y-2,x-1,y-4,x+3,y-3,x+1,y+1,x-3,y+1],CP_AU)
		_cp_l([x-2,y-2,x+2,y-1],CP_IV,1.35)
		_cp_l([x-3,y+1,x+2,y+2],CP_WOOD,1.0)

	func _cp_face(kind:int,shade:Color,gem:Color) -> void:
		# Chisel marks on the cheeks and brows read at a 64-pixel diameter.
		_cp_p([-12,-17,9,-20,12,-13,9,-2,3,5,-3,5,-10,-2],CP_LO,2.2)
		_cp_p([-11,-14,-2,-18,3,-12,1,0,-4,3,-9,-3],CP_AU)
		_cp_p([-10,-12,-2,-13,-5,-5,-10,-7],CP_GL)
		_cp_p([2,-12,9,-13,7,-4,4,-3],CP_AU)
		_cp_p([-1,-11,1,-11,2,-5,-2,-4],CP_GL)
		_cp_l([-10,-12,-4,-10],CP_INK,2.5)
		_cp_l([3,-10,10,-12],CP_INK,2.5)
		_cp_dot(-5.3,-10,1.25,gem)
		_cp_dot(5.3,-10,1.2,gem)
		_cp_l([-3,0,2,-.5],CP_WOOD,1.5)
		if kind == 1:
			_cp_l([-10,-13,10,-7],CP_INK,1.5)
			_cp_dot(5,-9,3.8,CP_INK)
			_cp_l([3,-11,7,-10],CP_AU,1.0)
			_cp_p([-9,-4,-3,-2,0,-3,5,-2,8,-4,6,2,0,7,-6,3],CP_WOOD)
			_cp_l([-4,-.8,1,0,4,-1.2],CP_IV,1.25)
		elif kind == 3 or kind == 5:
			_cp_p([-10,-6,0,-4,9,-7,7,2,0,8,-7,2],shade,1.2)
			_cp_l([-10,-6,0,-4,9,-7],CP_AU,1.55)
			_cp_p([-7,-4,-1,-2,0,6],CP_ST)

	func _cp_captain(shade:Color,cloth:Color,lit:Color,gem:Color) -> void:
		_cp_p([-9,-24,-10,-32,-5,-37,4,-38,12,-34,17,-27,8,-30,2,-26],cloth,1.9)
		_cp_l([-8,-30,-5,-35,3,-36,10,-33],lit,2.8)
		_cp_p([-5,-33,1,-35,6,-32,0,-33],gem)
		_cp_l([5,-36,9,-30],shade,1.3)
		_cp_p([-16,-13,-13,-23,-7,-28,3,-29,12,-24,16,-14,13,-2,5,5,0,7,-7,3,-14,-3],CP_LO,2.2)
		_cp_p([-14,-14,-11,-22,-5,-26,1,-27,0,-15],CP_GL)
		_cp_p([1,-28,6,-21,8,-15,14,-14,10,-23],CP_AU)
		_cp_p([-9,-17,-6,-23,-1,-26,-4,-19],CP_IV)
		_cp_p([-15,-14,0,-11,15,-14,11,-6,4,-4,0,4,-5,-5,-12,-6],CP_INK)
		_cp_p([-13,-13,-10,-2,-4,2,-6,-6],CP_AU)
		_cp_p([13,-13,10,-2,4,2,6,-6],CP_AU)
		_cp_l([-11,-11,-4,-9],gem,1.65)
		_cp_l([4,-9,11,-11],gem,1.65)
		_cp_p([-3,-28,0,-32,3,-28,2,-18,16,-16,17,-13,3,-14,0,0,-3,-14,-17,-13,-16,-16,-2,-18],CP_AU,1.3)
		_cp_l([0,-30,-1,-17,-15,-15],CP_IV,1.9)
		_cp_p([0,-24,4,-19,0,-14,-4,-19],lit,1.5,shade)
		_cp_l([-1,-19,0,-21,1,-19],gem,1.35)
		# Anchor in relief on the gorget.
		_cp_p([-11,4,0,7,11,4,10,17,0,24,-10,17],shade,1.25,CP_LO)
		_cp_p([-10,6,-3,9,-6,16,-8,14],cloth)
		_cp_dot(0,9,3.6,CP_INK)
		_cp_dot(0,9,2.75,CP_GL)
		_cp_dot(0,9,1.1,shade)
		_cp_l([0,11,0,21],CP_IV,2.6)
		_cp_l([-5,13,5,13],CP_GL,2.4)
		_cp_l([-8,16,-5,19,0,21,5,19,8,16],CP_GL,2.6)
		_cp_p([-9.7,14,-5,15,-9,19],CP_IV)
		_cp_p([9.7,14,5,15,9,19],CP_IV)

	func _cp_corsair(shade:Color,cloth:Color,lit:Color,gem:Color) -> void:
		_cp_p([-18,-16,-12,-22,14,-20,12,-8,18,-2,12,-1,17,5,10,4,5,-4,-5,-3,-12,4,-20,2,-15,-4,-20,-6],CP_WOOD,1.8)
		_cp_l([-14,-10,-13,-5,-18,0],CP_AU,2.0)
		_cp_face(1,shade,gem)
		_cp_p([-12,-22,-9,-29,6,-31,14,-26,17,-20],cloth,2.0)
		_cp_p([-22,-21,-28,-26,-29,-33,-34,-38,-23,-36,-15,-31,-17,-31,-11,-26,-13,-20],CP_EC,1.6)
		_cp_l([-31,-36,-22,-32,-15,-25],CP_IV,2.3)
		_cp_l([-26,-29,-23,-30,-23,-34],CP_AU,1.3)
		_cp_l([-23,-26,-20,-28,-20,-30],CP_AU,1.3)
		_cp_p([-26,-26,-12,-20,-5,-26,4,-26,13,-20,24,-27,20,-16,7,-14,-2,-13,-17,-15,-24,-18],shade,2.1)
		_cp_p([-21,-21,-12,-17,-4,-24,3,-24,-1,-15,-16,-16],cloth)
		_cp_l([-25,-25,-12,-20,-5,-26,4,-26,13,-20,23,-26],CP_GL,2.1)
		_cp_l([-18,-15,0,-14,14,-16],lit,1.7)
		_cp_p([-5,-20,0,-24,4,-20,0,-16],CP_AU,1.3)
		_cp_dot(-.5,-20,1.8,CP_IV)
		_cp_p([-14,4,-5,7,2,7,12,2,6,9,-1,12,-9,10],CP_EC,1.45)
		# Scimitar with pearl edge and broad basket hilt.
		_cp_p([16,11,25,1,31,-9,34,-23,37,-13,35,-3,28,6,20,14],CP_ST,2.0)
		_cp_p([17,11,26,1,32,-10,34,-20,34,-7,30,1,20,13],CP_IV)
		_cp_l([16,16,10,22],CP_WOOD,4.0)
		_cp_glove(14,17)
		_cp_l([12,7,22,16,21,20,14,22,10,20],CP_AU,3.1)
		_cp_l([12,7,21,15],CP_IV,1.3)
		_cp_dot(11,21,2.2,CP_GL)

	func _cp_storm(shade:Color,cloth:Color,lit:Color,gem:Color) -> void:
		_cp_p([-12,-11,-8,-5,-2,-4,0,-3,4,-5,11,-8,13,1,9,10,6,7,5,14,-1,22,-5,13,-9,12,-14,3],CP_EC,1.6)
		_cp_p([-11,-8,-5,-4,-7,3,-3,10,-6,9,-3,16,-10,8],CP_IV)
		_cp_p([0,0,5,-4,11,-6,7,5,4,4,0,17],CP_IV)
		_cp_p([-11,3,-7,8,-5,13,-9,10],CP_LO)
		_cp_p([1,18,4,9,4,14],CP_LO)
		_cp_l([-5,-1,0,-3,6,-1],CP_WOOD,1.6)
		_cp_p([-17,-16,-10,-28,0,-36,9,-38,16,-33,7,-32,5,-29,15,-17,21,-14,9,-13,-1,-14,-13,-13,-25,-14],shade,2.0)
		_cp_p([-17,-17,-9,-28,1,-35,9,-37,2,-32,-4,-22,-3,-18],cloth)
		_cp_l([-15,-21,-8,-29,2,-35,10,-37],lit,2.6)
		_cp_l([-14,-21,-1,-19,11,-21],CP_AU,2.8)
		_cp_l([-24,-14,-13,-15,0,-15,19,-14],CP_GL,1.6)
		_cp_p([0,-29,-5,-22,-1,-22,-3,-16,4,-24,0,-24],gem)
		_cp_l([16,21,24,0,27,-11],CP_INK,5.0)
		_cp_l([16,21,24,0,27,-11],CP_AU,2.6)
		_cp_l([18,-10,24,-6,30,-6,36,-13],CP_GL,2)
		_cp_glove(19,13)
		_cp_p([32,-36,19,-17,25,-17,21,-4,37,-24,30,-23],Color("378af4"),2.5,shade)
		_cp_p([32,-36,22,-19,27,-19,22,-6,34,-22,28,-21],CP_SKY)
		_cp_l([30,-31,25,-20,30,-20,25,-12],Color.WHITE,1.75)

	func _cp_oracle(shade:Color,cloth:Color,lit:Color,gem:Color) -> void:
		_cp_p([-15,-12,-17,-23,-11,-31,0,-35,11,-31,17,-23,15,-12,20,2,13,12,9,1,10,-12,0,-17,-10,-12,-10,1,-14,13,-20,1],cloth,1.8)
		_cp_p([-17,-23,-9,-31,1,-34,-7,-25,-12,-10,-14,8,-18,1],lit)
		_cp_p([-25,-35,-16,-25,-5,-23,0,-29,5,-23,16,-25,25,-35,22,-23,16,-15,7,-12,0,-11,-7,-12,-16,-15,-22,-23],CP_AU,2.1)
		_cp_l([-24,-33,-17,-20,-7,-16,0,-14,8,-16,17,-20,23,-32],CP_GL,2.1)
		_cp_p([-11,-19,0,-26,11,-19,1,-12],CP_IV,1.6)
		_cp_dot(0,-19,5.0,shade)
		_cp_dot(0,-19,3.2,lit)
		_cp_dot(-1,-20,1.6,CP_IV)
		_cp_l([-13,-11,-15,-3,-13,7],CP_GL,1.6)
		_cp_l([13,-11,15,-3,13,7],CP_AU,1.6)
		_cp_dot(-14,1,2.1,gem)
		_cp_dot(14,1,2.1,gem)
		_cp_p([-20,12,-9,14,-6,18,6,18,9,14,20,12,12,22,0,25,-12,22],CP_AU,2)
		_cp_l([-17,15,-11,20,-6,21],CP_IV,1.8)
		_cp_l([17,15,11,20,6,21],CP_LO,1.8)
		_cp_dot(0,14,9.5,CP_INK)
		_cp_dot(0,14,8.1,lit)
		_cp_dot(2,15,6.8,cloth)
		_cp_p([0,6,2,12,7,14,2,15,0,22,-2,15,-7,14,-2,12],gem)
		_cp_dot(-4,10,1.8,CP_IV)

	func _cp_chaplain(shade:Color,cloth:Color,lit:Color,gem:Color) -> void:
		_cp_p([-13,-12,-14,-25,-7,-31,0,-33,7,-31,14,-25,13,-12,18,1,9,11,8,0,10,-13,0,-20,-10,-13,-8,0,-9,11,-18,1],CP_EC,1.8)
		_cp_p([-13,-13,-13,-24,-6,-30,0,-31,-6,-22,-11,-14,-9,2,-11,8,-16,1],CP_IV)
		_cp_p([-15,-21,-12,-29,0,-37,12,-29,15,-21,0,-14],cloth,1.75)
		_cp_p([-13,-23,-11,-29,0,-36,0,-16],lit)
		_cp_l([-13,-21,0,-15,13,-21],CP_GL,2.2)
		_cp_l([0,-33,0,-20],CP_IV,3.6)
		_cp_l([-5,-28,5,-28],CP_IV,3.6)
		_cp_p([-15,1,-6,9,0,11,9,6,14,0,11,12,0,22,-10,13],CP_IV,1.65)
		_cp_p([0,11,10,6,13,1,10,12,0,21],CP_EC)
		_cp_p([-5,13,0,9,5,13,0,19],cloth,1.5,shade)
		_cp_dot(-1,13,1.55,gem)
		_cp_l([20,22,27,-12],CP_WOOD,5.2)
		_cp_l([20,22,27,-12],CP_GL,2.3)
		_cp_glove(22,13)
		_cp_p([25,-1,17,-9,16,-17,24,-13,28,-4,32,-13,37,-15,36,-7,30,-1],cloth,1.8)
		_cp_l([18,-14,26,-4,35,-12],lit,1.9)
		_cp_p([28,-30,34,-21,32,-15,27,-9,22,-15,21,-21],lit,1.9,CP_WOOD)
		_cp_p([28,-29,27,-12,23,-17,23,-21],CP_IV)
		_cp_l([29,-27,33,-20,28,-12],gem,1.6)

	func _cp_ranger(shade:Color,cloth:Color,lit:Color,gem:Color) -> void:
		_cp_p([-16,-11,-14,-22,-4,-31,12,-37,9,-30,16,-19,15,-9,19,2,11,11,6,6,11,-8,7,-15,-3,-16,-11,-12,-9,-1,-4,7,-10,12,-19,1],shade,2.2)
		_cp_p([-16,-10,-13,-22,-4,-30,11,-36,-5,-22,-13,-12,-12,2,-6,9,-11,10,-18,1],cloth)
		_cp_p([-13,-17,-11,-24,2,-32,-5,-22],lit)
		_cp_p([-13,-12,-7,-19,10,-31,4,-19,13,-12,3,-14,-1,-11,-6,-15],cloth,1.4)
		_cp_l([-14,-10,-6,-16,-1,-12,3,-15,12,-12],CP_GL,1.5)
		_cp_p([-7,-19,0,-26,11,-32,4,-23],lit)
		_cp_l([-16,3,2,20],CP_WOOD,6)
		_cp_l([-16,2,3,19],CP_AU,2.0)
		_cp_dot(-9,9,2.0,CP_GL)
		# Recurved yew limb and taut bowstring.
		_cp_l([20,-30,17,1,18,24],CP_EC,1.25)
		_cp_l([19,-32,20,-25,29,-18,34,-7,33,5,26,15,19,18,18,24],CP_WOOD,5.7)
		_cp_l([19,-32,20,-25,29,-18,34,-7,33,5,26,15,19,18,18,24],CP_AU,3.15)
		_cp_l([21,-25,30,-17,34,-7],CP_IV,1.65)
		_cp_l([34,-6,33,4],shade,4.2)
		_cp_l([34,-6,33,4],lit,1.7)
		_cp_p([22,9,28,2,31,2,32,7,25,15,18,18],CP_WOOD,1.7)
		_cp_l([22,10,27,6,30,7],CP_AU,1.4)
		_cp_glove(33,2)
		_cp_p([18,-34,22,-31,19,-27,16,-31],CP_GL)
		_cp_p([18,27,21,23,18,20,15,23],CP_GL)

	func _piece(center:Vector2, radius:float, kind:int, foe:bool, faded:bool) -> void:
		if kind==6:
			Nacre.crest(self,center,radius,faded)
			return
		if radius <= 0.0 or kind < 0 or kind > 5:
			return
		_cp_o = center
		_cp_s = radius / 42.0
		_cp_dim = faded
		var family := kind >> 1
		var shade:Color = CP_DEEP[family]
		var cloth:Color = CP_BASE[family]
		var lit:Color = CP_LIGHT[family]
		var gem:Color = CP_GEM[family]
		_cp_plinth(foe)
		if kind == 4:
			for i in 9:
				var a := PI+i*PI*.125
				var axis := Vector2(cos(a),sin(a))
				var origin := Vector2(0,-13)
				var tip := origin + axis*24
				var b := origin + axis*17
				var corner := axis.orthogonal()*2.9
				if i != 4:
					_cp_p([tip.x,tip.y,b.x+corner.x,b.y+corner.y,b.x-corner.x,b.y-corner.y],CP_GL,1.15,CP_WOOD)
		elif kind == 5:
			for i in 2:
				var x := -34+i*10
				var y := -22-i*7
				_cp_l([x,y,-11,5],CP_AU,2.3)
				_cp_p([x-3,y-6,x+4,y-3,x+7,y+6,x+1,y+3],CP_IV,1.35)
				_cp_l([x-2,y-5,x+5,y+5],cloth,1.4)
		_cp_bust(kind,shade,cloth,lit,gem)
		if kind >= 2:
			_cp_face(kind,shade,gem)
		match kind:
			0: _cp_captain(shade,cloth,lit,gem)
			1: _cp_corsair(shade,cloth,lit,gem)
			2: _cp_storm(shade,cloth,lit,gem)
			3: _cp_oracle(shade,cloth,lit,gem)
			4: _cp_chaplain(shade,cloth,lit,gem)
			5: _cp_ranger(shade,cloth,lit,gem)


class CastawaySim extends RefCounted:
	# Slots on both boards run left to right, rear rank then front rank.
	const VITALITY := [17, 12, 9, 10, 10, 11, 12]
	const POWER := [3, 5, 4, 5, 3, 5, 4]
	const TAGS := ["Anchor", "Slash", "Bolt", "Sight", "Surge", "Arrow", "Frost breath"]

	static func squad(round_number:int) -> Array:
		match round_number:
			1: return [-1, -1, 5, -1, 1, -1, 0, -1]
			2: return [4, -1, 2, -1, -1, 0, -1, 5]
			_: return [-1, 4, 3, 2, 1, -1, 0, -1]

	static func _side(slot:int) -> int:
		return slot & 8

	static func _pick(actor:int, units:Array, hp:Array, mode:String) -> int:
		var chosen := -1
		var best := -100000
		for slot in range(16):
			if hp[slot] <= 0 or _side(actor) == _side(slot):
				continue
			var distance := absi((actor & 3) - (slot & 3))
			var score := -distance * 32 - int(hp[slot])
			if mode == "Sight":
				if units[slot] == 4:
					score += 512
				elif (slot & 4) == 0:
					score += 160
			elif (slot & 4) != 0:
				score += 160
			if score > best:
				chosen = slot
				best = score
		return chosen

	static func _neighbor(target:int, hp:Array) -> int:
		var choice := -1
		for other in range(_side(target), _side(target) + 8):
			if hp[other] <= 0:
				continue
			var distance := absi((target & 3) - (other & 3))
			if (other & 4) != (target & 4):
				distance += 1
			if distance == 1 and (choice < 0 or hp[other] < hp[choice]):
				choice = other
		return choice

	static func _record(events:Array, hp:Array, actor:int, target:int, power:int, tag:String) -> void:
		var amount := mini(int(hp[target]), power)
		hp[target] -= amount
		events.append({"actor":actor, "target":target, "amount":amount, "tag":tag, "hp":hp.duplicate()})

	static func resolve(friendly:Array, enemy:Array, seed_value:int) -> Dictionary:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var units := []
		var maximum := []
		var events := []
		for board in [friendly, enemy]:
			var counts := [0, 0, 0]
			for i in range(8):
				var kind := int(board[i]) if i < board.size() and board[i] is int else -1
				if kind < 0 or kind >= VITALITY.size():
					kind = -1
				units.append(kind)
				if kind >= 0:
					counts[mini(kind >> 1,2)] += 1
			for i in range(units.size() - 8, units.size()):
				var kind := int(units[i])
				if kind == -1:
					maximum.append(0)
				else:
					maximum.append(int(VITALITY[kind]) + (2 if counts[mini(kind >> 1,2)] >= 2 else 0))
		var hp := maximum.duplicate()
		var result := {"win":false, "events":events, "hp":maximum}
		# High tide ends healing and raises damage. At cycle 13 a hit
		# defeats even a full-health paired anchor. No stalemate is possible.
		for cycle in range(1, 15):
			var order := []
			for i in range(16):
				if hp[i] > 0:
					order.append(i)
			if order.is_empty():
				return result
			for i in range(order.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var swap := int(order[i])
				order[i] = order[j]
				order[j] = swap
			for index in order:
				var actor := int(index)
				if hp[actor] <= 0:
					continue
				var kind := int(units[actor])
				var tag := str(TAGS[kind])
				var target := _pick(actor, units, hp, tag)
				if target < 0:
					result.win = actor < 8
					return result
				var side := _side(actor)
				if kind == 4 and cycle < 5:
					var wounded := -1
					var deficit := 0
					for i in range(side, side + 8):
						var missing := int(maximum[i]) - int(hp[i])
						if hp[i] > 0 and missing > deficit:
							deficit = missing
							wounded = i
					if wounded != -1:
						_record(events, hp, actor, wounded, -mini(5, deficit), "Mend")
						continue
				var damage := int(POWER[kind]) + maxi(0, cycle - 4) * 2
				if kind <= 1 and (actor & 4) != 0:
					damage += 1
				elif (kind == 2 or kind == 5) and (actor & 4) == 0:
					for i in range(side + 4, side + 8):
						if hp[i] > 0:
							damage += 1
							break
				_record(events, hp, actor, target, damage, tag)
				# The back rank takes a second, separate hit only when both
				# slots in the target column were occupied at the strike.
				if kind==6 and (target & 4)!=0 and hp[target-4]>0:
					_record(events,hp,actor,target-4,3,"Ice shard")
				if kind == 2:
					var near := _neighbor(target, hp)
					if near >= 0:
						_record(events, hp, actor, near, 3, "Chain")
		result.win = hp.slice(0, 8).any(func(value): return value > 0)
		return result
