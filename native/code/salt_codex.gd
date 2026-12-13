extends VBoxContainer

const Art=preload("res://code/spell_art.gd")
const UI=preload("res://code/mariner_ui.gd")
var hud
var g
var book
var house:=0
var choice:=0
var ledger:GridContainer
var title:Label
var ritual:Label
var benefit:Label
var banner:Label
var footer:Label
var learn:Button
var buttons:=[]
var houses:=[]

func build(h,box)->void:
	hud=h
	g=h.game
	book=g.orders
	var a:int=book.active(g.profile)
	choice=maxi(0,a)
	house=floori(choice/13.)
	add_theme_constant_override("separation",10)
	box.add_child(self)
	var line:=HBoxContainer.new()
	add_child(line)
	var heading=h.label("Orders of Stillwater",27,true)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.add_child(heading)
	banner=h.label("",17,false,UI.FOAM)
	line.add_child(banner)
	var tabs:=HBoxContainer.new()
	tabs.add_theme_constant_override("separation",7)
	add_child(tabs)
	for i in book.HOUSES.size():
		var tab=h.button(book.HOUSES[i],group.bind(i))
		tab.name="House"+str(i)
		tab.alignment=HORIZONTAL_ALIGNMENT_CENTER
		tab.add_theme_font_size_override("font_size",16)
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
		houses.append(tab)
	ledger=GridContainer.new()
	ledger.columns=2
	ledger.add_theme_constant_override("v_separation",4)
	ledger.add_theme_constant_override("h_separation",10)
	add_child(ledger)
	for i in 13:
		var b=h.button("",pick.bind(i))
		b.name="Order"+str(i)
		b.custom_minimum_size=Vector2(395,37)
		b.add_theme_font_size_override("font_size",16)
		b.add_theme_constant_override("icon_max_width",27)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.expand_icon=true
		ledger.add_child(b)
		buttons.append(b)
	title=h.label("",21,true)
	ritual=h.label("",18)
	benefit=h.label("",16,false,UI.FOAM)
	for label in [title,ritual,benefit]:add_child(label)
	footer=h.label("Cast the pair within 4s.   ·   8 extra mana in PvE   ·   7s recovery   ·   Critical hits deal double damage.",15)
	add_child(footer)
	var actions:=HBoxContainer.new()
	add_child(actions)
	learn=h.button("Take the oath",adopt)
	learn.name="TakeOath"
	learn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions.add_child(learn)
	actions.add_child(h.button("Leave order",drop))
	actions.add_child(h.button("Close",h.close))
	group(house)
	buttons[choice%13].call_deferred("grab_focus")

func group(index:int)->void:
	house=index
	for i in houses.size():houses[i].modulate=Color.WHITE if i==index else Color("#abbdb8")
	var current:int=book.active(g.profile)
	banner.text=("No order" if current<0 else book.rows[current].name)+"    ·    Crit %d%%"%book.chance(g.profile)
	for i in 13:
		var id:=13*house+i
		var b:Button=buttons[i]
		var r:Dictionary=book.rows[id]
		b.text=("  ◆  " if current==id else "  ")+r.name+"    ·    "+r.spell
		b.icon=Art.icon(r.school,r.b,r.path,r.aspect)
		b.tooltip_text="%s   ·   %s   ·   %d → %d   ·   %d%% crit"%[r.name,book.GIFTS[r.gift],r.a,r.b,r.crit]
	pick(current%13 if current>=0 and current/13==index else 0)

func pick(slot:int)->void:
	choice=house*13+slot
	var r:Dictionary=book.rows[choice]
	var school:String=g.schools.title(r.school,r.path,r.aspect)
	var spells:Array=g.schools.book(r.school,r.path,r.aspect)
	title.text="%s    /    %s    ·    %d%% crit"%[r.name,school,r.crit]
	title.add_theme_color_override("font_color",Color(book.COLOURS[house]))
	ritual.text="%d   %s     →     %d   %s     →     %s"%[r.a,spells[r.a-1].title,r.b,spells[r.b-1].title,r.spell]
	benefit.text=book.GIFTS[r.gift]+"    ·    "+["a focused hit","area damage","one ally","all living allies","protect all allies","strike and ward yourself","strike and mend yourself"][r.gift]
	for i in buttons.size():buttons[i].modulate=Color.WHITE if i==slot else Color("#a7c3bb")
	learn.text="Take oath   ·   "+r.name

func drop()->void:
	choose(-1)
func adopt()->void:
	choose(choice)
func choose(id:int)->void:
	if not book.equip(g,id):
		footer.text="Could not save your order. Please try again."
		return
	hud.close()
	hud.toast("Left the order" if id<0 else "%s    ·    %s   %d → %d"%[book.rows[id].name,book.rows[id].spell,book.rows[id].a,book.rows[id].b],3.)
