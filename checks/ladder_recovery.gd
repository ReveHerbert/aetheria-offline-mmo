extends SceneTree

var checks:=0
var bad:=[]
var game
const Ladder=preload("res://code/arena_ladder.gd")

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--tide-check"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/") or FileAccess.file_exists("user://lysmer.cfg"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,what:String):
	checks+=1
	if not ok and what not in bad:
		bad.append(what)
		print("FAIL ",what)

func probe(raw:Variant,archived:Variant,want:Dictionary,label:String):
	var file:=ConfigFile.new()
	file.set_value("wizard","arena_ladder",raw)
	file.set_value("wizard","previous_passages",archived)
	expect(file.save(game.save_path)==OK,"fixture "+label)
	game.load_profile()
	for id in ["2","3","5","222"]:
		expect(game.profile.arena_ladder[id]==want[id],label+" bracket "+id)
	expect(game.save()==OK,label+" save")
	var reload:=ConfigFile.new()
	expect(reload.load(game.save_path)==OK,"reopen")
	expect(reload.get_value("wizard","arena_ladder")==want,label+" saved ratings")
	var copy:Dictionary=reload.get_value("wizard","previous_passages")
	expect(copy.ladder_222==want["222"] and copy.ladder_5==want["5"],label+" archived ratings")
	if archived is Dictionary:expect(copy.get("bookmark")==archived.get("bookmark"),"unrelated data")
	game.load_profile()
	expect(game.profile.arena_ladder==want,label+" reload")

func _start():
	game=load("res://realm.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	var empty:=Ladder.clean({})
	var good:=empty.duplicate(true)
	for key in good:
		for i in good[key].size():
			good[key][i]={"rating":1010+i,"peak":1220+i,"wins":20+i,"losses":5,"draws":1}
	var archive:={"ladder_5":good["5"],"ladder_222":good["222"],"bookmark":{"strand":74}}
	probe(good,archive,good,"intact")
	var classic:=good.duplicate(true)
	archive.ladder_2=good["2"]
	classic["2"][0].rating=0
	classic.erase("5")
	classic.erase("222")
	var migrated:=good.duplicate(true)
	migrated["2"][0].rating=0
	probe(classic,archive,migrated,"older build")
	for key in ["5","222"]:
		for value in [true,427,"lost",{},[],[null],good[key].slice(0,3)]:
			var broken:=good.duplicate(true)
			broken[key]=value
			probe(broken,archive,good,"bad bracket "+str(typeof(value)))
		var mixed:=good.duplicate(true)
		mixed[key][0].rating=1137
		mixed[key][1].wins=0
		mixed[key][2].peak=1090
		var expected:=mixed.duplicate(true)
		mixed[key][0].losses=-1
		mixed[key][1].rating="not a number"
		mixed[key][2].draws=Ladder.MAX_SCORE+1
		mixed[key][3].erase("peak")
		mixed[key][-1]=null
		probe(mixed,archive,expected,"recover broken fields")
	var available:=empty.duplicate(true)
	available["222"]=good["222"]
	available["5"]=good["5"]
	probe(false,archive,available,"whole board")
	probe({},false,empty,"no archive")
	probe(good,true,good,"ignore invalid archive")
	probe([],{"ladder_5":[null],"ladder_222":-1},empty,"nothing usable")
	print("LADDER checks=",checks," failures=",bad.size())
	game.end_session(0 if bad.is_empty() else 1)
