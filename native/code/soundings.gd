extends Node

# Lanterns on the Sound. Two decks: a cue follows its played tail through
# travel, so a short visit to a portal or to the lobby never cuts the music.
const LEVELS:=["Off","Soft","Full"]
const VOLUME:=[0.,.245,.49]
const FADE:=2.8
const CUES:=&"StillwaterCues"
var _softness:=0.
var _compressor:AudioEffectCompressor
var _tone:AudioEffectEQ6
var _touch_sample:AudioStreamWAV
var _voices:Array[AudioStreamPlayer]=[]
var _next_touch:=0
var _strike:=0
var decks:Array[AudioStreamPlayer]=[]
var cues:=[-1,-1]
var gain:=[0.,0.]
var master:=0.
var pending:=-1
var dwell:=0.
var active:=-1

func _ready():
	name="Soundings"
	# Only effects share this bus. A burst of spells should never duck
	# the waves or music, and the original pitch of each cue stays intact.
	if AudioServer.get_bus_index(CUES)<0:
		var bus:=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,CUES)
		_tone=AudioEffectEQ6.new()
		_compressor=AudioEffectCompressor.new()
		_compressor.threshold=-18.
		_compressor.ratio=2.
		_compressor.attack_us=650.
		_compressor.release_ms=130.
		AudioServer.add_bus_effect(bus,_tone)
		AudioServer.add_bus_effect(bus,_compressor)
		_mix(1. if get_parent().profile.get("soothing",true) else 0.)
	_touch_sample=_resonance()
	for i in 2:
		var deck:=AudioStreamPlayer.new()
		deck.volume_db=-80.
		add_child(deck)
		decks.append(deck)

func _exit_tree():
	var bus:=AudioServer.get_bus_index(CUES)
	if _compressor and bus>0:AudioServer.remove_bus(bus)

func _mix(weight:float):
	_softness=weight
	var bus:=AudioServer.get_bus_index(CUES)
	if not _compressor or bus<=0:return
	AudioServer.set_bus_bypass_effects(bus,weight==0.)
	AudioServer.set_bus_volume_db(bus,-3.*weight)
	_tone.set_band_gain_db(4,-1.8*weight)
	_tone.set_band_gain_db(5,-3.*weight)
	_compressor.mix=weight

# A damped hollow tap. The low note settles first and leaves a faint
# pair of beating overtones in the same open fifth as the harbour strings.
static func _resonance()->AudioStreamWAV:
	var sample:=AudioStreamWAV.new()
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate=16000
	var frames:=6400
	var data:=PackedByteArray()
	data.resize(2*frames)
	for i in frames:
		var t:=float(i)/sample.mix_rate
		var phase:=TAU*220.*t
		var envelope:=smoothstep(0.,.005,t)*(1.-smoothstep(.30,.399,t))
		var wood:=sin(phase+2.2*(1.-exp(-85.*t)))*exp(-23.*t)
		var ring:=(.36*sin(phase*1.50)+.13*sin(phase*1.516))*exp(-10.*t)
		var rim:=.19*sin(phase*3.03)*exp(-48.*t)
		data.encode_s16(i*2,roundi(17700.*envelope*(wood+ring+rim)))
	sample.data=data
	return sample

func touch(family:int,power:float)->void:
	var g=get_parent()
	if not _touch_sample or not g or g.ending_session or not g.profile.get("soothing",true):return
	# One tap for a whole burst. Let the previous notes decay naturally.
	var now:=Time.get_ticks_msec()
	if now<_next_touch:return
	var voice:AudioStreamPlayer
	for player in _voices:
		if not player.playing:
			voice=player
			break
	if not voice:
		if _voices.size()>=4:return
		voice=AudioStreamPlayer.new()
		voice.stream=_touch_sample
		voice.bus=CUES
		add_child(voice)
		_voices.append(voice)
	_next_touch=now+165
	const NOTES:=[.75,1.50,1.125,1.,1.33333,.75,1.50,1.]
	const SHADES:=[1.,.992,1.005,.997,1.009]
	voice.pitch_scale=NOTES[clampi(family,0,7)]*SHADES[_strike]
	_strike=(_strike+1)%SHADES.size()
	voice.volume_db=lerpf(-22.,-17.,smoothstep(.48,1.46,power))
	voice.play()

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
	var calm:=1. if g.profile.get("soothing",true) else 0.
	if calm!=_softness:_mix(move_toward(_softness,calm,dt*3.))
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
