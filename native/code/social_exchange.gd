extends RefCounted

# A conversation belongs to the two people who meet. It advances on the
# scene's social clock and never takes input, focus or the inspect panel.
const BITS:=[
	["My map has drawn a new street.","Where does it go?","Back to the cartographer."],
	["Did the west bell ring twice?","The second was a whale.","She’s learning the tune."],
	["One sugar or two?","Two. I’m expecting a ghost.","I’ll find another cup."],
	["Have you seen my shadow?","It went ahead to find a seat.","That sounds like her."],
	["The tides are running late.","Give them a moment.","It’s a long way from the moon."],
	["The library sent this back.","Another overdue book?","A seashell. Someone wrote in it."],
	["Is that frost on your sleeve?","A souvenir from winter.","Keep it out of the tea."],
	["That star wasn’t there yesterday.","A fisherman put it back.","Oh, good. I navigate by it."],
	["You missed the sunrise.","I was on the other shore.","Then you caught tomorrow’s."],
	["The gulls know my name.","Did you teach them?","No. I owe them bread."],
	["Have you heard the new choir?","I heard it under the pier.","Rehearsal is at low tide."],
	["Wait. Your reflection waved.","It knows yours from school.","I’ll give them a moment."]
]
const HEAD:=^"Joint0/Joint1/Joint2/Joint10"
var pair:Array[Dictionary]=[]
var _heads:Array[Node3D]=[]
var _rest:Array[Basis]=[]
var _text:Label3D
var _story:=-1
var _line:=-1
var _elapsed:=0.
var _cooldown:=.64
var _probe:=0.
var exchanges:=0
var _recent:={}
var _unheard:Array[int]=[]
var _time:=0.

func release()->void:
	for i in pair.size():
		pair[i].erase("speaking")
		if is_instance_valid(_heads[i]):_heads[i].basis=_rest[i]
	pair.clear()
	_heads.clear()
	_rest.clear()
	if is_instance_valid(_text):
		_text.hide()
		_text.queue_free()
	_text=null

func _eligible(a:Dictionary)->bool:
	return a.mount<0 and a.get("available",false) and is_instance_valid(a.node) and a.node.is_visible_in_tree() and _recent.get(a.tag,0.)<=_time

func _meet(game,away:bool,rng:RandomNumberGenerator)->void:
	var nearby:Array[Dictionary]=[]
	var best:=INF
	var first:Dictionary={}
	var second:Dictionary={}
	for a in game.travelers:
		if not _eligible(a):continue
		for other in nearby:
			var d:float=a.node.position.distance_squared_to(other.node.position)
			if d<.94 or d>5.85:continue
			# Friends linger at the map table and the door workshop before
			# setting out. Later meetings depend on who crosses paths.
			var rank:=absf(d-2.36)+rng.randf_range(0.,1.24)
			if exchanges==0 and not away and a.tag=="Edran" and other.tag=="Silas":rank=-1.
			if rank<best:
				best=rank
				first=other
				second=a
		nearby.append(a)
	if first.is_empty():return
	pair=[first,second]
	_elapsed=0.
	_line=-1
	if _unheard.is_empty():
		for i in BITS.size():_unheard.append(i)
	var pick:=0 if exchanges==0 and not away else rng.randi_range(0,_unheard.size()-1)
	if _unheard.size()>1 and _unheard[pick]==_story:pick=(pick+1)%_unheard.size()
	_story=_unheard.pop_at(pick)
	exchanges+=1
	for actor in pair:
		actor.speaking=true
		actor.pace=0.
		var head:Node3D=actor.figure.get_node_or_null(HEAD)
		_heads.append(head)
		_rest.append(head.basis if head else Basis.IDENTITY)
		_recent[actor.tag]=_time+rng.randf_range(30.,46.)
	_text=Label3D.new()
	_text.name="Overheard"
	_text.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	_text.pixel_size=.005
	_text.font_size=42
	_text.outline_size=10
	_text.outline_modulate=Color("07141c")
	_text.modulate=Color("fff1cb")
	_text.visibility_range_end=31.
	_text.visibility_range_end_margin=3.
	_text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if game.hud.words:_text.font=game.hud.words
	game.allies_root.add_child(_text)

func advance(game,dt:float,away:bool,rng:RandomNumberGenerator)->void:
	_time+=dt
	if pair.is_empty():
		_cooldown-=dt
		_probe-=dt
		if _cooldown>0. or _probe>0.:return
		_probe=.48
		_meet(game,away,rng)
		if pair.is_empty():return
	if not is_instance_valid(_text) or not is_instance_valid(pair[0].node) or not is_instance_valid(pair[1].node):
		release()
		return
	_elapsed+=dt
	if _elapsed>=8.56:
		release()
		_cooldown=rng.randf_range(3.,7.)
		return
	var t:=maxf(.0,_elapsed-.46)
	var index:=mini(2,floori(t/2.7))
	var pulse:=fmod(t,2.7)
	var speaker:=index%2
	if _line!=index:
		_line=index
		_text.text=BITS[_story][index]
		_text.position=pair[speaker].node.position+Vector3.UP*2.35
	_text.modulate.a=smoothstep(.0,.21,pulse)*(1.-smoothstep(2.42,2.67,pulse))
	for i in 2:
		var actor:=pair[i]
		var body:Node3D=actor.node
		var aim:Vector3=pair[1-i].node.position-body.position
		body.rotation.y=rotate_toward(body.rotation.y,atan2(aim.x,aim.z),dt*4.9)
		game.Stride.track(actor.figure,Vector3.ZERO,dt)
		if not _heads[i]:continue
		var weight:=smoothstep(.0,.46,_elapsed)*(1.-smoothstep(8.13,8.56,_elapsed))
		var nod:=.057*sin(pulse*8.2) if i==speaker else .12*exp(-pow((pulse-1.94)*5.,2.))
		_heads[i].basis=_rest[i]*Basis.from_euler(Vector3(nod,.052*sin(t*2.7+i),.075*cos(t*1.7+i))*weight)
