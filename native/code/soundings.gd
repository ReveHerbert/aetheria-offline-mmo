extends Node

# Lanterns on the Sound. Two decks: a cue follows its played tail through
# travel, so a short visit to a portal or to the lobby never cuts the music.
const LEVELS:=["Off","Soft","Full"]
const VOLUME:=[0.,.245,.49]
const FADE:=2.8
var decks:Array[AudioStreamPlayer]=[]
var cues:=[-1,-1]
var gain:=[0.,0.]
var master:=0.
var pending:=-1
var dwell:=0.
var active:=-1

func _ready():
	name="Soundings"
	for i in 2:
		var deck:=AudioStreamPlayer.new()
		deck.volume_db=-80.
		add_child(deck)
		decks.append(deck)

static func place(g)->int:
	if g.arena.state=="lobby":return 39
	if g.arena.state!="":return 32+clampi(g.arena.map_id,0,5)
	if g.endless.active:return 38
	if not g.town and g.site>=18:return 40+g.site-18
	if not g.town:return 14+clampi(g.site,0,17)
	var id:int=g.gates.where(g)
	if id==10 and g.gates.wing in [11,12,13]:return g.gates.wing
	return clampi(id,0,10)

func _process(dt:float):
	var g=get_parent()
	if not g or g.ending_session:return
	var level:int=g.profile.music_level
	var target:float=VOLUME[level]
	if g.arena.state=="battle" or (g.arena.state=="" and not g.town and not g.run_finished and not g.voyage.crossing):
		target*=.74
	master=move_toward(master,target,dt*.46)
	var wanted:int=place(g) if g.gates.pending<0 else pending
	if wanted!=pending:
		pending=wanted
		dwell=0.
	dwell+=dt
	if level==0:active=-1
	elif pending>=0 and dwell>=.45 and pending!=active:
		if pending in cues:active=pending
		elif -1 in cues:
			var i:=cues.find(-1)
			var score:=load("res://art/soundings/%02d.ogg"%pending) as AudioStreamOggVorbis
			if score:
				score.loop=true
				decks[i].stream=score
				decks[i].volume_db=-80.
				decks[i].play()
				cues[i]=pending
				active=pending
	for i in 2:
		if cues[i]<0:continue
		gain[i]=move_toward(gain[i],1. if cues[i]==active else 0.,dt/FADE)
		decks[i].volume_db=linear_to_db(maxf(.0001,master*sin(PI*.5*gain[i])))
		if gain[i]==0. or (level==0 and master==0.):
			decks[i].stop()
			decks[i].stream=null
			cues[i]=-1
			gain[i]=0.
