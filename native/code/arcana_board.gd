extends Control

# Native canvas coordinates. Drawing and pointer hit areas share one layout.
const D = preload("res://code/arcana_duel.gd")
const DISPLAY = preload("res://art/cinzel.ttf")
const TEXT = preload("res://art/sourcesans3.ttf")
const OAK = preload("res://art/arcanes/oak.png")
const PLATES = preload("res://art/arcanes/plates.png")
const BRASS := Color("b18e52")
const LIGHT := Color("fada9e")
const GOLD := Color("daa65b")
const PEARL := Color("fbf3d9")
const ASH := Color("c4d2c8")
const INK := Color("07191a")
const INSET := Color("0d2425")
const SHADE := Color("030c0bb8")
const JADE := Color("26614f")
const SEA := Color("84e0db")
const SUN := Color("ffbf76")
const STATS := [Color("ffb388"), Color("a6d9fc"), Color("a6e2ae")]
const MAIN := Rect2(78,123,1284,609)
const SIDE := Rect2(1011,119,349,615)
const DIVIDER := Color("ac8a50ab")
var table
var body:=FontVariation.new()

func _init()->void:
	body.base_font=TEXT
	body.variation_opentype={0x77676874:535}

func build_targets() -> void:
	var a:Dictionary=table.targets
	match table.page:
		"play":
			a.deck=Rect2(856,53,136,43)
			a.log=Rect2(1004,53,140,43)
			a.rules=Rect2(1156,53,128,43)
			a.close=Rect2(1298,53,58,43)
			if table.duel.result<0:
				for k in table.duel.hand.size():
					a["card%d"%k]=Rect2(80+228*k,478,211,247)
				a.play=Rect2(1037,656,297,54)
			else:
				a.again=Rect2(1037,656,297,54)
		"confirm":
			a.cancel=Rect2(429,460,266,52)
			a.replace=Rect2(745,460,266,52)
		_:
			a.back=Rect2(1162,53,189,43)
			if table.page=="deck":
				for k in 16:
					a["tile%d"%k]=Rect2(79+229*(k%4),132+134*floori(k/4.),215,122)
				a.reset=Rect2(80,674,155,48)
				a.apply=Rect2(712,674,268,48)
				a.inspect=Rect2(1037,656,297,54)
			elif table.page=="log" and table.duel.history.size()>1:
				a.prev=Rect2(390,640,206,52)
				a.next=Rect2(844,640,206,52)

func _font(s:String,pts:int,face:Font=TEXT) -> float:
	if face==TEXT:face=body
	return face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x

# x,y is the center of the text. Short English labels are fitted to their frame.
func _label(s:String,x:float,y:float,pts:int,c:Color=PEARL,w:float=0.,face:Font=TEXT) -> void:
	if face==TEXT:face=body
	var width:=_font(s,pts,face)
	while w>0. and width>w and pts>12:
		pts-=1
		width=_font(s,pts,face)
	var p:=Vector2(x-width*.5,y+(face.get_ascent(pts)-face.get_descent(pts))*.5).round()
	draw_string(face,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pts,c)

func _title(s:String,x:float,y:float,pts:int,col:Color=LIGHT,w:float=0.) -> void:
	_label(s,x,y,pts,col,w,DISPLAY)

func _paragraph(s:String,x:float,y:float,w:float,pts:int,col:Color=PEARL) -> void:
	var lines:Array[String]=[]
	var line:=""
	for word in s.split(" ",false):
		var next:=word if line.is_empty() else line+" "+word
		if _font(next,pts)>w and not line.is_empty():
			lines.append(line)
			line=word
		else:line=next
	if not line.is_empty():lines.append(line)
	for n in lines.size():
		_label(lines[n],x,y+(n-(lines.size()-1)*.5)*(pts+3.),pts,col,w)

func _diamond(p:Vector2,s:float,c:Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*s,p+Vector2.RIGHT*s,p+Vector2.DOWN*s,p+Vector2.LEFT*s]),c)

func _rule(x:float,y:float,w:float) -> void:
	draw_line(Vector2(x,y),Vector2(x+w,y),DIVIDER,1.)
	_diamond(Vector2(x+w*.5,y),4.,BRASS)
	_diamond(Vector2(x+w*.5,y),2.,PEARL)

func _frame(r:Rect2,bg:Color,edge:Color=BRASS,rivet:=true) -> void:
	draw_rect(Rect2(r.position+Vector2(2,5),r.size),Color("0000007d"))
	draw_rect(r,bg)
	draw_rect(r,edge,false,2.)
	draw_rect(r.grow(-4),Color(edge,.39),false,1.)
	if not rivet:return
	for x:float in [r.position.x+5.,r.end.x-5.]:
		for y:float in [r.position.y+5.,r.end.y-5.]:
			_diamond(Vector2(x,y),4.,edge)
			_diamond(Vector2(x,y),1.8,LIGHT)

func _button(key:String,s:String,primary:=false,enabled:=true) -> void:
	var r:Rect2=table.targets[key]
	var over:bool=table.cursor==key or table.hovered==key
	var fill:=Color("235e51") if primary else Color("152928")
	if over:fill=fill.lightened(.11)
	var edge:=LIGHT if over or primary else BRASS
	if not enabled:
		fill=Color("222c29")
		edge=Color("6b7463")
	_frame(r,fill,edge,primary)
	if over:draw_rect(r.grow(3.),PEARL,false,1.)
	var p:=r.get_center()
	_label(s,p.x,p.y-1.,23 if primary else 20,PEARL if enabled else ASH,r.size.x-18.)

func _rose(p:Vector2,r:float,gold:Color) -> void:
	draw_circle(p,r,Color("061a20"))
	draw_circle(p,r,gold,false,1.3,true)
	draw_circle(p,r*.86,Color(gold,.6),false,1.,true)
	for i in 16:
		var v:=Vector2.UP.rotated(i*TAU/16.)
		var side:=Vector2(-v.y,v.x)
		var tip:=p+v*r*(.98 if i%4==0 else .7 if i%2==0 else .48)
		draw_colored_polygon(PackedVector2Array([p,tip,p+side*r*.135]),gold)
		draw_colored_polygon(PackedVector2Array([p,tip,p-side*r*.135]),Color("695035"))
	draw_circle(p,r*.19,INK)
	draw_circle(p,r*.145,SEA)
	draw_circle(p-Vector2.ONE*r*.04,r*.066,PEARL)

func _art(id:int,r:Rect2,motion:=false) -> void:
	var sz:=PLATES.get_size()*.25
	var center:=Vector2(id%4+.5,floori(id/4.)+.5)*sz
	var f:=minf(sz.x/r.size.x,sz.y/r.size.y)
	var crop:=r.size*f*.967
	if motion:
		var phase:float=table.clock*.66+id
		crop*=.96+.016*sin(phase)
		center+=Vector2(cos(phase)*4.,sin(phase*.74)*3.)
	draw_texture_rect_region(PLATES,r,Rect2(center-crop*.5,crop))
	if motion:
		for i in 11:
			var progress:=fposmod(table.clock*(.085+.014*(i%4))+i*.127,1.)
			var u:=.09+fposmod(i*.385,.80)+sin(i*1.7+progress*6.)*.048
			var p:=r.position+Vector2(u,1.-progress)*r.size
			var g:=Color(LIGHT,sin(progress*PI)*.74)
			draw_circle(p,3.,Color(g,g.a*.24))
			_diamond(p,1.8+float(i%2),g)
	draw_rect(r,BRASS,false,1.)

func _tide(t:int) -> String:
	return "Flood" if t else "Ebb"

func _hue(t:int) -> Color:
	return SEA if t else SUN

func _stat_icon(t:int,p:Vector2,s:float) -> void:
	var c:Color=STATS[t]
	match t:
		0:
			_diamond(p,s,c)
			_diamond(p,s*.55,Color("793924"))
			draw_line(p+Vector2.UP*s*.66,p+Vector2.DOWN*s*.66,c,2.,true)
		1:
			var pts:=PackedVector2Array()
			for v:Vector2 in [Vector2(-.83,-.8),Vector2(.83,-.8),Vector2(.74,.37),Vector2(0,1.1),Vector2(-.74,.37)]:
				pts.append(p+v*s)
			draw_colored_polygon(pts,c)
			draw_line(p-Vector2(0,s*.58),p+Vector2(0,s*.62),Color("4a6d80"),2.)
		2:
			draw_rect(Rect2(p-Vector2(.34,1.)*s,Vector2(.68,2.)*s),c)
			draw_rect(Rect2(p-Vector2(1.,.34)*s,Vector2(2.,.68)*s),c)

func _stats(vals:Dictionary,x:float,y:float,spread:float,pts:int) -> void:
	for i in 3:
		var cx:=x+(i-1)*spread
		_stat_icon(i,Vector2(cx-pts*.45,y),pts*.38)
		_label(str(vals[["attack","block","heal"][i]]),cx+pts*.48,y,pts,PEARL)

func _backplate(r:Rect2,blue:bool) -> void:
	var tint:=Color("13373e") if blue else Color("382a22")
	_frame(r,tint)
	draw_rect(r.grow(-10),Color(BRASS,.5),false,1.)
	var p:=r.get_center()
	for i in 5:
		var rad:=r.size.x*(.09+.027*i)
		for y in [-1,1]:
			var q:=p+Vector2(0,y*(r.size.y*.32-rad*.3))
			draw_arc(q,rad,0.,TAU,48,Color(BRASS,.28),1.,true)
	for i in 32:
		var dir:=Vector2.UP.rotated(i*TAU/32.)
		draw_line(p+dir*r.size.x*.25,p+dir*r.size.x*.39,Color(BRASS,.53),1.,true)
	_rose(p,r.size.x*.29,BRASS)

func _card(id:int,r:Rect2,vals:Dictionary,chosen:=false,key:="",lit:=false) -> void:
	var p:=r.get_center()
	var x:=r.position.x
	var y:=r.position.y
	var w:=r.size.x
	var h:=r.size.y
	var big:=h>200.
	var card:Dictionary=D.CARDS[id]
	var tint:=_hue(card.tide)
	if chosen:
		draw_rect(r.grow(6.),Color("f7c37a45"))
		draw_rect(r.grow(3.),LIGHT,false,1.5)
	_frame(r,Color("142b29") if chosen else INK,LIGHT if chosen else BRASS)
	var low:=73. if big else 55.
	_art(id,Rect2(x+8,y+8,w-16,h-low-8.),chosen)
	draw_rect(Rect2(x+8,y+8,68 if big else 56,24),Color("08191bef"))
	_label(_tide(card.tide).to_upper(),x+(42. if big else 36.),y+20,16 if big else 14,tint)
	if lit:
		draw_rect(Rect2(x+w-56,y+8,48,24),Color("072722ef"))
		_label("+2",x+w-32,y+20,18,LIGHT)
	_title(card.name,p.x,y+h-low*.70,20 if big else 16,PEARL,w-20.)
	_stats(vals,p.x,y+h-low*.29,w*.268,21 if big else 17)
	if not key.is_empty():
		var q:=Vector2(x+12.,y+h-12.)
		draw_circle(q,12.,INK)
		draw_circle(q,12.,BRASS,false,1.,true)
		_label(key,q.x,q.y,15,LIGHT)

func _side(id:int,vals:Dictionary,tag:String,action:String,label:String) -> void:
	var card:Dictionary=D.CARDS[id]
	var x:=SIDE.get_center().x
	_frame(SIDE,Color("0c2020f0"))
	_title(card.name,x,158,28,PEARL,310.)
	_art(id,Rect2(1037,188,297,275),true)
	_label(tag,x,488,19,_hue(card.tide),303.)
	_rule(1041,506,288)
	for i in 3:
		_label(["ATTACK","BLOCK","HEAL"][i],x+97*(i-1),528,16,STATS[i])
	_stats(vals,x,556,97,26)
	_paragraph(card.text,x,609,297,21)
	_button(action,label,true)

func _meter(x:float,name_:String,hp:int,ally:bool) -> void:
	var tint:=SEA if ally else SUN
	var fill:=Color("268581") if ally else Color("ae5132")
	var r:=Rect2(x,171,333,17)
	_title(name_,x+91,144,21,PEARL,190.)
	_label("%d  /  %d  HP"%[hp,D.MAX_HP],x+273,144,20,tint,127.)
	draw_rect(r.grow(2.),BRASS)
	draw_rect(r,INK)
	var w:=r.size.x*float(hp)/D.MAX_HP
	draw_rect(Rect2(x,171,w,17),fill)
	draw_rect(Rect2(x,171,w,4),Color(tint,.52))
	for i in range(1,10):
		var pos:=Vector2(x+i*r.size.x*.1,171)
		draw_line(pos,pos+Vector2.DOWN*17,Color("03181670"),1.)
	for px in [r.position.x,r.end.x]:
		_diamond(Vector2(px,179),6.,LIGHT)

func _header() -> void:
	_rose(Vector2(96,74),23.,GOLD)
	var heading:String={"play":"Arcana of the Tides","rules":"How to duel","log":"Round ledger","deck":"Build a deck","confirm":"Build a deck"}[table.page]
	_title(heading,135+_font(heading,31,DISPLAY)*.5,73,31,PEARL)
	_rule(75,107,1285)
	if table.season_xp>=0:
		var xp_center:=990. if table.page in ["deck","confirm"] else 657.
		_label("%d seasonal XP"%table.season_xp,xp_center,75,18,LIGHT,270.)
	if table.page=="play":
		_button("deck","Deck   "+("X" if table.pad else "D"))
		_button("log","Ledger   "+("RB" if table.pad else "L"))
		_button("rules","Rules   "+("Y" if table.pad else "R"))
		_button("close","B" if table.pad else "Esc")
	elif table.page!="confirm":
		_button("back","Back    "+("B" if table.pad else "Esc"))

func _draw() -> void:
	if table==null:return
	draw_rect(Rect2(-4096,-4096,10240,10240),Color("030d10"))
	draw_texture_rect(OAK,Rect2(0,0,1440,810),false)
	_header()
	match table.page:
		"play":_play()
		"deck":_deck()
		"rules":_rules()
		"log":_log()
		"confirm":_confirm()

func _play() -> void:
	var duel=table.duel
	var ongoing:bool=duel.result<0
	var left:=Rect2(114,221,157,196)
	var right:=Rect2(792,221,157,196)
	_meter(86,"You",duel.hp[0],true)
	_meter(648,"Keeper Eira",duel.hp[1],false)
	_label("ROUND   %02d   /   10"%duel.round_no,532,135,18,ASH)
	_title(_tide(duel.tide)+" tide",532,170,24,_hue(duel.tide),209.)
	if duel.history.is_empty():
		_backplate(left,true)
		_backplate(right,false)
		_title("The opening hand",532,247,26,PEARL,464.)
		_paragraph("Pick a card and press Play. Both cards turn over together.",532,300,369,21,ASH)
	else:
		var last:Dictionary=duel.history.back()
		var p:=clampf(table.age/.36,0.,1.)
		var shift:=35.*pow(1.-p,3.)
		left.position+=Vector2(shift*.5,shift)
		right.position+=Vector2(-shift*.5,-shift)
		_card(last.you,left,last.you_stats)
		_card(last.rival,right,last.rival_stats)
		_title("Round %d    ·    %s"%[last.round,_tide(last.tide)],532,245,23,PEARL)
		_paragraph(last.summary,532,300,374,20,ASH)
	_rule(337,338,390)
	if ongoing:
		_label("EIRA'S INTENT",532,360,16,LIGHT)
		var hint:String={"Strike":"Strike    ·    6 or more attack","Guard":"Guard    ·    At least 3 block","Mend":"Mend    ·    At least 2 healing","Balanced":"Balanced    ·    A lighter play"}[duel.hint]
		_label(hint,532,389,23,PEARL,446.)
		_rule(81,436,900)
		_label("MATCH THE TIDE FOR +2 ATTACK",207,455,17,_hue(duel.tide),270.)
		_label("Next    ·    "+_tide(1-duel.tide),534,455,17,ASH)
		_label("In deck   %d"% (10-duel.history.size()-duel.hand.size()),909,455,17,LIGHT)
		for n in duel.hand.size():
			var id:int=duel.hand[n]
			var key:="card%d"%n
			var rect:Rect2=table.targets[key]
			if table.hovered==key and n!=table.selected:draw_rect(rect.grow(3.),SEA,false,1.)
			var lit:bool=D.CARDS[id].tide==duel.tide
			_card(id,rect,duel.stats(id,0),n==table.selected,str(n+1),lit)
		var pick:int=duel.hand[table.selected]
		var tide:int=D.CARDS[pick].tide
		var text:=_tide(tide)+"    ·    "+("Includes +2 attack" if duel.tide==tide else "Bonus on a matching tide")
		_side(pick,duel.stats(pick,0),text,"play","Play card    "+("A" if table.pad else "Enter"))
	else:
		_title("Duel complete",532,381,23,LIGHT)
		_frame(Rect2(88,457,893,252),Color("0c2222c9"))
		_rose(Vector2(534,507),29.,LIGHT)
		_title(["Draw","Victory","Defeat"][duel.result],534,578,45,PEARL)
		var text:String="You finished with %d HP. Eira finished with %d."%[duel.hp[0],duel.hp[1]]
		_label(text,534,629,23,ASH)
		_label(table.receipt if table.receipt!="" else "Open the ledger to review every card played.",534,671,18,LIGHT,835.)
		_frame(SIDE,Color("0c2020f0"))
		_title("Final hand",1185,158,27,PEARL)
		_art(duel.history.back().you,Rect2(1037,188,297,275),true)
		_title(D.CARDS[duel.history.back().you].name,1185,502,26,LIGHT,304.)
		_label("%d rounds played"%duel.history.size(),1185,555,22,ASH)
		_paragraph("Change your deck or draw a fresh hand.",1185,607,268,20)
		_button("again","New duel",true)
	var help:="D-pad   Choose      A   Play      X   Deck      Y   Rules      RB   Ledger      B   Exit" if table.pad else "Click or use 1–4 to select      ·      Enter plays the selected card      ·      Esc leaves the table"
	if not ongoing:help="D   Deck       ·       L   Ledger       ·       Esc   Leave" if not table.pad else "X   Deck       ·       RB   Ledger       ·       B   Leave"
	_label(help,717,754,17,ASH,1260.)

func _deck() -> void:
	_label("Choose ten different cards. Base values shown.",604,74,20,ASH,442.)
	for id in 16:
		var r:Rect2=table.targets["tile%d"%id]
		var card:Dictionary=D.CARDS[id]
		var chosen:bool=id in table.draft
		var active:bool=id==table.inspected
		var a:=r.position
		var col:=LIGHT if active else BRASS if chosen else Color("50655b")
		if active:draw_rect(r.grow(3.),PEARL,false,1.)
		_frame(r,Color("183f38") if chosen else Color("0d2021"),col,false)
		_art(id,Rect2(a+Vector2(7,8),Vector2(80,84)),active)
		_label(card.name,a.x+150,a.y+24,20,PEARL,116)
		_label(_tide(card.tide),a.x+150,a.y+52,18,_hue(card.tide))
		_stats(card,a.x+150,a.y+80,37,16)
		_label("IN DECK" if chosen else "ADD",a.x+47,a.y+105,14,LIGHT if chosen else ASH)
		if chosen:_diamond(a+Vector2(150,104),5.,LIGHT)
	var id:int=table.inspected
	_side(id,D.CARDS[id],_tide(D.CARDS[id].tide)+"    ·    Base values","inspect","Remove card" if id in table.draft else "Add card")
	_button("reset","Starter deck")
	var ready:bool=table.draft.size()==10
	_button("apply","Deal new hand",true,ready)
	_label("%d / 10"%table.draft.size(),309,697,23,LIGHT)
	var n:String=table.note
	if n.is_empty():n="Ready to deal." if ready else "Select a card to fill your deck."
	_label(n,521,697,19,PEARL,347.)
	_label("D-pad or arrows to browse      ·      A or Enter to toggle      ·      Back discards edits",717,754,17,ASH)

func _confirm() -> void:
	_frame(Rect2(305,235,830,341),INK)
	_rose(Vector2(720,293),32.,LIGHT)
	_title("Deal a new hand?",720,361,31,PEARL)
	_label("This ends the current duel without a reward.",720,408,23,ASH)
	_button("cancel","Keep editing")
	_button("replace","Start new duel",true)

func _rules() -> void:
	_frame(MAIN,Color("0a201fee"))
	_art(8,Rect2(112,164,413,398),true)
	_title("Leviathan",320,599,28,PEARL)
	_label("Flood    ·    +2 attack on a Flood tide",320,643,21,SEA,399)
	_label("A card can wait in your hand.",320,679,20,ASH)
	var entries:=[
		["Win the duel","Start with 20 HP. Reduce Eira to zero or finish ten rounds with more HP. Equal HP means a draw."],
		["Read the tide","Flood and Ebb alternate. Matching the tide gives +2 attack. The hand shows your final values, including all bonuses."],
		["Read your rival","Eira commits before you play. Her intent gives a clue. Pick a card, then choose Play. Draw a replacement while cards remain."],
		["Resolve both cards","Block stops incoming attack for this round. Healing offsets damage before checking who survived. You cannot exceed 20 HP."],
		["Make your deck","Choose ten different cards. Starting a new duel replaces the unfinished one. The ledger lets you replay any round."]]
	for i in entries.size():
		var y:=163+i*113
		_title(entries[i][0],947,y,24,LIGHT)
		_paragraph(entries[i][1],947,y+49,720,20)
		if i<4:_rule(604,y+86,685)

func _log() -> void:
	var rows:Array=table.duel.history
	if rows.is_empty():
		_rose(Vector2(720,331),65.,LIGHT)
		_title("The ledger is empty",720,450,31,PEARL)
		_label("Play your first card to record a round.",720,503,24,ASH)
		return
	var z:Dictionary=rows[table.history_index]
	_frame(MAIN,Color("091f20da"))
	_title("Your card",305,171,24,PEARL)
	_title("Eira's card",1135,171,24,PEARL)
	_card(z.you,Rect2(173,205,264,341),z.you_stats)
	_card(z.rival,Rect2(1003,205,264,341),z.rival_stats)
	var phase:=clampf(table.ledger_age/.36,0.,1.)
	for i in 2:
		var x:=305+i*830
		var hp:int=roundi(lerpf(z.before[i],z.after[i],phase))
		_label("%d HP   to   %d HP"%[z.before[i],hp],x,582,24,SEA if i==0 else SUN)
	_title("Round %d"%z.round,720,257,35,PEARL)
	_label(_tide(z.tide)+" tide",720,306,25,_hue(z.tide))
	_label("Eira's intent    ·    "+z.hint,720,361,21,LIGHT)
	_rule(535,397,370)
	_paragraph(z.summary,720,457,390,23,PEARL)
	if rows.size()>1:
		_button("prev","Previous")
		_button("next","Next")
	_label("%d  /  %d"%[table.history_index+1,rows.size()],720,665,22,LIGHT)
	_label("Use the wheel, Page Up / Down or LB / RB to review rounds.",720,754,18,ASH)
