extends SceneTree
# Confirm actual stereo samples in an isolated Dummy mixer. Nothing is sent to
# system output and no player mixer settings are loaded by this harness.
const Contacts=preload("res://code/spell_contact.gd")
class Stage extends Node3D:
	var soothing:=false
var host:=Stage.new()
var lens:=Camera3D.new()
var c:=Contacts.new()
var checks:=0
var bad:=[]
var master:=AudioEffectCapture.new()
func _initialize():
	_main.call_deferred()
func check(ok:bool,tag:String)->void:
	checks+=1
	if not ok:
		bad.append(tag)
		if bad.size()<=8:print("FAIL ",tag)
func ticks(ms:int):
	var start:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<ms:
		await process_frame
		OS.delay_msec(3)
func _main():
	if AudioServer.get_driver_name()!="Dummy":quit(3);return
	root.add_child(host)
	host.add_child(lens)
	lens.current=true
	lens.position=Vector3(0,4,8)
	lens.look_at(Vector3.ZERO)
	master.buffer_length=.92
	AudioServer.add_bus_effect(0,master)
	var effect=AudioServer.get_bus_effect_count(0)-1
	var before:=AudioServer.get_bus_volume_db(0)
	var pos:=Vector3(-3,.5,0)
	var delta:=Vector3(-1,.11,-2)
	await ticks(70)
	for family in 8:
		c.clear()
		await ticks(70)
		master.clear_buffer()
		c.strike(host,pos,delta,family,1.08,.125)
		check(c.active.size()==1 and not c.active[0].visual.visible,"pending")
		c.advance(.124)
		check(c.resonance._serial==0,"no premature hit")
		c.advance(.002)
		check(c.resonance._serial==1 and c.active[0].visual.visible,"same update")
		var v=c.resonance._voices[0]
		check(v.stream==c.resonance.TONES[family] and v.stream.mix_rate==48000,"family")
		check(v.position.distance_to(pos)<.0001,"position")
		for i in 12:c.advance(1./60.)
		check(c.resonance._serial==1,"one sound")
		await ticks(226)
		var count:=master.get_frames_available()
		var frames:=master.get_buffer(count)
		var energy:=Vector2.ZERO
		var peak:=0.
		for sample in frames:
			energy+=sample*sample
			peak=maxf(peak,maxf(absf(sample.x),absf(sample.y)))
		check(count>=3400 and energy.x>.0002 and energy.y>.0002,"audible samples")
		check(peak<.95,"headroom")
		print("family ",family," frames ",count," energy ",energy," peak ",peak)
	c.clear()
	host.soothing=true
	c.strike(host,pos,delta,0,1.05)
	c.advance(.55)
	check(c.resonance._serial==0,"no overlap with soft response")
	host.soothing=false
	c.clear()
	c.strike(host,pos,delta,0,1.05,.15)
	c.clear()
	c.advance(.2)
	check(c.resonance._serial==0,"no stale contact")
	for i in 150:
		for j in 8:c.strike(host,Vector3((i+j)%12,.6,j),delta,j,1.45)
		c.advance(.014)
		check(c.resonance._voices.size()<=4 and c.active.size()<=12,"bounded")
	check(c.resonance._serial>1 and c.resonance._serial<=36,"spacing")
	c.clear()
	for v in c.resonance._voices:check(v.stream==null and not v.playing,"clear")
	check(before==AudioServer.get_bus_volume_db(0),"volume invariant")
	AudioServer.remove_bus_effect(0,effect)
	host.queue_free()
	await ticks(250)
	print("MIXER checks ",checks," errors ",bad)
	quit(0 if bad.is_empty() else 1)
