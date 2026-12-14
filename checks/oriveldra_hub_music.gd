extends SceneTree

# Test the actual music director and imported score. Does not load the world.
const SCORE="a61fae2bff3efa3b9e77774535a17bf9f88918de77ea6ba5af204dda0b95df4a"
const HOME="res://art/soundings/00.ogg"
const QUAY="res://art/soundings/01.ogg"
var checks:=0
var failures:=[]

class Campus:
	var current:=0
	var pending:=-1
	var wing:=0
	func where(_game):return current

class Host extends Node:
	var profile:={"soothing":true,"music_level":2}
	var arena:={"state":"","map_id":0}
	var endless:={"active":false}
	var gates:=Campus.new()
	var town:=true
	var ending_session:=false

func _initialize():
	var path:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if not path.get_file().begins_with("cypress-sound-") or OS.get_environment("LOCALAPPDATA").replace("\\","/")!=path or DisplayServer.get_name()!="headless" or AudioServer.get_driver_name()!="Dummy":
		quit(3)
		return
	create_timer(12.).timeout.connect(func():quit(124))
	run.call_deferred()

func expect(ok:bool,what:String):
	checks+=1
	if not ok:failures.append(what)

func decoded(stream:AudioStream,at:float)->PackedVector2Array:
	var player:=stream.instantiate_playback()
	player.start(at)
	var frames:=player.mix_audio(1.,4096)
	expect(frames.size()==4096,"complete buffer")
	if at>81.65:expect(player.get_loop_count()==1,"loop crossed once")
	player.stop()
	return frames

func run():
	var path:=OS.get_environment("ORIVELDRA_HUB_MASTER")
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=SCORE:
		print("Expected the After Hours master")
		quit(4)
		return
	var master:=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path))
	master.loop=true
	var host:=Host.new()
	root.add_child(host)
	var music=load("res://code/soundings.gd").new()
	host.add_child(music)
	music.set_process(false)
	music._process(.40)
	expect(music.active==-1,"hold on short visit")
	music._process(.06)
	music._process(3.)
	var home:AudioStream=music.decks[0].stream
	expect(home.resource_path==HOME and music.active==0 and home.loop,"campus deck loops")
	expect(absf(home.get_length()-81.702125)<.001,"duration")
	expect(is_equal_approx(music.decks[0].volume_linear,.49),"full volume")
	for t in [0.,11.25,28.125,41.5,56.,77.125,81.68]:
		var actual:=decoded(home,t)
		var reference:=decoded(master,t)
		expect(actual==reference,"audio mismatch at "+str(t))
		var high:=0.
		var step:=0.
		for i in range(1,actual.size()):
			high=maxf(high,actual[i].length())
			step=maxf(step,actual[i].distance_to(actual[i-1]))
		expect(high>.01 and high<1.2 and step<.26,"peak or jump at "+str(t))
	host.gates.current=1
	music._process(.49)
	expect(music.active==1 and music.decks[1].stream.resource_path==QUAY,"quay still separate")
	expect(music.gain[0]>0. and music.gain[1]>0.,"crossfade")
	host.gates.current=0
	music._process(.49)
	expect(music.active==0 and music.decks[0].stream==home,"return without restart")
	host.profile.music_level=1
	music._process(3.)
	expect(is_equal_approx(music.decks[0].volume_linear,.245),"soft volume")
	host.profile.music_level=0
	music._process(3.)
	expect(music.active==-1 and music.cues==[-1,-1] and not music.decks[0].playing,"mute releases both decks")
	host.free()
	home=null
	master=null
	# The dummy mixer drops the two playback handles on its next buffer.
	await create_timer(.35).timeout
	print("AFTER HOURS checks=",checks," errors=",failures)
	quit(0 if failures.is_empty() else 1)
