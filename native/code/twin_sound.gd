extends Node3D

## Les Deux Phares. The chart owns the listener. All transients live on
## the battlefield, including the guard's bell, ice breath and glass cuts.
## No global audio state, music settings or profile changes.
const CAPACITY := 10
const CREW_LIMIT := 4
const FIELD_LIMIT := 6
enum { CREW, CAPTAIN, LANDMARK, PLAYER, ABILITY, FALL }
const CUSTOM := ["", "twin_tideblade.wav", "twin_crescents.wav", "twin_hoarfrost.wav"]
const BACKUP := {
	"twin_tideblade.wav":"pearl_impact.wav",
	"twin_crescents.wav":"chain_return.wav",
	"twin_clapper.wav":"toll_recoil.wav",
	"twin_hoarfrost.wav":"frost.wav",
}

class Voice:
	var player := AudioStreamPlayer3D.new()
	var priority := -1
	var until := 0.
	var key := ""
	var level := 0.

var enabled := true:
	set(value):
		enabled = value
		if not value:halt()
# Relative to the existing game SFX mix. The ordinary pause menu controls
# music independently, so a music-only mute must leave spell sounds intact.
var gain_db := 0.:
	set(value):
		gain_db = clampf(value,-80.,0.)
		for voice in _voices:voice.player.volume_db = voice.level+gain_db

var _voices:Array[Voice] = []
var _clips := {}
var _next := {}
var _clock := 0.
var _variation := 0

func _ready()->void:
	for i in CAPACITY:
		var voice := Voice.new()
		var player := voice.player
		player.name = "PhareVoice%d"%i
		player.max_polyphony = 1
		player.unit_size = 18.
		player.max_db = 0.
		player.panning_strength = 1.32
		player.attenuation_filter_cutoff_hz = 13000.
		player.attenuation_filter_db = -8.
		if AudioServer.get_bus_index(&"StillwaterCues")>=0:player.bus=&"StillwaterCues"
		elif AudioServer.get_bus_index(&"SFX")>=0:player.bus=&"SFX"
		add_child(player)
		_voices.append(voice)

func advance(dt:float)->void:
	_clock += maxf(dt,0.)
	for voice in _voices:
		# AudioStreamPlayer3D schedules a new play on the next physics
		# tick. A pending voice can report !playing during that window.
		if voice.priority>=0 and voice.until<=_clock and not voice.player.playing:
			voice.priority = -1
			voice.key = ""

func halt()->void:
	for voice in _voices:
		voice.player.stop()
		voice.player.stream = null
		voice.priority = -1
		voice.key = ""
		voice.until = 0.
	_next.clear()
	_clips.clear()
	_clock = 0.
	_variation = 0

func _exit_tree()->void:
	halt()

func _clip(key:String)->AudioStream:
	if _clips.has(key):return _clips[key]
	var path := "res://art/"+key
	var clip:AudioStream
	if ResourceLoader.exists(path):
		clip = load(path) as AudioStream
	elif BACKUP.has(key):
		# External script + a read-only 7.0.30 PCK. A normal import uses
		# the res:// branch above and needs no path outside its own pack.
		var source := (get_script() as Script).resource_path.get_base_dir()
		var local := source.path_join("../art/"+key).simplify_path()
		if FileAccess.file_exists(local):clip=AudioStreamWAV.load_from_file(local)
		if not clip:clip=_clip(BACKUP[key])
	_clips[key]=clip
	return clip

func _spell(family:int,slot:int)->String:
	return "spell_audio/%d_%d.ogg"%[clampi(family,0,14),clampi(slot,1,5)]

# Reserve headroom for the player even when two waves make contact on
# the same tick. Replace the quietest rank's shortest remaining tail first.
func _reserve(priority:int)->Voice:
	var idle:Voice
	var retire:Voice
	var field := 0
	var crew := 0
	for voice in _voices:
		if voice.priority<0 or voice.until<=_clock:
			if not idle:idle=voice
			continue
		if voice.priority==CREW:crew+=1
		if voice.priority<=CAPTAIN:field+=1
		if voice.priority>=priority:continue
		if not retire or voice.priority<retire.priority or (
				voice.priority==retire.priority and voice.until<retire.until):
			retire=voice
	if priority==CREW and crew>=CREW_LIMIT:return null
	if priority<=CAPTAIN and field>=FIELD_LIMIT:return retire
	return idle if idle else retire

func _emit(key:String,at:Vector2,db:float,rank:int,group:String,spacing:float,pitch:=1.)->void:
	if _clock<float(_next.get(group,-1.)):return
	var voice := _reserve(rank)
	if not voice:return
	var clip := _clip(key)
	if not clip:return
	_next[group]=_clock+spacing
	# Deterministic cycling does not consume any random combat rolls.
	_variation = (_variation+19)%47
	var rate := pitch*(1.+(_variation-23)*(.00086 if rank>=PLAYER else .00188))
	var player := voice.player
	player.stop()
	player.stream=clip
	player.position=Vector3(at.x,1.08,at.y)
	player.pitch_scale=rate
	voice.level=db
	player.volume_db=db+gain_db
	voice.until=_clock+clip.get_length()/rate
	voice.priority=rank
	voice.key=key
	player.play()

func _attack(event:Array,game)->void:
	var from:Vector2=event[1]
	var to:Vector2=event[2]
	var kind:String=event[4]
	if kind=="hero":
		var fighter:int=game.fighter
		var key:String=CUSTOM[fighter] if fighter else _spell(game.school,1)
		_emit(key,from.lerp(to,.53),-12. if fighter!=2 else -13.,PLAYER,"hero",.092)
		return
	var distance:float=game.player.p.distance_to(to)
	if distance>22.:return
	var fade := smoothstep(5.,22.,distance)*14.
	var lane := "north" if to.y<0. else "south"
	match kind:
		"guard":
			_emit("twin_clapper.wav",to,-21.-fade,CREW,"guard"+lane,.15,.94 if event[3] else 1.05)
		"seer":
			_emit("bolt.wav",from.lerp(to,.39),-22.-fade,CREW,"seer"+lane,.21,1.12)
		"mage":
			var source=game.unit(event[5])
			if source:_emit(_spell(source.school,1),from,-18.5-fade,CAPTAIN,"mage"+lane,.104)
		"tower","core":
			_emit("arc.wav",from.lerp(to,.61),-18.-fade,CAPTAIN,"beacon"+lane,.18,.72)

func cue(event:Array,match_state)->void:
	if not enabled or gain_db<=-80. or _voices.is_empty() or event.is_empty():return
	var player_point:Vector2=match_state.player.p
	match event[0]:
		"attack":_attack(event,match_state)
		"spell":
			var slot:int=event[4]+1
			_emit(_spell(event[6],slot),event[2],-9. if slot==5 else -11.,ABILITY,"spell%d"%slot,.085)
		"ward":
			var radius:float=event[2]
			# The mist runner's ultimate already carries its own main sound.
			if is_equal_approx(radius,7.):
				_emit("mending_arrival.wav",event[1],-18.,PLAYER,"wardEcho",.18)
			else:
				_emit(_spell(match_state.school,5 if radius>8. else 4),event[1],-11.,ABILITY,"ward",.1)
		"dash":
			var runner:bool=match_state.fighter==2
			_emit("twin_crescents.wav" if runner else "chain_return.wav",event[2],-14.,PLAYER,"dash",.11,.78)
		"arc":
			_emit("chain_return.wav",event[2],-18.,CAPTAIN,"chain",.16,1.12)
		"mend":
			if player_point.distance_squared_to(event[2])<100.:
				_emit("mending_arrival.wav",event[2],-21.,CAPTAIN,"heal",.33)
		"break":
			if player_point.distance_squared_to(event[1])<91.:
				_emit("shatter.wav",event[1],-18.,CAPTAIN,"shards",.27,1.14)
		"down":
			var kind:String=event[2]
			match kind:
				"hero":_emit("companion_falls.wav",event[1],-11.,FALL,"fall",.37,.90)
				"mage":_emit("companion_falls.wav",event[1],-18.,LANDMARK,"other",.42,1.09)
				"tower":_emit("pearl_break.wav",event[1],-10.,LANDMARK,"tower",.24,.75)
				"core":_emit("first_toll.wav",event[1],-8.,FALL,"light",.44,.81)
		"rise":
			if event[2]==0 and player_point.distance_squared_to(event[1])<.25:
				_emit("companion_returns.wav",event[1],-12.,LANDMARK,"return",.6)
		"promote":_emit("chime.wav",player_point,-14.,LANDMARK,"reward",.55)
		"choice":_emit("rally_standard.wav",player_point,-14.,LANDMARK,"gift",.33,1.1)
