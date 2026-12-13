extends RefCounted

## One small spatial accent at actual contact, under the existing cast.
## The contact manager owns the clock, so pending sounds cannot outlive
## a portal, a replay, or a cleared projectile.
const TONES:=[
	preload("res://art/impact_0.wav"),
	preload("res://art/impact_1.wav"),
	preload("res://art/impact_2.wav"),
	preload("res://art/impact_3.wav"),
	preload("res://art/impact_4.wav"),
	preload("res://art/impact_5.wav"),
	preload("res://art/impact_6.wav"),
	preload("res://art/impact_7.wav"),
]
const LIMIT:=4
var _voices:Array[AudioStreamPlayer3D]=[]
var _until:=PackedFloat32Array([0.,0.,0.,0.])
var _ready:=PackedFloat32Array([0.,0.,0.,0.,0.,0.,0.,0.])
var _next:=0.
var _time:=0.
var _serial:=0

func advance(dt:float)->void:
	_time+=maxf(0.,dt)

func _take(host:Node3D)->int:
	for i in _voices.size():
		if _until[i]<=_time:return i
	if _voices.size()>=LIMIT:return -1
	var player:=AudioStreamPlayer3D.new()
	player.name="ContactVoice%d"%_voices.size()
	player.unit_size=15.
	player.max_distance=66.
	player.max_db=-11.
	player.panning_strength=1.32
	player.attenuation_filter_cutoff_hz=13500.
	player.attenuation_filter_db=-7.
	if AudioServer.get_bus_index(&"StillwaterCues")>=0:player.bus=&"StillwaterCues"
	elif AudioServer.get_bus_index(&"SFX")>=0:player.bus=&"SFX"
	host.add_child(player)
	_voices.append(player)
	return _voices.size()-1

func impact(host:Node3D,p:Vector3,family:int,power:float,weight:float)->void:
	if family<0 or family>=TONES.size() or not is_instance_valid(host) or not host.is_inside_tree():return
	if power<.73 or weight<.39 or _time<_next or _time<_ready[family]:return
	var i:=_take(host)
	if i<0:return
	var v:=_voices[i]
	if not is_instance_valid(v):return
	var stream:AudioStream=TONES[family]
	_serial+=1
	v.stop()
	v.stream=stream
	v.position=p
	var energy:=clampf((power-.74)/.72,0.,1.)
	v.volume_db=lerpf(-19.,-12.5,energy)+linear_to_db(clampf(weight,.41,1.))
	v.pitch_scale=1.096-energy*.182+.006*float((_serial*13+family*3)%11-5)
	_until[i]=_time+stream.get_length()/v.pitch_scale
	_ready[family]=_time+.135
	_next=_time+.058
	v.play()

func clear()->void:
	for v in _voices:
		if is_instance_valid(v):
			v.stop()
			v.stream=null
	_until.fill(0.)
	_ready.fill(0.)
	_time=0.
	_next=0.
	_serial=0
