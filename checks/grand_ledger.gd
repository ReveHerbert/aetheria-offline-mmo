extends SceneTree

# Two runs in a single disposable QA folder. The first writes authentic
# results from timed fixtures. GRAND_RELOAD=1 checks a cold restart.
class Fixture extends "res://code/realm.gd":
	func test_game():
		# Suppress the shipped QA trial. This script controls the rounds.
		pass

const SITE:=14
const STEP:=1./30.
var g
var file:=""
var cold:=OS.get_environment("GRAND_RELOAD")=="1"
var checks:=0
var faults:={}
var label:=""
const TIMES:=[34100,40100,92100,101100,72100,83100]

func _initialize():
	var path:=OS.get_environment("APPDATA")
	var dir:=path.replace("\\","/").simplify_path()
	var suffix:=dir.get_file().trim_prefix("grandledger-")
	var user:=ProjectSettings.globalize_path("user://").replace("\\","/")
	file=dir.path_join("mode-ledger-qa.cfg")
	if DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null or OS.get_environment("LOCALAPPDATA")!=path or OS.get_cmdline_user_args()!=PackedStringArray(["--qa"]) or not dir.get_base_dir().ends_with("/work/checks") or not dir.get_file().begins_with("grandledger-") or suffix.length()!=32 or not suffix.is_valid_hex_number() or not user.begins_with(dir+"/") or FileAccess.file_exists("user://lysmer.cfg") or FileAccess.file_exists("user://free-flight.cfg") or FileAccess.file_exists(file)!=cold:
		printerr("ERROR: refused unisolated or unexpected profile")
		quit(11)
		return
	begin.call_deferred()

func ok(v:bool,n:String):
	checks+=1
	if v:return
	var k:=label+" "+n
	if not faults.has(k):print("ISSUE ",k)
	faults[k]=true

func clear_pack(ms:int):
	g.run_clock=ms*.001
	for foe in g.enemies:g.hit(foe,foe.hp*100.,false)
	g.fight(STEP)

func verify():
	ok(not g.direct_mode,"40 does not overwrite route preference")
	ok(g.profile.clears.get(str(SITE),0)==3 and g.tide_record(SITE).clears==3,"shared unlocks")
	for high in [false,true]:
		g.set_direct_mode(true)
		ok(g.passage_best_ms(SITE,high)==TIMES[int(high)],"20 direct separate")
		g.set_direct_mode(false)
		ok(g.passage_best_ms(SITE,high)==TIMES[2+int(high)],"20 voyage separate")
		ok(g.grand_best(SITE,high)==TIMES[4+int(high)] and g.grand_best(SITE+1,high)==0,"40 direct separate")
	var cfg:=ConfigFile.new()
	ok(cfg.load(file)==OK,"load sandbox")
	var archive:Dictionary=cfg.get_value("wizard","previous_passages",{})
	for section in ["voyage_v6","direct_v6","grand_v7"]:
		ok(archive.has(section),section)
	ok(archive.get("grand_v7",{}).get("times",{}).get(str(SITE),0)==TIMES[5],"40 high tide time")
	ok(cfg.get_value("wizard","season",{}).get("xp",0)==1635,"one reward per victory")

func begin():
	g=Fixture.new()
	g.save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	ok(g.QA and g.save_path==file and not g.free_flight,"isolated")
	if cold:g.load_profile()
	else:
		for i in TIMES.size():
			var high:=i%2==1
			var large:=i>=4
			label="mode %d"%i
			g.set_direct_mode(i<2)
			g.join(SITE,high,large)
			await process_frame
			ok(g.companions.size()==(39 if large else 19),"group")
			ok(g.voyage.direct==(large or i<2),"route")
			ok(g.passage_report().previous_best_ms==0,"first record")
			if i in [2,3]:
				for leg in 2:
					clear_pack([15000,39000][leg])
					for step in 360:
						if not g.voyage.crossing:break
						g.voyage.advance(g,.08)
					ok(g.voyage.leg==leg+1,"bridge")
			clear_pack(TIMES[i])
			await process_frame
			g.record_victory()
			ok(g.run_finished and g.payout_granted and g.hud.page=="result","clear")
			ok(g.passage_report().best_ms==TIMES[i],"stamp")
			if large:
				var again:Button=g.hud.find_child("RetryExpedition",true,false)
				again.pressed.emit()
				await process_frame
				ok(g.toll!=null and g.companions.size()==39 and g.high_tide==high,"retry")
				ok(g.passage_report().previous_best_ms==TIMES[i],"repeat reference")
				g.damage_player(100000.)
				for a in g.companions:g.damage_companion(a,100000.)
				g.fight(STEP)
				await process_frame
				ok(g.run_finished and g.hp==0. and g.payout_granted,"full wipe")
				for down in [true,false]:
					var k:=InputEventKey.new()
					k.physical_keycode=KEY_R
					k.keycode=KEY_R
					k.pressed=down
					root.push_input(k,true)
				await process_frame
				ok(g.toll!=null and g.toll.turn==0 and g.companions.size()==39,"retry key from wipe")
			g.city()
			await process_frame
	verify()
	ok(not FileAccess.file_exists("user://lysmer.cfg") and not FileAccess.file_exists("user://free-flight.cfg"),"QA only")
	print("GRAND_LEDGER cold=",cold," checks=",checks," errors=",faults.keys())
	g.end_session(0 if faults.is_empty() else 9)
