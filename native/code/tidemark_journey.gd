extends RefCounted

const Marks=preload("res://code/tidemarks.gd")
const Shrine=preload("res://code/tidemark_art.gd")
const Dial=preload("res://code/tidemark_dial.gd")
var book:=Marks.new()
var dial:Control
var bearing:Label
var game
var live:=-1
var shrines:Array[Node3D]=[]

func setup(g)->void:
	game=g
	book.restore(g.profile.tidemarks)
	g.profile.tidemarks=book.state()
	dial=Dial.new()
	dial.name="Relics"
	dial.hide()
	g.hud.base.add_child(dial)
	dial.configure(Marks.NAMES,Marks.DESCRIPTIONS)
	dial.selected.connect(_select)
	bearing=g.hud.label("",16,false,Color("#bdf3e3"))
	bearing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bearing.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	bearing.add_theme_color_override("font_outline_color",Color("#07101c"))
	bearing.add_theme_constant_override("outline_size",5)
	dial.add_child(bearing)
	bearing.position=Vector2(-30,56)
	bearing.size=Vector2(390,24)

func active(slot:int)->bool:
	return live>=3 and live<=8 and book.equipped==slot

func leave()->void:
	if is_instance_valid(dial):dial.hide()
	live=-1
	shrines.clear()

func arrive(id:int,place:Node3D)->void:
	leave()
	if id<3 or id>8:return
	live=id
	for i in 3:
		var name:="Tidemark%d"%i
		var art:=place.get_node_or_null(name) as Node3D
		if art==null:
			art=Shrine.new()
			art.name=name
			var spot:Vector2=Marks.ROUTES[id-3][i]
			art.position=Vector3(spot.x,0.,spot.y)
			art.configure(id,0)
			place.add_child(art)
		shrines.append(art)
	_sync()
	dial.show()

func _sync()->void:
	var level:int=book.progress[live-3]
	for i in shrines.size():
		shrines[i].set_stage(2 if i<level else 1 if i==level else 0)
	dial.refresh(book.mask(),book.equipped,live)

func _write()->void:
	game.profile.tidemarks=book.state()
	game.save()
	_sync()

func _select(gate:int)->void:
	if not game.town or live<3 or game.hud.page!="" or game.gates.pending>=0:return
	if not book.equip(gate):return
	_write()
	game.hud.toast(Marks.NAMES[gate-3]+"    ·    "+Marks.DESCRIPTIONS[gate-3],3.)

func prompt()->String:
	if live<3:return ""
	var n:int=book.progress[live-3]
	return "Find seal %d of 3"%(n+1) if n<3 else ""

func seek()->void:
	if live<3:return
	var target:=book.target(live)
	if not target.is_finite():return
	game.gates.approach(game,target)
	game.hud.toast(("Descend with Ctrl to touch the seal." if game.player.position.y>1.15 else "Step into the light of the seal."),2.6)

func tick()->void:
	if live<3:return
	dial.visible=game.town and game.hud.page=="" and game.gates.pending<0
	if not dial.visible:return
	var step:=book.step(live,game.player.position)
	if step>0:
		# Commit progress with the reward. A claimed seal never reopens.
		game.profile.tidemarks=book.state()
		game.season.award(90 if step==3 else 30)
		_sync()
		game.sound("chime",true,.95+.11*step)
		var message:="Seal %d of 3    ·    Follow the next light"%step
		if step==3:
			message=Marks.NAMES[live-3]+("    ·    Equipped" if book.equipped==live else "    ·    Select the new seal to equip")
		game.hud.toast(message+"    ·    +%d seasonal XP"%game.season.last_gain+("    ·    Save failed" if not game.season.saved else ""),3.)
	var next:=book.target(live)
	bearing.visible=active(6) and next.is_finite()
	if bearing.visible:
		var delta:Vector3=next-game.player.position.slide(Vector3.UP)
		var f:Vector3=-game.world.camera.global_basis.z.slide(Vector3.UP).normalized()
		var a:=atan2(delta.dot(f.cross(Vector3.UP)),delta.dot(f))
		var direction:String=["Ahead","Ahead right","Right","Behind right","Behind","Behind left","Left","Ahead left"][posmod(roundi(a*4./PI),8)]
		bearing.text="%s   ·   %.1f m"%[direction,delta.length()]

