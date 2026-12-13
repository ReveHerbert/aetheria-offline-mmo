extends SceneTree

# TwinOcean.restart clears its effects but reuses the same Magic node.
# A fresh match must be able to play the first new impact after that clear.
const Effects=preload("res://code/twin_impact.gd")
var checks:=0
var failures:=[]

func _initialize():
	if DisplayServer.get_name()!="headless" or AudioServer.get_driver_name()!="Dummy":
		quit(3)
		return
	call_deferred("_probe")

func expect(ok:bool,tag:String):
	checks+=1
	if not ok:
		failures.append(tag)
		if failures.size()<7:print("FAIL ",tag)

func _probe():
	var effects:=Effects.new()
	root.add_child(effects)
	var magic=effects._magic
	var contacts=magic.contacts
	var sound=contacts.resonance
	var peak:=0
	for round_id in 8:
		magic.soothing=round_id%4==2
		effects.cue(["down",Vector2(1.,2.),"tower",0],null)
		expect(sound._serial==(0 if magic.soothing else 1),"tower impact %d"%round_id)
		for i in 6:
			effects.advance(.067)
			contacts.strike(magic,Vector3(4.+3.*i,.6,0.),Vector3.UP,i,1.3)
		peak=maxi(peak,sound._voices.size())
		expect(sound._voices.size()<=4,"bounded voices")
		expect(sound._serial==0 if magic.soothing else sound._serial>=2,"follow-up impacts")
		for v in sound._voices:
			expect(is_instance_valid(v) and v.get_parent()==magic,"live player %d"%round_id)
		contacts.strike(magic,Vector3(-3.,.6,0.),Vector3.UP,7,1.4,.15)
		effects.clear()
		effects.advance(.25)
		expect(contacts.active.is_empty() and sound._serial==0,"no delayed sound")
		for v in magic.get_children():
			expect(v is AudioStreamPlayer3D and not v.playing and v.stream==null,"only silent pool remains")
		await process_frame
	expect(peak>0 and peak<=4,"voice use")
	effects.queue_free()
	await process_frame
	var mode=preload("res://code/twin_lights.gd").new()
	root.add_child(mode)
	mode._launch()
	var fx=mode.ocean.effects
	var pool=fx._magic.contacts.resonance
	fx._magic.soothing=false
	fx.cue(["down",Vector2(1.,2.),"tower",0],null)
	fx._magic.contacts.strike(fx._magic,Vector3(5.,1.,0.),Vector3.UP,1,1.3,.15)
	expect(pool._serial==1,"first match")
	mode._pause()
	expect(mode.page=="pause" and pool._serial==0,"pause silences contacts")
	for v in pool._voices:expect(not v.playing and v.stream==null,"no tail")
	mode._pause()
	fx.advance(.16)
	expect(pool._serial==1,"pending visual resumes with sound")
	mode.board.result="win"
	mode._collect()
	mode._action("change")
	expect(mode.page=="choose" and pool._serial==0,"roster silence")
	mode._launch()
	fx.cue(["down",Vector2(1.,2.),"tower",0],null)
	expect(pool._serial==1,"first hit after restart")
	mode.exit_mode()
	expect(not paused and pool._serial==0,"clean exit")
	await process_frame
	print("TWIN CONTACTS checks=",checks," peak=",peak," failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
