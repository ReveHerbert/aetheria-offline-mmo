extends RefCounted

# A little illuminated field guide. A location's constellation appears on
# the button itself, with both a name and a description for keyboard users.
const Enamel=preload("res://code/mariner_ui.gd")
const Paths=preload("res://code/world_paths.gd")
const BOOKS:=[
	["The Bell with Two Voices","A note from the college bell keeper",
	"The western bell sounds twice each winter evening. The first note crosses the lake in the air. The second runs under the ice and rises through the soles of your boots.\n\nWhen the masters asked me how many times I struck the bell, I gave them my hammer. A single dent in the bronze settled the matter.",
	"One event can reach two observers at different times."],
	["A Gardener’s Measure","From the greenhouse ledger",
	"We lost our clocks to a spring flood. I hung a lead plum on a cord in the glasshouse and marked every twentieth swing. My apprentice kept time with the opening of the blue lilies.\n\nWe agreed until noon. Then a cloud covered the sun, the lilies closed, and my plum kept swinging.",
	"Choose a repeating motion whose rhythm survives a change in the weather."],
	["A Letter Left Unsent","Found in the catalogue of unclaimed things",
	"My dear Iona,\n\nI have placed a drop of ink above this page. In the courtyard it would already have fallen. Here it hangs so still I can see the whole library reflected in it.\n\nIf you find a dark spot below my name, the cathedral has begun to count again.",
	"In the cathedral the outside clock, spell timers and visiting wizards stand still. You can move, read and leave."]
]
const VELLUM:=Color("#e4d8ba")
const SEA:=Color("#99c9c6")

class Sign extends Control:
	var index:=0
	var ink:=Color.WHITE
	func _draw():
		var c:=size*.5
		draw_circle(c,22.,Color(ink,.045))
		draw_arc(c,21.,.12,TAU-.12,72,Color(ink,.48),1.,true)
		var count:int=[7,4,8,6,5,3,8,4,7,12,9][index]
		var stroke:=PackedVector2Array()
		for i in count:
			var a:=TAU*i/count-PI*.5
			var ray:=Vector2.from_angle(a)
			var p:=c+ray*15.
			var notch:=c+Vector2.from_angle(a+PI/count)*(6.+float(index%4))
			stroke.append(p)
			stroke.append(notch)
			draw_circle(p,1.58,ink)
			if index in [0,3,8,9]:draw_line(c+ray*4.,p,Color(ink,.51),.83,true)
		stroke.append(stroke[0])
		draw_polyline(stroke,ink,1.15,true)
		draw_circle(c,2.4,ink)

static func _text(h,parent,caption:String,pt:int,head:=false,color:=VELLUM)->Label:
	var t:Label=h.label(caption,pt,head,color)
	t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(t)
	return t

static func _link(h,parent,title:String,action:Callable)->Button:
	var b:Button=h.button(title,action)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=41.
	parent.add_child(b)
	return b

static func _line(box)->void:
	var rule:=ColorRect.new()
	rule.color=Color("#81725292")
	rule.custom_minimum_size.y=1
	box.add_child(rule)

static func _spacer(box):
	var gap:=Control.new()
	gap.size_flags_vertical=Control.SIZE_EXPAND_FILL
	box.add_child(gap)

static func _bar(h,box,title:String):
	var bar:=HBoxContainer.new()
	box.add_child(bar)
	var label:=_text(h,bar,title,25,true)
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var close:=_link(h,bar,"Close    Esc",h.close)
	close.size_flags_horizontal=Control.SIZE_SHRINK_END
	close.name="CloseCodex"
	_line(box)

static func _portals(h,box):
	var g=h.game
	var gates=g.gates
	_bar(h,box,"The College Gates")
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",6)
	box.add_child(grid)
	var first:Button
	var district:int=gates.where(g)
	var in_wing:bool=district==Paths.HALL and gates.wing!=0
	var location:=Enamel.location_text(gates,district)
	var current:=-1 if in_wing else district
	for i in Paths.NAMES.size():
		var b:=_link(h,grid,"",gates.travel.bind(g,i))
		b.name="Portal%d"%i
		b.custom_minimum_size=Vector2(350,60)
		var hint:String="Return to the emerald gallery" if in_wing and i==Paths.HALL else Paths.PLACES[i]
		b.tooltip_text=hint
		b.accessibility_name=Paths.NAMES[i]+(" · Current location" if i==current else "")
		b.accessibility_description=hint
		var sigil:=Sign.new()
		sigil.index=i
		sigil.ink=Color(Paths.HUES[i])
		sigil.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(sigil)
		sigil.position=Vector2(7.,8.)
		sigil.size=Vector2(54.,54.)
		var label:Label=h.label(Paths.NAMES[i],18,true,VELLUM)
		b.add_child(label)
		label.position=Vector2(69.,9.)
		var sub:Label=h.label(hint,16,false,sigil.ink)
		b.add_child(sub)
		sub.position=Vector2(69.,36.)
		if i==current:
			b.add_theme_stylebox_override("normal",h.style(Color("#112d37"),Color("#acd2c6")))
		if i==0:first=b
	_text(h,box,"Current location   ·   %s      —      Select a gate to teleport."%location[0],16,false,SEA)
	first.grab_focus()

static func _guide(h,box):
	var g=h.game
	var gates=g.gates
	_bar(h,box,"Time Cathedral")
	_text(h,box,"The bells are silent. Drops of water hang above the floor. Outside these walls, the college is waiting for the very second you left.",20)
	_spacer(box)
	_text(h,box,"Choose a path, then use %s at the lectern. You can take over at any time."%g.key_label(KEY_F),18,false,SEA)
	var lesson:=_link(h,box,"Walk to the orrery     ·     A lesson in time",gates.approach.bind(g,Paths.LESSON))
	_link(h,box,"Walk to the library     ·     Three manuscripts",gates.approach.bind(g,Paths.BOOKS))
	_link(h,box,"Return to the college court",gates.travel.bind(g,Paths.HOME))
	lesson.grab_focus()

static func _library(h,box):
	var gates=h.game.gates
	var n:int=gates.book
	var volume:Array=BOOKS[n]
	_bar(h,box,"Library    /    %02d    of    03"%(n+1))
	_text(h,box,volume[0],23,true)
	var gain:String=h.game.season.discover("volume%d"%n,15)
	_text(h,box,volume[1]+gain,17,false,SEA)
	_text(h,box,volume[2],19)
	_spacer(box)
	_line(box)
	_text(h,box,volume[3],17,false,SEA)
	var nav:=HBoxContainer.new()
	box.add_child(nav)
	var previous:=_link(h,nav,"Previous",func():
		gates.book=posmod(n-1,BOOKS.size())
		h.open("library")
		h.modal.find_child("PreviousVolume",true,false).grab_focus()
	)
	previous.name="PreviousVolume"
	_link(h,nav,"Cathedral guide",h.open.bind("time_guide"))
	_link(h,nav,"Next",func():gates.book=posmod(n+1,BOOKS.size());h.open("library")).grab_focus()

static func _orrery(h,box):
	var gates=h.game.gates
	_bar(h,box,"A Lesson in Time")
	_text(h,box,"Two bells at the water’s edge",23,true)
	_text(h,box,"One bell hangs above the library door. Its twin stands across the lake. Both strike at the same instant. From the library steps, you hear two notes. Which bell do you hear first?",20)
	var first:Button
	for i in 3:
		var b:=_link(h,box,["The bell across the lake","The library bell","Both at once"][i],func():gates.answer=i;h.open("orrery"))
		if i==0 or i==gates.answer:first=b
		if i==gates.answer:b.add_theme_stylebox_override("normal",h.style(Color("#142f38"),SEA))
	_spacer(box)
	var note:="Consider what travels between the bell and your ear."
	if gates.answer==1:
		note="Correct. The bells struck together. The nearer sound reaches you first."
		note+=h.game.season.discover("orrery",75)
	elif gates.answer>=0:note="Try again. Sound takes time to cross the lake. The bell beside you has a much shorter journey to make."
	_text(h,box,note,18,false,SEA)
	_link(h,box,"Cathedral guide",h.open.bind("time_guide"))
	first.grab_focus()

static func build(h,box,which:String)->void:
	h.modal.name="CollegeCodex"
	match which:
		"portals":_portals(h,box)
		"time_guide":_guide(h,box)
		"orrery":_orrery(h,box)
		"library":_library(h,box)
