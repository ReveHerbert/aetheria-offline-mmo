extends SceneTree

# Two runs in a single disposable QA folder. The first writes authentic
# results from timed fixtures. MODE_LEDGER_RELOAD=1 checks a cold restart.
class Fixture extends "res://code/realm.gd":
	func test_game():
		# Suppress the shipped QA trial. This script controls the rounds.
		pass

const SITE:=9
const STEP:=1./30.
var g
var file:=""
var cold:=OS.get_environment("MODE_LEDGER_RELOAD")=="1"
var checks:=0
var faults:={}
var label:=""
var expected:=[0,0,0,0]
var retries:=0
var victories:=0
var defeats:=0

func _initialize():
	var path:=OS.get_environment("APPDATA")
	var dir:=path.replace("\\","/").simplify_path()
	var suffix:=dir.get_file().trim_prefix("modeledger-")
	var user:=ProjectSettings.globalize_path("user://").replace("\\","/")
	file=dir.path_join("mode-ledger-qa.cfg")
	if DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null or OS.get_environment("LOCALAPPDATA")!=path or OS.get_cmdline_user_args()!=PackedStringArray(["--qa"]) or not dir.get_base_dir().ends_with("/work/checks") or not dir.get_file().begins_with("modeledger-") or suffix.length()!=32 or not suffix.is_valid_hex_number() or not user.begins_with(dir+"/") or FileAccess.file_exists("user://lysmer.cfg") or FileAccess.file_exists("user://free-flight.cfg") or FileAccess.file_exists(file)!=cold:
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

func check_all():
	var mode:bool=g.direct_mode
	for direct in [true,false]:
		g.set_direct_mode(direct)
		for tide in [false,true]:
			var k:=int(tide)+(0 if direct else 2)
			var observed:int=g.passage_best_ms(SITE,tide)
			ok(observed==expected[k],"separate best "+str([direct,tide,expected[k],observed]))
			ok(g.passage_best_ms(SITE+1,tide)==0,"other site untouched")
			if tide:ok(g.tide_record(SITE).best_ms==expected[k],"High Tide mode lookup")
	g.set_direct_mode(mode)

func check_save():
	var cfg:=ConfigFile.new()
	ok(cfg.load(file)==OK,"load sandbox")
	var archive:Dictionary=cfg.get_value("wizard","previous_passages",{})
	ok(archive.has("direct_v6") and archive.has("voyage_v6"),"separate archives")
	if not archive.has("direct_v6") or not archive.has("voyage_v6"):return
	ok(archive.direct_v6.enabled==g.direct_mode,"mode written")
	for direct in [true,false]:
		var data:Dictionary=archive.direct_v6.records if direct else archive.voyage_v6.passage_records
		var rows:Dictionary=data.get(str(SITE),{})
		for tide in [false,true]:
			var k:=int(tide)+(0 if direct else 2)
			var stamps:Array=rows.get("high_tide" if tide else "normal",{}).get("cumulative_ms",[])
			if expected[k]==0:ok(stamps.is_empty(),"no inherited timestamps")
			else:
				ok(stamps.size()==(1 if direct else 3) and stamps.back()==expected[k],"exact split count and clock "+str(k))
				if not direct:ok(stamps==[15750,40920,expected[k]],"preserve patrol times")
	ok(archive.direct_v6.times.get(str(SITE),0)==expected[1],"short High Tide clock")
	ok(archive.voyage_v6.tide_records.get(str(SITE),{}).get("best_ms",0)==expected[3],"long High Tide clock")
	ok(cfg.get_value("wizard","passage_records",{}).is_empty() and cfg.get_value("wizard","tide_records",{}).is_empty(),"no legacy contamination")

func retry(button:bool):
	if button:
		var action:Button=g.hud.find_child("RetryExpedition",true,false)
		ok(is_instance_valid(action) and action.is_visible_in_tree(),"visible replay")
		if is_instance_valid(action):action.pressed.emit()
	else:
		for down in [true,false]:
			var e:=InputEventKey.new()
			e.physical_keycode=KEY_R
			e.keycode=KEY_R
			e.pressed=down
			root.push_input(e,true)
	retries+=1
	await process_frame

func clear_pack(ms:int):
	g.run_clock=ms*.001
	for foe in g.enemies:g.hit(foe,foe.hp*100.,false)
	g.fight(STEP)

func finish(ms:int,won:bool,direct:bool,tide:bool):
	var index:=int(tide)+(0 if direct else 2)
	var previous:int=expected[index]
	var xp:int=g.season.xp
	var count:int=g.tide_record(SITE).clears if tide else g.profile.clears.get(str(SITE),0)
	ok(not g.run_finished and not g.payout_granted and g.hud.page=="" and g.run_clock==0.,"entry reset")
	ok(g.site==SITE and g.high_tide==tide and g.direct_mode==direct and g.voyage.direct==direct,"same route and difficulty")
	ok(g.voyage.leg==(2 if direct else 0),"correct entry leg")
	ok(g.passage_report().previous_best_ms==previous,"correct reference")
	g.set_direct_mode(not direct)
	ok(g.direct_mode==direct,"no midfight switch")
	if won:
		if not direct:
			for leg in 2:
				clear_pack([15750,40920][leg])
				ok(g.voyage.crossing,"passage opened")
				for f in 360:
					if not g.voyage.crossing:break
					g.voyage.advance(g,.08)
				ok(g.voyage.leg==leg+1 and not g.voyage.crossing,"next leg")
		clear_pack(ms)
		victories+=1
		if previous==0 or ms<previous:expected[index]=ms
	else:
		g.run_clock=ms*.001
		g.damage_player(g.armour*100.)
		for ally in g.companions:g.damage_companion(ally,ally.max_hp*100.)
		g.fight(STEP)
		defeats+=1
	await process_frame
	ok(g.run_finished and g.payout_granted and g.hud.page=="result" and (g.hp>0.)==won,"result")
	var report:Dictionary=g.passage_report()
	var improved:=won and (previous==0 or ms<previous)
	ok(report.rows.size()==(1 if direct else 3) and report.new_best==improved,"split result")
	ok(report.previous_best_ms==previous and report.best_ms==expected[index],"record comparison")
	if tide and won:
		ok((g.reward_note=="New personal best")==(previous>0 and improved),"new best alert "+str([previous,ms,g.reward_note]))
	for i in 3:
		g.record_victory()
		g.fight(STEP)
	var total:int=g.tide_record(SITE).clears if tide else g.profile.clears.get(str(SITE),0)
	ok(total==count+int(won),"only one clear")
	ok(g.season.xp==xp+(g.season.expedition_xp(SITE,tide) if won else g.season.FINISH_XP),"only one XP payout")
	check_save()

func exercise(direct:bool,tide:bool,first:int):
	label=("Direct" if direct else "Voyage")+(" High Tide" if tide else " Standard")
	g.set_direct_mode(direct)
	g.join(SITE,tide)
	await process_frame
	await finish(first,true,direct,tide)
	await retry(false)
	await finish(first-3333,true,direct,tide)
	await retry(true)
	await finish(8700,false,direct,tide)
	await retry(false)
	await finish(first+5147,true,direct,tide)
	print("CLOCK ",label," prior=",first," best=",g.passage_best_ms(SITE,tide)," slower=",first+5147)
	g.city()
	await process_frame
	check_all()
	g.load_profile()
	ok(g.direct_mode==direct,"selected mode restored")
	check_all()

func begin():
	g=Fixture.new()
	g.save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	ok(g.QA and g.save_path==file and not g.free_flight,"isolated QA")
	if cold:
		label="fresh process"
		expected=[37890,49067,113667,121667]
		g.load_profile()
		ok(not g.direct_mode,"remember last mode")
		check_save()
		check_all()
		ok(g.profile.clears.get(str(SITE))==6 and g.tide_record(SITE).clears==6,"six clears each difficulty")
	else:
		ok(g.direct_mode,"Direct is default")
		await exercise(true,true,52400)
		await exercise(false,true,125000)
		await exercise(true,false,41223)
		await exercise(false,false,117000)
		ok(victories==12 and defeats==4 and retries==12,"replay matrix")
	ok(not FileAccess.file_exists("user://lysmer.cfg") and not FileAccess.file_exists("user://free-flight.cfg"),"QA only")
	var voices:Array=g.release_audio()
	var timeout:=Time.get_ticks_msec()+2500
	while voices.any(func(voice):return voice.get_ref()!=null) and Time.get_ticks_msec()<timeout:await process_frame
	g.free()
	await process_frame
	print("MODE_LEDGER cold=",cold," expected=",expected," checks=",checks," errors=",faults)
	quit(0 if faults.is_empty() else 9)
