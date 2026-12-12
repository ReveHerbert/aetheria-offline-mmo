extends SceneTree
# Exercise input through the viewport. Never open a normal player profile.
var g
var failures:=[]
var assertions:=0

func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/padcfg-") or OS.get_cmdline_user_args()!=PackedStringArray(["--study"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")

func expect(ok:bool,msg:String):
	assertions+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)

func _start():
	var file:=ConfigFile.new()
	var path:="user://lysmer.cfg"
	var cold:=OS.get_environment("MODE_LEDGER_RELOAD")=="1"
	if not cold:
		expect(not FileAccess.file_exists(path),"fresh profile")
		file.set_value("wizard","stick_zone","invalid")
		file.set_value("wizard","camera_view","mmo")
		expect(file.save(path)==OK,"fixture")
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	expect(not g.free_flight and not g.QA and g.world.mmo,"existing profile")
	expect(g.profile.stick_zone==(24 if cold else 18),"load zone")
	g.hud.open("pause")
	await process_frame
	var setting=g.hud.find_child("StickZone",true,false)
	expect(str(g.profile.stick_zone)+"%" in setting.text,"label")
	if not cold:
		g.save_path="user://missing-dir/test.cfg"
		setting.pressed.emit()
		expect(g.profile.stick_zone==18 and "Retry" in setting.text,"write failure")
		g.save_path=path
		setting.pressed.emit()
		expect(g.profile.stick_zone==24 and "24%" in setting.text,"retry")
	expect(file.load(path)==OK,"read profile")
	expect(file.get_value("wizard","camera_view")=="mmo","keep view")
	expect(file.get_value("wizard","stick_zone")==24,"saved setting")
	print("PAD_SETTINGS checks=",assertions," cold=",cold," failures=",failures)
	g.end_session(0 if failures.is_empty() else 1)
